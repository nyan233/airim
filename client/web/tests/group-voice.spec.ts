import { randomBytes } from 'node:crypto'
import { expect, test, type Page } from '@playwright/test'

const group_id = 'g_' + '1'.repeat(32)
const bridge = process.env.AIRIM_TEST_VOICE_BRIDGE
async function open(page: Page, id: number, full = false) {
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
  await page.getByLabel('账号', { exact: true }).fill('rider' + id)
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(12).toString('hex'))
  await page.getByRole('button', { name: '登录', exact: true }).click()
  await page.getByText('周末骑行群', { exact: true }).first().click()
}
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
    const voice = new GroupVoiceClient(core, () => true, () => (delay ? pending : Promise.resolve([])))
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
