import { reactive } from 'vue'
import {
  message,
  newGroup,
  clockTime,
  release,
  type Attachment,
  type Chat,
  type Person,
  type ProfileCover,
  type Message,
} from '../chat'
import { type RuntimeState } from '../generated/client/runtime_pb'
import { toBinary } from '@bufbuild/protobuf'
import { user, type Profile, ContactQRCodeSchema } from '../generated/user/api_pb'
import { contact, type Contact } from '../generated/contact/api_pb'
import { group } from '../generated/group/api_pb'
import * as msg from '../generated/message/api_pb'
import { Core } from './core'
import { draftParts, richParts } from './mentions'
import { GroupActions, applyGroup, releaseAvatar } from './groups'
import { RpcError, explain } from './client'
import { attachMedia, body, reconcile } from './messages'
import { MediaTransfer } from './media'
import { publicThumbnail, upload, uploadAvatar } from './transfer'
import { acquireDevice, forget, mediaCache, resume, type Resume } from './vault'
import { Notifications } from '../notifications/controller'

function person(profile: Profile): Person {
  return {
    name: profile.name || '用户 ' + profile.id,
    isBot: profile.isBot,
    signature: profile.signature,
    mood: profile.mood,
    gender: profile.gender,
    updatedAt: profile.updatedAt,
    backgroundUpdatedAt: profile.backgroundUpdatedAt,
    background: profile.background && {
      palette: profile.background.palette,
      pattern: profile.background.pattern,
      fileId: profile.background.fileId,
      previewUrl: publicThumbnail(profile.background.previewUrl),
    },
    avatar: profile.avatarUrl,
  }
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
    requests: [] as Contact[],
    connected: false,
    syncing: false,
    issue: '',
    owner: 0n,
    temporary: false,
  })
  readonly groupActions: GroupActions
  private readonly core: Core
  readonly notifications: Notifications
  readonly media: MediaTransfer
  private readonly channel =
    typeof BroadcastChannel === 'undefined' ? undefined : new BroadcastChannel('airim-session')
  private readonly speakers = new Map<string, string>()
  private readonly profiles = new Set<string>()
  private readonly profileQueue: string[] = []
  private resolvingProfiles = false
  private stopped = false
  private refreshTimer?: ReturnType<typeof setTimeout>
  private loadingGroups?: Promise<void>
  private expiry?: ReturnType<typeof setTimeout>
  private groupRequest?: { key: string; requestId: string }

  static async open(ended: (reason: string) => void, savedId?: string, takeOver = false) {
    const id = savedId ?? crypto.randomUUID()
    const release = await acquireDevice(id, takeOver)
    if (!release) return
    try {
      // Read the encrypted queue only after the previous session has closed.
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
    this.core = new Core(this.id, saved)
    this.groupActions = new GroupActions(this.core, async () => {
      await this.groups()
      await this.core.sync()
    })
    this.notifications = new Notifications(this.id, this.core, this)
    this.core.onNotice = (event) => {
      if (this.stopped || !this.notifications.state.enabled) return
      this.refresh()
      this.notifications.receive(event)
    }
    this.media = new MediaTransfer(this.core, (e) => this.actionError(e), mediaCache(id))
    this.channel?.addEventListener('message', (e) => {
      if (!this.stopped && e.data === this.id) this.end('其他页面已退出或切换账号')
      if (!this.stopped && e.data?.take === this.id) this.end('会话已转到另一个标签页')
    })
    this.core.onTemporary = () => {
      this.state.temporary = true
      void this.notifications.signOut().catch(() => {})
    }
    this.core.onChange = () => {
      if (!this.stopped && this.refreshTimer === undefined) {
        this.refreshTimer = setTimeout(() => {
          this.refreshTimer = undefined
          this.refresh()
        }, 30)
      }
    }
    this.core.onConnection = (online) => {
      this.state.connected = online
      if (online) this.core.onGroups?.()
    }
    this.core.onGroups = () => void this.groups().catch(this.report)
    this.core.onGroupProfile = (id, version) => {
      const chat = this.state.chats.find((c) => c.groupId === id)
      if (chat && version > (chat.group?.revision ?? 0n)) {
        void this.groupActions
          .load(chat)
          .then(() => this.groupActions.avatar(chat))
          .catch(this.report)
      }
    }
    this.core.onError = this.report
    this.core.onFailed = (pending, error) => {
      const chat = this.state.chats.find((c) => c.id === chatId(pending))
      if (!chat || this.stopped) return
      const row = this.failed(chat, pending.clientMsgId, body(pending), error)
      if (row) {
        attachMedia(row, pending)
        row.parts = richParts(pending)
      }
    }
  }
  async login(account: string, password: string) {
    await this.core.login(account, password)
    this.activate(this.core.state)
  }
  async restore() {
    const snapshot = this.core.state
    const current = await this.core.rpc(user.method.getMyProfile, {})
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
    void this.notifications.start().catch(() => {})
    this.core.start()
    window.addEventListener('online', this.sync)
    document.addEventListener('visibilitychange', this.visible)
    void this.sync()
  }
  async logout() {
    if (this.stopped) return
    this.stopped = true
    await this.notifications.signOut().catch(() => {})
    this.media.close()
    let warning = ''
    try {
      await this.core.logout()
    } catch {
      warning = '已退出本页，服务器未确认注销'
    }
    await this.expire(warning)
  }
  private async expire(message: string) {
    const active = !this.stopped
    this.stopped = true
    if (active) await this.notifications.signOut().catch(() => {})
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
    this.notifications.close()
    this.state.chats.forEach((chat) => {
      chat.group = undefined
      releaseAvatar(chat)
    })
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
  private ongoing?: Promise<boolean>
  sync = () => {
    if (this.stopped) return Promise.resolve(false)
    return (this.ongoing ??= this.synchronize())
  }
  private async synchronize() {
    this.state.issue = ''
    this.state.syncing = true
    try {
      await Promise.all([this.core.contacts(), this.groups(), this.core.sync()])
      this.refresh()
      this.notifications.changed(true)
      return true
    } catch (e) {
      this.report(e)
      return false
    } finally {
      this.ongoing = undefined
      this.state.syncing = false
    }
  }
  private refresh() {
    if (!this.stopped && this.core.state.ownerId === this.state.owner) this.apply(this.core.state)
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
      peer.remark = relation?.remark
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
      const source = rows.get(chat.id)
      const current = chat.group?.self?.joinedRevision
      const conversation = current && source?.joinedRevision !== current ? undefined : source
      for (const m of conversation?.messages ?? []) {
        if (m.senderId === snapshot.ownerId) continue
        const id = String(m.senderId)
        if (chat.groupId) this.state.people[id] ??= { name: '用户 ' + id }
        else this.ensurePerson(id)
      }
      reconcile(
        chat,
        snapshot.ownerId,
        conversation,
        current && source?.joinedRevision !== current
          ? []
          : snapshot.pendingSends.filter((p) => chatId(p) === chat.id),
      )
      if (chat.groupId && chat.opened) void this.resolveSpeakers(chat)
    }
    this.state.chats = [...byId.values()].filter(
      (c) => c.groupId || peers.has(c.id) || c.messages.length || c.draft,
    )
    this.notifications.changed()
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
  // Resolve one profile at a time to bound requests for large groups.
  private async resolveProfiles() {
    if (this.resolvingProfiles) return
    this.resolvingProfiles = true
    try {
      while (!this.stopped && this.profileQueue.length) {
        const id = this.profileQueue.shift()!
        try {
          const { profile } = await this.core.rpc(user.method.getProfile, { userId: BigInt(id) })
          if (!profile || this.stopped) continue
          this.acceptProfile(id, profile)
        } catch {
          this.profiles.delete(id)
        }
      }
    } finally {
      this.resolvingProfiles = false
    }
  }
  private acceptProfile(id: string, profile: Profile) {
    const target = this.state.people[id]
    if (
      this.stopped ||
      !target ||
      profile.id !== (id === 'me' ? this.state.owner : BigInt(id)) ||
      (target.updatedAt ?? 0n) > profile.updatedAt ||
      (target.backgroundUpdatedAt ?? 0n) > profile.backgroundUpdatedAt
    )
      return
    Object.assign(target, person(profile))
    const chat = this.state.chats.find((c) => c.id === id)
    if (chat) chat.name = target.remark || target.name
  }

  async viewProfile(id: string) {
    if (id === 'me') return this.acceptProfile(id, await this.core.profile())
    const peerId = BigInt(id)
    const [{ profile }, { contact: relation }] = await Promise.all([
      this.core.rpc(user.method.getProfile, { userId: peerId }),
      this.core.rpc(contact.method.get, { peerId }),
    ])
    if (!profile || profile.id !== peerId || (relation && relation.peerId !== peerId))
      throw new Error('无法确认联系人资料')
    if (this.stopped) return
    this.state.people[id].remark = relation?.remark
    this.acceptProfile(id, profile)
    return relation
  }

  async myCode(refresh: boolean) {
    const { code } = await this.core.rpc(user.method.issueContactQR, { refresh })
    if (
      this.stopped ||
      !code ||
      code.userId !== this.state.owner ||
      !code.proof.length ||
      !code.issuer ||
      code.purpose !== 'airim.contact' ||
      Number(code.expiresAt) * 1000 <= Date.now()
    )
      throw new Error('个人二维码不可用，请重试')
    return { bytes: toBinary(ContactQRCodeSchema, code), expires: Number(code.expiresAt) * 1000 }
  }

  async editProfile(patch: {
    name?: string
    signature?: string
    mood?: string
    gender?: string
    background?: ProfileCover
  }) {
    this.acceptProfile('me', await this.core.profile(patch))
  }

  async saveBackground(background: ProfileCover) {
    try {
      await this.editProfile({ background })
    } catch (error) {
      // An update can have committed even if the response was lost.
      const fresh = await this.core.profile().catch(() => undefined)
      if (fresh) this.acceptProfile('me', fresh)
      const b = fresh?.background
      if (
        !b ||
        b.fileId !== (background.fileId || '') ||
        b.palette !== (background.palette || '') ||
        b.pattern !== (background.pattern || '') ||
        (background.fileId && !b.previewUrl)
      )
        throw error
    }
  }

  async uploadBackground(png: Blob, requestId: string, progress: (ratio: number) => void) {
    const file = new File([png], 'background.png', { type: 'image/png' })
    const id = await upload(this.core, file, requestId, file.type, this.core.signal, progress, 'profile_background')
    if (!id || this.stopped) throw new Error('上传已取消')
    return id
  }

  async remark(id: string, remark: string) {
    await this.core.rpc(contact.method.update, { peerId: BigInt(id), remark })
    await this.contacts()
  }

  async blocked() {
    const ids: string[] = []
    let afterPeerId = 0n
    while (!this.stopped) {
      const page = await this.core.rpc(user.method.listBlockedUsers, { afterPeerId, limit: 100 })
      for (const id of page.userIds) {
        ids.push(String(id))
        this.ensurePerson(String(id))
      }
      if (page.nextPeerId <= afterPeerId) break
      afterPeerId = page.nextPeerId
    }
    return ids
  }

  async block(id: string, blocked: boolean) {
    await this.core.rpc(user.method.setConversationPreferences, { peerId: BigInt(id), blocked })
  }

  async saveAvatar(png: Blob, requestId: string) {
    const fileId = await uploadAvatar(this.core, png, requestId)
    if (this.stopped) return
    const profile = await this.core.setAvatar(fileId)
    if (!this.stopped) this.state.people.me = person(profile)
  }

  portrait(id: string) {
    if (id.startsWith('g:')) {
      const photo = this.state.chats.find((c) => c.id === id)?.groupAvatar
      if (photo) return photo
    }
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
    const result = await this.core.rpc(user.method.searchProfiles, { name, limit: 20 })
    const matches = result.profiles.filter((p) => p.id !== this.state.owner && !p.isBot)
    for (const profile of matches) {
      const id = String(profile.id)
      // Search supplies only a summary. Never erase an existing full profile.
      this.state.people[id] ??= person(profile)
    }
    return matches.map((p) => String(p.id))
  }
  async add(id: string) {
    await this.core.applyContact(BigInt(id))
    await this.contacts()
  }
  async respond(request: Contact, accept: boolean) {
    const { peerId, applicationVersion } = request
    await this.core.rpc(contact.method.respond, { peerId, applicationVersion, accept })
    await this.contacts()
  }
  private async contacts() {
    await this.core.contacts()
    this.refresh()
  }
  private async resolveSpeakers(chat: Chat) {
    if (!chat.group?.self) return
    const ids = [
      ...new Set(
        chat.messages
          .slice(-100)
          .filter((m) => m.from !== 'me')
          .map((m) => BigInt(m.from)),
      ),
    ]
    if (!ids.length) return
    const revision = chat.group.revision
    const key = [revision, ...ids].join(',')
    if (this.speakers.get(chat.id) === key) return
    this.speakers.set(chat.id, key)
    try {
      const page = await this.groupActions.lookup(chat, ids)
      if (this.stopped || this.speakers.get(chat.id) !== key || chat.group?.revision !== revision) return
      chat.cards = Object.fromEntries(page.members.map((m) => [String(m.userId), m.card]))
      for (const m of page.members) {
        const p = this.state.people[String(m.userId)]
        if (p && !p.friend && m.name) Object.assign(p, { name: m.name, avatar: m.avatarUrl, isBot: m.isBot })
      }
    } catch {
      if (this.speakers.get(chat.id) === key) this.speakers.delete(chat.id)
    }
  }
  opened(chat: Chat) {
    chat.opened = true
    if (chat.groupId) {
      void this.groupActions
        .load(chat)
        .then(() => this.resolveSpeakers(chat))
        .catch(this.report)
      if (
        !this.core.state.conversations.some(
          (c) => c.groupId === chat.groupId && c.joinedRevision === chat.group?.self?.joinedRevision,
        )
      )
        void this.core
          .sync()
          .then(() => this.refresh())
          .catch(this.report)
    } else if (chat.greeting) void this.core.openPrivate(BigInt(chat.id)).catch(this.report)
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
      const page = await this.core.rpc(group.method.listMyGroups, { afterGroupId, limit: 50 })
      if (this.stopped) return
      for (const g of page.groups) {
        const id = 'g:' + g.groupId
        const chat = this.state.chats.find((c) => c.id === id) ?? newGroup(id, g.name, [])
        if (chat.group?.self?.joinedRevision && chat.group.self.joinedRevision !== g.self?.joinedRevision) {
          chat.files.forEach(release)
          chat.messages.forEach((m) => { this.cancelUpload(m); release(m.attachment) })
          chat.cards = undefined
          chat.mentions = undefined
          Object.assign(chat, newGroup(id, g.name, []))
          releaseAvatar(chat)
        }
        applyGroup(chat, g)
        chats.push(chat)
      }
      if (page.nextGroupId && page.nextGroupId === afterGroupId) throw new Error('群列表分页异常')
      afterGroupId = page.nextGroupId
    } while (afterGroupId)
    for (const previous of this.state.chats) {
      if (previous.groupId && !chats.includes(previous)) {
        this.speakers.delete(previous.id)
        previous.group = undefined
        releaseAvatar(previous)
        previous.files.forEach(release)
        previous.messages.forEach((m) => { this.cancelUpload(m); release(m.attachment) })
      }
    }
    this.state.chats = [...this.state.chats.filter((c) => !c.groupId), ...chats]
    for (const c of this.state.chats)
      if (c.groupId) {
        void this.groupActions.avatar(c).catch(() => {})
        if (c.pinned === undefined) void this.groupActions.preferences(c).catch(this.report)
      }
    this.refresh()
  }
  async createGroup(name: string, ids: string[]) {
    const key = JSON.stringify([name, ...ids])
    if (this.groupRequest?.key !== key) this.groupRequest = { key, requestId: crypto.randomUUID() }
    const result = await this.core.rpc(group.method.create, { name, requestId: this.groupRequest.requestId })
    const groupId = result.group?.groupId
    if (!groupId) throw new Error('未能取得群聊信息')
    const failed: string[] = []
    for (const id of ids) {
      try {
        await this.core.rpc(group.method.addMember, {
          groupId,
          userId: BigInt(id),
          expectedHistoryLimit: result.group?.newMemberHistoryLimit ?? 100,
          requestId: crypto.randomUUID(),
        })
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
  async chatPrivacy(
    peer?: string,
    patch?: {
      shareReadReceipts?: boolean
      e2ee?: boolean
      inheritShareReadReceipts?: boolean
      inheritE2ee?: boolean
    },
  ) {
    if (!peer) {
      const { defaults } = patch
        ? await this.core.rpc(user.method.setChatDefaults, patch)
        : await this.core.rpc(user.method.getChatDefaults, {})
      if (!defaults) throw new Error('未能获取私聊默认设置')
      if (patch?.shareReadReceipts !== undefined) void this.sync()
      return { ...defaults, shareReadReceiptsOverridden: false, e2eeOverridden: false }
    }
    const peerId = BigInt(peer)
    const { preferences } = patch
      ? await this.core.rpc(user.method.setConversationPreferences, { peerId, ...patch })
      : await this.core.rpc(user.method.getConversationPreferences, { peerId })
    if (!preferences) throw new Error('未能获取会话设置')
    if (patch?.shareReadReceipts !== undefined || patch?.inheritShareReadReceipts) void this.sync()
    return preferences
  }
  private readonly uploads = new Map<number, AbortController>()
  private readonly uploadQueue: Array<() => void> = []
  private uploading = 0

  cancelUpload(row: Message) {
    this.uploads.get(row.id)?.abort()
  }

  discard(c: Chat, row: Message) {
    if (!row.failure || row.remoteId || row.pending) return
    c.messages = c.messages.filter(m => m.id !== row.id)
    release(row.attachment)
  }

  async send(c: Chat, retry?: Message) {
    if (this.stopped || (retry && (!retry.failure || retry.remoteId || retry.pending))) return
    const draft = c.draft
    const files = retry ? [] : c.files.slice()
    const revision = c.draftRevision ?? 0
    const anchor = c.messages.findLast(m => m.remoteId)?.remoteId ?? 0n
    const local = (text: string, attachment?: Attachment) => reactive(message('me', clockTime(), text, {
      nonce: crypto.randomUUID(), sentAt: Date.now(), anchor, attachment, submitted: false,
    }))
    const rows = retry ? [retry] : files.map(file => local('', file))
    if (!retry && draft.trim()) {
      const text = local(draft)
      try {
        text.parts = draftParts(c)
      } catch (e) {
        this.report(e)
        return
      }
      rows.push(text)
    }
    if (!rows.length) return
    for (const row of rows) {
      row.sending = 'checking'
      row.failure = undefined
      row.pending = true
    }
    if (!retry) {
      c.draft = ''
      c.mentions = undefined
      c.files = []
      c.draftRevision = revision + 1
      c.messages.push(...rows)
    }
    // No await before taking ownership of the entire submission. A private
    // chat still needs an up-to-date policy before any bytes leave the tab.
    try {
      if (!c.groupId) await this.core.requireRegularChat(BigInt(c.id))
    } catch (e) {
      if (this.stopped) return
      if (!retry && c.draftRevision === revision + 1 && !c.draft && !c.files.length) {
        c.messages = c.messages.filter(m => !rows.some(row => row.id === m.id))
        c.files = files
        c.draft = draft
        this.report(e)
      } else {
        for (const row of rows) this.failed(c, row.nonce!, row.text, e)
        if (e instanceof RpcError && e.expired) this.report(e)
      }
      return
    }
    if (this.stopped) return
    await Promise.all(rows.map(row => this.dispatch(c, row, !!retry)))
  }

  // Only file work competes for a slot. The UI and message requests never
  // join this queue. Cancelled items keep their local preview until discarded.
  private async transfer(row: Message) {
    const controller = new AbortController()
    const signal = AbortSignal.any([controller.signal, this.core.signal])
    this.uploads.set(row.id, controller)
    let acquired = false
    try {
      if (this.uploading >= 3) {
        row.sending = 'queued'
        await new Promise<void>((resolve, reject) => {
          const grant = () => {
            signal.removeEventListener('abort', cancel)
            resolve()
          }
          const cancel = () => {
            this.uploadQueue.splice(this.uploadQueue.indexOf(grant), 1)
            reject(signal.reason)
          }
          this.uploadQueue.push(grant)
          signal.addEventListener('abort', cancel, { once: true })
        })
      } else this.uploading++
      acquired = true
      signal.throwIfAborted()
      row.sending = 'uploading'
      await this.media.upload(row.attachment!, signal, fraction => {
        if (fraction === 1) row.sending = 'verifying'
        else row.uploadProgress = fraction * 100
      })
      signal.throwIfAborted()
    } catch (e) {
      throw controller.signal.aborted ? new Error('已取消上传') : e
    } finally {
      this.uploads.delete(row.id)
      row.uploadProgress = undefined
      if (acquired) {
        const next = this.uploadQueue.shift()
        if (next) next()
        else this.uploading--
      }
    }
  }

  private async dispatch(c: Chat, row: Message, retry: boolean) {
    const { text, attachment: file, parts } = row
    const joined = c.group?.self?.joinedRevision
    const nonce = row.nonce!
    try {
      if (file && !file.resourceId) await this.transfer(row)
      if (this.stopped || row.remoteId || (file && (!file.resourceId || file.removed))) return
      if (c.groupId && (joined !== c.group?.self?.joinedRevision || !c.messages.includes(row))) return
      row.sending = 'sending'
      const once = retry && row.submitted !== false
      row.submitted = true
      await this.core.send(
        {
          ...target(c),
          clientMsgId: nonce,
          kind: file ? (file.image ? msg.Kind.IMAGE : msg.Kind.FILE) : parts ? msg.Kind.RICH_TEXT : msg.Kind.TEXT,
          content: {
            body: file
              ? { case: 'media', value: { resourceId: file.resourceId } }
              : parts
                ? { case: 'richText', value: { nodes: parts } }
                : { case: 'text', value: { text } },
          },
        },
        once,
      )
    } catch (e) {
      if (this.stopped || (c.groupId && joined !== c.group?.self?.joinedRevision)) return
      if (e instanceof RpcError && e.expired) {
        this.report(e)
        return
      }
      this.failed(c, nonce, text, e)
      if (c.groupId) void this.groupActions.load(c).catch(this.report)
    } finally {
      // Only the core may replay ambiguous results. A snapshot takes priority
      // over a late error, including when sync got our own entry first.
      row.sending = undefined
      this.refresh()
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
    row.sending = undefined
    row.failure = explain(e)
    return row
  }
  async recall(c: Chat, m: Message) {
    if (!m.remoteId) return
    try {
      await this.core.revoke(target(c), m.remoteId)
      this.refresh()
    } catch (e) {
      this.report(e)
    }
  }
  async readGroup(c: Chat, ids: bigint[], all = false) {
    if (!c.groupId || !ids.length) return
    try {
      await this.core.markGroupRead(c.groupId, ids, all)
      this.refresh()
    } catch (e) {
      this.report(e)
    }
  }
  async read(c: Chat) {
    if (c.groupId) return
    const last = c.messages.findLast((m) => m.remoteId)?.remoteId
    if (!last || !c.unread || last <= (c.localRead ?? 0n)) return
    const before = c.localRead
    c.localRead = last
    c.unread = 0
    try {
      await this.core.rpc(msg.message.method.markRead, { ...target(c), readThrough: last })
      this.notifications.changed()
    } catch (e) {
      if (c.localRead === last) c.localRead = before
      this.report(e)
      this.refresh()
    }
  }
}
