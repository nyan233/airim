/// <reference lib="webworker" />
import { registry } from './registry'
import { current, validTarget, type Target } from './display'

const sw = globalThis as unknown as ServiceWorkerGlobalScope
sw.addEventListener('install', (event) => event.waitUntil(sw.skipWaiting()))
sw.addEventListener('activate', (event) => event.waitUntil(sw.clients.claim()))
sw.addEventListener('message', (event) => {
  const source = event.source
  if (!source || !('id' in source) || event.data?.type !== 'airim-holder' ||
      typeof event.data.login !== 'string' || !event.data.login) return
  event.waitUntil(registry(event.data.login, (s) => { s.client = source.id }))
})

async function clicked(target: Target) {
  const state = await current(target)
  if (!state) return
  const active = state.client && await sw.clients.get(state.client)
  if (active && active.type === 'window' && active.url.startsWith(sw.registration.scope)) {
    await (active as WindowClient).focus()
    active.postMessage({ type: 'airim-open', target })
    return
  }
  // Opaque identifiers only. No chat ID, message or redirect in the URL.
  const url = new URL(sw.registration.scope)
  url.hash = 'airim-notice=' + encodeURIComponent(JSON.stringify(target))
  await sw.clients.openWindow(url.href)
}

sw.addEventListener('notificationclick', (event) => {
  if (!validTarget(event.notification.data)) return
  event.stopImmediatePropagation()
  event.notification.close()
  event.waitUntil(clicked(event.notification.data))
})

// Register our click handler first and keep the local-only worker SDK-free.
if (new URL(sw.location.href).searchParams.has('fcm'))
  sw.importScripts('firebase-receive.js')
