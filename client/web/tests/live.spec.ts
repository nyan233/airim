import { randomBytes } from 'node:crypto'
import { readFile } from 'node:fs/promises'
import { expect, test, type Page, type Locator } from '@playwright/test'

// Opt-in only. Registers two new users on the explicitly selected test server.
test('Web 双端登录、好友申请、私聊与群聊实时收发、断线恢复', async ({ browser, request, baseURL }) => {
  test.skip(process.env.AIRIM_WEB_LIVE !== '1', '需要独立联调服务及两个未使用的邀请码')
  test.setTimeout(120000)
  const codes = process.env.AIRIM_TEST_INVITATION_CODES?.split(',') ?? []
  if (codes.length < 2) throw new Error('需要两枚测试邀请码')
  const clients = await Promise.all(
    [0, 1].map(async (i) => {
      const account = 'web_' + randomBytes(7).toString('hex')
      const password = randomBytes(16).toString('hex')
      const result = await request.post('/api/user/Register', {
        data: {
          account,
          password,
          name: account,
          device_instance_id: 'seed_' + account,
          invitation_code: codes[i],
        },
      })
      const data = await result.json()
      if (!data.session_token) throw new Error('测试注册失败 ' + data.status?.source + ' ' + data.status?.code)
      await request.post('/api/user/Logout', { headers: { IM_SESSION_ID: data.session_token }, data: {} })
      const ctx = await browser.newContext({ baseURL, viewport: { width: 1366, height: 768 } })
      const page = await ctx.newPage()
      page.setDefaultTimeout(11500)
      await page.goto('/')
      const login = async () => {
        await page.getByLabel('账号', { exact: true }).fill(account)
        await page.getByLabel('密码', { exact: true }).fill(password)
        await page.getByRole('button', { name: '登录', exact: true }).click()
        await expect(page.locator('.connection')).toContainText('实时连接已建立', { timeout: 17000 })
      }
      return { ctx, page, account, login }
    }),
  )
  const [a, b] = clients
  const button = (p: Page, name: string) => p.getByRole('button', { name, exact: true })
  const chat = (p: Page, name: string) => p.locator('.chat-item').filter({ hasText: name })
  const send = async (p: Page, value: string) => {
    await p.getByLabel('输入消息').fill(value)
    await p.getByLabel('输入消息').press('Enter')
    await expect(p.locator('.mine .text-msg').filter({ hasText: value })).toHaveCount(1)
  }
  const received = async (p: Page, text: string) => {
    await expect(p.locator('.message:not(.mine) .text-msg').filter({ hasText: text })).toHaveCount(1, {
      timeout: 11000,
    })
  }
  const logout = async (p: Page) => {
    await button(p, '设置').click()
    p.once('dialog', dialog => dialog.accept())
    await button(p, '退出登录').click()
    await expect(button(p, '登录')).toBeVisible()
  }
  const checkDownload = async (p: Page, control: Locator, name: string, original: Buffer) => {
    const ready = p.waitForEvent('download')
    await control.click()
    const result = await ready
    expect(result.suggestedFilename()).toBe(name)
    expect((await readFile(await result.path())).equals(original)).toBe(true)
  }
  const transfer = async (sender: Page, receiver: Page, scope: string) => {
    const image = await sender.locator('.brand').screenshot()
    const png = scope + '图片.png'
    const file = randomBytes((6 << 20) + 37)
    const name = scope + '附件.bin'
    await sender
      .locator('input[type=file][accept]')
      .setInputFiles({ name: png, mimeType: 'image/png', buffer: image })
    await button(sender, '发送').click()
    await button(receiver, '预览 ' + png).click()
    await expect(receiver.locator('.full-image')).toBeVisible()
    await checkDownload(receiver, receiver.getByRole('link', { name: '另存为' }), png, image)
    await button(receiver, '关闭').click()
    const chunks: number[] = []
    const signedPart = (url: URL) => url.searchParams.has('uploadId') && url.searchParams.has('partNumber')
    if (scope === '私聊') {
      await receiver.context().route(signedPart, async (route) => {
        if (route.request().method() !== 'PUT') return route.continue()
        const index = Number(new URL(route.request().url()).searchParams.get('partNumber'))
        chunks.push(index)
        if (chunks.length === 2) await route.abort('failed')
        else await route.continue()
      })
    }
    await receiver
      .locator('input[type=file]:not([accept])')
      .setInputFiles({ name, mimeType: 'application/octet-stream', buffer: file })
    await button(receiver, '发送').click()
    if (scope === '私聊') {
      await expect(receiver.locator('.upload-error')).toBeVisible()
      await button(receiver, '重试').click()
    }
    await checkDownload(sender, button(sender, '下载 ' + name), name, file)
    if (scope === '私聊') {
      await receiver.context().unroute(signedPart)
      expect(chunks).toEqual([1, 2, 2])
      await button(receiver, '预览 ' + png).click()
      await button(sender, '预览 ' + png).click({ button: 'right' })
      await button(sender, '撤回').click()
      await expect(receiver.locator('.full-image')).toHaveCount(0)
      await expect(button(receiver, '预览 ' + png)).toHaveCount(0)
    }
    return { name, file, png, image }
  }
  try {
    await test.step('登录和建立 MQTT 订阅', async () => {
      await Promise.all([a.login(), b.login()])
      const sealed = await a.page.evaluate(
        () =>
          new Promise<boolean>((resolve, reject) => {
            const db = indexedDB.open('airim-web')
            db.onerror = () => reject(db.error)
            db.onsuccess = () => {
              const r = db.result.transaction('session').objectStore('session').get('current')
              r.onsuccess = () =>
                resolve(
                  r.result?.data instanceof ArrayBuffer &&
                    r.result?.key?.extractable === false &&
                    !localStorage.length,
                )
              r.onerror = () => reject(r.error)
              db.result.close()
            }
          }),
      )
      expect(sealed).toBe(true)
      let loginRequests = 0
      a.page.on('request', (r) => {
        if (r.url().endsWith('/api/user/Login')) loginRequests++
      })
      await a.page.reload()
      await expect(a.page.locator('.connection')).toContainText('实时连接已建立', { timeout: 17000 })
      expect(loginRequests).toBe(0)
    })
    await test.step('在两个标签页间转移同一设备的连接', async () => {
      const second = await a.ctx.newPage()
      await second.goto('/')
      await button(second, '在此页继续').click({ timeout: 8000 })
      await expect(second.locator('.connection')).toContainText('实时连接已建立', { timeout: 17000 })
      await expect(button(a.page, '登录')).toBeVisible()
      await a.page.reload()
      await button(a.page, '在此页继续').click()
      await expect(a.page.locator('.connection')).toContainText('实时连接已建立', { timeout: 17000 })
      await second.close()
    })
    await test.step('搜索、申请、接受并刷新双方通讯录', async () => {
      await button(a.page, '添加朋友').click()
      await a.page.getByLabel('按名字搜索用户').fill(b.account)
      await button(a.page, '搜索').click()
      await button(a.page, '申请添加').click()
      await expect(a.page.getByText('已申请')).toBeVisible()
      await button(a.page, '关闭').click()
      await button(b.page, '通讯录').click()
      await expect(b.page.locator('.manage-friends .unread')).toHaveText('1')
      await b.page.locator('.manage-friends').click()
      await button(b.page, '同意').click()
      await expect(b.page.locator('.friend-row')).toHaveCount(0)
      await button(b.page, '关闭').click()
      await button(a.page, '通讯录').click()
      await chat(a.page, b.account).click()
      await button(a.page, '发消息').click()
      await chat(b.page, a.account).click()
      await button(b.page, '发消息').click()
    })
    await test.step('私聊双向收发与撤回', async () => {
      const read = b.page.waitForResponse('**/api/message/MarkRead')
      await send(a.page, '私聊 A → B')
      await received(b.page, '私聊 A → B')
      // Fresh accounts do not opt in to sharing read receipts.
      const state = await (await read).json()
      expect(Number(state.own?.read_through)).toBeGreaterThan(0)
      await expect(a.page.locator('.mine [aria-label="已读"]')).toHaveCount(0)
      await send(b.page, '私聊 B → A')
      await received(a.page, '私聊 B → A')
      await b.page.locator('.mine .text-msg').last().click({ button: 'right' })
      await button(b.page, '撤回').click()
      await expect(a.page.locator('.notice')).toContainText('撤回了')
    })
    await test.step('私聊图片、分块文件、中断续传与撤回', async () => {
      await a.page
        .locator('input[type=file]:not([accept])')
        .setInputFiles({ name: '空.dat', mimeType: 'application/octet-stream', buffer: Buffer.alloc(0) })
      await expect(a.page.getByRole('status')).toContainText('无法发送空文件')
      await expect(a.page.locator('.pending-file')).toHaveCount(0)
      await transfer(a.page, b.page, '私聊')
    })
    await test.step('建群并从双方发送', async () => {
      await a.page.locator('.new-button').click()
      await button(a.page, '发起群聊').click()
      await a.page.locator('.choice').filter({ hasText: b.account }).click()
      await a.page.getByLabel('群聊名称').fill('山野测试群')
      a.page.once('dialog', (dialog) => dialog.accept())
      await a.page.getByRole('button', { name: /创建群聊/ }).click()
      await expect(a.page.locator('.topic')).toHaveText('山野测试群')
      await chat(b.page, '山野测试群').click()
      await button(b.page, '查看会话信息').click()
      await expect(b.page.locator('.row.person').filter({ hasText: a.account })).toBeVisible()
      await button(b.page, '关闭侧边栏').click()
      await send(a.page, '群消息 A → B')
      await received(b.page, '群消息 A → B')
      await send(b.page, '群消息 B → A')
      await received(a.page, '群消息 B → A')
    })
    await test.step('群聊图片和文件，刷新后重新下载', async () => {
      const { name, file, png } = await transfer(b.page, a.page, '群聊')
      await b.ctx.route('**/api/user/GetMyProfile', (route) => route.abort('failed'), { times: 1 })
      await b.page.reload()
      await expect(button(b.page, '重试')).toBeVisible({ timeout: 12000 })
      await expect(b.page.locator('.chat-item')).toHaveCount(0)
      await button(b.page, '重试').click()
      await expect(b.page.locator('.connection')).toContainText('实时连接已建立', { timeout: 17000 })
      await chat(b.page, '山野测试群').click()
      await expect(button(b.page, '预览 ' + png)).toBeVisible()
      await checkDownload(b.page, button(b.page, '下载 ' + name), name, file)
    })
    await test.step('离线发送的队列重放及重新登录补拉', async () => {
      await a.ctx.setOffline(true)
      const failed = a.page.waitForEvent('requestfailed', (r) => r.url().endsWith('/api/message/Send'))
      await send(a.page, '网络恢复后只发一次')
      await failed
      await expect(a.page.locator('.delivery').last()).toContainText('等待确认')
      await a.page.close()
      await a.ctx.setOffline(false)
      a.page = await a.ctx.newPage()
      a.page.setDefaultTimeout(11500)
      await a.page.goto('/')
      await expect(a.page.locator('.connection')).toContainText('实时连接已建立', { timeout: 17000 })
      await chat(a.page, '山野测试群').click()
      await received(b.page, '网络恢复后只发一次')
      await logout(b.page)
      await send(a.page, '离线期间的群消息')
      await b.page.setViewportSize({ width: 390, height: 844 })
      await b.login()
      await chat(b.page, '山野测试群').click()
      await received(b.page, '离线期间的群消息')
      await received(b.page, '网络恢复后只发一次')
      await expect(button(b.page, '预览 群聊图片.png')).toBeVisible()
      await expect(button(b.page, '下载 群聊附件.bin')).toBeVisible()
      await b.page.getByLabel('输入消息').fill('窄屏回复 👋')
      await button(b.page, '发送').click()
      await received(a.page, '窄屏回复 👋')
      await button(b.page, '返回会话列表').click()
      await a.ctx.setOffline(true)
      await logout(a.page)
      await a.ctx.setOffline(false)
      await logout(b.page)
      await a.page.reload()
      await expect(button(a.page, '登录')).toBeVisible()
      await b.page.reload()
      await expect(button(b.page, '登录')).toBeVisible()
    })
  } finally {
    await Promise.all(clients.map((c) => c.ctx.close()))
  }
})
