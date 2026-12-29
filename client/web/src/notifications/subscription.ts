import { reactive } from 'vue'
import { user } from '../generated/user/api_pb'
import type { Core } from '../core/core'
import { initNotifications } from '../core/vault'
import { configured, firebaseOptions } from './options'
import { clearCards, registry, digest } from './registry'

const scope = new URL(import.meta.env.BASE_URL, location.href).href
const supported = window.isSecureContext && 'Notification' in window &&
  'serviceWorker' in navigator && 'ServiceWorkerRegistration' in window &&
  'showNotification' in ServiceWorkerRegistration.prototype
const permission = () => supported ? Notification.permission : 'unsupported' as const

export class Subscription {
  readonly state = reactive({
    permission: permission(), enabled: false, remote: false, bound: false,
    configured, busy: false, issue: '',
  })
  worker?: ServiceWorkerRegistration
  private remote?: Awaited<ReturnType<typeof import('./firebase').connect>>
  private readonly lifetime = new AbortController()
  protected get stopped() { return this.lifetime.signal.aborted }

  constructor(
    protected readonly login: string,
    protected readonly core: Core,
    private readonly received: (data?: Record<string, string>) => void,
  ) {}

  async start() {
    const { signal } = this.lifetime
    if (this.stopped) return
    window.addEventListener('online', this.retry, { signal })
    window.addEventListener('focus', this.checkPermission, { signal })
    if (supported && navigator.permissions)
      void navigator.permissions.query({ name: 'notifications' }).then((p) =>
        p.addEventListener('change', this.checkPermission, { signal })).catch(() => {})
    await this.configure()
  }

  private checkPermission = () => {
    if (this.state.permission !== permission() && !this.state.busy) void this.configure()
  }
  private retry = () => {
    if (this.state.issue || (this.state.remote && !this.state.bound)) void this.configure()
  }
  private async activate(remote: boolean) {
    const url = scope + 'firebase-messaging-sw.js' + (remote ? '?fcm=1' : '')
    const worker = await navigator.serviceWorker.register(url, { scope, updateViaCache: 'none' })
    const next = worker.installing || worker.waiting
    if (next && next.state !== 'activated') await new Promise<void>((resolve, reject) => {
      next.addEventListener('statechange', () => {
        if (next.state === 'activated') resolve()
        if (next.state === 'redundant') reject(new Error())
      })
    })
    if (this.stopped || !worker.active) throw new Error()
    worker.active.postMessage({ type: 'airim-holder', login: this.login })
    this.worker = worker
  }

  // Only UI gestures pass enabled=true. Restores and permission updates can
  // never trigger a browser prompt or turn on remote delivery on their own.
  async configure(enabled?: boolean, remote?: boolean) {
    const s = this.state
    if (s.busy || this.stopped) return
    s.busy = true
    s.issue = ''
    try {
      if (enabled && permission() === 'default') await Notification.requestPermission()
      s.permission = permission()
      await initNotifications(this.login)
      const previous = await registry(this.login)
      if (this.stopped || !previous) return
      const local = s.permission === 'granted' && (enabled ?? previous.enabled)
      const fallback = !!(local && configured && (remote ?? previous.remote))
      const invalidate = previous.remote && !fallback
      const expires = Number(this.core.state.session!.expiresAt) * 1000
      const saved = await registry(this.login, (r) => {
        Object.assign(r, { expires, enabled: local, remote: fallback })
        if (!fallback) r.recipient = ''
      })
      if (this.stopped || !saved) return
      Object.assign(s, { enabled: local, remote: fallback, bound: false })
      this.remote?.close()
      this.remote = undefined
      if (!local || invalidate) await clearCards(this.login, local)
      if (invalidate && configured) {
        void import('./firebase').then((mod) => mod.disconnect()).catch(() => {})
      }
      if (local) {
        try {
          await this.activate(fallback)
        } catch (error) {
          if (fallback && !this.stopped) await this.activate(false)
          throw error
        }
      }
      if (this.stopped) return
      if (fallback) {
        const sdk = await import('./firebase')
        if (this.stopped) return
        const remote = await sdk.connect(this.worker!, this.received, () => void this.configure())
        if (this.stopped) return remote.close()
        this.remote = remote
      }
      // Registration also replaces a prior remote endpoint with a local-only
      // endpoint. A failed update is retried on reconnect or next restore.
      if (previous.binding && (invalidate || previous.enabled && !local))
        await this.core.rpc(user.method.unregisterPushEndpoint, { bindingRef: previous.binding })
      if (this.stopped) return
      const result = await this.core.rpc(user.method.registerPushEndpoint, {
        platform: 'web', installationId: saved.installation, permission: local,
        appId: fallback ? firebaseOptions.projectId : '', fid: this.remote?.fid || '',
        locale: navigator.language.slice(0, 32),
      })
      if (!result.bindingRef || this.stopped) throw new Error()
      const recipient = fallback ? (await digest(result.bindingRef)).slice(0, 32) : ''
      const updated = await registry(this.login, (r) => {
        if (r.enabled !== local || r.remote !== fallback) return false
        r.binding = result.bindingRef
        r.recipient = recipient
      })
      s.bound = !!updated && fallback
    } catch {
      if (!this.stopped) {
        s.issue = s.enabled && !this.worker ? '无法启动浏览器通知，请检查站点权限。'
          : s.remote ? '离线提醒暂时不可用，联网后会重试。'
          : '通知设置尚未同步，联网后会重试。'
      }
    } finally {
      s.busy = false
      if (!this.stopped && s.permission !== permission()) this.checkPermission()
    }
  }

  close() {
    this.lifetime.abort()
    this.remote?.close()
  }

  async signOut() {
    this.close()
    try {
      const previous = await registry(this.login, (r) => {
        r.enabled = r.remote = false
        r.recipient = ''
      })
      if (previous?.binding)
        void this.core.rpc(user.method.unregisterPushEndpoint, { bindingRef: previous.binding }).catch(() => {})
      if (this.state.remote && configured)
        void import('./firebase').then((mod) => mod.disconnect()).catch(() => {})
    } finally {
      await clearCards(this.login)
    }
  }
}
