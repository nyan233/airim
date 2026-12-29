import { randomBytes } from 'node:crypto'
import { expect, test, type Page } from '@playwright/test'

async function choose(page: Page, button = '更换头像') {
  const data = await page.evaluate(() => {
    const canvas = document.createElement('canvas')
    canvas.width = 600
    canvas.height = 200
    const ctx = canvas.getContext('2d')!
    for (const [i, color] of ['red', 'lime', 'blue'].entries()) {
      ctx.fillStyle = color
      ctx.fillRect(i * 200, 0, 200, 200)
    }
    return canvas.toDataURL().split(',')[1]
  })
  const chooser = page.waitForEvent('filechooser')
  await page.getByRole('button', { name: button }).click()
  await (await chooser).setFiles({ name: '横图.png', mimeType: 'image/png', buffer: Buffer.from(data, 'base64') })
  const preview = page.getByLabel(/新头像预览/)
  await expect(preview).toBeVisible()
  return preview
}

test('头像只保存方框内的像素，重置与取消不改变资料', async ({ page }) => {
  await page.goto('/?demo=1')
  const profile = page.getByRole('button', { name: '我的资料' })
  const original = await profile.locator('img').getAttribute('src')
  await profile.click()
  const preview = await choose(page)
  const center = () => preview.evaluate((canvas: HTMLCanvasElement) =>
    Array.from(canvas.getContext('2d')!.getImageData(512, 512, 1, 1).data))
  expect(await center()).toEqual([0, 255, 0, 255])
  const zoom = page.getByRole('slider', { name: '缩放头像' })
  await zoom.press('End')
  await expect(zoom).toHaveValue('4')
  await page.getByRole('button', { name: '重置' }).click()
  await expect(zoom).toHaveValue('1')
  await page.keyboard.press('Escape')
  await expect(profile.locator('img')).toHaveAttribute('src', original!)
  await choose(page)
  await preview.hover()
  await page.mouse.wheel(0, -400)
  await expect(zoom).toHaveValue('2')
  const box = (await preview.boundingBox())!
  expect(box.width).toBe(box.height)
  await page.mouse.down()
  await page.mouse.move(box.x + box.width * 2, box.y - 50, { steps: 8 })
  await page.mouse.up()
  expect(await center()).toEqual([255, 0, 0, 255])
  await page.getByRole('button', { name: '保存头像' }).click()
  await expect(profile.locator('img')).toHaveAttribute('src', /^blob:/)
  const saved = page.locator('.edit-avatar img')
  expect(await saved.evaluate(async (img: HTMLImageElement) => {
    await img.decode()
    const ctx = document.createElement('canvas').getContext('2d')!
    // Sample the stored PNG directly. Downscaling 1024 pixels to one can
    // change a channel by one due to the browser's interpolation rounding.
    ctx.canvas.width = ctx.canvas.height = 1024
    ctx.drawImage(img, 0, 0)
    return [img.naturalWidth, img.naturalHeight, ...[16, 512, 1007].map(x => Array.from(ctx.getImageData(x, 512, 1, 1).data))]
  })).toEqual([1024, 1024, ...Array(3).fill([255, 0, 0, 255])])
  await page.keyboard.press('Escape')
  await expect(page.locator('.author img').first()).toHaveCSS('width', '44px')
  await expect(page.locator('.chat-item img').first()).toHaveCSS('width', '54px')
})

test.describe('手机头像', () => {
  test.use({ hasTouch: true, viewport: { width: 320, height: 640 } })

  test('坏图片可以重选，双指缩放后保存和取消仍可见', async ({ page }) => {
    await page.goto('/?demo=1')
    await page.getByRole('button', { name: '设置', exact: true }).tap()
    await page.getByRole('button', { name: '个人资料' }).tap()
    await page.locator('.account-page input[type=file]').setInputFiles({
      name: '损坏.png', mimeType: 'image/png', buffer: Buffer.from('bad data'),
    })
    await expect(page.getByRole('alert')).toContainText('无法读取')
    const save = page.getByRole('button', { name: '保存头像' })
    await expect(save).toBeDisabled()
    const canvas = await choose(page, '换一张')
    const { x, y, width } = (await canvas.boundingBox())!
    const touch = await page.context().newCDPSession(page)
    const points = (d: number) => [-d, d].map((dx) => ({ x: x + width / 2 + dx, y: y + width / 2 }))
    await touch.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: points(35) })
    await touch.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: points(90) })
    await touch.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] })
    await expect.poll(async () => Number(await page.getByRole('slider').inputValue())).toBeGreaterThan(2)
    await expect(save).toBeInViewport({ ratio: 1 })
    await expect(canvas).toBeInViewport({ ratio: 1 })
    await page.getByRole('button', { name: '取消' }).tap()
    await expect(page.locator('.edit-avatar')).toBeVisible()
  })
})

test('头像加密上传，资料写入失败重试时复用已完成的文件', async ({ page, baseURL }) => {
  const token = randomBytes(32).toString('hex')
  const now = Math.floor(Date.now() / 1000)
  const avatar = baseURL + '/portrait.jpg'
  const ids: string[] = []
  let puts = 0
  let size = 0
  let sets = 0
  await page.routeWebSocket('**/mqtt', () => {})
  await page.route('**/portrait.jpg', (route) => route.fulfill({ path: 'src/demo/me.jpg' }))
  await page.route('**/part?*', async (route) => {
    const request = route.request()
    expect(request.method()).toBe('PUT')
    expect(request.headers().im_session_id).toBeUndefined()
    const encrypted = request.postDataBuffer()!
    expect(encrypted.length).toBe(size + Math.ceil(size / (192 * 1024 - 16)) * 16)
    expect(encrypted.subarray(1, 4).toString()).not.toBe('PNG')
    puts++
    await route.fulfill({ headers: { ETag: '"avatar-etag"' } })
  })
  await page.route('**/api/**', async (route) => {
    const request = route.request()
    const path = new URL(request.url()).pathname
    const body = request.postDataJSON()
    if (path === '/api/user/Login') return route.fulfill({ json: {
      profile: { id: 1, name: '头像测试' }, session_token: token, expires_at: now + 3600,
      device_id: 'd_' + randomBytes(16).toString('hex'), device_key: randomBytes(32).toString('base64url'),
      mqtt_topic: 'test', mqtt_url: baseURL!.replace('http:', 'ws:') + '/mqtt',
    } })
    if (path === '/api/user/ApplyAvatarUpload') {
      expect(request.headers().im_session_id === token).toBe(true)
      expect(body.media_type).toBe('image/png')
      ids.push(body.request_id)
      size = body.size
      const grant = { avatar_file_id: 'photo', upload_id: 'upload', upload_deadline: now + 600 }
      if (puts) return route.fulfill({ json: grant })
      return route.fulfill({ json: {
        ...grant, expires_at: now + 60, plaintext_chunk_size: 192 * 1024 - 16,
        aes_key: randomBytes(32).toString('base64'), nonce_prefix: randomBytes(8).toString('base64'),
        context_id: randomBytes(16).toString('base64'),
        upload_url: baseURL + '/part?X-Amz-Signature=test&X-Amz-Algorithm=AWS4-HMAC-SHA256&uploadId=upload&partNumber=1',
      } })
    }
    if (path === '/api/media/CompleteUpload') {
      expect(body.resource_id).toBe('photo')
      expect(body.upload_id).toBe('upload')
      if (!sets) expect(body.etags).toEqual(['"avatar-etag"'])
      return route.fulfill({ json: { asset: { resource_id: 'photo', ready: true } } })
    }
    if (path === '/api/user/SetAvatar') {
      expect(body).toEqual({ avatar_file_id: 'photo' })
      // The first response belongs to a different account and must be ignored.
      return route.fulfill({ json: { profile: {
        id: ++sets === 1 ? 2 : 1, name: '头像测试', avatar_url: avatar, avatar_file_id: 'photo',
      } } })
    }
    return route.fulfill({ json: {} })
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('avatar_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(16).toString('hex'))
  await page.getByRole('button', { name: '登录' }).click()
  const profile = page.getByRole('button', { name: '我的资料' })
  await profile.click()
  await choose(page)
  await page.getByRole('slider').press('End')
  const save = page.getByRole('button', { name: '保存头像' })
  await save.click()
  await expect(page.locator('.account-page [role=alert]')).toContainText('无法确认')
  await expect(profile.locator('img')).not.toHaveAttribute('src', avatar)
  await expect(page.getByRole('slider')).toHaveValue('4')
  await save.click()
  await expect(profile.locator('img')).toHaveAttribute('src', avatar)
  expect(puts).toBe(1)
  expect(ids).toHaveLength(2)
  expect(ids[0]).toBeTruthy()
  expect(ids[1]).toBe(ids[0])
})
