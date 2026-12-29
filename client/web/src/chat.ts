export interface ProfileCover {
  palette?: string
  pattern?: string
  fileId?: string
  previewUrl?: string
}

export interface Person {
  name: string
  isBot?: boolean
  online?: boolean
  avatar?: string
  signature?: string
  mood?: string
  gender?: string
  remark?: string
  background?: ProfileCover
  updatedAt?: bigint
  backgroundUpdatedAt?: bigint
  friend?: boolean
}

export const people: Record<string, Person> = {
  me: { name: '沈言', online: true, mood: '在路上', signature: '最近在学胶片摄影，喜欢晴天和山。', background: { previewUrl: new URL('./demo/lake.jpg', import.meta.url).href } },
  xia: { name: '林夏', online: true, signature: '趁天还亮，去看一场日落。', background: { previewUrl: new URL('./demo/meadow.jpg', import.meta.url).href } },
  che: { name: '陈澈', online: true },
  bai: { name: '阿布', online: true },
  mu: { name: '小满' },
  zhou: { name: '周野' },
  ke: { name: '许知秋', online: true },
  bot: { name: 'Air 助手', online: true },
}

export interface Attachment {
  name: string
  size: number
  url: string
  thumbnailUrl?: string
  downloaded?: boolean
  mediaKind?: 'audio' | 'video'
  image: boolean
  file?: File
  requestId?: string
  resourceId?: string
  mediaType?: string
  progress?: number
  error?: string
  removed?: boolean
}

export function releaseThumbnail(file: Attachment) {
  if (file.thumbnailUrl?.startsWith('blob:')) URL.revokeObjectURL(file.thumbnailUrl)
  file.thumbnailUrl = undefined
}

export function release(file?: Attachment) {
  if (!file) return
  if (file.url.startsWith('blob:')) URL.revokeObjectURL(file.url)
  file.url = ''
  releaseThumbnail(file)
  file.file = undefined
  file.removed = true
}

export interface Message {
  parts?: import('./core/mentions').TextPart[]
  mentionMe?: boolean
  unread?: boolean
  id: number
  from: string
  time: string
  text: string
  attachment?: Attachment
  reply?: number
  read?: boolean
  encrypted?: boolean
  saved?: boolean
  hearts?: number
  liked?: boolean
  recalled?: boolean
  remoteId?: bigint
  nonce?: string
  anchor?: bigint
  sending?: 'checking' | 'queued' | 'uploading' | 'verifying' | 'sending'
  uploadProgress?: number
  submitted?: boolean
  sentAt?: number
  pending?: boolean
  failure?: string
}

export interface Chat {
  mentions?: import('./core/mentions').Mention[]
  group?: import('./generated/group/api_pb').Group
  groupAvatar?: string
  cards?: Record<string, string>
  loadingAvatar?: boolean
  id: string
  name: string
  kind: 'direct' | 'group' | 'bot'
  members: string[]
  messages: Message[]
  unread: number
  pinned?: boolean
  muted?: boolean
  draft: string
  reply?: number
  files: Attachment[]
  groupId?: string
  memberCount?: number
  draftRevision?: number
  opened?: boolean
  greeting?: boolean
  localRead?: bigint
}

let sequence = 0
const demoAssets = import.meta.glob<string>('./demo/*', { query: '?url', import: 'default', eager: true })

export function asset(name: string) {
  return demoAssets['./demo/' + name]
}

export function message(from: string, time: string, text: string, props?: Partial<Message>): Message {
  return { id: ++sequence, from, time, text, ...props }
}

export function photo(name: string, file: string): Attachment {
  return { name, url: asset(file + '.jpg'), size: 0, image: true }
}

export function portrait(id: string) {
  if (id.startsWith('group-')) return asset('trip.svg')
  return asset(id + (['bot', 'studio', 'trip'].includes(id) ? '.svg' : '.jpg'))
}

export function fileSize(bytes: number) {
  if (bytes < 1024) return bytes + ' B'
  if (bytes < 1024 ** 2) return Math.round(bytes / 1024) + ' KB'
  if (bytes >= 1024 ** 3) return (bytes / 1024 ** 3).toFixed(2) + ' GB'
  return (bytes / 1024 ** 2).toFixed(1) + ' MB'
}

export function content(m: Message) {
  if (m.recalled) return '撤回了一条消息'
  if (m.attachment)
    return (m.attachment.image ? '[图片]' : '[文件] ' + m.attachment.name) + (m.text ? ' ' + m.text : '')
  return m.text
}

export function preview(chat: Chat, m = chat.messages.at(-1), directory = people) {
  if (!m) return chat.greeting ? '已通过你的好友申请，打个招呼吧' : '还没有消息'
  const sender = m.from === 'me' ? '我' : chat.cards?.[m.from] || directory[m.from].name
  return (chat.kind === 'group' ? sender + '：' : '') + content(m)
}

export const clockTime = () =>
  new Date().toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit', hour12: false })

export function newGroup(id: string, name: string, members: string[]): Chat {
  return { id, name, kind: 'group', members: ['me', ...members], unread: 0, draft: '', files: [], messages: [] }
}

function contact(id: string, unread: number, ...messages: Message[]): Chat {
  return {
    id,
    name: people[id].name,
    kind: id === 'bot' ? 'bot' : 'direct',
    members: ['me', id],
    unread,
    messages,
    draft: '',
    files: [],
  }
}

// All sample conversations are local. No credentials or network transport are used.
export function demoChats(): Chat[] {
  const trail = newGroup('trip', '周末出逃小队', ['xia', 'che', 'bai', 'mu', 'zhou'])
  trail.pinned = true
  trail.messages = [
    message('xia', '14:20', '周六天气超好，我们去这里徒步怎么样？'),
    message('xia', '14:20', '', { attachment: photo('山间花海.jpg', 'meadow'), hearts: 3 }),
    message('me', '14:23', '好美！算我一个 🙋🏻‍♂️', { read: true }),
    message('che', '14:26', '路线整理好了，大家看看～'),
    message('che', '14:26', '', {
      attachment: { name: '周末徒步路线.pdf', url: asset('route.pdf'), size: 294508, image: false },
      saved: true,
    }),
    message('me', '14:32', '收到！那我们几点集合？', { read: true }),
  ]
  const team = newGroup('studio', 'AirIM 设计组', ['xia', 'che', 'mu', 'ke'])
  team.messages = [
    message('che', '14:03', '网页端的字体和间距我已经更新了。'),
    message('mu', '14:10', '收到，我在小屏上再看一下。'),
    message('xia', '14:18', '新版图标已经同步到 Figma 了'),
  ]
  team.muted = true
  team.unread = 3
  const photos = newGroup('peak', '山海摄影社', ['zhou', 'ke', 'bai'])
  photos.messages = [
    message('zhou', '昨天', '翻到一张去年在湖边拍的照片。'),
    message('zhou', '昨天', '', { attachment: photo('山中湖泊.jpg', 'lake'), hearts: 2 }),
  ]
  return [
    trail,
    contact(
      'xia',
      2,
      message('me', '13:55', '上次的照片可以发给我吗？', { read: true }),
      message('xia', '14:26', '', { attachment: photo('林间草甸.jpg', 'forest') }),
      message('xia', '14:28', '原图发你啦，看看喜欢哪张～'),
    ),
    team,
    contact('bai', 0, message('bai', '13:56', '哈哈哈，没问题！')),
    contact('che', 1, message('che', '13:30', '晚上一起去打球吗？🏀')),
    contact(
      'bot',
      0,
      message('bot', '12:00', '我是 Air 助手，发送「清单」可以查看出行清单。'),
      message('bot', '12:00', '今天的行程已整理好'),
    ),
    contact('mu', 0, message('me', '11:41', '那就这么说定了', { read: true })),
    photos,
    contact('zhou', 0, message('zhou', '昨天', '明天见！')),
    contact('ke', 0, message('ke', '星期一', '在路上了，十分钟到。')),
  ]
}
