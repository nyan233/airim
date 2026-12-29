import { randomBytes } from 'node:crypto'
import { once } from 'node:events'
import { create, toBinary } from '@bufbuild/protobuf'
import { expect, test } from '@playwright/test'
import { generate, parser } from 'mqtt-packet'
import { WebSocketServer } from 'ws'
import { NotificationSchema } from '../src/generated/infra/mqtt/api_pb'
import { request } from '../src/core/client'
import { objectOrigin } from '../src/core/transfer'
import { message, type NotificationHint, NotificationHintSchema } from '../src/generated/message/api_pb'

test('头像上传按网页来源选择唯一的对象地址，区分内网、公网和端口', () => {
  const lan = 'https://192.0.2.1:9443'
  const site = 'https://im.example.test:35443'
  const objects = 'https://s3.example.test:35443'
  const origin = (url: string) => objectOrigin(new URL(url), lan, site, objects)
  expect(origin(site + '/static/imweb/')).toBe(objects)
  expect(origin('https://192.0.2.1/')).toBe(lan)
  expect(origin('https://im.example.test/')).toBe(lan)
  expect(origin('https://im.example.test.other.test:35443/')).toBe(lan)
  expect(objectOrigin(new URL(site), lan + '/')).toBe(lan)
  expect(objectOrigin(new URL(site))).toBe('https://objects.example.test:35443')
})

test('网关保留 64 位消息 ID、显式零游标和消息联合类型', async () => {
  const original = globalThis.fetch
  const ids = [9007199254740993n, 9223372036854775807n]
  const bodies: string[] = []
  globalThis.fetch = async (_, opts) => {
    bodies.push(String(opts?.body))
    return new Response('{"messages":[{"msg_id":9223372036854775807,"content":{"text":{"text":"123"}}}]}')
  }
  try {
    const signal = new AbortController().signal
    const page = await request(message.method.sync, { peerId: ids[0], after: 0n }, '', signal)
    expect(page.messages[0].msgId).toBe(ids[1])
    expect(page.messages[0].content?.body).toMatchObject({ case: 'text', value: { text: '123' } })
    await request(message.method.checkStatus, { peerId: ids[0], msgIds: ids }, '', signal)
    expect(bodies[0]).toContain('"peer_id":9007199254740993')
    expect(bodies[0]).toContain('"after":0')
    expect(bodies[1]).toContain('"msg_ids":[9007199254740993,9223372036854775807]')
  } finally {
    globalThis.fetch = original
  }
})

test('Web 核心通过 WebSocket 订阅、接收群通知并在断线后重新订阅', async ({ context, page }) => {
  const runtimeRequests: string[] = []
  context.on('request', (req) => {
    const path = new URL(req.url()).pathname
    if (path.endsWith('.wasm') || path.endsWith('/wasm_exec.js')) runtimeRequests.push(path)
  })
  const broker = new WebSocketServer({ host: '127.0.0.1', port: 0, path: '/mqtt' })
  await once(broker, 'listening')
  const address = broker.address()
  if (typeof address === 'string' || !address) throw new Error('missing broker address')
  const device = 'd_' + randomBytes(16).toString('hex')
  const topic = 'airim/users/1/devices/' + device + '/events'
  const token = randomBytes(32).toString('hex')
  let subscriptions = 0
  let groupLists = 0
  const revoked: number[] = []
  const pulls: number[] = []
  const confirms: number[] = []
  broker.on('connection', (ws) => {
    const packets = parser()
    ws.on('message', (bytes: Buffer) => packets.parse(bytes))
    packets.on('packet', (packet) => {
      if (packet.cmd === 'connect') {
        expect(ws.protocol).toBe('mqtt')
        expect(packet.clientId === device && packet.username === device && packet.clean).toBe(true)
        expect(!!packet.password && !packet.password.includes(token)).toBe(true)
        ws.send(generate({ cmd: 'connack', returnCode: 0, sessionPresent: false }))
      } else if (packet.cmd === 'subscribe') {
        expect(packet.subscriptions).toEqual([{ topic, qos: 1 }])
        subscriptions++
        ws.send(generate({ cmd: 'suback', messageId: packet.messageId, granted: [1] }))
      }
    })
  })
  await context.route('**/api/**', async (route) => {
    const request = route.request()
    if (request.url().endsWith('/user/Login')) {
      return route.fulfill({
        json: {
          session_token: token,
          expires_at: Math.floor(Date.now() / 1000) + 3600,
          profile: { id: 1, name: '测试' },
          device_id: device,
          device_key: randomBytes(32).toString('base64url'),
          mqtt_topic: topic,
          mqtt_url: 'ws://127.0.0.1:' + address.port + '/mqtt',
        },
      })
    }
    if (request.url().endsWith('/user/GetProfile')) {
      expect(request.headers().im_session_id).toBeUndefined()
      expect(request.postDataJSON()).toEqual({ user_id: 9 })
      return route.fulfill({ json: { profile: { id: 9 } } })
    }
    expect(request.headers().im_session_id === token && !request.postData()?.includes(token)).toBe(true)
    if (request.url().endsWith('/group/ListMyGroups')) groupLists++
    if (request.url().endsWith('/message/ConfirmSync')) {
      const { synced_through } = request.postDataJSON()
      confirms.push(synced_through)
      return route.fulfill({ json: { synced_through } })
    }
    if (request.url().endsWith('/message/Sync')) pulls.push(request.postDataJSON().after)
    if (request.url().endsWith('/message/CheckStatus')) {
      const ids: number[] = request.postDataJSON().msg_ids
      revoked.push(...ids)
      return route.fulfill({ json: { messages: ids.map((msg_id) => ({ msg_id, revoked_at_ms: 42 })) } })
    }
    await route.fulfill({ json: {} })
  })
  try {
    await page.goto('/')
    await page.getByLabel('账号', { exact: true }).fill('web_test')
    await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
    await page.getByRole('button', { name: '登录', exact: true }).click()
    await expect(page.locator('.connection')).toContainText('实时连接已建立', { timeout: 15000 })
    await expect.poll(() => groupLists).toBeGreaterThan(0)
    const initial = groupLists
    const [client] = broker.clients
    const payload = toBinary(
      NotificationSchema,
      create(NotificationSchema, {
        eventType: 'group.membership.changed',
        schemaVersion: 1,
      }),
    )
    client.send(
      generate({
        cmd: 'publish',
        topic,
        payload: Buffer.from(payload),
        qos: 1,
        messageId: 7,
        dup: false,
        retain: false,
      }),
    )
    await expect.poll(() => groupLists).toBeGreaterThan(initial)
    let packetId = 8
    const push = (eventType: string, hint: NotificationHint) => {
      const notification = create(NotificationSchema, {
        eventType,
        schemaVersion: 1,
        payload: toBinary(NotificationHintSchema, hint),
      })
      client.send(
        generate({
          cmd: 'publish',
          topic,
          qos: 1,
          messageId: packetId++,
          dup: false,
          retain: false,
          payload: Buffer.from(toBinary(NotificationSchema, notification)),
        }),
      )
    }
    const full = create(NotificationHintSchema, {
      updates: [
        {
          peerId: 9n,
          conversationId: 4n,
          lastMsgId: 2n,
          entries: [1n, 2n].map((msgId) => ({
            msgId,
            senderId: 9n,
            sentAtMs: 1000n,
            kind: 1,
            content: { body: { case: 'text' as const, value: { text: 'MQTT正文' + msgId } } },
          })),
        },
      ],
    })
    push('message.new', full)
    push('message.new', full)
    const preview = page.getByRole('button', { name: /用户 9/ })
    await expect(preview).toContainText('MQTT正文2')
    expect(pulls).toEqual([])
    expect(confirms).toEqual([])
    // Keep both revocations despite a delayed duplicate and a legacy hint.
    for (const msgId of [1n, 2n]) push('message.revoked', create(NotificationHintSchema, { peerId: 9n, msgId }))
    push('message.new', full)
    push('message.new', create(NotificationHintSchema, { peerId: 9n, msgId: 3n }))
    await expect.poll(() => revoked).toEqual([1, 2])
    await expect.poll(() => pulls).toEqual([2])
    expect(confirms).toEqual([2])
    await expect(preview).not.toContainText('MQTT正文')
    client.terminate()
    await expect.poll(() => subscriptions, { timeout: 10000 }).toBe(2)
    await expect(page.locator('.connection')).toContainText('实时连接已建立')
    expect(runtimeRequests).toEqual([])
  } finally {
    await page.close()
    for (const client of broker.clients) client.terminate()
    broker.close()
  }
})
