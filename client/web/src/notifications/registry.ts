// The only data the worker reads. Never give it the encrypted session, an FID,
// message content, chat IDs or a gateway credential.
export type Registry = {
  login: string
  installation: string
  expires: number
  enabled: boolean
  remote: boolean
  binding: string
  recipient: string
  client?: string
  seen: string[]
}

const key = 'notifications'
export function resetNotifications(store: IDBObjectStore, login = '') {
  const read = store.get(key)
  read.onsuccess = () => {
    const initial: Registry = {
      login, installation: read.result?.installation || crypto.randomUUID(),
      expires: 0, enabled: false, remote: false, binding: '', recipient: '', seen: [],
    }
    store.put(initial, key)
  }
}

// One transaction elects the displaying context across tabs and worker, even
// where Web Locks aren't available. Login changes use this same object store.
export function registry(login?: string, update?: (row: Registry) => void | false) {
  return new Promise<Registry | undefined>((resolve, reject) => {
    const open = indexedDB.open('airim-web', 1)
    open.onupgradeneeded = () => open.result.createObjectStore('session')
    open.onerror = () => reject(open.error)
    open.onsuccess = () => {
      const db = open.result
      const tx = db.transaction('session', update ? 'readwrite' : 'readonly')
      const store = tx.objectStore('session')
      const read = store.get(key)
      let result: Registry | undefined
      read.onsuccess = () => {
        const row: Registry | undefined = read.result
        if (!row?.login || (login !== undefined && login !== row.login)) return
        if (update) {
          if (update(row) === false) return
          store.put(row, key)
        }
        result = row
      }
      tx.oncomplete = () => resolve(result)
      tx.onabort = () => reject(tx.error)
      db.close()
    }
  })
}

export function claim(login: string | undefined, ids: string[], recipient?: string) {
  return registry(login, (r) => {
    if (!r.enabled || r.expires <= Date.now()) return false
    if (recipient !== undefined && (!recipient || !r.remote || recipient !== r.recipient)) return false
    if (ids.some((id) => r.seen.includes(id))) return false
    r.seen.push(...ids)
    if (r.seen.length > 512) r.seen.splice(0, r.seen.length - 512)
  })
}

export async function digest(text: string) {
  const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text))
  return Array.from(new Uint8Array(bytes), (b) => b.toString(16).padStart(2, '0')).join('')
}

export async function clearCards(login: string, remoteOnly = false) {
  try {
    const worker = await navigator.serviceWorker?.getRegistration()
    if (!worker) return
    for (const n of await worker.getNotifications())
      if (n.data?.login === login && (!remoteOnly || n.data.remote)) n.close()
  } catch {
    // Revoked permission may also block enumeration.
  }
}
