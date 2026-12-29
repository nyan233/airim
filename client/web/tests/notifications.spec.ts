import { createHash, randomBytes } from 'node:crypto'
import { create, toBinary } from '@bufbuild/protobuf'
import { expect, test, type WebSocketRoute } from '@playwright/test'
import { generate, parser } from 'mqtt-packet'
import { NotificationSchema } from '../src/generated/infra/mqtt/api_pb'
import { NotificationHintSchema as ChatHint, Kind } from '../src/generated/message/api_pb'
import { NotificationHintSchema as FriendHint } from '../src/generated/contact/api_pb'

interface Capture {
  cards: Notification[]
  shown: number
  prompted: number
  focused: boolean
}
declare global { interface Window { capture: Capture } }

test('真实 worker 和模拟 MQTT 合并会话，处理撤回、已读、好友申请及管理台测试', async ({ context, page }) => {
  const errors: string[] = []
  page.on('pageerror', (e) => errors.push(e.message))
  const device = 'd_' + randomBytes(16).toString('hex')
  const topic = 'test'
  const bindings: { installation_id: string; permission?: boolean; fid?: string }[] = []
  const applied = Date.now()
  let incoming = false
  let muted = false
  let socket: WebSocketRoute
  let seq = 0
  let reads = 0
  let preferenceRequests = 0
  const firebase: string[] = []
  page.on('request', (req) => {
    if (req.url().includes('googleapis.com') || req.url().includes('/firebase.ts')) firebase.push(req.url())
  })
  await page.routeWebSocket('**/fake-mqtt', (ws) => {
    socket = ws
    const packets = parser()
    ws.onMessage((data) => packets.parse(Buffer.from(data)))
    packets.on('packet', (packet) => {
      if (packet.cmd === 'connect') ws.send(generate({ cmd: 'connack', returnCode: 0, sessionPresent: false }))
      if (packet.cmd === 'subscribe')
        ws.send(generate({ cmd: 'suback', messageId: packet.messageId, granted: [1] }))
    })
  })
  function push(eventType: string, payload: Uint8Array) {
    const notice = create(NotificationSchema, {
      eventId: 'event-' + ++seq, schemaVersion: 1, eventType, payload,
    })
    socket.send(generate({
      cmd: 'publish', topic, qos: 1, messageId: seq, dup: false, retain: false,
      payload: Buffer.from(toBinary(NotificationSchema, notice)),
    }))
  }
  function send(msgId: bigint, text: string) {
    push('message.new', toBinary(ChatHint, create(ChatHint, {
      peerId: 9n, msgId, entries: [{
        msgId, senderId: 9n, sentAtMs: 1000n, kind: Kind.TEXT,
        content: { body: { case: 'text', value: { text } } },
      }],
    })))
  }
  // Never grant a browser permission or emit a real OS notification.
  await page.addInitScript(() => {
    const c: Capture = window.capture = { cards: [], shown: 0, prompted: 0, focused: true }
    let permission: NotificationPermission = 'default'
    Object.defineProperty(Notification, 'permission', { get: () => permission })
    Notification.requestPermission = async () => { c.prompted++; return permission = 'granted' }
    document.hasFocus = () => c.focused
    ServiceWorkerRegistration.prototype.showNotification = async (title, options) => {
      const close = () => { c.cards = c.cards.filter((row) => row.tag !== options?.tag) }
      close()
      c.cards.push({ title, ...options, close } as Notification)
      c.shown++
    }
    ServiceWorkerRegistration.prototype.getNotifications = async (options) =>
      c.cards.filter((n) => !options?.tag || n.tag === options.tag)
  })
  await context.route('**/api/**', (route) => {
    const req = route.request()
    const reply = (json: object) => route.fulfill({ json })
    const body = req.postDataJSON()
    switch (req.url().split('/').pop()) {
      case 'Login': return reply({
        session_token: randomBytes(32).toString('hex'),
        expires_at: Math.floor(Date.now() / 1000) + 3600,
        profile: { id: 1, name: '测试' }, device_id: device,
        device_key: randomBytes(32).toString('base64url'),
        mqtt_topic: topic, mqtt_url: 'ws://127.0.0.1:4321/fake-mqtt',
      })
      case 'RegisterPushEndpoint':
        bindings.push(body)
        return reply({ binding_ref: 'b'.repeat(32) })
      case 'List':
        return reply({ contacts: body.state === 2
          ? [{ peer_id: 9, state: 2, remark: '林夏' }]
          : incoming ? [{ peer_id: 8, state: 1, requested_by: 8, applied_at_ms: applied, application_version: 2 }] : [],
        })
      case 'GetProfile': return reply({ profile: { id: body.user_id, name: '测试好友' } })
      case 'GetConversationPreferences':
        preferenceRequests++
        return reply({ preferences: { muted } })
      case 'CheckStatus': return reply({ messages: [{ msg_id: 2, revoked_at_ms: 42 }] })
      case 'MarkRead':
        reads++
        return reply({})
    }
    return reply({})
  })

  await page.goto('/')
  const button = (name: string) => page.getByRole('button', { name, exact: true })
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
  await button('登录').click()
  await expect(page.locator('.connection')).toContainText('实时连接已建立')
  await button('设置').click()
  await button('系统通知').click()
  await expect(page.getByRole('switch', { name: '离线提醒' })).toBeDisabled()
  expect(await page.evaluate(() => window.capture.prompted)).toBe(0)
  await page.getByRole('switch', { name: '接收系统通知' }).click()
  await expect.poll(() => bindings.at(-1)?.permission).toBe(true)
  expect(bindings[0].installation_id).toMatch(/^[a-z0-9-]{36}$/)
  expect(bindings.at(-1)?.installation_id).toBe(bindings[0].installation_id)
  expect(bindings.at(-1)?.fid).toBeUndefined()
  expect(await page.evaluate(() => window.capture.prompted)).toBe(1)
  await expect.poll(() => page.evaluate(() => navigator.serviceWorker.controller?.scriptURL))
    .toContain('/firebase-messaging-sw.js')
  await button('关闭').click()
  await page.evaluate(() => { window.capture.focused = false })
  const cards = () => page.evaluate(() => window.capture.cards.map(
    ({ tag, title, body, silent }) => ({ tag, title, body, silent })))
  const tag = 'chat-' + createHash('sha256').update('airim:1:1:' + device + ':p:9').digest('hex').slice(0, 32)
  send(1n, '第一条')
  await expect.poll(cards).toEqual([{ tag, title: '林夏', body: '第一条', silent: false }])
  send(2n, '第二条\n  消息')
  send(2n, '第二条\n  消息')
  await expect.poll(cards).toEqual([{ tag, title: '林夏（2 条未读）', body: '第二条 消息', silent: false }])
  push('message.revoked', toBinary(ChatHint, create(ChatHint, { peerId: 9n, msgId: 2n })))
  await expect.poll(cards).toEqual([{ tag, title: '林夏', body: '第一条', silent: true }])
  expect(reads).toBe(0)
  const click = async () => {
    const target = await page.evaluate(() => {
      window.capture.focused = true
      const card = window.capture.cards[0]
      card.close()
      return card.data
    })
    await context.serviceWorkers()[0].evaluate(async (data) => {
      // Use the installed worker and its real client routing, replacing only
      // the focus operation that requires an OS click/user activation.
      const sw = globalThis as unknown as ServiceWorkerGlobalScope
      const original = WindowClient.prototype.focus
      WindowClient.prototype.focus = function () { return Promise.resolve(this) }
      try {
        let done: Promise<unknown> | undefined
        sw.dispatchEvent(Object.assign(new Event('notificationclick'), {
          notification: { data, close() {} },
          waitUntil: (promise: Promise<unknown>) => { done = promise },
        }))
        if (!done) throw new Error('worker 未处理点击')
        await done
      } finally {
        WindowClient.prototype.focus = original
      }
    }, target)
  }
  await click()
  await expect(page.getByLabel('输入消息')).toBeVisible()
  await expect.poll(() => reads).toBe(1)
  send(3n, '前台会话静默')
  await expect.poll(() => reads).toBe(2)
  await expect(page.locator('.notice-banner')).toHaveCount(0)
  expect(await cards()).toEqual([])
  await page.evaluate(() => { window.capture.focused = false })
  muted = true
  const count = preferenceRequests
  send(4n, '免打扰')
  await expect.poll(() => preferenceRequests).toBeGreaterThan(count)
  muted = false
  incoming = true
  const friend = toBinary(FriendHint, create(FriendHint, {
    peerId: 8n, applicationVersion: 2n, appliedAtMs: BigInt(applied),
  }))
  push('contact.changed', friend)
  push('contact.changed', friend)
  await expect.poll(cards).toEqual([
    { tag: 'airim-friends', title: 'AirIM', body: '你有新的好友申请', silent: false },
  ])
  await click()
  await expect(page.getByText('收到的好友申请')).toBeVisible()
  await button('关闭').click()
  push('timeline.changed', new Uint8Array())
  push('syspush.test', Buffer.from('BAD1234'))
  push('syspush.test', Buffer.from('ABC123'))
  await expect(page.locator('.notice-banner')).toContainText('测试编号 ABC123，无需回复')
  await page.evaluate(() => { window.capture.focused = false })
  push('syspush.test', Buffer.from('AB00C2'))
  await expect.poll(cards).toEqual([
    { tag: expect.stringMatching(/^sp-/), title: 'AirIM 推送测试', body: '测试编号 AB00C2，无需回复', silent: false },
  ])
  expect(await page.evaluate(() => window.capture.shown)).toBe(5)
  await button('设置').click()
  page.once('dialog', dialog => dialog.accept())
  await button('退出登录').click()
  await expect(button('登录')).toBeVisible()
  expect(await cards()).toEqual([])
  expect(firebase).toEqual([])
  expect(errors).toEqual([])
})

test('摘要使用可见文本、媒体类型与文件名，保留跳读区间，私密消息不触发提醒', async ({ page }) => {
  await page.goto('/?demo=1')
  const result = await page.evaluate(async () => {
    const path = '/src/notifications/preview.ts'
    const { preview, summary } = (await import(path)) as typeof import('../src/notifications/preview')
    const row = (msgId: bigint, kind: number, type: string, value: object, extra = {}) => ({
      msgId, senderId: 2n, kind, content: { body: { case: type, value } }, ...extra,
    } as unknown as import('../src/generated/message/api_pb').Entry)
    const messages = [
      row(1n, 1, 'text', { text: '已读' }),
      row(2n, 2, 'richText', { nodes: [{ text: '@用户' }, { text: ' \n  好' }] }),
      row(3n, 3, 'media', { caption: '  出发 ' }),
      row(4n, 5, 'media', {}),
      row(5n, 6, 'media', { caption: '错', filename: 'C:\\目录/文档.pdf' }),
      row(6n, 6, 'media', { caption: '错' }, { senderId: 1n }),
      row(7n, 4, 'media', {}, { revokedAtMs: 123n }),
      row(8n, 8, 'encrypted', {}),
    ]
    const data = {
      groupId: 'g1', messages, ownRead: { readThrough: 1n, extra: [{ first: 4n, last: 4n }] },
    } as unknown as import('../src/generated/client/runtime_pb').ConversationState
    const chat = { id: 'g:g1', name: '周末群', messages: [] } as unknown as import('../src/chat').Chat
    const person = { '2': { name: '小林' } }
    const initial = preview(data, 1n, chat, person, new Map([[2n, 'late']]))
    const encrypted = preview(data, 1n, chat, person, new Map([[8n, 'secret']]))
    const items = messages.map((entry) => summary(entry))
    messages[4].revokedAtMs = 9n
    return { title: initial?.title, body: initial?.body, items, encrypted: !!encrypted,
      fallback: preview(data, 1n, chat, person)?.body }
  })
  expect(result).toEqual({
    title: '周末群（4 条未读）', body: '小林：[文件] 文档.pdf',
    items: ['已读', '@用户 好', '[图片] 出发', '[视频]', '[文件] 文档.pdf', '[文件]', '[语音]', ''],
    encrypted: false, fallback: '小林：[图片] 出发',
  })
})

test('跨标签的远程通知只展示一次，拒绝旧账号、旧绑定与非白名单目标', async ({ page, context }) => {
  const tab = await context.newPage()
  for (const p of [page, tab]) await p.goto('/?demo=1')
  const data = {
    kind: 'chat.new', notice_ref: 'sp-' + '1'.repeat(64), conversation_ref: 'chat-' + '3'.repeat(32),
    recipient_ref: '4'.repeat(32), title: '群聊', body: '小林：[视频]',
  }
  await page.evaluate(async (recipient) => {
    const path = '/src/notifications/registry.ts'
    const { resetNotifications, registry } = (await import(path)) as typeof import('../src/notifications/registry')
    await new Promise<void>((resolve, reject) => {
      const open = indexedDB.open('airim-web', 1)
      open.onupgradeneeded = () => open.result.createObjectStore('session')
      open.onsuccess = () => {
        const tx = open.result.transaction('session', 'readwrite')
        resetNotifications(tx.objectStore('session'), 'current')
        tx.oncomplete = () => resolve()
        tx.onabort = () => reject(tx.error)
        open.result.close()
      }
    })
    await registry('current', (r) => {
      r.enabled = r.remote = true
      r.recipient = recipient
      r.expires = Date.now() + 60000
    })
  }, data.recipient_ref)
  const accept = async ({ data, login }: { data: Record<string, string>; login: string }) => {
    const path = '/src/notifications/display.ts'
    const { remoteBanner } = (await import(path)) as typeof import('../src/notifications/display')
    return !!await remoteBanner(data, login)
  }
  expect(await page.evaluate(accept, { data, login: 'expired' })).toBe(false)
  for (const bad of [
    { recipient_ref: '5'.repeat(32) }, { kind: 'timeline.like' }, { conversation_ref: 'https://example.org' },
  ]) expect(await page.evaluate(accept, { data: { ...data, ...bad }, login: 'current' })).toBe(false)
  const attempts = await Promise.all([page, tab].map((p) => p.evaluate(accept, { data, login: 'current' })))
  expect(attempts.filter(Boolean)).toHaveLength(1)
  expect(await page.evaluate(accept, { data, login: 'current' })).toBe(false)
})
