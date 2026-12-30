import { randomBytes } from 'node:crypto'
import { expect, test } from '@playwright/test'

function session() {
  return {
    session_token: randomBytes(32).toString('hex'),
    expires_at: Math.floor(Date.now() / 1000) + 3600,
    profile: { id: 1, name: '测试账号' },
    device_id: 'd_' + randomBytes(16).toString('hex'),
    device_key: randomBytes(32).toString('base64url'),
    mqtt_topic: 'test',
    mqtt_url: 'ws://127.0.0.1:1/mqtt',
  }
}

test('私聊继承账号默认值，关闭单项后可恢复，网页端不会上传加密会话中的草稿', async ({ page }) => {
  const defaults = { share_read_receipts: false, e2ee: false }
  const patches: object[] = []
  const sent: string[] = []
  let e2ee: boolean | undefined
  let fail = true
  await page.route('**/api/**', async (route) => {
    const req = route.request()
    const body = req.postDataJSON()
    const method = req.url().split('/').pop()
    const respond = (json: object) => route.fulfill({ json })
    switch (method) {
      case 'Login':
        return respond(session())
      case 'List':
        return respond({ contacts: body.state === 2 ? [{ peer_id: 9, state: 2 }] : [] })
      case 'GetProfile':
        return respond({ profile: { id: 9, name: '测试好友' } })
      case 'Get':
        return respond({ contact: { peer_id: 9, state: 2 } })
      case 'GetChatDefaults':
        return respond({ defaults })
      case 'SetChatDefaults':
        if (fail) {
          fail = false
          return route.abort()
        }
        patches.push(body)
        Object.assign(defaults, body)
        return respond({ defaults })
      case 'SetConversationPreferences':
      case 'GetConversationPreferences':
        expect(body.peer_id).toBe(9)
        if (method === 'SetConversationPreferences') {
          patches.push(body)
          e2ee = body.inherit_e2ee ? undefined : body.e2ee
        }
        return respond({
          preferences: { ...defaults, e2ee: e2ee ?? defaults.e2ee, e2ee_overridden: e2ee !== undefined },
        })
      case 'Send':
      case 'PreUpload':
        sent.push(method)
    }
    return respond({})
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
  const button = (name: string) => page.getByRole('button', { name, exact: true })
  const receipts = page.getByRole('switch', { name: '共享已读回执' })
  const encryption = page.getByRole('switch', { name: '端到端加密' })
  await button('登录').click()
  await button('设置').click()
  await receipts.click()
  await expect(page.getByRole('alert')).toContainText('连接服务失败')
  await expect(receipts).not.toBeChecked()
  await receipts.click()
  await expect(receipts).toBeChecked()
  await encryption.click()
  await expect(encryption).toBeChecked()
  await button('关闭').click()
  await button('通讯录').click()
  await page.locator('.chat-item').filter({ hasText: '测试好友' }).click()
  await button('发消息').click()
  await button('聊天详情').click()
  await expect(receipts).toBeChecked()
  await expect(encryption).toBeChecked()
  await expect(page.getByText('跟随账号', { exact: true })).toHaveCount(2)
  await encryption.click()
  await expect(encryption).not.toBeChecked()
  await button('端到端加密恢复账号默认').click()
  await expect(encryption).toBeChecked()
  await button('关闭侧边栏').click()
  expect(patches).toEqual([
    { share_read_receipts: true }, { e2ee: true }, { peer_id: 9, e2ee: false }, { peer_id: 9, inherit_e2ee: true },
  ])
  const draft = page.getByLabel('输入消息')
  await draft.fill('测试草稿')
  await page.locator('input[type=file]:not([accept])').setInputFiles({
    name: 'test.txt', mimeType: 'text/plain', buffer: Buffer.from('test'),
  })
  await draft.press('Enter')
  await expect(page.getByRole('alert')).toContainText('此会话已开启端到端加密')
  await expect(draft).toHaveValue('测试草稿')
  await expect(button('移除 test.txt')).toBeVisible()
  expect(sent).toEqual([])
})

test('手机专收的密文保留已读缺口，Web 仅上报后续可见文字', async ({ page }) => {
  const reads: object[] = []
  const messages = [
    { msg_id: 41, sender_id: 9, kind: 8, sent_at_ms: Date.now() },
    { msg_id: 42, sender_id: 9, kind: 1, sent_at_ms: Date.now(), content: { text: { text: '后续文字' } } },
  ]
  await page.routeWebSocket('**/*', () => {})
  await page.route('**/api/**', (route) => {
    const req = route.request()
    const reply = (json: object) => route.fulfill({ json })
    switch (req.url().split('/').pop()) {
      case 'Login': return reply(session())
      case 'ListConversations': return reply({ conversations: [{ id: 1, peer_id: 9, latest_msg_id: 42 }] })
      case 'GetProfile': return reply({ profile: { id: 9, name: '测试好友' } })
      case 'Sync': return reply({ messages: req.postDataJSON().after ? [] : messages, cursor: 42 })
      case 'ConfirmSync': return reply({ synced_through: 42 })
      case 'GetReadState': return reply({ own: { read_through: 40 } })
      case 'MarkRead':
        reads.push(req.postDataJSON())
        return reply({ own: { read_through: 40, extra: [{ first: 42, last: 42 }] } })
      default: return reply({})
    }
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
  await page.getByRole('button', { name: '登录', exact: true }).click()
  await page.locator('.chat-item').first().click()
  await expect(page.getByRole('log')).toContainText('私密消息，请在接收设备查看')
  await expect.poll(() => reads).toEqual([{ peer_id: 9, ranges: [{ first: 42, last: 42 }] }])
  await expect(page.locator('.chat-item .unread').first()).toHaveText('1')
})

test('同一分钟按消息区分私密、已发送和已读，撤回与收到的消息不显示发送回执', async ({ page }) => {
  const sent_at_ms = Math.floor(Date.now() / 60000) * 60000
  const messages = [1, 2, 3, 4, 5, 6].map((msg_id) => ({
    msg_id, sent_at_ms, sender_id: msg_id === 1 ? 9 : 1,
    kind: msg_id <= 2 ? 8 : 1,
    content: msg_id <= 2 ? { encrypted: { protocol: 'airim-sealed-text-v1' } } : { text: { text: '消息 ' + msg_id } },
    revoked_at_ms: msg_id === 6 ? sent_at_ms : 0,
  }))
  await page.routeWebSocket('**/*', () => {})
  await page.route('**/api/**', (route) => {
    const req = route.request()
    const reply = (json: object) => route.fulfill({ json })
    switch (req.url().split('/').pop()) {
      case 'Login': return reply(session())
      case 'ListConversations': return reply({ conversations: [{ id: 1, peer_id: 9, latest_msg_id: 6 }] })
      case 'GetProfile': return reply({ profile: { id: 9, name: '测试好友' } })
      case 'Sync': return reply({ messages: req.postDataJSON().after ? [] : messages, cursor: 6 })
      case 'ConfirmSync': return reply({ synced_through: 6 })
      case 'GetReadState': return reply({
        own: { read_through: 6 },
        peer: { read_through: 3, extra: [{ first: 5, last: 5 }] },
      })
      default: return reply({})
    }
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
  await page.getByRole('button', { name: '登录', exact: true }).click()
  await page.locator('.chat-item').first().click()
  const log = page.getByRole('log')
  await expect(log.locator('.byline [aria-label="私密"]')).toHaveCount(1)
  await expect(log.locator('.delivery [aria-label="私密"]')).toHaveCount(1)
  await expect(log.locator('.delivery [aria-label="已读"]')).toHaveCount(3)
  await expect(log.locator('.delivery [aria-label="已发送"]')).toHaveCount(1)
  await expect(log.locator('.message').filter({ hasText: '消息 4' }).getByRole('img', { name: '已发送' })).toBeVisible()
  await expect(log.getByText('你撤回了一条消息')).toBeVisible()
  await page.setViewportSize({ width: 320, height: 640 })
  await expect(log.getByRole('img', { name: '私密' })).toHaveCount(2)
  expect(await log.evaluate((el) => el.scrollWidth <= el.clientWidth)).toBe(true)
})
