import { readFile } from 'node:fs/promises'
import { expect, test } from '@playwright/test'

test.beforeEach(async ({ page }) => {
  await page.goto('/?demo=1')
})

test('保留草稿、处理输入法组词，发送后按正文定位', async ({ page }) => {
  const input = page.getByRole('textbox', { name: '输入消息' })
  await input.fill('山顶集合')
  await input.dispatchEvent('keydown', { key: 'Enter', isComposing: true })
  await expect(input).toHaveValue('山顶集合')
  await input.press('Shift+Enter')
  await input.pressSequentially('08:30')
  await page.locator('.chat-item').filter({ hasText: '林夏' }).first().click()
  await expect(input).toHaveValue('')
  await expect(page.locator('.chat-item').first()).toContainText('[草稿]')
  await expect(page.locator('.badge')).toHaveText('4')
  await page.locator('.chat-item').first().click()
  await expect(input).toHaveValue('山顶集合\n08:30')
  await input.press('Enter')
  await expect(input).toHaveValue('')
  await expect(page.locator('.feed').getByText('山顶集合', { exact: false })).toHaveCount(1)
  await page.keyboard.press('Control+k')
  await expect(page.getByLabel('全局搜索')).toBeFocused()
  await page.keyboard.insertText('Figma')
  await page.keyboard.press('Enter')
  await expect(page.locator('.topic')).toContainText('AirIM 设计组')
  await expect(page.locator('.highlight')).toContainText('Figma')
})

test('收藏、引用与撤回同步更新，消息内容不残留', async ({ page }) => {
  const input = page.getByRole('textbox', { name: '输入消息' })
  await input.fill('改到西门集合')
  await input.press('Enter')
  const mine = page.locator('.text-msg').filter({ hasText: '改到西门集合' })
  await mine.click({ button: 'right' })
  await page.locator('.message-menu').getByText('收藏').click()
  await page.getByRole('button', { name: '我的收藏' }).click()
  await page.getByRole('dialog').getByText('改到西门集合').click()
  await mine.click({ button: 'right' })
  await page.getByRole('button', { name: '回复', exact: true }).click()
  await input.fill('带好相机')
  await input.press('Enter')
  await expect(page.locator('.quote')).toContainText('改到西门集合')
  await mine.click({ button: 'right' })
  await page.getByRole('button', { name: '撤回' }).click()
  await expect(page.locator('.quote')).toHaveText('原消息已撤回')
  await expect(mine).toHaveCount(0)
  await page.getByRole('button', { name: '我的收藏' }).click()
  await expect(page.getByRole('dialog')).not.toContainText('改到西门集合')
})

test('图片预览、文件下载、附件草稿与会话隔离', async ({ page }) => {
  const photo = page.getByRole('button', { name: '预览 山间花海.jpg' })
  await expect(photo.getByRole('img')).toBeVisible()
  const bounds = await photo.boundingBox()
  expect(bounds!.width).toBeCloseTo((await photo.getByRole('img').boundingBox())!.width, 0)
  await photo.click()
  await expect(page.getByRole('dialog').getByRole('img')).toBeVisible()
  await page.keyboard.press('Escape')
  const download = page.waitForEvent('download')
  await page.getByRole('link', { name: /周末徒步路线/ }).click()
  expect((await download).suggestedFilename()).toBe('周末徒步路线.pdf')
  await page
    .locator('input[type=file]')
    .last()
    .setInputFiles({
      name: '出行清单.txt',
      mimeType: 'text/plain',
      buffer: Buffer.from('水杯'),
    })
  await page.locator('.chat-item').nth(1).click()
  await expect(page.locator('.files')).toHaveCount(0)
  await page.locator('.chat-item').first().click()
  await expect(page.locator('.pending-file')).toContainText('出行清单.txt')
  await page.getByRole('button', { name: '发送', exact: true }).click()
  await expect(page.locator('.mine .document')).toContainText('出行清单.txt')
  await expect(page.locator('.pending-file')).toHaveCount(0)
})

test('竖图没有额外气泡，预览和右键菜单都可查看、保存原图', async ({ page }) => {
  const png = await page.locator('.index').screenshot()
  const name = '竖屏截图.png'
  await page.locator('input[type=file][accept]').setInputFiles({ name, mimeType: 'image/png', buffer: png })
  await page.getByRole('button', { name: '发送', exact: true }).click()
  const photo = page.getByRole('button', { name: '预览 ' + name })
  const image = photo.getByRole('img')
  await expect(image).toBeVisible()
  expect(await photo.boundingBox()).toEqual(await image.boundingBox())
  expect(await image.evaluate((img: HTMLImageElement) => {
    const r = img.getBoundingClientRect()
    return r.height > r.width && Math.abs(r.width / r.height - img.naturalWidth / img.naturalHeight) < 0.01
  })).toBeTruthy()
  await expect(page.locator('.mine').filter({ has: photo }).locator('.bubble')).toHaveCount(0)
  await expect(page.getByText('另存为')).toHaveCount(0)
  await photo.click()
  const dialog = page.getByRole('dialog')
  await dialog.getByText('查看原图').click()
  await expect(dialog.locator('.full-image.original')).toBeVisible()
  await dialog.getByText('适应窗口').click()
  const save = async () => {
    const download = page.waitForEvent('download')
    await page.getByText('另存为', { exact: true }).click()
    const saved = await download
    expect(saved.suggestedFilename()).toBe(name)
    expect(await readFile(await saved.path())).toEqual(png)
  }
  await save()
  await page.keyboard.press('Escape')
  await photo.click({ button: 'right' })
  await page.getByText('查看原图', { exact: true }).click()
  await expect(dialog.locator('.full-image.original')).toBeVisible()
  await dialog.getByRole('button', { name: '关闭' }).click()
  await photo.click({ button: 'right' })
  await save()
  await expect(page.locator('.message-menu')).toHaveCount(0)
  await photo.click({ button: 'right' })
  await page.getByText('撤回', { exact: true }).click()
  await expect(photo).toHaveCount(0)
})

test.describe('图片触控操作', () => {
  test.use({ hasTouch: true, viewport: { width: 320, height: 640 } })

  test('长按松手后菜单保持可见，滚动中断长按不弹出', async ({ page }) => {
    await page.locator('.chat-item').first().tap()
    const photo = page.getByRole('button', { name: '预览 山间花海.jpg' })
    await photo.scrollIntoViewIfNeeded()
    const box = (await photo.boundingBox())!
    const input = await page.context().newCDPSession(page)
    const press = () => input.send('Input.dispatchTouchEvent', {
      type: 'touchStart',
      touchPoints: [{ x: box.x + 30, y: box.y + 40 }],
    })
    const menu = page.locator('.message-menu')
    await press()
    await input.send('Input.dispatchTouchEvent', { type: 'touchCancel', touchPoints: [] })
    await page.waitForTimeout(530)
    await expect(menu).toHaveCount(0)
    await press()
    await expect(menu).toBeInViewport({ ratio: 1 })
    await input.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] })
    await expect(page.getByRole('dialog')).toHaveCount(0)
    await menu.getByText('查看原图').tap()
    await expect(page.locator('.full-image.original')).toBeVisible()
    await expect(page.getByText('另存为')).toBeInViewport({ ratio: 1 })
  })
})

test('创建群聊、修改置顶、切换深色模式并搜索聊天记录', async ({ page }) => {
  await page.getByRole('button', { name: '发起聊天' }).click()
  await page.getByRole('dialog').getByText('林夏').click()
  await page.getByRole('dialog').getByText('陈澈').click()
  await page.getByRole('textbox', { name: '群聊名称' }).fill('跑步小队')
  await page.getByRole('button', { name: /创建群聊/ }).click()
  await expect(page.locator('.topic')).toHaveText('跑步小队')
  await page.getByRole('button', { name: '聊天详情' }).click()
  await expect(page.locator('.member-grid button')).toHaveCount(3)
  await page.getByRole('switch', { name: '置顶聊天' }).click()
  await expect(page.locator('.chat-item').first()).toContainText('跑步小队')
  await page.getByRole('button', { name: '关闭侧边栏' }).click()
  await page.getByRole('button', { name: '深色模式' }).click()
  await expect(page.locator('main')).toHaveClass(/dark/)
  await page.locator('.chat-item').filter({ hasText: '周末出逃' }).click()
  await page.getByRole('button', { name: '查找聊天记录' }).click()
  await page.getByLabel('查找当前会话').fill('徒步路线')
  await page.locator('.search-hit').click()
  await expect(page.locator('.highlight')).toContainText('周末徒步路线')
})

for (const [width, height] of [
  [320, 640],
  [390, 844],
]) {
  test('窄屏 ' + width + ' 下打开默认会话、保留草稿和返回', async ({ page }) => {
    await page.setViewportSize({ width, height })
    await page.reload()
    const logo = page.locator('.index .brand img')
    await expect(logo).toBeVisible()
    await expect(logo).toHaveJSProperty('complete', true)
    expect(await logo.evaluate((el: HTMLImageElement) => el.naturalWidth)).toBeGreaterThan(0)
    await expect(page.locator('.conversation')).toHaveCount(0)
    await page.locator('.chat-item').first().click()
    const input = page.getByRole('textbox', { name: '输入消息' })
    await expect(page.locator('.message').last()).toBeInViewport({ ratio: 0.95 })
    await input.fill('带好雨衣')
    await input.press('Enter')
    await expect(input).toHaveValue('带好雨衣\n')
    await page.goBack()
    await expect(page.locator('.chat-item').first()).toContainText('[草稿]')
    await page.locator('.chat-item').first().click()
    await expect(input).toHaveValue('带好雨衣\n')
    await page.getByRole('button', { name: '发送', exact: true }).click()
    await expect(page.locator('.message').last()).toContainText('带好雨衣')
    await expect(page.locator('.message').last()).toBeInViewport({ ratio: 0.95 })
    expect(await page.locator('.feed').evaluate((el) => el.scrollWidth === el.clientWidth)).toBeTruthy()
  })
}
