import type { Chat } from '../chat'
import type { Core, NoticeEvent } from '../core/core'
import type { LiveSession } from '../core/session'
import { user } from '../generated/user/api_pb'
import { claim, digest, registry } from './registry'
import { current, display, remoteBanner, validTarget, type Banner, type Target } from './display'
import { preview } from './preview'
import { Subscription } from './subscription'

export class Notifications extends Subscription {
  view?: {
    visible: (chat: Chat) => boolean
    banner: (notice?: Banner) => void
    open: (kind: Target['kind'], chat?: Chat) => void
  }
  private refs = new Map<string, Promise<string>>()
  private ready = false
  private timer?: ReturnType<typeof setTimeout>
  private work = Promise.resolve()

  constructor(login: string, core: Core, private readonly live: LiveSession) {
    super(login, core, (data) => this.enqueue(async () => {
      const banner = await remoteBanner(data, login)
      if (!banner) return
      const chat = banner.kind === 'chat.new' ? await this.find(banner.tag) : undefined
      await this.show(banner, chat)
      void this.live.sync()
    }))
  }

  override async start() {
    if (this.live.state.temporary) return
    navigator.serviceWorker?.addEventListener('message', this.message)
    await super.start()
    if (location.hash.startsWith('#airim-notice=')) {
      const encoded = location.hash.split('=')[1]
      history.replaceState(history.state, '', location.pathname + location.search)
      try {
        const target: unknown = JSON.parse(decodeURIComponent(encoded))
        if (validTarget(target)) await this.open(target)
      } catch {
        // Invalid or stale links are ignored.
      }
    }
    this.changed()
  }

  override close() {
    navigator.serviceWorker?.removeEventListener('message', this.message)
    clearTimeout(this.timer)
    super.close()
  }

  private message = (event: MessageEvent) => {
    if (event.data?.type === 'airim-open' && validTarget(event.data.target))
      void this.open(event.data.target)
  }

  async open(target: Target) {
    this.view?.banner()
    if (this.stopped || target.login !== this.login || !await current(target)) return
    if ((target.remote || !this.ready) && !await this.live.sync()) return
    const chat = target.kind === 'chat.new' && !target.remote ? await this.find(target.tag) : undefined
    if (!this.stopped && await current(target)) this.view?.open(target.kind, chat)
  }

  private tag(id: string) {
    let ref = this.refs.get(id)
    if (!ref) {
      const { ownerId, session } = this.core.state
      const conversation = id.startsWith('g:') ? id : 'p:' + id
      ref = digest('airim:1:' + ownerId + ':' + session!.deviceId + ':' + conversation)
        .then((hash) => 'chat-' + hash.slice(0, 32))
      this.refs.set(id, ref)
    }
    return ref
  }
  private async find(tag: string) {
    const chats = this.live.state.chats
    const refs = await Promise.all(chats.map((c) => this.tag(c.id)))
    return chats[refs.indexOf(tag)]
  }

  private enqueue(task: () => Promise<void>) {
    this.work = this.work.then(async () => {
      if (!this.stopped && this.state.enabled && !this.live.state.temporary) await task()
    }).catch(() => {
      // Notification failures are isolated from sync and MQTT acknowledgements.
      this.state.issue = '无法显示通知，请检查站点权限或重试。'
    })
  }
  receive(event: NoticeEvent) {
    this.enqueue(() => this.local(event))
  }

  private async allowed(peerId?: bigint, groupId?: string) {
    const { preferences } = await this.core.rpc(user.method.getConversationPreferences, { peerId, groupId })
    return preferences && !preferences.muted && !preferences.blocked
  }

  private async local(event: NoticeEvent) {
    const { kind } = event
    const target = { kind, login: this.login, remote: false }
    let id: string
    let eventId: string | undefined
    let chat: Chat | undefined
    let banner: Banner
    if (event.kind === 'chat.new') {
      const { peerId, groupId } = event.chat
      if (!await this.allowed(peerId, groupId)) return
      const key = groupId ? 'g:' + groupId : String(peerId)
      chat = this.live.state.chats.find((c) => c.id === key)
      if (!chat || chat.muted) return
      const content = preview(event.chat, this.core.state.ownerId, chat, this.live.state.people, event.arrivals)
      if (!content?.arrival) return
      const tag = await this.tag(key)
      id = await digest(tag + ':' + content.arrival)
      eventId = content.eventId
      banner = { ...target, tag, title: content.title, body: content.body, icon: content.icon }
    } else if (event.kind === 'contact.requested') {
      const { peerId, applicationVersion } = event.contact
      if (!await this.allowed(peerId) || !this.core.state.applications.some((c) =>
        c.peerId === peerId && c.applicationVersion === applicationVersion && c.requestedBy === peerId)) return
      id = await digest('friend:' + peerId + ':' + applicationVersion)
      eventId = event.eventId
      banner = { ...target, tag: 'airim-friends', title: 'AirIM', body: '你有新的好友申请' }
    } else {
      id = 'sp-' + await digest('test:' + (event.eventId || event.code))
      eventId = event.eventId
      banner = { ...target, tag: id, title: 'AirIM 推送测试', body: '测试编号 ' + event.code + '，无需回复' }
    }
    const state = await registry(this.login)
    const ids = [id]
    if (state?.recipient && eventId)
      ids.push('sp-' + await digest(kind + ':' + eventId + ':' + state.binding))
    if (!this.stopped && await claim(this.login, ids)) await this.show(banner, chat)
  }

  private async show(banner: Banner, chat?: Chat) {
    if (this.stopped || !this.state.enabled || Notification.permission !== 'granted') return
    if (!document.hidden && document.hasFocus() && this.view) {
      if (!chat || !this.view.visible(chat)) this.view.banner(banner)
    } else if (this.worker) await display(this.worker, banner)
  }

  changed(synced = false) {
    if (synced) this.ready = true
    if (!this.ready || !this.worker || this.stopped || this.timer) return
    this.timer = setTimeout(() => {
      this.timer = undefined
      this.enqueue(() => this.reconcile())
    }, 100)
  }

  // Read/revoke and reconnect only update cards still present in the browser.
  // Replacing without renotify and with silent=true avoids a second alert.
  private async reconcile() {
    if (!this.worker) return
    const { ownerId, conversations, applications } = this.core.state
    for (const card of await this.worker.getNotifications()) {
      const data = card.data
      if (this.stopped || !validTarget(data) || data.login !== this.login) continue
      if (data.kind === 'contact.requested') {
        if (!applications.some((a) => a.requestedBy === a.peerId)) card.close()
        continue
      }
      if (data.kind !== 'chat.new') continue
      const chat = await this.find(data.tag)
      const row = chat && conversations.find((c) =>
        chat.groupId ? chat.groupId === c.groupId : chat.id === String(c.peerId))
      if (!row || !chat || chat.muted) {
        card.close()
        continue
      }
      const content = preview(row, ownerId, chat, this.live.state.people)
      if (!content) {
        card.close()
        continue
      }
      const { title, body, icon } = content
      if (card.title !== title || card.body !== body) {
        const visible = await this.worker.getNotifications({ tag: data.tag })
        if (!this.stopped && visible.some((n) =>
          n.title === card.title && n.body === card.body && n.data?.login === this.login))
          await display(this.worker, { ...data, title, body, icon }, true)
      }
    }
  }
}
