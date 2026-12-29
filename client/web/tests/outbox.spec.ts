import { randomBytes } from 'node:crypto'
import { expect, test } from '@playwright/test'

test('上传和回包均阻塞时，后发文字仍可确认，重试不读取新稿', async ({ page, baseURL }) => {
  const now = Math.floor(Date.now() / 1000)
  const sent: string[] = []
  const ids: string[] = []
  let release!: () => void
  const held = new Promise<void>(done => { release = done })
  let parts = 0
  await page.routeWebSocket('**/mqtt', () => {})
  await page.route('**/part?*', async route => {
    parts++
    await held
    await route.fulfill({ headers: { ETag: '"part"' } }).catch(() => {})
  })
  await page.route('**/api/**', async route => {
    const req = route.request(), b = req.postDataJSON()
    const reply = (json: object) => route.fulfill({ json })
    switch (req.url().split('/').pop()) {
      case 'Login':
        return reply({
          session_token: randomBytes(32).toString('hex'), expires_at: now + 3600,
          profile: { id: 1, name: '测试账号' }, device_id: 'd_' + randomBytes(16).toString('hex'),
          device_key: randomBytes(32).toString('base64url'), mqtt_topic: 'test',
          mqtt_url: baseURL!.replace('http:', 'ws:') + '/mqtt',
        })
      case 'List': return reply({ contacts: b.state === 2 ? [{ peer_id: 9, state: 2 }] : [] })
      case 'Get': return reply({ contact: { peer_id: 9, state: 2 } })
      case 'GetProfile': return reply({ profile: { id: 9, name: '测试好友' } })
      case 'GetConversationPreferences': return reply({ preferences: {} })
      case 'PreUpload':
        ids.push(b.request_id)
        return reply({
          asset: { resource_id: b.filename, mode: 1, size: b.size, chunk_size: 196592 },
          upload_id: 'upload', upload_deadline: now + 600, expires_at: now + 300,
          aes_key: randomBytes(32).toString('base64'),
          encryption: { version: 1, plaintext_chunk_size: 196592, nonce_prefix: randomBytes(8).toString('base64'),
            context_id: randomBytes(16).toString('base64') },
          parts: [{ number: 1, size: b.size + Math.ceil(b.size/196592) * 16,
            upload_url: baseURL + '/part?X-Amz-Signature=test&X-Amz-Algorithm=AWS4-HMAC-SHA256&uploadId=upload&partNumber=1' }],
        })
      case 'CompleteUpload': return reply({ asset: { resource_id: b.resource_id, ready: true } })
      case 'Send': {
        const value = b.content.text?.text ?? b.content.media.resource_id
        const msg_id = sent.push(value)
        if (value === '第一句') await held
        return reply({ message: { msg_id, client_msg_id: b.client_msg_id, kind: b.kind,
          sender_id: 1, sent_at_ms: Date.now(), content: b.content } })
      }
    }
    return reply({})
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
  const button = (name: string) => page.getByRole('button', { name, exact: true })
  await button('登录').click()
  await button('通讯录').click()
  await page.locator('.chat-item').filter({ hasText: '测试好友' }).click()
  await button('发消息').click()
  const editor = page.getByLabel('输入消息')
  const log = page.getByRole('log')
  await page.locator('input[type=file]:not([accept])').setInputFiles(['src/demo/che.jpg', 'src/demo/route.pdf'])
  await page.locator('input[type=file]:not([accept])').setInputFiles({
    name: 'clip.mp4', mimeType: 'video/mp4', buffer: Buffer.from('video fixture'),
  })
  await editor.fill('第一句')
  await editor.press('Enter')
  await expect(editor).toHaveValue('')
  await expect(log.locator('.upload-ring')).toHaveCount(3)
  await expect(log.locator('.video-draft')).toBeVisible()
  await expect(page.locator('.pending-file')).toHaveCount(0)
  await expect(log).not.toContainText('%')
  await expect.poll(() => parts).toBe(3)
  await editor.fill('第二句')
  await editor.press('Enter')
  await editor.fill('新草稿')
  await expect(log.locator('article').filter({ hasText: '第二句' }).getByLabel('已发送')).toBeVisible()
  expect(sent).toEqual(['第一句', '第二句'])
  await button('取消上传 route.pdf').click()
  await expect(log).toContainText('已取消上传')
  await button('重试').click()
  await expect.poll(() => parts).toBe(4)
  expect(ids[3]).toBe(ids[1])
  release()
  await expect.poll(() => sent.length).toBe(5)
  await expect(log.locator('[aria-label="发送中"],.send-error')).toHaveCount(0)
  await expect(log.getByText('等待确认')).toHaveCount(0)
  // Confirmed rows within a minute share one check mark.
  await expect(log.getByLabel('已发送').first()).toBeVisible()
  await expect(log.locator('article')).toHaveCount(5)
  await expect(log.locator('article').first()).toContainText('第一句')
  await expect(log.locator('article').nth(1)).toContainText('第二句')
  await expect(log.locator('.upload-ring')).toHaveCount(0)
  await expect(editor).toHaveValue('新草稿')
  expect(sent.sort()).toEqual(['第一句', '第二句', 'che.jpg', 'route.pdf', 'clip.mp4'].sort())
})
