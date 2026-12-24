import { fromBinary } from '@bufbuild/protobuf'
import { NotificationSchema, type Notification } from '../generated/infra/mqtt/api_pb'
import type { AuthResponse } from '../generated/user/api_pb'

export function hex(bytes: Uint8Array) {
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('')
}

// Match infra/service/mqtt/connectauth. Each CONNECT uses a new nonce, never the session token.
async function proof({ deviceId, deviceKey }: AuthResponse) {
  const bytes = Uint8Array.from(atob(deviceKey.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0))
  if (!/^d_[0-9a-f]{32}$/.test(deviceId) || bytes.length !== 32) throw new Error('设备凭据无效')
  const key = await crypto.subtle.importKey('raw', bytes, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'])
  const nonce = hex(crypto.getRandomValues(new Uint8Array(16)))
  const timestamp = String(Math.floor(Date.now() / 1000))
  const input = new TextEncoder().encode(['airim-mqtt-connect-v1', deviceId, nonce, timestamp].join('\n'))
  const signature = hex(new Uint8Array(await crypto.subtle.sign('HMAC', key, input)))
  return JSON.stringify({ nonce, timestamp, signature })
}

export function subscribe(
  session: AuthResponse,
  signal: AbortSignal,
  connection: (online: boolean) => void,
  notify: (event: Notification) => void,
) {
  let delay = 1000
  let retry: ReturnType<typeof setTimeout>
  const reconnect = () => {
    if (signal.aborted) return
    connection(false)
    retry = setTimeout(start, delay)
    delay = Math.min(delay * 2, 30000)
  }
  const start = async () => {
    const { mqttUrl, mqttTopic, deviceId } = session
    try {
      const url = new URL(mqttUrl)
      if (!['ws:', 'wss:'].includes(url.protocol) || url.username || url.password || !mqttTopic)
        throw new Error()
      const [{ default: mqtt }, password] = await Promise.all([import('mqtt'), proof(session)])
      if (signal.aborted) return
      const client = mqtt.connect(mqttUrl, {
        clientId: deviceId,
        username: deviceId,
        password,
        protocolVersion: 4,
        clean: true,
        keepalive: 20,
        connectTimeout: 8000,
        reconnectPeriod: 0,
        timerVariant: 'native',
      })
      const timeout = setTimeout(stop, 10000)
      let stopped = false
      function stop() {
        if (stopped) return
        stopped = true
        clearTimeout(timeout)
        signal.removeEventListener('abort', stop)
        client.end(true)
        reconnect()
      }
      signal.addEventListener('abort', stop, { once: true })
      client.on('close', stop).on('error', stop)
      client.on('message', (topic, payload) => {
        if (stopped || topic !== mqttTopic) return
        try {
          notify(fromBinary(NotificationSchema, payload))
        } catch {
          // Invalid hints never replace authoritative state. Periodic sync still runs.
        }
      })
      client.once('connect', () => {
        if (stopped) return
        client.subscribe(mqttTopic, { qos: 1 }, (err, grants) => {
          if (stopped) return
          if (err || grants?.[0]?.qos !== 1) return stop()
          clearTimeout(timeout)
          delay = 1000
          connection(true)
        })
      })
    } catch {
      reconnect()
    }
  }
  signal.addEventListener('abort', () => clearTimeout(retry), { once: true })
  void start()
}
