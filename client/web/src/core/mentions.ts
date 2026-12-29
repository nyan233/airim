import type { Chat } from '../chat'
import type { Entry, RichTextNode } from '../generated/message/api_pb'

export type Mention = { start: number; end: number; id: bigint; label: string }
export type TextPart = Pick<RichTextNode, 'text' | 'mentionUserId'>
export function targetAt(text: string, caret: number) {
  const match = text.slice(0, caret).match(/(?:^|[\s，。！？、；：（,(])@([^@\s]*)$/u)
  return match ? { query: match[1], start: caret - match[1].length - 1, end: caret } : undefined
}

// Hold identities only for unchanged text outside the edit. Offsets index
// UTF-16 code units, as do selectionStart and selectionEnd.
export function editDraft(chat: Chat, value: string, start: number, oldEnd: number) {
  chat.draftRevision = (chat.draftRevision ?? 0) + 1
  const delta = value.length - chat.draft.length
  chat.mentions = chat.mentions
    ?.flatMap((m) => {
      if (m.end <= start) return [m]
      if (m.start >= oldEnd) return [{ ...m, start: m.start + delta, end: m.end + delta }]
      return []
    })
    .filter((m) => value.slice(m.start, m.end) === m.label)
  chat.draft = value
}
export function draftParts(chat: Chat): TextPart[] | undefined {
  if (!chat.mentions?.length) return
  const parts: TextPart[] = []
  let pos = 0
  const plain = (text: string) => {
    if (text) parts.push({ text, mentionUserId: 0n })
  }
  for (const token of chat.mentions) {
    if (token.start < pos || chat.draft.slice(token.start, token.end) !== token.label)
      throw new Error('请重新选择提及的成员')
    plain(chat.draft.slice(pos, token.start))
    parts.push({ text: token.label, mentionUserId: token.id })
    pos = token.end
  }
  plain(chat.draft.slice(pos))
  return parts
}
export function richParts(entry: Pick<Entry, 'content'>) {
  const body = entry.content?.body
  return body?.case === 'richText'
    ? body.value.nodes.map(({ text, mentionUserId }) => ({ text, mentionUserId }))
    : undefined
}
export function mentioned(entry: Entry, owner: bigint, joined: bigint) {
  const body = entry.content?.body
  return (
    body?.case === 'richText' &&
    joined > 0n &&
    body.value.mentionRevision >= joined &&
    body.value.nodes.some((n) => n.mentionUserId === owner)
  )
}
