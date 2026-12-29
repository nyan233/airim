import { create, fromBinary, toBinary } from '@bufbuild/protobuf'
import { RuntimeStateSchema, type RuntimeState } from '../generated/client/runtime_pb'
import { clearCards, registry, resetNotifications } from '../notifications/registry'

const table = 'session'
const slot = 'current'
type Sealed = { id: string; key: CryptoKey; iv: Uint8Array<ArrayBuffer>; data: ArrayBuffer }
export type Resume = { id: string; bytes: Uint8Array; state: RuntimeState }
type MediaAccess = { id: string; write: boolean; run: (store: IDBObjectStore) => void }

// Array keys keep ciphertext separate from the existing "current" login slot.
const mediaKeys = (...prefix: string[]) => IDBKeyRange.bound(prefix, [...prefix, []])

// All credential changes are conditional on the previous login. A late callback
// from a closed tab cannot resurrect a signed-out account or erase a new login.
function transaction(change?: (value?: Sealed) => Sealed | undefined, media?: MediaAccess) {
  return new Promise<Sealed | undefined>((resolve, reject) => {
    const open = indexedDB.open('airim-web', 1)
    open.onupgradeneeded = () => open.result.createObjectStore(table)
    open.onerror = () => reject(open.error)
    open.onblocked = () => reject(new Error('浏览器存储暂时不可用'))
    open.onsuccess = () => {
      const db = open.result
      if (!db.objectStoreNames.contains(table)) {
        db.close()
        reject(new Error('浏览器存储结构异常'))
        return
      }
      const tx = db.transaction(table, change || media?.write ? 'readwrite' : 'readonly')
      const store = tx.objectStore(table)
      const read = store.get(slot)
      let result: Sealed | undefined
      read.onsuccess = () => {
        result = read.result
        if (media && result?.id === media.id) media.run(store)
        if (!change) return
        const next = change(result)
        if (next === result) return
        if (result?.id && result.id !== next?.id) store.delete(mediaKeys(result.id))
        if (result?.id !== next?.id) resetNotifications(store, next?.id)
        if (next) store.put(next, slot)
        else store.delete(slot)
      }
      tx.oncomplete = () => resolve(result)
      tx.onabort = () => reject(tx.error)
      db.close()
    }
  })
}

export const categories = ['image', 'thumbnail', 'audio', 'video', 'file'] as const
export type CacheKind = (typeof categories)[number]
export type Usage = Record<CacheKind, { count: number; bytes: number }>
export type MediaRecord = { blob: Blob; info?: Uint8Array; key?: CryptoKey }

// Original resources retain their encrypted frames. Public thumbnails have a
// separate key. Older 4-part keys are encrypted chat images.
export function mediaCache(id: string) {
  async function scan(remove?: ReadonlySet<CacheKind>) {
    const usage = Object.fromEntries(categories.map((k) => [k, { count: 0, bytes: 0 }])) as Usage
    const current = await transaction(undefined, {
      id, write: !!remove,
      run(store) {
        const keys = store.openKeyCursor(mediaKeys(id))
        keys.onsuccess = () => {
          const cursor = keys.result
          if (!cursor) return
          const key = cursor.key as [string, string, number, number, CacheKind?]
          const kind = key[4] ?? 'image'
          if (categories.includes(kind) && Number.isSafeInteger(key[3]) && key[3] >= 0) {
            usage[kind].count++
            usage[kind].bytes += key[3]
            if (remove?.has(kind)) store.delete(cursor.primaryKey)
          }
          cursor.continue()
        }
      },
    })
    if (current?.id !== id) throw new Error('此页面没有可管理的持久缓存')
    return usage
  }

  return {
    usage: () => scan(),
    clear: (selection: ReadonlySet<CacheKind>) => scan(selection),
    async read(resource: string): Promise<MediaRecord | undefined> {
      let read: IDBRequest | undefined
      await transaction(undefined, {
        id, write: false,
        run: (store) => { read = store.get(mediaKeys(id, resource)) },
      })
      const data = read?.result
      if (data instanceof Blob) return { blob: data }
      if (data?.blob instanceof Blob) return data
    },
    async write(resource: string, data?: Blob, kind: CacheKind = 'image', info?: Uint8Array, key?: CryptoKey) {
      await transaction(undefined, {
        id, write: true,
        run(store) {
          store.delete(mediaKeys(id, resource))
          if (data) {
            const value = info ? { blob: data, info, key } : data
            store.put(value, [id, resource, Date.now(), data.size, kind])
          }
        },
      })
    },
  }
}

export async function forget(id: string) {
  const old = await transaction((current) => (current?.id === id ? undefined : current))
  if (old?.id === id) notify(id)
}
export async function storedId() {
  return (await transaction())?.id
}
// Upgrade older logins independently of authentication and decryption.
export async function initNotifications(id: string) {
  if (!await registry(id))
    await transaction(undefined, { id, write: true, run: (store) => resetNotifications(store, id) })
}
function notify(id: string | { take: string }) {
  if (typeof id === 'string') void clearCards(id)
  if (typeof BroadcastChannel === 'undefined') return
  const channel = new BroadcastChannel('airim-session')
  channel.postMessage(id)
  channel.close()
}
// MQTT identifies a connection by device ID. Never run two connections for one saved device.
export function acquireDevice(id: string, takeOver: boolean): Promise<(() => void) | undefined> {
  if (!navigator.locks) return Promise.resolve(() => {})
  if (takeOver) notify({ take: id })
  return new Promise((resolve, reject) => {
    const signal = AbortSignal.timeout(takeOver ? 4000 : 400)
    navigator.locks
      .request('airim-device-' + id, { signal }, () => new Promise<void>((release) => resolve(release)))
      .catch((e) => {
        if (signal.aborted) resolve(undefined)
        else reject(e)
      })
  })
}
export async function resume(): Promise<Resume | undefined> {
  const entry = await transaction()
  if (!entry) return
  try {
    const bytes = new Uint8Array(
      await crypto.subtle.decrypt({ name: 'AES-GCM', iv: entry.iv }, entry.key, entry.data),
    )
    const state = fromBinary(RuntimeStateSchema, bytes)
    if (
      state.gatewayEndpoint === location.origin &&
      state.session?.sessionToken &&
      state.ownerId === state.session.profile?.id &&
      state.session.expiresAt > BigInt(Math.floor(Date.now() / 1000))
    )
      return { id: entry.id, bytes, state }
  } catch {
    // Expired and unreadable records both require a fresh login.
  }
  await forget(entry.id)
}

// The session snapshot contains no password, history, contact list or file bytes.
export function persist(id: string, temporary: () => void, initial?: Uint8Array) {
  let previous = initial
  let enabled = true
  let key: CryptoKey | undefined
  return async (state: RuntimeState) => {
    if (!state.session || !enabled) return
    const {
      session,
      ownerId,
      gatewayEndpoint,
      deviceInstanceId,
      pendingSends,
      pendingApplications,
      dismissedGreetings,
    } = state
    const next = toBinary(
      RuntimeStateSchema,
      create(RuntimeStateSchema, {
        session,
        ownerId,
        gatewayEndpoint,
        deviceInstanceId,
        pendingSends,
        pendingApplications,
        dismissedGreetings,
      }),
    )
    if (previous?.length === next.length && next.every((byte, i) => byte === previous![i])) return
    try {
      key ??= await crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt'])
      const iv = crypto.getRandomValues(new Uint8Array(12))
      const data = await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, key, new Uint8Array(next))
      const record = { id, key, iv, data }
      const old = await transaction((current) => (previous && current?.id !== id ? current : record))
      if (previous && old?.id !== id) {
        enabled = false
        return
      }
      if (old && old.id !== id) notify(old.id)
      previous = next
    } catch {
      enabled = false
      temporary()
    }
  }
}
