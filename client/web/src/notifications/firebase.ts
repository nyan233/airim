import { initializeApp } from '@firebase/app'
import { getMessaging, isSupported, onMessage, onRegistered, register, unregister } from '@firebase/messaging'
import { firebaseOptions, vapidKey } from './options'

export async function connect(
  worker: ServiceWorkerRegistration,
  receive: (data?: Record<string, string>) => void,
  changed: (fid: string) => void,
) {
  if (!await isSupported() || Notification.permission !== 'granted') throw new Error()
  const messaging = getMessaging(initializeApp(firebaseOptions))
  let fid = ''
  const stop = onRegistered(messaging, (id) => {
    if (fid && id !== fid) changed(id)
    fid = id
  })
  const off = onMessage(messaging, ({ data }) => receive(data))
  const close = () => { stop(); off() }
  try {
    await register(messaging, { serviceWorkerRegistration: worker, vapidKey })
    if (!fid) throw new Error()
    return { fid, close }
  } catch (e) {
    close()
    throw e
  }
}

export async function disconnect() {
  if (await isSupported()) await unregister(getMessaging(initializeApp(firebaseOptions)))
}
