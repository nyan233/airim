import { randomBytes } from 'node:crypto'
import { expect, test } from '@playwright/test'

test('在线私聊和群聊直接收正文，断线后的撤回按游标恢复', async ({ page, request }) => {
  test.skip(process.env.AIRIM_TEST_PUSH !== '1', '需要独立联调服务及两个未使用的邀请码')
  const codes = process.env.AIRIM_TEST_INVITATION_CODES?.split(',') ?? []
  if (codes.length !== 2) throw new Error('需要两枚测试邀请码')
  const call = async (method: string, data: object, token?: string) => {
    const response = await request.post('/api/' + method, {
      headers: token ? { IM_SESSION_ID: token } : {},
      data,
    })
    const result = await response.json()
    if (!response.ok() || result.status?.code) throw new Error(method + ' ' + result.status?.code)
    return result
  }
  const register = async (invitation_code: string) => {
    const account = 'push_' + randomBytes(7).toString('hex')
    const password = randomBytes(16).toString('hex')
    const auth = await call('user/Register', {
      account,
      password,
      invitation_code,
      device_instance_id: 'seed_' + account,
      name: account,
    })
    return { account, password, id: auth.profile.id, token: auth.session_token }
  }
  const [a, b] = await Promise.all(codes.map(register))
  const apply = await call('contact/Apply', { contact_id: b.id, request_id: 'push-contact' }, a.token)
  await call('contact/Respond', {
    peer_id: a.id,
    application_version: apply.contact.application_version,
    accept: true,
  }, b.token)
  const { group } = await call('group/Create', { name: '推送测试', request_id: 'push-room' }, a.token)
  const room = { group_id: group.group_id }
  await call('group/AddMember', { ...room, user_id: b.id }, a.token)
  await call('user/Logout', {}, b.token)
  await page.goto('/')
  const ready = page.waitForResponse('**/api/message/ListGroupConversations')
  await page.evaluate(async ({ account, password }) => {
    const path = '/src/core/core.ts'
    const { Core } = (await import(path)) as typeof import('../src/core/core')
    const core = new Core('delivery-test')
    await core.login(account, password)
    Object.assign(window, { testCore: core })
    core.start()
  }, { account: b.account, password: b.password })
  await ready
  const fetches: string[] = []
  page.on('request', (r) => {
    if (/\/message\/(Sync|BatchSync|ConfirmSync|CheckStatus|GetReadState)$/.test(r.url()))
      fetches.push(r.url().split('/').pop()!)
  })
  const targets = [{ peer_id: b.id }, room]
  for (const target of targets) {
    for (let i = 1; i <= 3; i++) {
      await call('message/Send', {
        ...target,
        kind: 1,
        client_msg_id: 'delivery-' + i,
        content: { text: { text: '推送' + i } },
      }, a.token)
    }
  }
  const snapshot = () =>
    page.evaluate(() => {
      const core = (window as unknown as { testCore: import('../src/core/core').Core }).testCore
      return core.state.conversations.map((chat) => [
        Number(chat.cursor),
        Number(chat.revocationSeq),
        ...chat.messages.map((m) =>
          m.content?.body.case === 'text' ? m.content.body.value.text : m.revokedAtMs ? '撤回' : '?',
        ),
      ])
    })
  const received = [3, 0, '推送1', '推送2', '推送3']
  await expect.poll(snapshot, { timeout: 10000 }).toEqual([received, received])
  expect(fetches).toEqual([])
  // Stop the connection, then resume the very same snapshot via HTTP.
  await page.evaluate(async () => {
    const w = window as unknown as { testCore: import('../src/core/core').Core }
    await w.testCore.close()
  })
  for (const target of targets) await call('message/Revoke', { ...target, msg_id: 1 }, a.token)
  await page.evaluate(async () => {
    const w = window as unknown as { testCore: import('../src/core/core').Core }
    const path = '/src/core/core.ts'
    const { Core } = (await import(path)) as typeof import('../src/core/core')
    const next = new Core('reconnect')
    Object.assign(next.state, w.testCore.state)
    w.testCore = next
    await next.sync()
    await next.close()
  })
  const recovered = [3, 1, '撤回', '推送2', '推送3']
  expect(await snapshot()).toEqual([recovered, recovered])
  expect(fetches.filter((m) => m === 'CheckStatus')).toHaveLength(2)
  expect(fetches).not.toContain('Sync')
})
