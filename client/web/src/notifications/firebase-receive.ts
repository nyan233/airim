import { initializeApp } from '@firebase/app'
import { getMessaging, onBackgroundMessage } from '@firebase/messaging/sw'
import { firebaseOptions } from './options'
import { display, remoteBanner } from './display'

const sw = globalThis as unknown as ServiceWorkerGlobalScope
const messaging = getMessaging(initializeApp(firebaseOptions))
onBackgroundMessage(messaging, async ({ data }) => {
  const banner = await remoteBanner(data)
  if (banner) await display(sw.registration, banner)
})
