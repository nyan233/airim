import { randomBytes } from 'node:crypto'
import { expect, test } from '@playwright/test'

test('群详情修改历史上限，输入 @ 区分同名成员，发送使用结构化节点', async ({ page }) => {
  const room = {
    group_id: 'g_test',
    name: '周末骑行群',
    member_count: 3,
    self: { user_id: 1, role: 3, card: '顾远', joined_revision: 1, version: 1 },
    can_send: true,
    new_member_history_limit: 100,
    profile_version: 1,
    revision: 1,
  }
  const members = [3406, 1208].map((user_id) => ({ user_id, card: '林夏', role: 1, version: 1 }))
  let sent = 0
  await page.route('**/api/**', async (route) => {
    const req = route.request(),
      body = req.postDataJSON()
    const reply = (json: object) => route.fulfill({ json })
    switch (req.url().split('/').pop()) {
      case 'Login':
        return reply({
          session_token: randomBytes(32).toString('hex'),
          expires_at: Math.floor(Date.now() / 1000) + 3600,
          profile: { id: 1, name: '顾远' },
          device_id: 'd_' + randomBytes(16).toString('hex'),
          device_key: randomBytes(32).toString('base64url'),
          mqtt_topic: 'test',
          mqtt_url: 'ws://127.0.0.1:1/mqtt',
        })
      case 'ListMyGroups':
        return reply({ groups: [room] })
      case 'ListGroupConversations':
        return reply({
          conversations: [
            {
              group_id: 'g_test',
              joined_revision: 1,
              first_visible_msg_id: 1,
              own_read: {},
              latest_revocation_seq: 0,
            },
          ],
        })
      case 'GetConversationPreferences':
        return reply({ preferences: {} })
      case 'Get':
        return reply({ group: room })
      case 'SearchMembers':
        return reply({ members })
      case 'Update':
        expect(body.expected_version).toBe(1)
        expect(body.new_member_history_limit).toBe(0)
        room.new_member_history_limit = 0
        return reply({ group: room })
      case 'Send':
        expect(body.kind).toBe(2)
        expect(
          body.content.rich_text.nodes
            .filter((n: { mention_user_id: number }) => n.mention_user_id)
            .map((n: { mention_user_id: number }) => n.mention_user_id),
        ).toEqual([3406])
        sent++
        return reply({ message: { ...body, msg_id: 1, sender_id: 1, sent_at_ms: Date.now() } })
    }
    return reply({})
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(12).toString('hex'))
  await page.getByRole('button', { name: '登录', exact: true }).click()
  await page.getByText('周末骑行群', { exact: true }).first().click()
  await page.getByLabel('聊天详情', { exact: true }).click()
  await page.getByText('新成员可见历史消息', { exact: false }).first().click()
  await page.getByLabel('入群前最多可查看（条）').fill('0')
  await page.getByRole('button', { name: '保存', exact: true }).click()
  await expect(page.locator('.room .setting').first()).toContainText('0 条')
  await page.getByLabel('关闭侧边栏', { exact: true }).click()
  await expect(page.getByRole('button', { name: '提及成员' })).toHaveCount(0)
  const box = page.getByLabel('输入消息', { exact: true })
  await box.pressSequentially('a@b.cn')
  await expect(page.getByRole('listbox')).toHaveCount(0)
  await box.fill('明早 @林')
  await page.getByRole('option').filter({ hasText: '3406' }).click()
  await box.pressSequentially('hello')
  await box.press('Enter')
  await expect.poll(() => sent).toBe(1)
})

test('跳到屏幕外的提及只上报实际显示的区间，普通成员无管理操作', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 })
  const room = {
    group_id: 'g_read',
    name: '骑行测试群',
    member_count: 3,
    self: {
      user_id: 1,
      role: 1,
      card: '顾远',
      joined_revision: 5,
      version: 5,
      first_visible_msg_id: 21,
      joined_after_msg_id: 23,
    },
    can_send: true,
    new_member_history_limit: 3,
    profile_version: 1,
    revision: 5,
  }
  const read = new Set<number>()
  const own = () => ({ read_through: 23, extra: [...read].map((id) => ({ first: id, last: id })) })
  await page.route('**/api/**', async (route) => {
    const req = route.request(),
      body = req.postDataJSON()
    const reply = (json: object) => route.fulfill({ json })
    switch (req.url().split('/').pop()) {
      case 'Login':
        return reply({
          session_token: randomBytes(32).toString('hex'),
          expires_at: Math.floor(Date.now() / 1000) + 3600,
          profile: { id: 1, name: '顾远' },
          device_id: 'd_' + randomBytes(16).toString('hex'),
          device_key: randomBytes(32).toString('base64url'),
          mqtt_topic: 'test',
          mqtt_url: 'ws://127.0.0.1:1/mqtt',
        })
      case 'ListMyGroups':
        return reply({ groups: [room] })
      case 'ListGroupConversations':
        return reply({
          conversations: [
            {
              group_id: room.group_id,
              joined_revision: 5,
              first_visible_msg_id: 21,
              joined_after_msg_id: 23,
              latest_msg_id: 120,
              own_read: own(),
            },
          ],
        })
      case 'GetConversationPreferences':
        return reply({ preferences: {} })
      case 'Get':
        return reply({ group: room })
      case 'GetProfile':
        return reply({ profile: { id: 2, name: '车友' } })
      case 'Sync': {
        expect(body.after).toBeGreaterThanOrEqual(20)
        const messages = Array.from({ length: Math.min(50, 120 - body.after) }, (_, i) => {
          const msg_id = body.after + i + 1
          const mention = msg_id === 22 || msg_id === 25
          return {
            msg_id,
            sender_id: 2,
            sent_at_ms: Date.now(),
            kind: mention ? 2 : 1,
            content: mention
              ? {
                  rich_text: {
                    mention_revision: msg_id === 22 ? 2 : 5,
                    nodes: [{ text: '@顾远', mention_user_id: 1 }],
                  },
                }
              : { text: { text: '骑行记录 ' + msg_id } },
          }
        })
        return reply({
          messages,
          cursor: body.after + messages.length,
          has_more: body.after + messages.length < 120,
        })
      }
      case 'ConfirmSync':
        return reply({ synced_through: body.synced_through })
      case 'MarkRead':
        expect(body.read_through ?? 0).toBe(0)
        for (const range of body.ranges) for (let i = range.first; i <= range.last; i++) read.add(i)
        return reply({ own: own() })
    }
    return reply({})
  })
  await page.goto('/')
  await page.getByLabel('账号', { exact: true }).fill('web_test')
  await page.getByLabel('密码', { exact: true }).fill(randomBytes(12).toString('hex'))
  await page.getByRole('button', { name: '登录', exact: true }).click()
  await page.getByText('[有人 @ 我]').first().click()
  const jump = page.getByRole('button', { name: '1 条 @ 我' })
  await expect(jump).toBeVisible()
  await expect.poll(() => read.has(120)).toBeTruthy()
  expect(read.has(25)).toBe(false)
  await jump.click()
  await expect.poll(() => read.has(25)).toBeTruthy()
  expect(read.has(70)).toBe(false)
  await expect(jump).toHaveCount(0)
  await page.getByLabel('聊天详情', { exact: true }).click()
  await expect(page.getByText('我的群名片')).toBeVisible()
  await expect(page.getByText('全员禁言')).toHaveCount(0)
})
