import { persist } from './vault'

// Only this worker owns the Go runtime and its MQTT connection.
interface AirIM {
  open(url: string, options: { objectOrigin?: string; initialState?: Uint8Array; onState: ReturnType<typeof persist> }): Promise<number>
  call(handle: number, bytes: Uint8Array): Promise<Uint8Array>
  nextEvent(handle: number, timeout: number): Promise<Uint8Array | null>
  close(handle: number): Promise<void>
}
declare const Go: new () => {
  importObject: WebAssembly.Imports
  run(instance: WebAssembly.Instance): Promise<void>
}
declare const airim: AirIM

let stopped = false
function fail() {
  if (!stopped) self.postMessage({ failed: true })
  stopped = true
}
async function events(handle: number) {
  while (!stopped) {
    const event = await airim.nextEvent(handle, 30000)
    if (event && !stopped) self.postMessage({ event }, { transfer: [event.buffer] })
  }
}
async function start(sessionId: string, initialState?: Uint8Array, objectOrigin?: string) {
  const version = import.meta.env.VITE_RUNTIME_VERSION
  const base = new URL(import.meta.env.BASE_URL + 'runtime/' + (version ? version + '/' : ''), self.location.origin)
  const js = new URL('wasm_exec.js', base).href
  await import(/* @vite-ignore */ js)
  const go = new Go()
  const { instance } = await WebAssembly.instantiateStreaming(fetch(new URL('airim.wasm', base)), go.importObject)
  void go.run(instance).then(fail, fail)
  const handle = await airim.open(self.location.origin, { objectOrigin, initialState, onState: persist(sessionId, initialState) })
  void events(handle).catch(fail)
  return handle
}
let ready: Promise<number>
self.onmessage = async ({ data }) => {
  if (data.sessionId) {
    ready = start(data.sessionId, data.initialState, data.objectOrigin)
    void ready.catch(fail)
    return
  }
  const { id, bytes } = data
  try {
    const handle = await ready
    if (!bytes) {
      stopped = true
      await airim.close(handle)
      self.postMessage({ id })
      return
    }
    const result = await airim.call(handle, bytes)
    self.postMessage({ id, result }, { transfer: [result.buffer] })
  } catch {
    self.postMessage({ id, failed: true })
  }
}
export {}
