import { shallowReactive } from 'vue'
import type { Room, RemoteTrack } from 'livekit-client'
import { call, ErrorCode, type GroupVoiceResponse } from '../generated/call/api_pb'
import type { Core } from './core'
import { RpcError } from './client'

export function voiceError(e: unknown) {
  if (e instanceof RpcError && e.status.source === 'call') {
    switch (e.status.code) {
      case ErrorCode.CALL_BUSY:
        return '你已在其他通话中'
      case ErrorCode.CALL_ROOM_FULL:
        return '群语音已满，稍后再试'
      case ErrorCode.CALL_FORBIDDEN:
        return '当前群权限不允许此操作'
      case ErrorCode.CALL_NOT_FOUND:
        return '通话已结束或席位已失效'
      case ErrorCode.CALL_CONFLICT:
        return '通话状态已变化，请刷新后再试'
      case ErrorCode.CALL_VOICE_DISABLED:
        return '暂未启用群语音'
    }
  }
  return '无法连接群语音，请稍后重试'
}

export class GroupVoiceClient {
  readonly state = shallowReactive({
    active: undefined as GroupVoiceResponse | undefined,
    invitation: undefined as GroupVoiceResponse | undefined,
    joining: false,
    connected: false,
    recovering: false,
    blocked: false,
    mic: false,
    changing: false,
    mini: false,
    leaving: false,
    issue: '',
    speakers: new Set<string>(),
  })
  private media?: Room
  private readonly audio = new Map<RemoteTrack, HTMLMediaElement>()
  private requestId = ''
  private epoch = 0
  private inviteVersion = 0
  private stopped = false
  private syncing = false
  private lastSync = 0
  private timer?: ReturnType<typeof setInterval>
  private expiry?: ReturnType<typeof setTimeout>
  private release?: Promise<void>

  constructor(
    private readonly core: Core,
    private readonly allowReminder: (id: string) => boolean,
    private readonly blocked: () => Promise<string[]>,
  ) {
    core.onGroupVoice = (id) => void this.hint(id)
    window.addEventListener('pagehide', this.hide)
  }
  private hide = () => {
    void this.leave()
  }
  preview(groupId: string) {
    return this.core.rpc(call.method.getGroupVoice, { groupId })
  }
  private async hint(id: string) {
    const version = ++this.inviteVersion
    if (this.state.invitation?.room?.groupId === id) {
      clearTimeout(this.expiry)
      this.state.invitation = undefined
    }
    if (this.stopped || this.state.active || this.state.joining || !this.allowReminder(id)) return
    const r = await this.preview(id).catch(() => undefined)
    if (!r?.room || this.stopped || this.state.active || !this.allowReminder(id)) return
    if (version !== this.inviteVersion || !r.reminderUntilMs) return
    const blocked = await this.blocked().catch(() => undefined)
    if (
      this.stopped ||
      version !== this.inviteVersion ||
      !blocked ||
      r.room.members.some((m) => blocked.includes(String(m.userId))) ||
      this.state.active ||
      !this.allowReminder(id)
    )
      return
    const left = Number(r.reminderUntilMs) - Date.now()
    if (left <= 0) return
    this.state.invitation = r
    clearTimeout(this.expiry)
    this.expiry = setTimeout(
      () => {
        this.state.invitation = undefined
      },
      Math.min(left, 30000),
    )
  }
  dismiss() {
    ++this.inviteVersion
    const room = this.state.invitation?.room
    this.state.invitation = undefined
    if (room)
      void this.core
        .rpc(call.method.dismissGroupVoice, { groupId: room.groupId, callId: room.callId })
        .catch(() => {})
  }
  private action() {
    const room = this.state.active!.room!
    return { groupId: room.groupId, callId: room.callId, requestId: this.requestId }
  }
  async remind(targetId: bigint) {
    const epoch = this.epoch
    const r = await this.core.rpc(call.method.remindGroupVoice, { ...this.action(), targetId })
    if (this.epoch === epoch) this.apply(r)
  }
  private apply(r: GroupVoiceResponse) {
    if (r.room && (!this.state.active?.room || r.room.version >= this.state.active.room.version))
      this.state.active = r
  }
  private detach(track: RemoteTrack) {
    const element = this.audio.get(track)
    if (!element) return
    track.detach(element)
    element.remove()
    this.audio.delete(track)
  }
  async startAudio() {
    const room = this.media
    if (!room) return
    try {
      await room.startAudio()
      await Promise.all([...this.audio.values()].map((el) => el.play()))
      if (this.media === room) this.state.blocked = !room.canPlaybackAudio
    } catch {
      if (this.media === room) this.state.blocked = true
    }
  }
  async join(groupId: string, callId = '') {
    const s = this.state
    if (this.stopped || s.joining || s.active || s.leaving) return
    if (!window.isSecureContext || !window.RTCPeerConnection) {
      s.issue = '请在支持 WebRTC 的浏览器中通过 HTTPS 加入'
      return
    }
    const epoch = ++this.epoch
    s.joining = true
    ++this.inviteVersion
    s.invitation = undefined
    s.issue = ''
    s.mini = false
    try {
      const { Room, RoomEvent, Track, AudioPresets } = await import('livekit-client')
      if (epoch !== this.epoch) return
      const requestId = (this.requestId = crypto.randomUUID())
      const q = { groupId, callId, requestId }
      const r = await this.core.rpc(callId ? call.method.joinGroupVoice : call.method.startGroupVoice, q)
      if (epoch !== this.epoch) {
        if (r.room)
          await this.core.rpc(call.method.leaveGroupVoice, { ...q, callId: r.room.callId }).catch(() => {})
        return
      }
      if (!r.room || r.room.groupId !== groupId || !r.accessToken || !r.url.startsWith('wss://')) throw new Error()
      const { url, accessToken } = r
      // The ticket belongs only to this connection, never the reactive UI or vault.
      r.accessToken = r.url = ''
      this.apply(r)
      const room = (this.media = new Room({
        publishDefaults: { audioPreset: AudioPresets.speech, dtx: true, red: false },
      }))
      const current = () => this.media === room && epoch === this.epoch
      room
        .on(RoomEvent.TrackSubscribed, (track) => {
          if (!current() || track.kind !== Track.Kind.Audio || this.audio.has(track)) return
          const el = track.attach()
          el.hidden = true
          document.body.appendChild(el)
          this.audio.set(track, el)
          void el.play().catch(() => {
            if (current()) s.blocked = true
          })
        })
        .on(RoomEvent.TrackUnsubscribed, (track) => this.detach(track))
        .on(RoomEvent.AudioPlaybackStatusChanged, () => {
          if (current()) s.blocked = !room.canPlaybackAudio
        })
        .on(RoomEvent.ActiveSpeakersChanged, (speakers) => {
          if (current()) s.speakers = new Set(speakers.map((p) => p.identity))
        })
        .on(RoomEvent.Reconnecting, () => {
          if (current()) s.recovering = true
        })
        .on(RoomEvent.Reconnected, () => {
          if (current()) {
            s.recovering = false
            void this.sync()
          }
        })
        .on(RoomEvent.Disconnected, () => {
          if (current() && s.connected) {
            s.issue = '群语音已断开'
            void this.leave()
          }
        })
      await room.connect(url, accessToken)
      if (!current()) {
        await room.disconnect()
        return
      }
      s.connected = true
      this.lastSync = Date.now()
      this.timer = setInterval(() => void this.sync(), 4000)
      void this.sync()
    } catch (e) {
      if (epoch === this.epoch) {
        s.issue = voiceError(e)
        await this.leave()
      }
    } finally {
      if (epoch === this.epoch) s.joining = false
    }
  }
  private async sync() {
    const s = this.state
    if (this.syncing || !s.active || s.changing || s.leaving) return
    this.syncing = true
    const epoch = this.epoch
    try {
      const r = await this.core.rpc(call.method.syncGroupVoice, this.action(), AbortSignal.timeout(5000))
      if (epoch !== this.epoch) return
      this.lastSync = Date.now()
      if (s.changing || !r.room || r.room.version < s.active.room!.version) return
      this.apply(r)
      const local = this.media?.localParticipant
      if (s.mic && (!r.canSpeak || !r.room.members.find((m) => m.identity === local?.identity)?.mic)) {
        s.mic = false
        await local?.setMicrophoneEnabled(false)
      }
    } catch (e) {
      if (epoch !== this.epoch) return
      if (
        (e instanceof RpcError && (e.expired || (e.status.source === 'call' && e.status.code > 0))) ||
        Date.now() - this.lastSync >= 24000
      ) {
        s.issue = voiceError(e)
        await this.leave()
      }
    } finally {
      this.syncing = false
    }
  }
  async toggleMic() {
    const s = this.state,
      local = this.media?.localParticipant
    if (!local || s.changing || !s.connected || s.leaving || (!s.active?.canSpeak && !s.mic)) return
    const on = !s.mic,
      epoch = this.epoch
    s.changing = true
    s.issue = ''
    try {
      if (!on) {
        s.mic = false
        await local.setMicrophoneEnabled(false)
      }
      if (epoch !== this.epoch) return
      const r = await this.core.rpc(call.method.setGroupVoiceMic, { ...this.action(), mic: on })
      if (epoch !== this.epoch) return
      this.apply(r)
      if (on) {
        for (let i = 0; i < 60 && !local.permissions?.canPublish && epoch === this.epoch; i++)
          await new Promise((resolve) => setTimeout(resolve, 50))
        if (epoch !== this.epoch) return
        if (!local.permissions?.canPublish || !(await local.setMicrophoneEnabled(true))) throw new Error()
        if (epoch !== this.epoch) {
          await local.setMicrophoneEnabled(false)
          return
        }
        s.mic = true
      }
    } catch (e) {
      if (epoch !== this.epoch) return
      s.issue = e instanceof RpcError ? voiceError(e) : '无法开麦，请检查浏览器的麦克风权限'
      s.mic = false
      await local.setMicrophoneEnabled(false).catch(() => {})
      if (epoch === this.epoch)
        await this.core.rpc(call.method.setGroupVoiceMic, { ...this.action(), mic: false }).catch(() => {})
    } finally {
      s.changing = false
    }
  }
  async end() {
    if (!this.state.active?.canEnd) return
    try {
      await this.core.rpc(call.method.endGroupVoice, this.action())
      await this.leave()
    } catch (e) {
      this.state.issue = voiceError(e)
    }
  }
  leave() {
    if (this.release) return this.release
    const s = this.state
    ++this.epoch
    clearInterval(this.timer)
    const room = this.media
    this.media = undefined
    for (const track of this.audio.keys()) this.detach(track)
    const release = s.active
      ? this.core.rpc(call.method.leaveGroupVoice, this.action(), AbortSignal.timeout(3000))
      : undefined
    s.active = undefined
    s.mic = s.connected = s.joining = s.blocked = s.recovering = s.mini = false
    s.speakers = new Set()
    s.leaving = true
    this.release = Promise.allSettled([room?.disconnect(), release]).then(() => {
      this.release = undefined
      s.leaving = false
    })
    return this.release
  }
  close() {
    this.stopped = true
    window.removeEventListener('pagehide', this.hide)
    clearTimeout(this.expiry)
    this.state.invitation = undefined
    return this.leave()
  }
}
