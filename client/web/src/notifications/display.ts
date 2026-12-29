import { claim, registry } from './registry'
import appIcon from '../apple-touch-icon.png'

export type Target = {
  login: string
  kind: 'chat.new' | 'contact.requested' | 'syspush.test'
  tag: string
  remote: boolean
  recipient?: string
}
export type Banner = Target & { title: string; body: string; icon?: string }

export function validTarget(data: unknown): data is Target {
  if (!data || typeof data !== 'object') return false
  const { kind, tag, login } = data as Target
  return typeof login === 'string' && typeof tag === 'string' &&
    (kind === 'chat.new' && /^chat-[a-f0-9]{32}$/.test(tag) ||
      kind === 'contact.requested' && tag === 'airim-friends' ||
      kind === 'syspush.test' && /^sp-[a-f0-9]{64}$/.test(tag))
}

export async function current(target: Target) {
  const state = await registry(target.login)
  if (state?.enabled && state.expires > Date.now() &&
      (!target.remote || (state.remote && state.recipient && state.recipient === target.recipient)))
    return state
}

export async function display(worker: ServiceWorkerRegistration, banner: Banner, silent = false) {
  const { title, body, icon, ...data } = banner
  if (!validTarget(data) || !await current(data)) return
  await worker.showNotification(title, {
    icon: icon && /^https:\/\//i.test(icon) ? icon : appIcon, body, tag: data.tag, silent, data,
  })
  // Logout or an account change can race the browser's display API.
  if (!await current(data)) {
    for (const n of await worker.getNotifications({ tag: data.tag }))
      if (n.data?.login === data.login) n.close()
  }
}

// FCM is data-only. Never accept a caller-provided URL or an inline account ID.
export async function remoteBanner(data: Record<string, string> | undefined, login?: string) {
  if (!data) return
  const { kind, title, body, notice_ref: id, conversation_ref: ref, recipient_ref: recipient } = data
  if (!/^sp-[a-f0-9]{64}$/.test(id) || !/^[a-f0-9]{32}$/.test(recipient) ||
      !title || !body || title.length > 300 || body.length > 1500) return
  const tag = kind === 'chat.new' ? ref : kind === 'contact.requested' ? 'airim-friends' : id
  const target = { login: '', remote: true, recipient, kind, tag }
  if (!validTarget(target)) return
  const state = await claim(login, [id], recipient)
  if (state) return { ...target, login: state.login, title, body }
}
