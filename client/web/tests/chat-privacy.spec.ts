import { randomBytes } from 'node:crypto'
import { expect, test } from '@playwright/test'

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
        return respond({
          session_token: randomBytes(32).toString('hex'),
          expires_at: Math.floor(Date.now() / 1000) + 3600,
          profile: { id: 1, name: '测试账号' },
          device_id: 'd_' + randomBytes(16).toString('hex'),
          device_key: randomBytes(32).toString('base64url'),
          mqtt_topic: 'test',
          mqtt_url: 'ws://127.0.0.1:1/mqtt',
        })
      case 'List':
        return respond({ contacts: body.state === 2 ? [{ peer_id: 9, state: 2 }] : [] })
      case 'GetProfile':
        return respond({ profile: { id: 9, name: '测试好友' } })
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
