import { Kind, type Entry } from '../generated/message/api_pb'
import type { ConversationState } from '../generated/client/runtime_pb'
import type { Chat, Person } from '../chat'
import { read } from '../core/messages'

function clean(s = '') {
  return s.replace(/[\s\u0000-\u001f\u007f-\u009f\u202a-\u202e\u2066-\u2069]+/gu, ' ').trim()
}

function limit(s: string, n: number) {
  if (s.length <= n) return s
  const segments = typeof Intl.Segmenter === 'function'
    ? new Intl.Segmenter('zh', { granularity: 'grapheme' }).segment(s)
    : s
  let total = 0
  let result = ''
  let previous = ''
  for (const item of segments) {
    if (++total > n) return previous + '…'
    previous = result
    result += typeof item === 'string' ? item : item.segment
  }
  return result
}

export function summary(entry: Entry, filename?: string) {
  const value = entry.content?.body
  const media = value?.case === 'media' ? value.value : undefined
  switch (entry.kind) {
    case Kind.IMAGE:
    case Kind.VIDEO:
    case Kind.AUDIO: {
      const label = entry.kind === Kind.IMAGE ? '[图片]' : entry.kind === Kind.VIDEO ? '[视频]' : '[语音]'
      return clean(label + ' ' + (media?.caption || ''))
    }
    case Kind.FILE: {
      const name = clean(media?.filename || filename)
      const base = name.split(/[\\/]/).at(-1)?.trim()
      return !base || base === '.' || base === '..' || /:\/\//.test(name) ? '[文件]' : '[文件] ' + base
    }
    case Kind.CONTACT_CARD: return '[名片]'
    case Kind.CALL: return '[通话]'
    case Kind.LINK: return (value?.case === 'link' && clean(value.value.title)) || '[链接]'
    case Kind.ENCRYPTED: return ''
    default:
      if (value?.case === 'text') return clean(value.value.text) || '[消息]'
      if (value?.case === 'richText')
        return clean(value.value.nodes.map((n) => n.text).join('')) || '[消息]'
      return '[消息]'
  }
}

export function preview(
  data: ConversationState, owner: bigint, chat: Chat, people: Record<string, Person>,
  arrivals?: Map<bigint, string>,
) {
  // Core.merge maintains a single entry per msg_id in ascending order.
  let latest: Entry | undefined
  let arrival: Entry | undefined
  let count = 0
  for (const m of data.messages) {
    if (m.senderId === owner || m.revokedAtMs || m.msgId <= (chat.localRead ?? 0n) ||
        read(data.ownRead, m.msgId)) continue
    count++
    if (m.kind === Kind.ENCRYPTED || m.content?.body.case === 'encrypted') continue
    latest = m
    if (arrivals?.has(m.msgId)) arrival = m
  }
  if (!latest || (arrivals && !arrival)) return
  const name = clean(chat.name === '用户 ' + chat.id ? '' : chat.name) || 'AirIM'
  const suffix = count > 1 ? '（' + count + ' 条未读）' : ''
  const sender = people[String(latest.senderId)]?.name
  const prefix = data.groupId && sender && sender !== '用户 ' + latest.senderId ? clean(sender) + '：' : ''
  const filename = latest.kind === Kind.FILE
    ? chat.messages.find((m) => m.remoteId === latest.msgId)?.attachment?.name
    : undefined
  return {
    title: limit(name, 80 - suffix.length) + suffix,
    body: limit(prefix + summary(latest, filename === '文件' ? undefined : filename), 180),
    icon: !data.groupId && people[chat.id]?.avatar || undefined,
    arrival: arrival?.msgId,
    eventId: arrival && arrivals?.get(arrival.msgId),
  }
}
