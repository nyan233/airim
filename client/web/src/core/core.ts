import {
  create,
  equals,
  fromBinary,
  type DescMessage,
  type DescMethodUnary,
  type MessageInitShape,
} from '@bufbuild/protobuf'
import {
  ConversationStateSchema,
  GreetingDismissalSchema,
  GreetingSchema,
  PendingApplicationSchema,
  PendingSendSchema,
  RuntimeStateSchema,
  type ConversationState,
  type PendingSend,
  type RuntimeState,
} from '../generated/client/runtime_pb'
import {
  contact,
  NotificationHintSchema as ContactHintSchema,
  State,
  type Contact,
} from '../generated/contact/api_pb'
import { group, GroupSchema } from '../generated/group/api_pb'
import {
  ErrorCode as MessageError,
  Kind,
  message,
  NotificationHintSchema,
  ReadStateSchema,
  type Conversation,
  type Entry,
  type EntryStatus,
  type ReadState,
} from '../generated/message/api_pb'
import { ServiceErrorSchema } from '../generated/client/protocol_pb'
import { user, UpdateProfileRequestSchema } from '../generated/user/api_pb'
import { request, RpcError } from './client'
import { hex, subscribe } from './network'
import { persist, type Resume } from './vault'

type Target = { peerId?: bigint; groupId?: string }
export type NoticeEvent =
  | { kind: 'chat.new'; chat: ConversationState; arrivals: Map<bigint, string> }
  | { kind: 'contact.requested'; contact: Contact; eventId: string }
  | { kind: 'syspush.test'; code: string; eventId: string }
type Push = {
  target: Target
  entries: Entry[]
  arrivals: Map<bigint, string>
  last?: bigint
  revoked: Set<bigint>
  read: boolean
}
const id = () => hex(crypto.getRandomValues(new Uint8Array(16)))
const now = () => BigInt(Math.floor(Date.now() / 1000))

function sameRead(a?: ReadState, b?: ReadState) {
  return a === b || (!!a && !!b && equals(ReadStateSchema, a, b))
}

function messageIndex(rows: Entry[], id: bigint) {
  let lo = 0
  let hi = rows.length
  if (!hi || rows[hi - 1].msgId < id) return hi
  while (lo < hi) {
    const mid = Math.floor((lo + hi) / 2)
    if (rows[mid].msgId < id) lo = mid + 1
    else hi = mid
  }
  return lo
}

// The view reads the current state. Only the core mutates messages and durable queues.
export class Core {
  readonly state: RuntimeState
  private readonly lifetime = new AbortController()
  readonly signal = this.lifetime.signal
  private readonly save: ReturnType<typeof persist>
  private tail = Promise.resolve()
  private writes = Promise.resolve()
  private readonly flights = new Map<PendingSend, Promise<void>>()
  private dirty = new Map<string, Push>()
  private flush?: ReturnType<typeof setTimeout>
  onChange?: () => void
  onGroupVoice?: (groupId: string) => void
  onNotice?: (event: NoticeEvent) => void
  onTemporary?: () => void
  onConnection?: (online: boolean) => void
  onGroups?: () => void
  onGroupProfile?: (id: string, revision: bigint) => void
  onError?: (error: unknown) => void
  onFailed?: (pending: PendingSend, error: unknown) => void

  constructor(sessionId: string, saved?: Resume) {
    this.state =
      saved?.state ?? create(RuntimeStateSchema, { gatewayEndpoint: location.origin, deviceInstanceId: id() })
    const store = persist(sessionId, () => this.onTemporary?.(), saved?.bytes)
    // Every mutation is synchronous. Funnel snapshots through one writer so a
    // late IndexedDB completion cannot replace newer outbox state.
    this.save = state => this.writes = this.writes.then(() => store(state))
  }

  rpc<I extends DescMessage, O extends DescMessage>(
    method: DescMethodUnary<I, O>,
    input: MessageInitShape<I>,
    signal?: AbortSignal,
  ) {
    return request(method, input, this.state.session?.sessionToken ?? '',
      signal ? AbortSignal.any([this.signal, signal]) : this.signal)
  }

  private serial<T>(run: () => Promise<T>) {
    const next = this.tail.then(() => {
      this.signal.throwIfAborted()
      return run()
    })
    this.tail = next.then(
      () => {},
      () => {},
    )
    return next
  }

  async login(account: string, password: string) {
    const session = await this.rpc(user.method.login, {
      account,
      password,
      deviceInstanceId: this.state.deviceInstanceId,
    })
    if (
      !session.sessionToken ||
      !session.profile ||
      session.profile.id <= 0n ||
      !session.deviceId ||
      !session.deviceKey ||
      !session.mqttTopic ||
      !session.mqttUrl ||
      session.expiresAt <= now()
    )
      throw new Error('登录响应缺少设备信息')
    this.state.session = session
    this.state.ownerId = session.profile.id
    await this.save(this.state)
  }

  start() {
    const session = this.state.session!
    let bindTimer: ReturnType<typeof setTimeout>
    let delay = 1000
    const refresh = () => {
      void this.contacts().catch(this.onError)
      void this.sync().catch(this.onError)
    }
    let connection = 0
    const bind = async (version: number) => {
      try {
        await this.rpc(group.method.bindSubscriptions, {})
        if (version === connection && !this.signal.aborted) refresh()
      } catch (e) {
        if (version !== connection || this.signal.aborted) return
        this.onError?.(e)
        bindTimer = setTimeout(() => bind(version), delay)
        delay = Math.min(delay * 2, 30000)
      }
    }
    subscribe(
      session,
      this.signal,
      (online) => {
        this.onConnection?.(online)
        clearTimeout(bindTimer)
        connection++
        if (online) {
          delay = 1000
          void bind(connection)
        }
      },
      ({ eventType, schemaVersion, payload, eventId }) => {
        if (schemaVersion !== 1) return
        if (eventType === 'call.group_voice') {
          const groupId = new TextDecoder().decode(payload)
          if (/^g_[a-f0-9]{32}$/.test(groupId)) this.onGroupVoice?.(groupId)
          return
        }
        if (eventType === 'syspush.test') {
          const code = new TextDecoder().decode(payload)
          if (payload.length === 6 && /^[A-F0-9]{6}$/.test(code))
            this.onNotice?.({ kind: 'syspush.test', code, eventId })
          return
        }
        if (eventType.startsWith('contact.')) {
          const hint = eventType === 'contact.changed' ? fromBinary(ContactHintSchema, payload) : undefined
          const prior = this.state.applications.some(
            (c) => c.peerId === hint?.peerId && c.applicationVersion === hint.applicationVersion,
          )
          void this.contacts()
            .then(() => {
              if (!hint?.applicationVersion || prior || this.signal.aborted) return
              const request = this.state.applications.find(
                (c) =>
                  c.peerId === hint.peerId &&
                  c.applicationVersion === hint.applicationVersion &&
                  c.appliedAtMs === hint.appliedAtMs &&
                  c.requestedBy === c.peerId &&
                  c.peerId !== this.state.ownerId &&
                  c.state === State.PENDING &&
                  (!c.expiresAtMs || c.expiresAtMs > BigInt(Date.now())),
              )
              if (request) this.onNotice?.({ kind: 'contact.requested', contact: request, eventId })
            })
            .catch(this.onError)
        }
        if (eventType === 'group.profile.changed') {
          const { groupId, revision } = fromBinary(GroupSchema, payload)
          this.onGroupProfile?.(groupId, revision)
          return
        }
        if (eventType === 'group.membership.changed') {
          this.onGroups?.()
          void this.sync().catch(this.onError)
        }
        if (eventType.startsWith('message.')) {
          const hint = fromBinary(NotificationHintSchema, payload)
          for (const item of hint.updates.length ? hint.updates : [hint]) {
            const target: Target = item
            if (!target.peerId && !target.groupId) continue
            const key = target.groupId ? 'g:' + target.groupId : String(target.peerId)
            const push: Push = this.dirty.get(key) ?? {
              target,
              entries: [],
              arrivals: new Map(),
              revoked: new Set(),
              read: false,
            }
            if (eventType === 'message.read' || eventType === 'message.peer_read') push.read = true
            else {
              const last = 'lastMsgId' in item ? item.lastMsgId : item.msgId
              if (push.last === undefined || last > push.last) push.last = last
              if (eventType === 'message.revoked' && last > 0n) push.revoked.add(last)
              if (eventType === 'message.new') {
                if (push.entries.length + item.entries.length <= 500) push.entries.push(...item.entries)
                const source = hint.updates.length > 1 ? '' : eventId
                if (last) push.arrivals.set(last, source)
                for (const m of item.entries) push.arrivals.set(m.msgId, source)
              }
            }
            this.dirty.set(key, push)
          }
          // Merge bursts while waiting for an active sync, without losing a revocation.
          this.flush ??= setTimeout(() => {
            void this.serial(async () => {
              this.flush = undefined
              const chats = [...this.dirty.values()]
              this.dirty.clear()
              for (const push of chats) await this.receive(push).catch(this.onError)
            }).catch(this.onError)
          }, 25)
        }
      },
    )
    const timer = setInterval(() => {
      this.onGroups?.()
      refresh()
    }, 60000)
    this.signal.addEventListener(
      'abort',
      () => {
        clearInterval(timer)
        clearTimeout(this.flush)
        clearTimeout(bindTimer)
      },
      { once: true },
    )
  }

  close() {
    this.lifetime.abort()
    return Promise.allSettled([this.tail, this.writes, ...this.flights.values()]).then(() => {})
  }

  async logout() {
    try {
      await this.rpc(user.method.logout, {})
    } finally {
      await this.close()
    }
  }

  profile(patch?: MessageInitShape<typeof UpdateProfileRequestSchema>) {
    return this.serial(async () => {
      const { profile } = patch
        ? await this.rpc(user.method.updateProfile, patch)
        : await this.rpc(user.method.getMyProfile, {})
      if (!profile || profile.id !== this.state.ownerId || !this.state.session)
        throw new Error('无法确认个人资料，请重试')
      const wanted = patch?.background
      const current = profile.background
      if (wanted && (!current || current.palette !== (wanted.palette || '') ||
          current.pattern !== (wanted.pattern || '') || current.fileId !== (wanted.fileId || '') ||
          (wanted.fileId && !current.previewUrl)))
        throw new Error('无法确认个人背景，请刷新后重试')
      this.state.session.profile = profile
      await this.save(this.state)
      return profile
    })
  }

  setAvatar(avatarFileId: string) {
    return this.serial(async () => {
      const { profile } = await this.rpc(user.method.setAvatar, { avatarFileId })
      if (
        !this.state.session ||
        !profile ||
        profile.id !== this.state.ownerId ||
        profile.avatarFileId !== avatarFileId ||
        !profile.avatarUrl
      )
        throw new Error('头像保存结果无法确认，请刷新资料')
      this.state.session.profile = profile
      await this.save(this.state)
      return profile
    })
  }

  applyContact(contactId: bigint) {
    return this.serial(async () => {
      const queue = this.state.pendingApplications
      let pending = queue.find((p) => p.contactId === contactId)
      if (!pending) {
        pending = create(PendingApplicationSchema, { contactId, requestId: id() })
        queue.push(pending)
        await this.save(this.state)
      }
      let rejection: RpcError | undefined
      try {
        await this.rpc(contact.method.apply, { contactId, requestId: pending.requestId })
      } catch (e) {
        if (
          !(e instanceof RpcError) ||
          !['user', 'contact'].includes(e.status.source) ||
          e.status.code < 10000 ||
          e.status.code > 20000
        )
          throw e
        rejection = e
      }
      queue.splice(queue.indexOf(pending), 1)
      await this.save(this.state)
      if (rejection) throw rejection
    })
  }

  private async list(state: State) {
    const rows: Contact[] = []
    let afterPeerId = 0n
    for (;;) {
      const page = await this.rpc(contact.method.list, { state, afterPeerId, limit: 100 })
      rows.push(...page.contacts)
      if (!page.nextPeerId) return rows
      if (page.nextPeerId <= afterPeerId) throw new Error('通讯录分页异常')
      afterPeerId = page.nextPeerId
    }
  }

  contacts() {
    return this.serial(async () => {
      const [contacts, applications] = await Promise.all([this.list(State.ACCEPTED), this.list(State.PENDING)])
      const { ownerId, dismissedGreetings } = this.state
      const greetings = []
      for (const c of contacts) {
        const { peerId, applicationVersion, acceptedAtMs } = c
        if (
          !c.canGreet ||
          c.requestedBy !== ownerId ||
          c.state !== State.ACCEPTED ||
          !applicationVersion ||
          !acceptedAtMs ||
          dismissedGreetings.some(
            (d) => d.ownerId === ownerId && d.peerId === peerId && d.applicationVersion >= applicationVersion,
          )
        )
          continue
        const { preferences } = await this.rpc(user.method.getConversationPreferences, { peerId })
        if (preferences?.hidden || preferences?.blocked) continue
        const { profile } = await this.rpc(user.method.getProfile, { userId: peerId })
        if (profile && !profile.isBot)
          greetings.push(create(GreetingSchema, { peerId, applicationVersion, acceptedAtMs }))
      }
      Object.assign(this.state, { contacts, applications, greetings })
      for (const g of greetings) {
        const chat = this.state.conversations.find((c) => c.peerId === g.peerId)
        if (chat?.messages.some((m) => m.sentAtMs >= g.acceptedAtMs)) this.dismiss(g.peerId)
      }
      await this.save(this.state)
      this.onChange?.()
    })
  }

  private dismiss(peerId: bigint) {
    const { greetings, dismissedGreetings, ownerId } = this.state
    const greeting = greetings.find((g) => g.peerId === peerId)
    if (!greeting) return
    this.state.greetings = greetings.filter((g) => g !== greeting)
    const prior = dismissedGreetings.find((d) => d.peerId === peerId && d.ownerId === ownerId)
    if (prior) prior.applicationVersion = greeting.applicationVersion
    else
      dismissedGreetings.push(
        create(GreetingDismissalSchema, { ownerId, peerId, applicationVersion: greeting.applicationVersion }),
      )
  }

  openPrivate(peerId: bigint) {
    return this.serial(async () => {
      this.dismiss(peerId)
      await this.save(this.state)
      this.onChange?.()
    })
  }

  private chat({ peerId = 0n, groupId = '' }: Target) {
    if (peerId > 0n === !!groupId || peerId < 0n) throw new Error('会话目标无效')
    const chats = this.state.conversations
    const existing = chats.find((c) => c.peerId === peerId && c.groupId === groupId)
    if (existing) return existing
    const row = create(ConversationStateSchema, { peerId, groupId })
    chats.push(row)
    return row
  }

  private merge(chat: ConversationState, entry: Entry) {
    if (entry.msgId < chat.firstVisibleMsgId) return
    const rows = chat.messages
    const i = messageIndex(rows, entry.msgId)
    if (rows[i]?.msgId !== entry.msgId) rows.splice(i, 0, entry)
    else if (!rows[i].revokedAtMs || entry.revokedAtMs) rows[i] = entry
    if (
      chat.peerId &&
      this.state.greetings.some((g) => g.peerId === chat.peerId && entry.sentAtMs >= g.acceptedAtMs)
    )
      this.dismiss(chat.peerId)
  }

  private mergeDelivered(chat: ConversationState, entries: Entry[]) {
    if (chat.revocationSeq === undefined && !chat.cursor && !chat.messages.length) chat.revocationSeq = 0n
    for (const entry of entries) this.merge(chat, entry)
    let i = messageIndex(chat.messages, chat.cursor + 1n)
    while (chat.messages[i]?.msgId === chat.cursor + 1n) {
      chat.cursor++
      i++
    }
  }

  private validPush(chat: ConversationState, entry: Entry, last: bigint) {
    const { senderId, msgId, clientMsgId, content, kind } = entry
    if (msgId <= 0n || msgId > last || senderId <= 0n || entry.sentAtMs <= 0n) return false
    if (senderId !== this.state.ownerId && (clientMsgId || (chat.peerId && senderId !== chat.peerId))) return false
    if (entry.revokedAtMs) return entry.revokedAtMs > 0n && !content
    if (kind === Kind.ENCRYPTED) {
      if (!chat.peerId) return false
      if (!content) return true
      if (content.body.case !== 'encrypted') return false
      const envelopes = content.body.value.envelopes
      return envelopes.length === 1 && envelopes[0].deviceId === this.state.session?.deviceId
    }
    return content?.body.case !== 'encrypted' && (kind === Kind.MULTI_BLOCK || !!content?.body.case)
  }

  private async receive({ target, entries, last, revoked, read, arrivals }: Push) {
    const chat = this.chat(target)
    const key = { peerId: chat.peerId, groupId: chat.groupId }
    for (const id of arrivals.keys())
      if (id <= chat.cursor || chat.messages[messageIndex(chat.messages, id)]?.msgId === id) arrivals.delete(id)
    if (last && last > chat.cursor) {
      // A revoke can overtake the original push. Leave a gap for the server
      // tombstone instead of briefly showing the stale content.
      const incoming = entries.filter(
        (m) => m.msgId > chat.cursor && !revoked.has(m.msgId) && this.validPush(chat, m, last),
      )
      if (incoming.length) {
        this.mergeDelivered(chat, incoming)
        await this.save(this.state)
        this.onChange?.()
      }
    }
    if (last !== undefined && (!last || chat.cursor < last)) await this.syncMessages(chat, key)
    if (revoked.size) {
      const unchecked = [...revoked].filter((id) => {
        const row = chat.messages[messageIndex(chat.messages, id)]
        return id >= chat.firstVisibleMsgId && (row?.msgId !== id || !row.revokedAtMs)
      })
      await this.checkRevocations(chat, key, unchecked)
    }
    if (read) await this.refreshRead(chat, key)
    // Only a fresh message.new can initiate an alert. A watermark must first
    // have been resolved to a saved message, including revokes in this batch.
    if (arrivals.size && !this.signal.aborted) this.onNotice?.({ kind: 'chat.new', chat, arrivals })
  }

  // The browser has no recipient device keys. Check before clearing the
  // draft, uploading any file bytes or replaying an ordinary queued send.
  async requireRegularChat(peerId: bigint) {
    const { preferences } = await this.rpc(user.method.getConversationPreferences, { peerId })
    if (!preferences) throw new Error('未能确认私聊设置，请稍后重试')
    if (preferences.e2ee)
      throw new RpcError(
        create(ServiceErrorSchema, { source: 'message', code: MessageError.MESSAGE_E2EE_REQUIRED }),
      )
  }

  send(value: MessageInitShape<typeof PendingSendSchema>, once: boolean) {
    this.signal.throwIfAborted()
    const pending = create(PendingSendSchema, value)
    const queue = this.state.pendingSends
    const prior = queue.find(p => p.clientMsgId === pending.clientMsgId &&
      p.peerId === pending.peerId && p.groupId === pending.groupId)
    if (prior && (once || !equals(PendingSendSchema, prior, pending))) throw new Error('消息标识冲突')
    if (!prior && !once) queue.push(pending)
    return this.startDelivery(prior ?? pending, false)
  }

  // Persistence is ordered, but a slow Send or sync must not hold up other sends.
  private startDelivery(item: PendingSend, replay: boolean) {
    const existing = this.flights.get(item)
    if (existing) return existing
    const task = this.save(this.state).then(() => {
      this.signal.throwIfAborted()
      return this.deliver(item, replay)
    }).finally(() => this.flights.delete(item))
    this.flights.set(item, task)
    return task
  }

  private async deliver(pending: PendingSend, replay = false) {
    const { peerId, groupId, clientMsgId, kind, content } = pending
    const group = groupId ? this.chat(pending) : undefined
    let rejection: RpcError | undefined
    try {
      if (replay && peerId && kind !== Kind.ENCRYPTED) await this.requireRegularChat(peerId)
      const reply = await this.rpc(message.method.send, { peerId, groupId, clientMsgId, kind, content })
      if (group && !this.state.conversations.includes(group)) return
      if (!reply.message || reply.message.msgId <= 0n || reply.message.clientMsgId !== clientMsgId)
        throw new Error('消息确认无效')
      this.mergeDelivered(this.chat(pending), [reply.message])
    } catch (e) {
      this.signal.throwIfAborted()
      if (group && !this.state.conversations.includes(group)) return
      if (!this.chat(pending).messages.some(m =>
        m.senderId === this.state.ownerId && m.clientMsgId === clientMsgId)) {
        if (!(e instanceof RpcError) || e.expired || !e.definitive) throw e
        rejection = e
      }
    }
    this.state.pendingSends = this.state.pendingSends.filter((p) => p !== pending)
    await this.save(this.state)
    if (rejection) {
      this.onFailed?.(pending, rejection)
      throw rejection
    }
    this.onChange?.()
  }

  revoke(target: Target, msgId: bigint) {
    return this.serial(async () => {
      const reply = await this.rpc(message.method.revoke, { ...target, msgId })
      if (reply.message?.msgId !== msgId || !reply.message.revokedAtMs || reply.message.content)
        throw new Error('撤回确认无效')
      this.merge(this.chat(target), reply.message)
    })
  }

  sync() {
    return this.serial(async () => {
      const targets: Conversation[] = []
      let afterConversationId = 0n
      for (;;) {
        const page = await this.rpc(message.method.listConversations, { afterConversationId, limit: 50 })
        targets.push(...page.conversations)
        if (!page.nextConversationId) break
        if (page.nextConversationId <= afterConversationId) throw new Error('会话分页异常')
        afterConversationId = page.nextConversationId
      }
      let afterGroupId = ''
      for (;;) {
        const page = await this.rpc(message.method.listGroupConversations, {
          afterGroupId,
          limit: 50,
          scopedRevocations: true,
        })
        targets.push(...page.conversations)
        if (!page.nextGroupId) break
        if (page.nextGroupId <= afterGroupId) throw new Error('群会话分页异常')
        afterGroupId = page.nextGroupId
      }
      // Reconcile the complete roster before replaying an offline group send.
      const groups = new Map(targets.filter((t) => t.groupId).map((t) => [t.groupId, t]))
      const removed = new Set<string>()
      this.state.conversations = this.state.conversations.filter((chat) => {
        if (!chat.groupId) return true
        const next = groups.get(chat.groupId)
        const rejoined = next?.joinedRevision && chat.joinedRevision && chat.joinedRevision !== next.joinedRevision
        if (!next || rejoined) removed.add(chat.groupId)
        return !!next && !rejoined
      })
      this.state.pendingSends = this.state.pendingSends.filter(
        (p) => !p.groupId || (groups.has(p.groupId) && !removed.has(p.groupId)),
      )
      for (const group of targets) {
        const chat = this.chat(group)
        if (!group.groupId || !group.joinedRevision || chat.joinedRevision === group.joinedRevision) continue
        if (group.firstVisibleMsgId > 1n) {
          Object.assign(
            chat,
            create(ConversationStateSchema, {
              groupId: group.groupId,
              cursor: group.firstVisibleMsgId - 1n,
              confirmedCursor: group.firstVisibleMsgId - 1n,
            }),
          )
        }
        chat.joinedRevision = group.joinedRevision
        chat.joinedAfterMsgId = group.joinedAfterMsgId
        chat.firstVisibleMsgId = group.firstVisibleMsgId
        chat.ownRead = group.ownRead
      }
      if (removed.size) {
        await this.save(this.state)
        this.onChange?.()
      }
      for (const pending of [...this.state.pendingSends]) {
        try {
          if (!this.state.pendingSends.includes(pending) || this.flights.has(pending)) continue
          await this.startDelivery(pending, true)
        } catch (e) {
          this.onError?.(e)
          this.signal.throwIfAborted()
        }
      }
      for (const target of targets) {
        try {
          await this.pull(target)
        } catch (e) {
          this.onError?.(e)
          this.signal.throwIfAborted()
        }
      }
    })
  }

  markVisibleRead(target: Target, ids: bigint[], all = false) {
    return this.serial(async () => {
      const chat = this.state.conversations.find((c) =>
        target.groupId ? c.groupId === target.groupId : !c.groupId && c.peerId === target.peerId,
      )
      if (!chat || !ids.length) return
      // A later readable message must never acknowledge an earlier private
      // placeholder. Only groups offer an explicit "read all" action.
      if (!target.groupId) {
        all = false
        const visible = new Set(ids)
        ids = chat.messages.flatMap((m) =>
          visible.has(m.msgId) && !m.revokedAtMs && m.kind !== Kind.ENCRYPTED &&
          m.content?.body.case && m.content.body.case !== 'encrypted' ? [m.msgId] : [],
        )
        if (!ids.length) return
      }
      const ranges: { first: bigint; last: bigint }[] = []
      for (const id of ids) {
        const last = ranges.at(-1)
        if (last && last.last + 1n === id) last.last = id
        else ranges.push({ first: id, last: id })
      }
      for (let offset = 0; offset < ranges.length; offset += 100) {
        const { own } = await this.rpc(message.method.markRead, {
          ...target,
          ...(all ? { readThrough: ids[ids.length - 1] } : { ranges: ranges.slice(offset, offset + 100) }),
        })
        if (own) chat.ownRead = own
        if (all) break
      }
      await this.save(this.state)
      this.onChange?.()
    })
  }

  private async pull(summary: Conversation) {
    const chat = this.chat(summary)
    const target = { peerId: chat.peerId, groupId: chat.groupId }
    await this.syncRevocations(chat, target, summary.latestRevocationSeq)
    if (chat.cursor !== summary.latestMsgId) await this.syncMessages(chat, target)
    else await this.confirm(chat, target)
    await this.refreshRead(chat, target, summary)
  }

  private async refreshRead(chat: ConversationState, target: Target, summary?: Conversation) {
    // The list already carries the group's own state. Peer receipts need
    // the current sharing policy, even when no new message was sent.
    const read =
      chat.groupId && summary?.ownRead
        ? { own: summary.ownRead, peer: undefined }
        : await this.rpc(message.method.getReadState, target)
    if (sameRead(chat.ownRead, read.own) && sameRead(chat.peerRead, read.peer)) return
    chat.ownRead = read.own
    chat.peerRead = read.peer
    this.onChange?.()
  }

  private async confirm(chat: ConversationState, target: Target) {
    if (chat.confirmedCursor >= chat.cursor) return
    const syncedThrough = chat.cursor
    const ack = await this.rpc(message.method.confirmSync, { ...target, syncedThrough })
    if (ack.syncedThrough < syncedThrough) throw new Error('会话确认游标异常')
    chat.confirmedCursor = syncedThrough
  }

  private async syncMessages(chat: ConversationState, target: Target) {
    for (;;) {
      await this.confirm(chat, target)
      const after = chat.cursor
      const page = await this.rpc(message.method.sync, { ...target, after, limit: 50 })
      if (!page.messages.length && !page.hasMore) break
      let last = after
      for (const row of page.messages) {
        if (row.msgId <= last) throw new Error('消息顺序异常')
        last = row.msgId
      }
      if (last === after || page.cursor !== last) throw new Error('会话同步游标异常')
      if (last > chat.cursor) chat.cursor = last
      this.mergeDelivered(chat, page.messages)
      await this.save(this.state)
      this.onChange?.()
    }
  }

  private applyRevocations(chat: ConversationState, changes: EntryStatus[]) {
    let changed = false
    for (const status of changes) {
      if (!status.revokedAtMs) continue
      const row = chat.messages[messageIndex(chat.messages, status.msgId)]
      if (row?.msgId !== status.msgId || row.revokedAtMs) continue
      row.revokedAtMs = status.revokedAtMs
      row.content = undefined
      changed = true
    }
    if (changed) this.onChange?.()
  }

  private async checkRevocations(chat: ConversationState, target: Target, ids: bigint[]) {
    for (let i = 0; i < ids.length; i += 100) {
      const msgIds = ids.slice(i, i + 100)
      const { messages } = await this.rpc(message.method.checkStatus, { ...target, msgIds })
      if (
        messages.length !== msgIds.length ||
        messages.some((m, j) => m.msgId !== msgIds[j] || m.revokedAtMs < 0n)
      )
        throw new Error('消息状态响应异常')
      this.applyRevocations(chat, messages)
    }
  }

  private async syncRevocations(chat: ConversationState, target: Target, head?: bigint) {
    if (head !== undefined && head < 0n) throw new Error('撤回序号异常')
    // A live tab may span a server upgrade. Check its old cache once before
    // adopting the head. A fresh page has no history or cursor in IndexedDB.
    if (head === undefined || chat.revocationSeq === undefined || head < chat.revocationSeq) {
      chat.revocationSeq = head
      chat.revocationCheckNextId = chat.messages[0]?.msgId ?? 0n
    }
    if (chat.revocationCheckNextId) {
      // Keep the first observed head while resuming an interrupted check.
      const start = messageIndex(chat.messages, chat.revocationCheckNextId)
      for (let i = start; i < chat.messages.length; i += 100) {
        chat.revocationCheckNextId = chat.messages[i].msgId
        const batch = chat.messages.slice(i, i + 100)
        const ids = batch.filter((m) => !m.revokedAtMs).map((m) => m.msgId)
        await this.checkRevocations(chat, target, ids)
      }
      chat.revocationCheckNextId = 0n
    }
    if (head === undefined || chat.revocationSeq === undefined) return
    let after: bigint = chat.revocationSeq
    while (after < head) {
      const { messages, scannedThrough } = await this.rpc(message.method.checkStatus, {
        ...target,
        afterRevocationSeq: after,
      })
      const scoped = scannedThrough !== undefined
      if (
        messages.length > 100 ||
        (!scoped && !messages.length) ||
        (scoped && (chat.firstVisibleMsgId <= 1n || scannedThrough <= after || scannedThrough - after > 100n))
      )
        throw new Error('撤回记录分页异常')
      let position: bigint = after
      for (const m of messages) {
        if (
          m.msgId <= 0n ||
          m.msgId < chat.firstVisibleMsgId ||
          m.revokedAtMs <= 0n ||
          m.revocationSeq <= position ||
          (scoped ? m.revocationSeq > scannedThrough : m.revocationSeq !== position + 1n)
        )
          throw new Error('撤回记录不连续')
        position = m.revocationSeq
      }
      this.applyRevocations(chat, messages)
      after = scannedThrough ?? position
      chat.revocationSeq = after
    }
  }
}
