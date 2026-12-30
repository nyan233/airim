import { mentioned, richParts } from './mentions'
import { message, release, type Chat, type Message } from '../chat'
import type { ConversationState, PendingSend } from '../generated/client/runtime_pb'
import { Kind, type Entry, type ReadState } from '../generated/message/api_pb'

const clock = new Intl.DateTimeFormat('zh-CN', { hour: '2-digit', minute: '2-digit', hour12: false })
export function timeLabel(ms: number) {
  const date = new Date(ms)
  if (date.toDateString() === new Date().toDateString()) return clock.format(date)
  return date.getMonth() + 1 + '月' + date.getDate() + '日'
}
export function body(entry: Entry | PendingSend) {
  if (entry.kind === Kind.ENCRYPTED) return '[私密消息，请在接收设备查看]'
  const payload = entry.content?.body
  switch (payload?.case) {
    case 'text':
      return payload.value.text
    case 'richText':
      return payload.value.nodes.map((n) => n.text).join('')
    case 'encrypted':
      return '[私密消息，请在接收设备查看]'
    case 'contactCard':
      return '[个人名片] ' + payload.value.userName
    case 'media':
      return payload.value.caption
    case 'link':
      return payload.value.url
    default:
      return '[暂不支持的消息]'
  }
}
export function attachMedia(row: Message, entry: Entry | PendingSend) {
  const payload = entry.content?.body
  const resourceId = !row.recalled && payload?.case === 'media' && payload.value.resourceId
  if (row.attachment && row.attachment.resourceId !== resourceId) {
    release(row.attachment)
    row.attachment = undefined
  }
  if (resourceId && !row.attachment) {
    const image = entry.kind === Kind.IMAGE
    const mediaKind = entry.kind === Kind.AUDIO ? 'audio' : entry.kind === Kind.VIDEO ? 'video' : undefined
    row.attachment = { resourceId, image, mediaKind, url: '', size: 0, name: image ? '图片' : '文件' }
  }
}
export function read(state: ReadState | undefined, id: bigint) {
  return !!state && (id <= state.readThrough || state.extra.some((r) => id >= r.first && id <= r.last))
}

// Server IDs are scoped to the conversation. A local row survives its send acknowledgement.
export function reconcile(
  chat: Chat,
  owner: bigint,
  source: ConversationState | undefined,
  pending: PendingSend[],
) {
  const byId = new Map<bigint, Message>()
  const mine = new Map<string, Message>()
  for (const row of chat.messages) {
    if (row.remoteId) byId.set(row.remoteId, row)
    if (row.from === 'me' && row.nonce) mine.set(row.nonce, row)
  }
  const rows: Message[] = []
  const delivered = new Set<string>()
  let unread = 0
  for (const entry of source?.messages ?? []) {
    const from = entry.senderId === owner ? 'me' : String(entry.senderId)
    const row =
      byId.get(entry.msgId) ?? (from === 'me' ? mine.get(entry.clientMsgId) : undefined) ?? message(from, '', '')
    const recalled = !!entry.revokedAtMs || !!row.recalled
    const sentAt = Number(entry.sentAtMs)
    Object.assign(row, {
      nonce: entry.clientMsgId,
      remoteId: entry.msgId,
      sentAt,
      time: timeLabel(sentAt),
      parts: recalled ? undefined : richParts(entry),
      mentionMe:
        !recalled &&
        !!source &&
        !!chat.groupId &&
        entry.msgId > source.joinedAfterMsgId &&
        mentioned(entry, owner, source.joinedRevision),
      text: recalled ? '' : body(entry),
      pending: false,
      sending: undefined,
      uploadProgress: undefined,
      failure: undefined,
      recalled,
      encrypted: entry.kind === Kind.ENCRYPTED,
      read: from === 'me' && chat.kind !== 'group' && read(source?.peerRead, entry.msgId),
    })
    attachMedia(row, entry)
    if (recalled) row.saved = false
    row.unread =
      from !== 'me' && !recalled && !read(source?.ownRead, entry.msgId)
    if (row.unread) unread++
    rows.push(row)
    if (from === 'me') {
      mine.delete(entry.clientMsgId)
      delivered.add(entry.clientMsgId)
    }
  }
  for (const item of pending) {
    if (delivered.has(item.clientMsgId)) continue
    const sentAt = Date.now()
    const row =
      mine.get(item.clientMsgId) ??
      message('me', timeLabel(sentAt), body(item), { sentAt, nonce: item.clientMsgId })
    row.parts = richParts(item)
    row.pending = true
    row.failure = undefined
    attachMedia(row, item)
    rows.push(row)
    mine.delete(item.clientMsgId)
  }
  for (const row of mine.values()) if (row.failure || row.sending) rows.push(row)
  // Keep local rows anchored at the last confirmed message visible on submit.
  // An earlier local row receiving its ID must not jump past the next one.
  if (rows.some(r => !r.remoteId && r.anchor !== undefined)) {
    let last = 0n
    const ranks = new Map<number, bigint>()
    for (const row of chat.messages) {
      if (row.remoteId && row.remoteId > last) last = row.remoteId
      if (!row.remoteId && row.anchor !== undefined)
        ranks.set(row.id, row.anchor > last ? row.anchor : last)
    }
    const end = source?.messages.at(-1)?.msgId ?? 0n
    const rank = (m: Message) => m.remoteId ?? ranks.get(m.id) ?? end
    rows.sort((a,b) => rank(a) < rank(b) ? -1 : rank(a) > rank(b) ? 1 :
      Number(!!b.remoteId) - Number(!!a.remoteId) || a.id - b.id)
  }
  const kept = new Set(rows.map((r) => r.id))
  for (const row of chat.messages) if (!kept.has(row.id)) release(row.attachment)
  chat.messages = rows
  chat.unread = unread
}
