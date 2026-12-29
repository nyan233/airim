import { expect, test } from '@playwright/test'

test('私聊和群聊离线撤回按序补齐，空闲时跳过历史，断页后从已应用的位置重试', async ({ page }) => {
  let round = 0
  const checks: Array<[number, string, number]> = []
  const pulls: number[] = []
  const summary = (seq: number) => ({
    latest_msg_id: 2,
    latest_revocation_seq: round >= 3 ? seq : 0,
    own_read: {},
  })
  await page.route('**/api/message/**', async (route) => {
    const req = route.request()
    const body = req.postDataJSON()
    const method = req.url().split('/').pop()
    switch (method) {
      case 'ListConversations':
        round++
        return route.fulfill({ json: { conversations: [{ peer_id: 12, ...summary(2) }] } })
      case 'ListGroupConversations':
        return route.fulfill({ json: { conversations: [{ group_id: 'g', ...summary(1) }] } })
      case 'Sync':
        pulls.push(round)
        return route.fulfill({
          json: {
            cursor: 2,
            messages:
              body.after === 0
                ? [1, 2].map((msg_id) => ({
                    msg_id,
                    sender_id: 12,
                    kind: 1,
                    sent_at_ms: 1,
                    content: { text: { text: '原文' } },
                  }))
                : [],
          },
        })
      case 'ConfirmSync':
        return route.fulfill({ json: { synced_through: body.synced_through } })
      case 'GetReadState':
        return route.fulfill({ json: { own: {} } })
      case 'CheckStatus': {
        expect(body.msg_ids).toBeUndefined()
        const after = body.after_revocation_seq
        checks.push([round, body.group_id || String(body.peer_id), after])
        const seq = round === 3 && after === 1 ? 3 : after + 1
        return route.fulfill({
          json: { messages: [{ msg_id: 2 - after, revocation_seq: seq, revoked_at_ms: 42 }] },
        })
      }
      default:
        throw new Error('unexpected call ' + method)
    }
  })
  await page.goto('/')
  const result = await page.evaluate(async () => {
    const path = '/src/core/core.ts'
    const { Core } = (await import(path)) as typeof import('../src/core/core')
    const core = new Core('test-sync')
    const failures: string[] = []
    core.onError = (e) => failures.push(String(e))
    const snapshots = []
    for (let i = 0; i < 5; i++) {
      await core.sync()
      snapshots.push(
        core.state.conversations.map((chat) => ({
          position: String(chat.revocationSeq),
          cursor: String(chat.cursor),
          content: chat.messages.map((m) => !!m.content),
          revoked: chat.messages.map((m) => !!m.revokedAtMs),
        })),
      )
    }
    await core.close()
    return { failures, snapshots }
  })
  expect(pulls).toEqual([1, 1, 1, 1])
  expect(checks).toEqual([
    [3, '12', 0],
    [3, '12', 1],
    [3, 'g', 0],
    [4, '12', 1],
  ])
  expect(result.failures).toEqual(['Error: 撤回记录不连续'])
  const original = { position: '0', cursor: '2', content: [true, true], revoked: [false, false] }
  const partial = { position: '1', cursor: '2', content: [true, false], revoked: [false, true] }
  const complete = { position: '2', cursor: '2', content: [false, false], revoked: [true, true] }
  expect(result.snapshots).toEqual([
    [original, original],
    [original, original],
    [partial, partial],
    [complete, partial],
    [complete, partial],
  ])
})

test('服务升级中断后从第二批继续，补上期间的撤回，刷新时直接使用撤回占位', async ({ page }) => {
  let round = 0
  const checks: Array<[number, number]> = []
  const initialPulls: number[] = []
  const history = Array.from({ length: 101 }, (_, i) => ({
    msg_id: i + 1,
    content: { text: { text: '原文' } },
  }))
  const recalled = (msg_id: number) => ({ msg_id, revoked_at_ms: 42 })
  await page.route('**/api/message/**', async (route) => {
    const req = route.request()
    const body = req.postDataJSON()
    switch (req.url().split('/').pop()) {
      case 'ListConversations': {
        round++
        const head = round === 1 ? undefined : round === 2 ? 0 : 1
        return route.fulfill({
          json: { conversations: [{ peer_id: 12, latest_msg_id: 101, latest_revocation_seq: head }] },
        })
      }
      case 'Sync': {
        if (body.after === 0) initialPulls.push(round)
        const cursor = Math.min(body.after + body.limit, history.length)
        const messages = history.slice(body.after, cursor).map((row) =>
          round > 1 && [1, 101].includes(row.msg_id) ? recalled(row.msg_id) : row,
        )
        return route.fulfill({ json: { cursor, messages, has_more: cursor < history.length } })
      }
      case 'ConfirmSync':
        return route.fulfill({ json: { synced_through: body.synced_through } })
      case 'CheckStatus': {
        if (body.after_revocation_seq === 0) {
          checks.push([round, 0])
          return route.fulfill({ json: { messages: [{ ...recalled(1), revocation_seq: 1 }] } })
        }
        const ids: number[] = body.msg_ids
        checks.push([round, ids[0]])
        if (round === 2 && ids[0] === 101) return route.abort()
        const messages = ids.map((msg_id) => (msg_id === 101 ? recalled(msg_id) : { msg_id }))
        return route.fulfill({ json: { messages } })
      }
      default:
        return route.fulfill({ json: {} })
    }
  })
  const run = (n: number) =>
    page.evaluate(async (n) => {
      const path = '/src/core/core.ts'
      const { Core } = (await import(path)) as typeof import('../src/core/core')
      const core = new Core('test-upgrade')
      const errors: string[] = []
      core.onError = (e) => errors.push(String(e))
      const results = []
      for (let i = 0; i < n; i++) {
        await core.sync()
        const chat = core.state.conversations[0]
        const ids = chat.messages.filter((m) => m.revokedAtMs && !m.content).map((m) => Number(m.msgId))
        results.push([String(chat.revocationSeq), Number(chat.revocationCheckNextId), ids])
      }
      await core.close()
      return { errors, results }
    }, n)
  await page.goto('/')
  const complete = ['1', 0, [1, 101]]
  const upgraded = await run(4)
  expect(upgraded.errors).toHaveLength(1)
  expect(upgraded.results).toEqual([['undefined', 0, []], ['0', 101, []], complete, complete])
  await page.reload()
  expect(await run(2)).toEqual({ errors: [], results: [complete, complete] })
  expect(initialPulls).toEqual([1, 5])
  expect(checks).toEqual([[2, 1], [2, 101], [3, 101], [3, 0]])
})
