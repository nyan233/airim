import { expect, test } from '@playwright/test'
import { randomBytes } from 'node:crypto'

test('关闭资料再回来可以继续编辑或放弃，草稿不会显示给别人', async ({ page }) => {
  await page.goto('/?demo=1')
  const button = (name: string) => page.getByRole('button', { name, exact: true })
  await button('我的资料').click()
  await button('编辑').click()
  await page.getByLabel('昵称').fill('只是草稿')
  await page.goBack()
  await expect(page.locator('.identity-card')).not.toContainText('只是草稿')
  await page.goBack()
  await button('我的资料').click()
  await button('继续编辑').click()
  await expect(page.getByLabel('昵称')).toHaveValue('只是草稿')
  await page.goBack()
  await button('放弃修改').click()
  await button('编辑').click()
  await expect(page.getByLabel('昵称')).toHaveValue('沈言')
})

test('从群详情看资料后一次后退返回原面板，收窄窗口保留草稿', async ({ page }) => {
  await page.goto('/?demo=1')
  await page.locator('.chat-item').first().click()
  await page.getByLabel('输入消息').fill('保留在原群')
  await page.getByLabel('聊天详情').click()
  await page.locator('.member-grid').getByText('林夏').click()
  await expect(page.locator('.peer-panel')).toBeVisible()
  await page.setViewportSize({ width: 1120, height: 760 })
  await expect(page.locator('.conversation')).not.toBeVisible()
  await page.setViewportSize({ width: 390, height: 844 })
  await expect(page.locator('.identity-line')).toContainText('林夏')
  await page.goBack()
  await expect(page.locator('.member-grid')).toBeVisible()
  await page.goBack()
  await expect(page.getByLabel('输入消息')).toHaveValue('保留在原群')
})

test('正式登录路径使用独立背景文件，回执丢失后重读资料，二维码按需签发', async ({ page, baseURL }) => {
  const now = Math.floor(Date.now() / 1000)
  const profile = { id: 11, name: '测试用户', background: undefined as undefined | {file_id:string;preview_url:string} }
  let size = 0, uploads = 0, updates = 0, issues = 0
  await page.routeWebSocket('**/mqtt', () => {})
  await page.route('**/preview.jpg', route => route.fulfill({path:'src/demo/forest.jpg'}))
  await page.route('**/crop?*', async route => {
    const req = route.request()
    expect(req.headers().im_session_id).toBeUndefined()
    expect(req.postDataBuffer()?.length).toBe(size + Math.ceil(size/(192*1024-16))*16)
    uploads++
    return route.fulfill({headers:{ETag:'"ok"'}})
  })
  await page.route('**/api/**', async route => {
    const req = route.request(), body = req.postDataJSON()
    const send = (json: object) => route.fulfill({json})
    switch(req.url().split('/').pop()) {
      case 'Login': return send({
        profile, session_token: randomBytes(32).toString('hex'), expires_at: now + 3600,
        device_id: 'd_' + randomBytes(16).toString('hex'), device_key: randomBytes(32).toString('base64url'),
        mqtt_topic: 'test', mqtt_url: baseURL!.replace('http:','ws:') + '/mqtt',
      })
      case 'GetMyProfile': return send({profile})
      case 'PreUpload':
        expect(body.purpose).toBe('profile_background')
        expect(body.media_type).toBe('image/png')
        size=body.size
        return send({
          upload_id:'test', expires_at:now+60, upload_deadline:now+900,
          asset:{resource_id:'cover1', size, mode:1, chunk_size:192*1024-16, purpose:body.purpose},
          aes_key:randomBytes(32).toString('base64'),
          encryption:{version:1, plaintext_chunk_size:192*1024-16,nonce_prefix:randomBytes(8).toString('base64'),context_id:randomBytes(16).toString('base64')},
          parts:[{number:1, size:size+Math.ceil(size/(192*1024-16))*16,
            upload_url:baseURL+'/crop?X-Amz-Signature=mock&X-Amz-Algorithm=AWS4-HMAC-SHA256&uploadId=test&partNumber=1'}],
        })
      case 'CompleteUpload': return send({asset:{resource_id:'cover1',ready:true}})
      case 'UpdateProfile':
        expect(body).toEqual({background:{file_id:'cover1'}})
        updates++
        profile.background={file_id:'cover1',preview_url:baseURL+'/preview.jpg'}
        return route.abort()
      case 'IssueContactQR':
        issues++
        return send({code:{version:1,user_id:11,purpose:'airim.contact',issuer:'test',generated_at:now,expires_at:now+3600,proof:randomBytes(32).toString('base64')}})
    }
    return send({})
  })
  await page.goto('/')
  const button = (name:string)=>page.getByRole('button',{name,exact:true})
  await page.getByLabel('账号',{exact:true}).fill('profile_test')
  await page.getByLabel('密码',{exact:true}).fill(randomBytes(16).toString('hex'))
  await button('登录').click()
  await button('我的资料').click()
  await button('更换背景').click()
  await page.locator('.account-page input[type=file]').setInputFiles('src/demo/forest.jpg')
  await button('保存并展示').click()
  await expect(page.locator('.identity-card .profile-banner img')).toHaveAttribute('src',baseURL+'/preview.jpg')
  expect([uploads,updates,issues]).toEqual([1,1,0])
  await page.locator('.account-page').getByText('我的二维码').click()
  await expect(page.getByRole('img',{ name:'我的二维码' })).toHaveAttribute('src',/^data:image\/png/)
  expect(issues).toBe(1)
})

test('窄屏逐层返回，头像始终位于完整横幅下方', async ({ page }) => {
  await page.setViewportSize({width:390,height:844})
  await page.goto('/?demo=1')
  await page.locator('.chat-item').filter({hasText:'原图发你啦'}).click()
  const draft = page.getByLabel('输入消息')
  await draft.fill('未发草稿')
  await page.getByLabel('查看会话信息').click()
  await expect(page.locator('dialog')).toHaveCount(0)
  const banner = await page.locator('.profile-banner').boundingBox()
  const avatar = await page.locator('.identity-line img').boundingBox()
  expect(avatar!.y - (banner!.y + banner!.height)).toBeCloseTo(16)
  await page.getByText('设置备注').click()
  await page.getByLabel('备注名').fill('设计组小林')
  await page.getByRole('button',{name:'保存',exact:true}).click()
  await expect(page.locator('.identity-line')).toContainText('设计组小林')
  await page.goBack()
  await expect(draft).toHaveValue('未发草稿')
  await expect(page.locator('.topic')).toHaveText('设计组小林')
  await page.goForward()
  await expect(page.locator('.identity-line')).toContainText('林夏')
})

test('个人背景选择、裁剪和重置与头像互不影响', async ({page}) => {
  await page.goto('/?demo=1')
  const mine = page.getByRole('button',{name:'我的资料',exact:true})
  const avatar = await mine.locator('img').getAttribute('src')
  await mine.click()
  const change = page.getByRole('button',{name:'更换背景'})
  await change.click()
  await page.getByLabel('海蓝').click()
  await page.getByText('气泡').click()
  await page.getByText('保存并展示').click()
  const cover = page.locator('.identity-card .profile-banner')
  await expect(cover).toHaveAttribute('data-pattern','bubbles')
  await change.click()
  await page.locator('.account-page input[type=file]').setInputFiles('src/demo/forest.jpg')
  const canvas = page.getByLabel(/背景预览/)
  await expect(canvas).toHaveAttribute('width','1500')
  await expect(canvas).toHaveAttribute('height','600')
  await page.getByRole('slider').press('End')
  await page.getByText('保存并展示').click()
  await expect(cover.locator('img')).toHaveAttribute('src',/^blob:/)
  await change.click()
  await page.getByText('恢复默认').click()
  await page.getByText('保存并展示').click()
  await expect(cover).toHaveAttribute('data-palette','default')
  await expect(mine.locator('img')).toHaveAttribute('src',avatar!)
})
