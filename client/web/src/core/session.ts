import { reactive } from 'vue'
import {
  message,
  newGroup,
  clockTime,
  release,
  type Attachment,
  type Chat,
  type Person,
  type Message,
} from '../chat'
import { RuntimeContactTargetSchema } from '../generated/client/bindings_pb'
import { EventKind, type RuntimeState, type RuntimeEvent } from '../generated/client/runtime_pb'
import * as user from '../generated/user/api_pb'
import * as contact from '../generated/contact/api_pb'
import * as group from '../generated/group/api_pb'
import * as msg from '../generated/message/api_pb'
import { EmptySchema } from '@bufbuild/protobuf/wkt'
import { Client, RpcError, explain } from './client'
import { attachMedia, body, reconcile } from './messages'
import { MediaTransfer } from './media'
import { acquireDevice, forget, resume, type Resume } from './vault'

function person(profile: user.Profile): Person {
  return { name: profile.name || '用户 ' + profile.id, signature: profile.signature, avatar: profile.avatarUrl }
}
function target(c: Chat) {
  return c.groupId ? { groupId: c.groupId } : { peerId: BigInt(c.id) }
}
function chatId(ref: { peerId: bigint; groupId: string }) {
  return ref.groupId ? 'g:' + ref.groupId : String(ref.peerId)
}

export class LiveSession {
  readonly state = reactive({
    people: {} as Record<string, Person>,
    chats: [] as Chat[],
    requests: [] as contact.Contact[],
    connected: false,
    syncing: false,
    issue: '',
    owner: 0n,
    temporary: false,
  })
  private readonly core: Client
  readonly media: MediaTransfer
  private readonly channel =
    typeof BroadcastChannel === 'undefined' ? undefined : new BroadcastChannel('airim-session')
  private readonly profiles = new Set<string>()
  private readonly profileQueue: string[] = []
  private resolvingProfiles = false
  private stopped = false
  private refreshTimer?: ReturnType<typeof setTimeout>
  private loadingGroups?: Promise<void>
  private snapshotVersion = 0
  private expiry?: ReturnType<typeof setTimeout>
  private groupRequest?: { key: string; requestId: string }

  static async open(ended: (reason: string) => void, savedId?: string, takeOver = false) {
    const id = savedId ?? crypto.randomUUID()
    const release = await acquireDevice(id, takeOver)
    if (!release) return
    try {
      // Read the encrypted queue only after the previous worker has closed.
      const latest = savedId ? await resume() : undefined
      if (savedId && !latest) throw new Error('登录已失效，请重新登录')
      if (latest && latest.id !== id) throw new Error('登录状态已变化，请刷新页面')
      return new LiveSession(ended, id, release, latest)
    } catch (e) {
      release()
      throw e
    }
  }
  private constructor(
    private readonly ended: (reason: string) => void,
    private readonly id: string,
    private readonly releaseDevice: () => void,
    saved?: Resume,
  ) {
    this.core = new Client(this.id, saved?.bytes)
    this.media = new MediaTransfer(this.core, (e) => this.actionError(e))
    this.channel?.addEventListener('message', (e) => {
      if (!this.stopped && e.data === this.id) this.end('其他页面已退出或切换账号')
      if (!this.stopped && e.data?.take === this.id) this.end('会话已转到另一个标签页')
    })
    this.core.onTemporary = () => {
      this.state.temporary = true
    }
    this.core.onEvent = (e) => this.event(e)
    this.core.onFailure = () => this.end('通信核心启动失败或已停止，请重新登录')
  }
  async login(account: string, password: string) {
    await this.core.login(account, password)
    this.activate(await this.core.snapshot())
  }
  async restore() {
    const snapshot = await this.core.snapshot()
    const current = await this.core.call(
      'user/GetMyProfile',
      user.GetMyProfileRequestSchema,
      {},
      user.MyProfileResponseSchema,
    )
    if (!snapshot.session || !current.profile || current.profile.id !== snapshot.ownerId)
      throw new Error('无法确认账号身份')
    snapshot.session.profile = current.profile
    this.activate(snapshot)
  }
  private activate(snapshot: RuntimeState) {
    if (this.stopped) return
    const profile = snapshot.session?.profile
    if (!profile || !snapshot.ownerId) throw new Error('登录响应缺少账号信息')
    this.state.owner = profile.id
    this.state.people.me = person(profile)
    const deadline = Number(snapshot.session!.expiresAt) * 1000
    const checkExpiry = () => {
      const wait = deadline - Date.now()
      if (wait <= 0) void this.expire('登录已过期，请重新登录')
      else this.expiry = setTimeout(checkExpiry, Math.min(wait, 86400000))
    }
    checkExpiry()
    if (this.stopped) return
    this.apply(snapshot)
    window.addEventListener('online', this.sync)
    document.addEventListener('visibilitychange', this.visible)
    void this.sync()
  }
  async logout() {
    if (this.stopped) return
    this.stopped = true
    this.media.close()
    let warning = ''
    try {
      await this.core.run('runtime/Logout')
    } catch {
      warning = '已退出本页，服务器未确认注销'
    }
    await this.expire(warning)
  }
  private async expire(message: string) {
    this.stopped = true
    this.media.close()
    try {
      await forget(this.id)
    } catch {
      message = '未能清除登录状态，请清除此站点数据'
    }
    this.end(message)
  }
  close() {
    this.stopped = true
    this.profileQueue.length = 0
    this.media.close()
    this.channel?.close()
    clearTimeout(this.refreshTimer)
    clearTimeout(this.expiry)
    window.removeEventListener('online', this.sync)
    document.removeEventListener('visibilitychange', this.visible)
    void this.core.close().finally(this.releaseDevice)
  }
  private end(reason: string) {
    this.close()
    this.ended(reason)
  }
  private visible = () => {
    if (!document.hidden) void this.sync()
  }
  actionError(e: unknown) {
    const message = explain(e)
    if (!this.stopped && e instanceof RpcError && e.expired) void this.expire(message)
    return message
  }
  private report = (e: unknown) => {
    if (!this.stopped) this.state.issue = this.actionError(e)
  }
  sync = async () => {
    if (this.state.syncing || this.stopped) return
    this.state.issue = ''
    this.state.syncing = true
    try {
      await Promise.all([this.core.run('runtime/RefreshContacts'), this.groups(), this.core.run('runtime/Sync')])
      await this.refresh()
    } catch (e) {
      this.report(e)
    } finally {
      this.state.syncing = false
    }
  }
  private event(event: RuntimeEvent) {
    if (this.stopped) return
    const { kind, error } = event
    if (kind === EventKind.CONNECTED) this.state.connected = true
    if (kind === EventKind.DISCONNECTED) this.state.connected = false
    if (!this.state.owner) return
    if (kind === EventKind.ERROR) {
      if (error && new RpcError(error).expired) this.report(new RpcError(error))
      return
    }
    if (kind === EventKind.SEND_FAILED && event.send) {
      const pending = event.send
      const c = this.state.chats.find((c) => c.id === chatId(pending))
      if (c) {
        const row = this.failed(
          c,
          pending.clientMsgId,
          body(pending),
          error ? new RpcError(error) : new Error('发送失败'),
        )
        if (row) attachMedia(row, pending)
      }
    }
    if (kind === EventKind.CONNECTED || event.notification?.eventType === 'group.membership.changed') {
      void this.groups().catch(this.report)
    }
    if (this.refreshTimer === undefined) {
      this.refreshTimer = setTimeout(() => {
        this.refreshTimer = undefined
        void this.refresh().catch(this.report)
      }, 30)
    }
  }
  private async refresh() {
    const version = ++this.snapshotVersion
    const snapshot = await this.core.snapshot()
    if (!this.stopped && version === this.snapshotVersion && snapshot.ownerId === this.state.owner)
      this.apply(snapshot)
  }
  private apply(snapshot: RuntimeState) {
    if (!snapshot.session) {
      void this.expire('登录已过期，请重新登录')
      return
    }
    const rows = new Map(snapshot.conversations.map((c) => [chatId(c), c]))
    const peers = new Map(snapshot.contacts.map((c) => [String(c.peerId), c]))
    const greetings = new Set(snapshot.greetings.map((g) => String(g.peerId)))
    const byId = new Map(this.state.chats.map((c) => [c.id, c]))
    for (const c of Object.values(this.state.people)) c.friend = false
    for (const id of new Set([...peers.keys(), ...rows.keys(), ...snapshot.pendingSends.map(chatId)])) {
      if (id.startsWith('g:')) continue
      const peer = this.ensurePerson(id)
      const relation = peers.get(id)
      peer.friend = !!relation
      const name = relation?.remark || peer.name
      if (!byId.has(id))
        byId.set(id, {
          id,
          name,
          kind: 'direct',
          members: ['me', id],
          messages: [],
          unread: 0,
          draft: '',
          files: [],
        })
      const chat = byId.get(id)!
      chat.name = name
      chat.greeting = greetings.has(id)
    }
    this.state.requests = snapshot.applications
    for (const r of snapshot.applications) this.ensurePerson(String(r.peerId))
    for (const chat of byId.values()) {
      const conversation = rows.get(chat.id)
      for (const m of conversation?.messages ?? [])
        if (m.senderId !== snapshot.ownerId) this.ensurePerson(String(m.senderId))
      reconcile(
        chat,
        snapshot.ownerId,
        conversation,
        snapshot.pendingSends.filter((p) => chatId(p) === chat.id),
      )
    }
    this.state.chats = [...byId.values()].filter(
      (c) => c.groupId || peers.has(c.id) || c.messages.length || c.draft,
    )
  }
  private ensurePerson(id: string) {
    const directory = this.state.people
    directory[id] ??= { name: '用户 ' + id }
    if (!this.profiles.has(id)) {
      this.profiles.add(id)
      this.profileQueue.push(id)
      void this.resolveProfiles()
    }
    return directory[id]
  }
  // Keep at most one lookup queued on the runtime so large groups do not block sends.
  private async resolveProfiles() {
    if (this.resolvingProfiles) return
    this.resolvingProfiles = true
    try {
      while (!this.stopped && this.profileQueue.length) {
        const id = this.profileQueue.shift()!
        try {
          const { profile } = await this.core.call(
            'user/GetProfile',
            user.GetProfileRequestSchema,
            { userId: BigInt(id) },
            user.ProfileResponseSchema,
          )
          if (!profile || this.stopped) continue
          const target = this.state.people[id]
          const previous = target.name
          Object.assign(target, person(profile))
          const chat = this.state.chats.find((c) => c.id === id)
          if (chat?.name === previous) chat.name = target.name
        } catch {
          this.profiles.delete(id)
        }
      }
    } finally {
      this.resolvingProfiles = false
    }
  }
  portrait(id: string) {
    const p = this.state.people[id]
    if (p?.avatar && /^https?:\/\//i.test(p.avatar)) return p.avatar
    const name = p?.name || this.state.chats.find((c) => c.id === id)?.name || '群'
    const initial = Array.from(name)[0]?.replace(/[<>&]/g, '·') || '·'
    const fill = id.startsWith('g:') ? '#5778af' : '#12896c'
    return (
      'data:image/svg+xml,' +
      encodeURIComponent(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" fill="' +
          fill +
          '"/><text x="32" y="42" font-size="29" fill="white" text-anchor="middle" font-family="sans-serif">' +
          initial +
          '</text></svg>',
      )
    )
  }

  async search(name: string) {
    const result = await this.core.call(
      'user/SearchProfiles',
      user.SearchProfilesRequestSchema,
      { name, limit: 20 },
      user.SearchProfilesResponseSchema,
    )
    const matches = result.profiles.filter((p) => p.id !== this.state.owner && !p.isBot)
    for (const profile of matches) {
      const id = String(profile.id)
      this.state.people[id] = { ...this.state.people[id], ...person(profile) }
      this.profiles.add(id)
    }
    return matches.map((p) => String(p.id))
  }
  async add(id: string) {
    await this.core.call(
      'runtime/ApplyContact',
      RuntimeContactTargetSchema,
      { ownerId: this.state.owner, peerId: BigInt(id) },
      contact.ContactResponseSchema,
    )
    await this.contacts()
  }
  async respond(request: contact.Contact, accept: boolean) {
    const { peerId, applicationVersion } = request
    await this.core.call(
      'contact/Respond',
      contact.RespondRequestSchema,
      { peerId, applicationVersion, accept },
      contact.ContactResponseSchema,
    )
    await this.contacts()
  }
  private async contacts() {
    await this.core.run('runtime/RefreshContacts')
    await this.refresh()
  }
  opened(chat: Chat) {
    chat.opened = true
    if (chat.groupId) void this.members(chat).catch(this.report)
    else if (chat.greeting)
      void this.core
        .call(
          'runtime/OpenPrivateChat',
          RuntimeContactTargetSchema,
          { ownerId: this.state.owner, peerId: BigInt(chat.id) },
          EmptySchema,
        )
        .catch(this.report)
  }
  private async groups() {
    // Membership can change while paging. Serialize refreshes so a stale page
    // cannot overwrite a freshly created group or an invitation.
    const previous = this.loadingGroups
    const current = (async () => {
      await previous?.catch(() => {})
      if (!this.stopped) await this.loadGroups()
    })()
    this.loadingGroups = current
    try {
      await current
    } finally {
      if (this.loadingGroups === current) this.loadingGroups = undefined
    }
  }
  private async loadGroups() {
    let afterGroupId = ''
    const chats: Chat[] = []
    do {
      const page = await this.core.call(
        'group/ListMyGroups',
        group.ListMyGroupsRequestSchema,
        { afterGroupId, limit: 50 },
        group.GroupsResponseSchema,
      )
      if (this.stopped) return
      for (const g of page.groups) {
        const id = 'g:' + g.groupId
        const chat = this.state.chats.find((c) => c.id === id) ?? newGroup(id, g.name, [])
        const changed = chat.opened && chat.memberCount !== Number(g.memberCount)
        Object.assign(chat, { groupId: g.groupId, name: g.name, memberCount: Number(g.memberCount) })
        if (changed) void this.members(chat).catch(this.report)
        chats.push(chat)
      }
      if (page.nextGroupId && page.nextGroupId === afterGroupId) throw new Error('群列表分页异常')
      afterGroupId = page.nextGroupId
    } while (afterGroupId)
    for (const previous of this.state.chats) {
      if (previous.groupId && !chats.includes(previous)) {
        previous.files.forEach(release)
        previous.messages.forEach((m) => release(m.attachment))
      }
    }
    this.state.chats = [...this.state.chats.filter((c) => !c.groupId), ...chats]
    await this.refresh()
  }
  private async members(chat: Chat) {
    const ids = ['me']
    let afterUserId = 0n
    do {
      const page = await this.core.call(
        'group/ListMembers',
        group.ListMembersRequestSchema,
        { groupId: chat.groupId, afterUserId, limit: 100 },
        group.MembersResponseSchema,
      )
      if (this.stopped) return
      for (const member of page.members)
        if (member.userId !== this.state.owner) {
          const id = String(member.userId)
          this.ensurePerson(id)
          ids.push(id)
        }
      if (page.nextUserId && page.nextUserId <= afterUserId) throw new Error('群成员分页异常')
      afterUserId = page.nextUserId
    } while (afterUserId)
    chat.members = ids
    chat.memberCount = ids.length
  }
  async createGroup(name: string, ids: string[]) {
    const key = JSON.stringify([name, ...ids])
    if (this.groupRequest?.key !== key) this.groupRequest = { key, requestId: crypto.randomUUID() }
    const result = await this.core.call(
      'group/Create',
      group.CreateRequestSchema,
      { name, requestId: this.groupRequest.requestId },
      group.GroupResponseSchema,
    )
    const groupId = result.group?.groupId
    if (!groupId) throw new Error('未能取得群聊信息')
    const failed: string[] = []
    for (const id of ids) {
      try {
        await this.core.call(
          'group/AddMember',
          group.MemberRequestSchema,
          { groupId, userId: BigInt(id) },
          group.MemberResponseSchema,
        )
      } catch {
        failed.push(this.state.people[id].name)
      }
    }
    await this.groups()
    const chat = this.state.chats.find((c) => c.groupId === groupId)
    if (!chat) throw new Error('群聊已创建，请同步群列表')
    this.groupRequest = undefined
    if (failed.length) this.state.issue = '请核对入群结果：' + failed.join('、')
    return chat
  }
  async send(c: Chat, retry?: Message) {
    if (c.sending || this.stopped) return
    c.sending = true
    try {
      if (retry) return await this.dispatch(c, retry.text, retry.attachment, retry)
      const draft = c.draft
      for (const file of [...c.files]) {
        if (this.stopped) return
        if (!file.resourceId) await this.media.upload(file)
        if (!file.resourceId || this.stopped || file.removed) return
        c.files.splice(c.files.indexOf(file), 1)
        await this.dispatch(c, '', file)
      }
      // Edits made during a transfer belong to the next message.
      if (!this.stopped && draft.trim() && c.draft === draft) {
        c.draft = ''
        await this.dispatch(c, draft.trim())
      }
    } finally {
      c.sending = false
    }
  }
  private async dispatch(c: Chat, text: string, file?: Attachment, retry?: Message) {
    const nonce = retry?.nonce ?? file?.requestId ?? crypto.randomUUID()
    c.submitting = nonce
    const local = retry ?? message('me', clockTime(), text, { nonce, sentAt: Date.now(), attachment: file })
    local.pending = true
    local.failure = undefined
    if (!retry) c.messages.push(local)
    try {
      await this.core.call(
        retry ? 'runtime/SendOnce' : 'runtime/Send',
        msg.SendRequestSchema,
        {
          ...target(c),
          clientMsgId: nonce,
          kind: file ? (file.image ? msg.Kind.IMAGE : msg.Kind.FILE) : msg.Kind.TEXT,
          content: {
            body: file
              ? { case: 'media', value: { resourceId: file.resourceId } }
              : { case: 'text', value: { text } },
          },
        },
        msg.MessageResponseSchema,
      )
      await this.refresh()
    } catch (e) {
      if (e instanceof RpcError && e.expired) {
        this.report(e)
        return
      }
      this.failed(c, nonce, text, e)
      // The snapshot wins for ambiguous failures retained in Go's resend queue.
      await this.refresh().catch(this.report)
    } finally {
      c.submitting = undefined
    }
  }
  private failed(c: Chat, nonce: string, text: string, e: unknown) {
    let row = c.messages.find((m) => m.from === 'me' && m.nonce === nonce)
    if (row?.remoteId) return
    if (!row) {
      row = message('me', clockTime(), text, { nonce, sentAt: Date.now() })
      c.messages.push(row)
    }
    row.pending = false
    row.failure = explain(e)
    return row
  }
  async recall(c: Chat, m: Message) {
    if (!m.remoteId) return
    try {
      await this.core.call(
        'message/Revoke',
        msg.MessageRequestSchema,
        { ...target(c), msgId: m.remoteId },
        msg.MessageResponseSchema,
      )
      await this.refresh()
    } catch (e) {
      this.report(e)
    }
  }
  async read(c: Chat) {
    const last = c.messages.findLast((m) => m.remoteId)?.remoteId
    if (!last || !c.unread || last <= (c.localRead ?? 0n)) return
    const before = c.localRead
    c.localRead = last
    c.unread = 0
    try {
      await this.core.call(
        'message/MarkRead',
        msg.MarkReadRequestSchema,
        { ...target(c), readThrough: last },
        msg.ReadResponseSchema,
      )
    } catch (e) {
      if (c.localRead === last) c.localRead = before
      this.report(e)
      await this.refresh().catch(this.report)
    }
  }
}
