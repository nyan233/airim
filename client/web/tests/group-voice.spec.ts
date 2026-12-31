import { randomBytes } from 'node:crypto'
import { expect, test, type Page } from '@playwright/test'

const group_id = 'g_' + '1'.repeat(32)
const bridge = process.env.AIRIM_TEST_VOICE_BRIDGE
type Session = import('../src/core/session').LiveSession
declare global {
  interface Window {
    voiceSession: Session
  }
}

async function open(page: Page, id: number, full: boolean | 'preview' = false) {
  const room = {
    group_id,
    name: '周末骑行群',
    member_count: 68,
    revision: 1,
    can_send: true,
    self: { user_id: id, role: id === 1 ? 1 : 2, joined_revision: 1 },
  }
  await page.route('**/api/**', async (route) => {
    const req = route.request()
    const reply = (json: object) => route.fulfill({ json })
    const method = req.url().split('/').pop()!
    if (req.url().includes('/api/call/')) {
      if (full === 'preview') {
        if (method === 'LeaveGroupVoice') return reply({})
        expect(['GetGroupVoice', 'RemindGroupVoice']).toContain(method)
        return reply({
          capacity: 50,
          can_remind: true,
          can_speak: true,
          room: {
            group_id,
            group_name: room.name,
            call_id: 'preview',
            initiator_id: 5,
            connected_at_ms: Date.now() - 192000,
            members: ['林夏', '周野', '小满', '陈澈', '沈言', '阿布'].map((name, i) => ({
              name,
              user_id: i + 1,
              identity: 'voice' + i,
              connected: true,
              mic: i === 0 || i === 3,
            })),
          },
        })
      }
      if (full) {
        expect(method).toBe('GetGroupVoice')
        return reply({
          capacity: 50,
          room: { group_id, call_id: 'full', members: Array.from({ length: 50 }, (_, i) => ({ user_id: i + 5 })) },
        })
      }
      expect(req.headers().im_session_id).toBeTruthy()
      const res = await page.request.post(bridge + '/' + method, {
        data: req.postDataJSON(),
        headers: { 'Test-Actor': String(id) },
      })
      return route.fulfill({ response: res })
    }
    switch (method) {
      case 'LookupMembers': {
        const body = req.postDataJSON()
        const ids: number[] = (body.user_ids ?? body.userIds).map(Number)
        const photos = ['xia', 'zhou', 'ke', 'che', 'me', 'bai']
        return reply({
          members: ids.map((n) => ({
            user_id: n,
            name: n === 61 ? '晓彤' : '骑友' + n,
            card: n === 61 ? '小桐' : '',
            is_bot: n === 62,
            avatar_url: n <= 6 ? '/src/demo/' + photos[n - 1] + '.jpg' : '',
          })),
        })
      }
      case 'Login':
        return reply({
          session_token: randomBytes(32).toString('hex'),
          expires_at: Math.floor(Date.now() / 1000) + 3600,
          profile: { id, name: '骑友' + id },
          device_id: 'd_' + randomBytes(16).toString('hex'),
          device_key: randomBytes(32).toString('base64url'),
          mqtt_topic: 'test',
          mqtt_url: 'ws://127.0.0.1:1/mqtt',
        })
      case 'ListMyGroups':
        return reply({ groups: [room] })
      case 'ListGroupConversations':
        return reply({ conversations: [{ group_id, joined_revision: 1, first_visible_msg_id: 1, own_read: {} }] })
      case 'GetConversationPreferences':
        return reply({ preferences: {} })
      case 'Get':
        return reply({ group: room })
    }
    return reply({})
  })
  await page.goto('/')
  if (full === 'preview') {
    // Render the production app with a deterministic roster, without a media server.
    // The LiveKit suite below exercises the real join and transport.
    await page.evaluate(async () => {
      const path = '/src/core/session.ts'
      const { LiveSession } = (await import(path)) as typeof import('../src/core/session')
      const open = LiveSession.open
      LiveSession.open = async (...args) => {
        const session = await open(...args)
        if (session) {
          window.voiceSession = session
          const v = session.voice
          v.join = async (gid) => {
            v.state.active = await v.preview(gid)
            v.state.connected = true
            v.state.speakers = new Set(['voice0'])
          }
        }
        return session
      }
    })
  }
  await page.getByLabel('账号', { exact: true }).fill('rider' + id)
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(12).toString('hex'))
  await page.getByRole('button', { name: '登录', exact: true }).click()
  await page.getByText('周末骑行群', { exact: true }).first().click()
}
async function preview(page: Page) {
  await open(page, 5, 'preview')
  await expect(page.locator('.previews img')).toHaveCount(3)
  await page.locator('.voice-bar').getByRole('button', { name: '静音加入' }).click()
  const admission = page.getByRole('dialog')
  await expect(admission.locator('.roster .voice-face')).toHaveCount(5)
  await admission.getByRole('button', { name: '查看全部 6 人' }).click()
  await expect(admission.locator('.roster .voice-face')).toHaveCount(6)
  await admission.getByRole('button', { name: '静音加入' }).click()
  await expect(page.locator('.grid .member')).toHaveCount(6)
}

test('群语音宫格、说话人、多人列表和收起恢复', async ({ page }) => {
  await preview(page)
  const button = (name: string) => page.getByRole('button', { name, exact: true })
  await expect(page.locator('.member.speaking')).toContainText('林夏')
  await expect(page.locator('.talking')).toHaveText('林夏 正在说话')
  await expect(page.locator('.members')).toContainText('沈言（我）')
  await expect(page.locator('.member img')).toHaveCount(6)
  await page.locator('.member img').evaluateAll(async (images) => {
    await Promise.all(images.map((i) => (i as HTMLImageElement).decode()))
  })
  const snapshots = process.env.AIRIM_VOICE_PREVIEW
  if (snapshots) await page.locator('.voice-window').screenshot({ path: snapshots + '/web.png' })
  await page.evaluate(() => {
    const s = window.voiceSession.voice.state
    const room = s.active!.room!
    const members = Array.from(
      { length: 50 },
      (_, i) =>
        room.members[i] || {
          ...room.members[1],
          userId: BigInt(i + 1),
          name: '骑友' + (i + 1),
          identity: 'voice' + i,
        },
    )
    s.active = { ...s.active!, room: { ...room, members }, canEnd: true, canSpeak: false }
    s.blocked = true
  })
  await page.setViewportSize({ width: 320, height: 560 })
  await expect(page.locator('.rows .member')).toHaveCount(50)
  await expect(button('开麦')).toBeDisabled()
  await expect(button('点击播放声音')).toBeInViewport()
  await expect(button('离开')).toBeInViewport()
  await expect(button('结束所有人的通话')).toBeInViewport()
  await page.locator('.rows .member').last().scrollIntoViewIfNeeded()
  await expect(page.locator('.rows .member').last()).toBeInViewport()
  if (snapshots) await page.screenshot({ path: snapshots + '/web-list.png' })
  await button('切换到宫格').click()
  await expect(page.locator('.grid .member')).toHaveCount(50)
  await button('收起').click()
  await expect(button('离开群语音')).toBeVisible()
  await expect(page.locator('.voice-bar')).toHaveCount(0)
  await button('返回通话').click()
  await expect(page.locator('.grid .member')).toHaveCount(50)
  await button('结束所有人的通话').click()
  await expect(page.getByText(/当前 50 位成员/)).toBeVisible()
  await button('取消').click()
  await expect(button('离开')).toBeVisible()
  await button('离开').click()
  await expect(page.locator('dialog')).toHaveCount(0)
})

test('提醒只列出不在场的群内好友，按姓名和群名片筛选并保留提交状态', async ({ page }) => {
  await preview(page)
  await page.evaluate(() => {
    const people = window.voiceSession.state.people
    for (const n of [1, 61, 62, 63]) people[String(n)] = { name: '骑友' + n, friend: true }
  })
  const dialog = page.getByRole('dialog', { name: '提醒群友' })
  await page.locator('.controls').getByText('提醒').click()
  await expect(dialog.locator('.friend')).toHaveCount(2)
  await dialog.getByRole('searchbox').fill('晓彤')
  await expect(dialog.locator('.friend')).toHaveCount(1)
  await expect(dialog.locator('.friend')).toContainText('小桐')
  await dialog.getByRole('button', { name: '提醒', exact: true }).click()
  await expect(dialog.getByText('已提交 1/3')).toBeVisible()
  await dialog.getByText('完成').click()
  await page.locator('.controls').getByText('提醒').click()
  await dialog.getByRole('searchbox').fill('小桐')
  await expect(dialog.getByRole('button', { name: '已提交' })).toBeDisabled()
  await page.keyboard.press('Escape')
  await expect(dialog).toHaveCount(0)
  await expect(page.locator('.voice-window')).toBeVisible()
})

test('满员时禁止加入，群聊输入仍然可用', async ({ page }) => {
  await open(page, 1, true)
  await expect(page.locator('.voice-bar')).toContainText('50/50')
  await expect(page.getByRole('button', { name: '已满', exact: true })).toBeDisabled()
  await expect(page.getByLabel('输入消息', { exact: true })).toBeVisible()
})

test('其他设备忽略后收起提醒，旧请求不会恢复它', async ({ page }) => {
  await page.goto('/')
  const status = await page.evaluate(async (groupId) => {
    const path = '/src/core/groupVoice.ts'
    const { GroupVoiceClient } = (await import(path)) as typeof import('../src/core/groupVoice')
    let until = Date.now() + 30000
    const core = {
      rpc: async () => ({ room: { groupId, members: [] }, reminderUntilMs: BigInt(until) }),
    } as unknown as import('../src/core/core').Core
    let resolve!: (ids: string[]) => void
    const pending = new Promise<string[]>((done) => (resolve = done))
    let delay = false
    const voice = new GroupVoiceClient(
      core,
      () => true,
      () => (delay ? pending : Promise.resolve([])),
    )
    const refresh = async () => {
      core.onGroupVoice!(groupId)
      await new Promise((done) => setTimeout(done, 0))
    }
    await refresh()
    const shown = !!voice.state.invitation
    delay = true
    await refresh()
    until = 0
    await refresh()
    resolve([])
    await new Promise((done) => setTimeout(done, 0))
    const cleared = !voice.state.invitation
    await voice.close()
    return { shown, cleared }
  }, group_id)
  expect(status).toEqual({ shown: true, cleared: true })
})

test.use({
  ignoreHTTPSErrors: true,
  launchOptions: {
    args: ['--allow-loopback-in-peer-connection', '--mute-audio', '--use-fake-device-for-media-stream'],
  },
})

test.describe('LiveKit', () => {
  test.skip(!bridge, 'run via go test -tags=integration with AIRIM_TEST_LIVEKIT')

  test('two AirIM sessions join muted, publish, receive audio, minimize and end', async ({
    page,
    browser,
    baseURL,
  }) => {
    test.setTimeout(80000)
    const second = await browser.newContext({ baseURL, ignoreHTTPSErrors: true })
    const peer = await second.newPage()
    try {
      // Headless Chromium has no platform microphone. Supply a distinct
      // Web Audio tone only at the getUserMedia boundary, after consent.
      for (const p of [page, peer])
        await p.addInitScript(
          (frequency) => {
            navigator.mediaDevices.getUserMedia = async (options) => {
              if (!options?.audio || options.video) throw new Error('expected microphone only')
              document.documentElement.dataset.captured = 'true'
              const ac = new AudioContext()
              const source = ac.createOscillator()
              const dest = ac.createMediaStreamDestination()
              source.frequency.value = frequency
              source.connect(dest)
              source.start()
              await ac.resume()
              return dest.stream
            }
          },
          p === page ? 640 : 960,
        )
      const button = (p: Page, name: string) => p.getByRole('button', { name, exact: true })
      const enter = async (p: Page, name: string) => {
        await p.locator('.voice-bar').getByRole('button', { name }).click()
        await p.locator('dialog').getByRole('button', { name }).click()
        await expect(button(p, '开麦')).toBeEnabled({ timeout: 20000 })
        await expect(p.locator('html')).not.toHaveAttribute('data-captured', 'true')
      }
      await open(page, 1)
      await enter(page, '发起群语音')
      await open(peer, 2)
      await enter(peer, '静音加入')
      for (const p of [page, peer]) await button(p, '开麦').click()
      for (const p of [page, peer]) {
        await expect(p.locator('html')).toHaveAttribute('data-captured', 'true')
        await expect(button(p, '静音')).toBeVisible({ timeout: 9000 })
        await expect
          .poll(
            () =>
              p.evaluate(() =>
                [...document.querySelectorAll('audio')].some(
                  (a) =>
                    a.srcObject instanceof MediaStream &&
                    a.srcObject.getAudioTracks().some((t) => t.readyState === 'live' && !t.muted),
                ),
              ),
            { timeout: 10000 },
          )
          .toBe(true)
        await expect(p.locator('dialog .member')).toHaveCount(2, { timeout: 8000 })
        const heard = await p.evaluate(
          async (hz) => {
            const el = [...document.querySelectorAll('audio')].find((a) => a.srcObject instanceof MediaStream)!
            const ac = new AudioContext()
            await ac.resume()
            const analyser = ac.createAnalyser()
            const input = ac.createMediaStreamSource(el.srcObject as MediaStream)
            input.connect(analyser)
            const bins = new Float32Array(analyser.frequencyBinCount)
            try {
              for (let i = 0; i < 50; i++) {
                await new Promise((resolve) => setTimeout(resolve, 100))
                analyser.getFloatFrequencyData(bins)
                const peak = Math.max(...bins)
                if (peak > -65 && Math.abs((bins.indexOf(peak) * ac.sampleRate) / analyser.fftSize - hz) < 45)
                  return true
              }
              return false
            } finally {
              await ac.close()
            }
          },
          p === page ? 960 : 640,
        )
        expect(heard).toBe(true)
        await expect(p.locator('.gv-status')).toContainText(/\d+:\d+/, { timeout: 10000 })
      }
      await button(page, '静音').click()
      await expect(button(page, '开麦')).toBeEnabled()
      await button(page, '收起').click()
      await button(page, '返回通话').click()
      await expect(button(page, '结束所有人的通话')).toHaveCount(0)
      await button(peer, '结束所有人的通话').click()
      await button(peer, '确认结束').click()
      for (const p of [page, peer]) {
        await expect(p.locator('dialog')).toHaveCount(0, { timeout: 10000 })
        await expect(p.locator('audio')).toHaveCount(0)
        await expect(p.locator('.voice-bar')).toContainText('上次群语音', { timeout: 10000 })
      }
    } finally {
      await peer.unrouteAll({ behavior: 'wait' })
      await page.unrouteAll({ behavior: 'wait' })
      await second.close()
    }
  })
})
