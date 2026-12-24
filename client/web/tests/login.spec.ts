import { randomBytes } from 'node:crypto'
import { expect, test } from '@playwright/test'
import { ErrorCode as UserError } from '../src/generated/user/api_pb'
import { ErrorCode as GatewayError } from '../src/generated/infra/gateway/api_pb'

test('正式入口经 Web 核心登录，失败后清空密码且不显示演示会话', async ({ page, context }) => {
  const failures = [
    { source: 'user', code: UserError.USER_UNAUTHENTICATED, hint: '账号或密码不正确' },
    { source: 'gateway', code: GatewayError.GATEWAY_RATE_LIMITED, hint: '操作频繁' },
    { source: 'gateway', code: GatewayError.GATEWAY_RATE_LIMITED, hint: '请在 17 秒后重试', http: 429 },
  ]
  let attempt = 0
  // Only the HTTP boundary is substituted.
  await context.route('**/api/user/Login', async (route) => {
    const { source, code, http } = failures[attempt++]
    await route.fulfill({
      status: http ?? 200,
      headers: http ? { 'Retry-After': '17' } : {},
      json: { status: { source, code, message: 'rejected' } },
    })
  })
  await page.goto('/')
  const account = page.getByLabel('账号', { exact: true })
  const password = page.getByLabel('密码', { exact: true })
  await account.fill('web_test')
  for (const { hint } of failures) {
    await password.fill(randomBytes(16).toString('hex'))
    await page.getByRole('button', { name: '登录', exact: true }).click()
    await expect(page.getByRole('alert')).toContainText(hint, { timeout: 10000 })
    await expect(password).toHaveValue('')
    await expect(account).toHaveValue('web_test')
    await expect(page.locator('.chat-item')).toHaveCount(0)
  }
  expect(attempt).toBe(failures.length)
})

test('本地会话损坏后清除旧记录并允许重新登录', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByLabel('账号', { exact: true })).toBeVisible()
  await page.evaluate(async () => {
    await new Promise<void>((resolve, reject) => {
      const request = indexedDB.open('airim-web')
      request.onerror = () => reject(request.error)
      request.onsuccess = () => {
        const db = request.result
        const tx = db.transaction('session', 'readwrite')
        tx.objectStore('session').put({ id: 'broken', data: new ArrayBuffer(0) }, 'current')
        tx.oncomplete = () => resolve()
        tx.onabort = () => reject(tx.error)
        db.close()
      }
    })
  })
  await page.reload()
  await expect(page.getByRole('alert')).toContainText('登录已失效')
  await expect(page.getByLabel('密码', { exact: true })).toBeVisible()
  await page.reload()
  await expect(page.getByLabel('账号', { exact: true })).toBeVisible()
  await expect(page.getByRole('alert')).toHaveCount(0)
})
