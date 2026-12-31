<script setup lang="ts">
import { computed, nextTick, onMounted, onUnmounted, ref, watch } from 'vue'
import { workspace } from './context'
import {
  ArrowDown,
  ArrowLeft,
  BellOff,
  Bookmark,
  Check,
  CheckCheck,
  Clock3,
  Copy,
  Download,
  Ellipsis,
  Heart,
  LockKeyhole,
  Reply,
  Search,
  Undo2,
  ZoomIn,
} from '@lucide/vue'
import Composer from './Composer.vue'
import GroupVoiceBar from './GroupVoiceBar.vue'
import AttachmentView from './AttachmentView.vue'
import Details from './Details.vue'
import { clockTime, content, fileSize, message, release, type Attachment, type Chat, type Message } from './chat'
const { live, people, portrait } = workspace()

const props = defineProps<{ chat: Chat; enterSends: boolean; panel?: 'search' | 'details'; covered: boolean }>()
const emit = defineEmits<{
  back: []
  panel: [value: 'search' | 'details' | undefined]
  sent: []
  preview: [file: Attachment, original?: boolean]
  profile: [id: string]
  toast: [text: string]
}>()
const feed = ref<HTMLElement>()
const composer = ref<InstanceType<typeof Composer>>()
const panel = computed({ get: () => props.panel, set: (value) => emit('panel', value) })
const targetMember = ref<string>()
const groupPhoto = ref(false)
function showGroup(target?: string, photo = false) {
  targetMember.value = target
  groupPhoto.value = photo
  panel.value = 'details'
}
watch(panel, (value) => {
  if (!value) {
    targetMember.value = undefined
    groupPhoto.value = false
  }
})
const menuId = ref<number>()
const highlight = ref<number>()
const drop = ref(false)
const showBottom = ref(false)
const online = computed(() => props.chat.members.filter((id) => people[id].online).length)
const isGroup = computed(() => props.chat.kind === 'group')
const hasMember = computed(() => !live && (isGroup.value || people[props.chat.id]?.online))
const status = computed(() => {
  if (live)
    return isGroup.value
      ? (props.chat.memberCount ?? props.chat.members.length) + ' 位成员'
      : people[props.chat.id]?.friend
        ? '好友'
        : '私聊'
  if (isGroup.value) return props.chat.members.length + ' 位成员 · ' + online.value + ' 人在线'
  if (props.chat.kind === 'bot') return '机器人'
  return hasMember.value ? '在线' : '离线'
})
let timer: ReturnType<typeof setTimeout>

function groupStart(m: Message, i: number) {
  const prev = props.chat.messages[i - 1]
  // A run shares its byline and delivery marks. Never borrow a neighbour's receipt.
  if (!prev || prev.from !== m.from || prev.recalled || m.recalled) return true
  if (prev.pending || m.pending || prev.failure || m.failure) return true
  if (!!prev.encrypted !== !!m.encrypted || !!prev.read !== !!m.read) return true
  return prev.sentAt && m.sentAt
    ? Math.floor(prev.sentAt / 60000) !== Math.floor(m.sentAt / 60000)
    : prev.time !== m.time
}
function atEnd(i: number) {
  const next = props.chat.messages[i + 1]
  return !next || groupStart(next, i + 1)
}
function keepPosition() {
  const el = feed.value
  if (!el) return
  showBottom.value = el.scrollHeight - el.clientHeight - el.scrollTop > 140
  markVisible()
}
function atLatest() {
  const el = feed.value
  if (
    !live ||
    !el ||
    !document.hasFocus() ||
    document.hidden ||
    document.querySelector('dialog[open]') ||
    props.covered
  )
    return false
  return el.scrollHeight - el.clientHeight - el.scrollTop < 3
}
const mentions = computed(() => props.chat.messages.filter((m) => m.mentionMe && m.unread))
let readTimer: ReturnType<typeof setTimeout>
function markVisible() {
  clearTimeout(readTimer)
  readTimer = setTimeout(() => {
    if (
      !live ||
      panel.value ||
      props.covered ||
      menuId.value ||
      !feed.value ||
      props.covered ||
      document.hidden ||
      !document.hasFocus() ||
      document.querySelector('dialog[open]')
    )
      return
    const box = feed.value.getBoundingClientRect()
    const visible = props.chat.messages.flatMap((m) => {
      if (!m.remoteId || !m.unread || m.encrypted) return []
      const r = document.getElementById('msg-' + m.id)?.getBoundingClientRect()
      if (!r) return []
      return Math.min(box.bottom, r.bottom) - Math.max(box.top, r.top) >= Math.min(r.height, box.height) * 0.6
        ? [m.remoteId]
        : []
    })
    void live.read(props.chat, visible)
  }, 250)
}
watch(
  () => props.chat.unread,
  () => nextTick(markVisible),
)
function editFailure(row: Message) {
  const chat = props.chat
  if (chat.draft) return emit('toast', '请先处理当前草稿')
  chat.draft = row.text
  chat.mentions = []
  let offset = 0
  for (const part of row.parts ?? []) {
    if (part.mentionUserId)
      chat.mentions.push({
        start: offset,
        end: offset + part.text.length,
        id: part.mentionUserId,
        label: part.text,
      })
    offset += part.text.length
  }
  chat.messages = chat.messages.filter((r) => r !== row)
  composer.value?.focus()
}
function bottom() {
  nextTick(() => {
    const el = feed.value
    if (el) {
      el.scrollTop = el.scrollHeight
      markVisible()
    }
  })
}
function jump(id: number) {
  if (panel.value) panel.value = undefined
  nextTick(() => {
    document.getElementById('msg-' + id)?.scrollIntoView({ block: 'center' })
    markVisible()
    highlight.value = id
    clearTimeout(timer)
    timer = setTimeout(() => (highlight.value = undefined), 1800)
  })
}
function attach(files: FileList) {
  props.chat.draftRevision = (props.chat.draftRevision ?? 0) + 1
  for (const file of files) {
    if (live) {
      try {
        props.chat.files.push(live.media.draft(file))
      } catch (e) {
        emit('toast', live.actionError(e))
      }
      continue
    }
    props.chat.files.push({
      url: URL.createObjectURL(file),
      image: file.type.startsWith('image/'),
      name: file.name,
      size: file.size,
    })
  }
}
function remove(index: number) {
  const [file] = props.chat.files.splice(index, 1)
  release(file)
}
function send() {
  const c = props.chat
  if (live) {
    void live.send(c)
    bottom()
    return
  }
  const time = clockTime()
  const text = c.draft.trim()
  if (!c.files.length && !text) return
  for (const attachment of c.files) {
    c.messages.push(message('me', time, '', { attachment, reply: c.reply }))
    c.reply = undefined
  }
  if (text) c.messages.push(message('me', time, text, { reply: c.reply }))
  c.draft = ''
  c.files = []
  c.reply = undefined
  if (c.kind === 'bot') {
    const result = text.includes('清单')
      ? '徒步清单\n水和午餐、遮阳帽、外套、相机、充电宝。'
      : '试试发「清单」，我可以帮你查看这次徒步要带的东西。'
    c.messages.push(message('bot', time, result))
  }
  emit('sent')
  bottom()
}
function like(m: Message) {
  menuId.value = undefined
  m.liked = !m.liked
  m.hearts = (m.hearts ?? 0) + (m.liked ? 1 : -1)
}
function save(m: Message) {
  m.saved = !m.saved
  menuId.value = undefined
  emit('toast', m.saved ? '已添加到收藏' : '已取消收藏')
}
function reply(m: Message) {
  props.chat.reply = m.id
  menuId.value = undefined
  composer.value?.focus()
}
function recall(m: Message) {
  if (live) {
    menuId.value = undefined
    void live.recall(props.chat, m)
    return
  }
  if (m.attachment?.url.startsWith('blob:')) URL.revokeObjectURL(m.attachment.url)
  Object.assign(m, { text: '', attachment: undefined, recalled: true, saved: false, hearts: 0 })
  if (props.chat.reply === m.id) props.chat.reply = undefined
  menuId.value = undefined
}
async function copy(m: Message) {
  menuId.value = undefined
  try {
    await navigator.clipboard.writeText(m.text)
    emit('toast', '已复制')
  } catch {
    emit('toast', '无法访问剪贴板，请选中文字复制')
  }
}
function onDrop(e: DragEvent) {
  drop.value = false
  if (e.dataTransfer?.files.length) attach(e.dataTransfer.files)
}
function togglePanel(target: typeof panel.value) {
  panel.value = panel.value === target ? undefined : target
}
function escape() {
  if (menuId.value !== undefined) menuId.value = undefined
  else if (panel.value) panel.value = undefined
}
async function showMenu(e: MouseEvent, id: number) {
  if (window.getSelection()?.toString()) return
  e.preventDefault()
  menuId.value = id
  await nextTick()
  const menu = feed.value?.querySelector<HTMLElement>('.message-menu')
  const box = feed.value?.getBoundingClientRect()
  const anchor = menu?.offsetParent?.getBoundingClientRect()
  if (!menu || !box || !anchor || menuId.value !== id) return
  const x = e.clientX || anchor.left
  const y = e.clientY || anchor.top
  menu.style.maxHeight = Math.max(0, box.height - 12) + 'px'
  menu.style.left = Math.max(box.left + 6, Math.min(x, box.right - menu.offsetWidth - 6)) - anchor.left + 'px'
  menu.style.top = Math.max(box.top + 6, Math.min(y, box.bottom - menu.offsetHeight - 6)) - anchor.top + 'px'
  menu.querySelector<HTMLButtonElement>('button:enabled')?.focus({ preventScroll: true })
}
async function imageAction(row: Message, action: 'original' | 'save') {
  menuId.value = undefined
  const chat = props.chat
  const file = row.attachment
  if (!file?.image || file.removed || row.recalled) return
  if (!file.url) await live?.media.load(chat, row, true)
  if (!feed.value || props.chat !== chat || row.attachment !== file || file.removed || !file.url) return
  if (action === 'original') return emit('preview', file, true)
  const link = document.createElement('a')
  link.href = file.url
  link.download = file.name
  link.click()
}
function quote(id: number) {
  const msg = props.chat.messages.find((m) => m.id === id)
  if (!msg || msg.recalled) return '原消息已撤回'
  return people[msg.from].name + '：' + content(msg)
}
defineExpose({ jump, atLatest, bottom })
// When an upload gets its final sequence, reordering must not move the
// message the reader is currently looking at.
watch(() => props.chat.messages, () => {
  const el = feed.value
  if (!live || !el || !showBottom.value) return
  const top = el.getBoundingClientRect().top
  const anchor = Array.from(el.querySelectorAll<HTMLElement>('article.message'))
    .find(node => node.getBoundingClientRect().bottom > top)
  if (!anchor) return
  const before = anchor.getBoundingClientRect().top
  const scroll = el.scrollTop
  nextTick(() => {
    if (el === feed.value && anchor.isConnected && scroll === el.scrollTop)
      el.scrollTop += anchor.getBoundingClientRect().top - before
  })
})
watch(
  () => props.chat.messages.at(-1)?.id,
  () => {
    const el = feed.value
    if (live && el && el.scrollHeight - el.clientHeight - el.scrollTop < 30) bottom()
    else
      nextTick(() => {
        if (feed.value) keepPosition()
      })
  },
)
watch(
  () => props.covered,
  () => nextTick(markVisible),
)
onMounted(() => {
  bottom()
  window.addEventListener('focus', markVisible)
  document.addEventListener('visibilitychange', markVisible)
})
onUnmounted(() => {
  clearTimeout(readTimer)
  clearTimeout(timer)
  window.removeEventListener('focus', markVisible)
  document.removeEventListener('visibilitychange', markVisible)
})
</script>

<template>
  <div
    class="conversation"
    @keydown.esc="menuId !== undefined && (escape(), $event.preventDefault())"
    @dragover.prevent="drop = !!$event.dataTransfer?.types.includes('Files')"
    @drop.prevent="onDrop"
  >
    <div v-if="drop" class="dropzone" @dragleave="drop = false">松开添加到「{{ chat.name }}」</div>
    <header class="conversation-head">
      <button class="icon-btn mobile" aria-label="返回会话列表" @click="emit('back')"><ArrowLeft /></button>
      <button v-if="live && chat.groupId" aria-label="查看群头像" @click="showGroup(undefined, true)">
        <img class="avatar" :src="portrait(chat.id)" alt="群头像" />
      </button>
      <button
        class="conversation-title"
        aria-label="查看会话信息"
        @click="
          isGroup || chat.kind === 'bot' || people[chat.id]?.isBot
            ? togglePanel('details')
            : emit('profile', chat.id)
        "
      >
        <span class="topic">
          <strong class="truncate">{{ chat.name }}</strong>
          <BellOff v-if="chat.muted" :size="15" />
        </span>
        <span class="status">
          <i v-if="hasMember" />
          {{ status }}
        </span>
      </button>
      <button
        v-if="isGroup && !live"
        class="participants"
        aria-label="群成员"
        title="群成员"
        @click="togglePanel('details')"
      >
        <img v-for="id in chat.members.slice(1, 4)" :key="id" class="avatar" :src="portrait(id)" alt="" />
        <span v-if="chat.members.length > 3">+{{ chat.members.length - 3 }}</span>
      </button>
      <div class="head-actions">
        <button
          class="icon-btn"
          :class="{ active: panel === 'search' }"
          aria-label="查找聊天记录"
          title="查找聊天记录"
          @click="togglePanel('search')"
        >
          <Search />
        </button>
        <button
          class="icon-btn"
          :class="{ active: panel === 'details' }"
          aria-label="聊天详情"
          title="聊天详情"
          @click="togglePanel('details')"
        >
          <Ellipsis />
        </button>
      </div>
    </header>
    <GroupVoiceBar v-if="live && chat.groupId" :key="chat.groupId" :group-id="chat.groupId" />

    <div ref="feed" class="feed" role="log" aria-label="聊天消息" @scroll="keepPosition">
      <div class="history">
        <div v-if="!chat.messages.length" class="empty">
          {{
            chat.group?.self?.joinedAfterMsgId ? '你已加入群聊，仅可查看入群后的消息' : '还没有消息，打个招呼吧'
          }}
        </div>
        <div v-else class="date-label" :class="{ today: chat.messages[0].time.includes(':') }">
          <span>{{ chat.messages[0].time.includes(':') ? '今天' : chat.messages[0].time }}</span>
        </div>
        <template v-for="(m, i) in chat.messages" :key="m.id">
          <div v-if="i && !chat.messages[i - 1].time.includes(':') && m.time.includes(':')" class="date-label">
            <span>今天</span>
          </div>
          <div
            v-if="
              chat.group?.self?.joinedAfterMsgId &&
              m.remoteId &&
              m.remoteId > chat.group.self.joinedAfterMsgId &&
              (i === 0 || (chat.messages[i - 1].remoteId ?? 0n) <= chat.group.self.joinedAfterMsgId)
            "
            class="notice"
          >
            {{ i ? '以上为入群前的消息' : '你已加入群聊' }}
          </div>
          <div v-if="m.recalled" :id="'msg-' + m.id" class="notice">
            {{ m.from === 'me' ? '你' : people[m.from].name }}撤回了一条消息
          </div>
          <article
            v-else
            :id="'msg-' + m.id"
            class="message"
            :class="{ mine: m.from === 'me', continuation: !groupStart(m, i), highlight: highlight === m.id }"
            @contextmenu="showMenu($event, m.id)"
          >
            <button
              v-if="groupStart(m, i)"
              class="author"
              :aria-label="'查看' + people[m.from].name + '的资料'"
              @click="
                live && chat.groupId
                  ? showGroup(m.from === 'me' ? String(live.state.owner) : m.from)
                  : emit('profile', m.from)
              "
            >
              <img :src="portrait(m.from)" class="avatar" alt="" />
            </button>
            <div class="message-body">
              <div v-if="m.from !== 'me' && groupStart(m, i)" class="byline">
                <span v-if="isGroup">{{ chat.cards?.[m.from] || people[m.from].name }}</span>
                <LockKeyhole v-if="m.encrypted" class="private-mark" :size="13" role="img" aria-label="私密" />
                <time v-if="m.time.includes(':')">{{ m.time }}</time>
              </div>
              <div class="payload">
                <div class="media-wrap">
                  <button v-if="m.reply" class="quote truncate" @click="jump(m.reply)">
                    {{ quote(m.reply) }}
                  </button>
                  <AttachmentView
                    v-if="m.attachment && (live || m.attachment.image)"
                    :row="m"
                    :chat="chat"
                    @preview="emit('preview', $event)"
                    @menu="showMenu($event, m.id)"
                    @resized="!showBottom && bottom()"
                  />
                  <a
                    v-else-if="m.attachment"
                    class="bubble document"
                    :href="m.attachment.url"
                    :download="m.attachment.name"
                  >
                    <span v-if="m.attachment.name.toLowerCase().endsWith('.pdf')" class="pdf-icon">PDF</span>
                    <span v-else class="doc-icon">
                      {{ m.attachment.name.split('.').at(-1)?.slice(0, 4).toUpperCase() }}
                    </span>
                    <span class="file-info">
                      <strong class="truncate">{{ m.attachment.name }}</strong>
                      <small>{{ fileSize(m.attachment.size) }}</small>
                    </span>
                    <span class="download"><Download :size="17" /></span>
                  </a>
                  <div v-else-if="m.parts?.length && chat.groupId" class="bubble text-msg">
                    <template v-for="(part, k) in m.parts" :key="k"
                      ><button
                        v-if="part.mentionUserId"
                        class="mention-link"
                        :aria-label="part.text + ' ' + part.mentionUserId"
                        @click="showGroup(String(part.mentionUserId))"
                      >
                        {{ part.text }}</button
                      ><template v-else>{{ part.text }}</template></template
                    >
                  </div>
                  <div v-else class="bubble text-msg">{{ m.text }}</div>
                  <button
                    v-if="m.hearts"
                    class="reaction"
                    :class="{ liked: m.liked }"
                    :aria-label="'喜欢 ' + m.hearts"
                    :aria-pressed="m.liked"
                    @click="like(m)"
                  >
                    <span>❤️</span>
                    {{ m.hearts }}
                  </button>
                </div>
                <button
                  class="icon-btn msg-trigger"
                  :class="{ show: menuId === m.id }"
                  aria-label="消息操作"
                  title="消息操作"
                  @click="showMenu($event, m.id)"
                >
                  <Ellipsis :size="18" />
                </button>
                <template v-if="menuId === m.id">
                  <button class="dismiss" aria-label="关闭菜单" @click="menuId = undefined" />
                  <div class="message-menu">
                    <template v-if="m.attachment?.image && (m.attachment.url || m.remoteId)">
                      <button
                        :disabled="!m.attachment.url && m.attachment.progress !== undefined"
                        @click="imageAction(m, 'original')"
                      >
                        <ZoomIn :size="16" />
                        查看原图
                      </button>
                      <button
                        :disabled="!m.attachment.url && m.attachment.progress !== undefined"
                        @click="imageAction(m, 'save')"
                      >
                        <Download :size="16" />
                        另存为
                      </button>
                    </template>
                    <button v-if="!live" @click="like(m)">
                      <Heart :size="16" />
                      {{ m.liked ? '取消喜欢' : '喜欢' }}
                    </button>
                    <button v-if="!live" @click="reply(m)">
                      <Reply :size="16" />
                      回复
                    </button>
                    <button v-if="m.text" @click="copy(m)">
                      <Copy :size="16" />
                      复制
                    </button>
                    <button @click="save(m)">
                      <Bookmark :size="16" />
                      {{ m.saved ? '取消收藏' : '收藏' }}
                    </button>
                    <button v-if="m.from === 'me' && (!live || m.remoteId)" @click="recall(m)">
                      <Undo2 :size="16" />
                      撤回
                    </button>
                  </div>
                </template>
              </div>
              <div v-if="live && m.failure" class="send-error" :class="{ 'upload-error': m.attachment && !m.attachment.resourceId }">
                {{ m.failure }}
                <button v-if="m.parts" @click="editFailure(m)">重新编辑</button>
                <button @click="live.send(chat, m)">重试</button>
                <button @click="live.discard(chat, m)">移除</button>
              </div>
              <div v-else-if="live && m.sending" class="delivery">
                <time>{{ m.time }}</time>
                <template v-if="m.sending !== 'uploading'">
                  <Clock3 :size="14" role="img" aria-label="发送中" />
                  <span v-if="m.sending === 'queued'">排队中</span>
                  <span v-if="m.sending === 'verifying'">正在校验</span>
                </template>
              </div>
              <div v-else-if="live && m.pending" class="delivery">
                等待确认
                <button @click="live.sync">重新同步</button>
              </div>
              <div v-else-if="m.from === 'me' && atEnd(i)" class="delivery">
                <LockKeyhole v-if="m.encrypted" class="private-mark" :size="13" role="img" aria-label="私密" />
                <time v-if="m.time.includes(':')">{{ m.time }}</time>
                <CheckCheck v-if="m.read && !isGroup" :size="16" role="img" aria-label="已读" />
                <Check v-else :size="15" role="img" aria-label="已发送" />
              </div>
            </div>
          </article>
        </template>
        <div
          v-if="
            chat.group?.self?.joinedAfterMsgId &&
            chat.messages.at(-1)?.remoteId === chat.group.self.joinedAfterMsgId
          "
          class="notice"
        >
          以上为入群前的消息
        </div>
      </div>
    </div>
    <button v-if="mentions.length" class="mention-jump" @click="jump(mentions[0].id)">
      {{ mentions.length }} 条 @ 我
    </button>
    <div class="compose-slot">
      <button
        v-if="showBottom"
        class="icon-btn jump-bottom"
        title="回到底部"
        aria-label="回到底部"
        @click="bottom"
      >
        <ArrowDown :size="18" />
      </button>
      <Composer
        ref="composer"
        :chat="chat"
        :enter-sends="enterSends"
        @send="send"
        @attach="attach"
        @remove="remove"
      />
    </div>
  </div>
  <template v-if="panel">
    <Details
      :key="panel + (targetMember ?? String(groupPhoto))"
      :chat="chat"
      :mode="panel"
      :target="targetMember"
      :photo="groupPhoto"
      @close="panel = undefined"
      @search="panel = 'search'"
      @profile="emit('profile', $event)"
      @jump="jump"
      @preview="emit('preview', $event)"
    />
  </template>
</template>

<style scoped>
.mention-link {
  color: var(--brand);
  font-weight: 600;
  text-decoration: underline;
  text-underline-offset: 2px;
}
.mention-jump {
  margin: 4px auto 10px;
  padding: 9px 18px;
  border-radius: 25px;
  background: var(--surface);
  color: var(--brand);
  box-shadow: var(--card-shadow);
  font-weight: 600;
}
</style>
