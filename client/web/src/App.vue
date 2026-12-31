<script setup lang="ts">
import { computed, nextTick, onMounted, onUnmounted, ref, provide, shallowRef, toRef, watch } from 'vue'
import { liveKey, workspace } from './context'
import type { LiveSession } from './core/session'
import Directory from './Directory.vue'
import type { Banner } from './notifications/display'
import appIcon from './apple-touch-icon.png'

import { Check, Download, Heart, Search, ZoomIn, ZoomOut } from '@lucide/vue'

import ChatList from './ChatList.vue'
import Conversation from './Conversation.vue'
import GroupVoiceOverlay from './GroupVoiceOverlay.vue'
import AccountPages from './AccountPages.vue'
import { useProfileNavigation, type TextDraft } from './profileNavigation'
import Modal from './Modal.vue'

import { asset, content, demoChats, fileSize, newGroup, releaseThumbnail, type Attachment, type Chat, type Message } from './chat'

const props = defineProps<{ live?: LiveSession }>()
const { live, people, portrait } = workspace(props.live)
if (live) provide(liveKey, live)
const chats = live ? toRef(live.state, 'chats') : ref(demoChats())
const ordered = computed(() =>
  [...chats.value].sort(
    (a, b) =>
      Number(!!b.pinned) - Number(!!a.pinned) ||
      (b.messages.at(-1)?.sentAt ?? 0) - (a.messages.at(-1)?.sentAt ?? 0),
  ),
)
const active = ref<Chat | undefined>(live ? undefined : chats.value[0])
watch(chats, (all) => {
  if (active.value && !all.includes(active.value)) {
    active.value = undefined
    mobileChat.value = false
    dialog.value = undefined
  }
})
const list = ref<InstanceType<typeof ChatList>>()
const pane = ref<InstanceType<typeof Conversation>>()
const mobileChat = ref(false)
const narrowScreen = matchMedia('(max-width: 720px)')
const narrow = ref(narrowScreen.matches)
const showThread = computed(() => !narrow.value || mobileChat.value)
const dark = ref(false)
const enterSends = ref(true)
const width = ref<number>()
const viewportWidth = ref(innerWidth)
const replaceConversation = computed(() => {
  if (!width.value || !route.value || route.value.area !== 'peer') return false
  const paneWidth = Math.min(360, Math.max(312, viewportWidth.value * 0.24))
  return viewportWidth.value - width.value - 76 - paneWidth < 480
})
const notice = ref('')
const titles = {
  new: '发起聊天',
  contacts: '添加朋友',
  profile: '个人资料',
  settings: '设置',
  moments: '朋友圈',
  saved: '我的收藏',
  image: '',
}
const dialog = ref<keyof typeof titles>()
const pages = useProfileNavigation(narrow)
const draft = ref<TextDraft>({})
const { route, account, detail } = pages
const globalPage = computed(() => account.value && account.value.area !== 'peer')
function closeModal() { dialog.value = undefined }
function peerProfile(id: string) {
  if (people[id]) pages.visit('profile', id, 'peer')
}
if (!live) watch(() => Object.values(people).map(p => p.remark), () => {
  for (const c of chats.value) if (c.kind === 'direct') c.name = people[c.id].remark || people[c.id].name
})
const imageFile = ref<Attachment>()
const originalSize = ref(false)
watch(
  () => imageFile.value?.removed,
  (removed) => {
    if (removed && dialog.value === 'image') {
      imageFile.value = undefined
      dialog.value = undefined
    }
  },
)
const selected = ref<string[]>([])
const groupName = ref('')
const find = ref('')
const grouping = ref(false)
const creating = ref(false)
const createError = ref('')
const choices = computed(() =>
  Object.keys(people).filter(
    (id) =>
      id !== 'me' && id !== 'bot' && (!live || people[id].friend) && people[id].name.includes(find.value.trim()),
  ),
)
const saved = computed(() =>
  chats.value.flatMap((c) => c.messages.filter((m) => m.saved).map((m) => ({ chat: c, message: m }))),
)
const moments = ref([
  { author: 'xia', image: 'forest', caption: '山里已经是夏天了。', time: '12:38', liked: false },
  { author: 'zhou', image: 'lake', caption: '上周拍的湖，水面像一块玻璃。', time: '昨天', liked: false },
])
let noticeTimer: ReturnType<typeof setTimeout>
const banner = shallowRef<Banner>()
let bannerTimer: ReturnType<typeof setTimeout>

function toast(text: string) {
  notice.value = text
  clearTimeout(noticeTimer)
  noticeTimer = setTimeout(() => (notice.value = ''), 1800)
}
function open(chat: Chat, msg?: Message) {
  dialog.value = undefined
  pages.clear()
  active.value = chat
  if (live) live.opened(chat)
  else chat.unread = 0
  if (!history.state?.airim) {
    history.pushState({ airim: chat.id }, '')
  } else if (history.state?.airim) {
    history.replaceState({ airim: chat.id }, '')
  }
  mobileChat.value = true
  if (msg) nextTick(() => pane.value?.jump(msg.id))
}
function back() {
  if (history.state?.airim) history.back()
  else mobileChat.value = false
}
function pop() {
  pages.restore()
  dialog.value = undefined
  const chat = chats.value.find((c) => c.id === history.state?.airim)
  if (narrow.value) mobileChat.value = !!chat
  if (chat) active.value = chat
}
function viewportChanged() {
  viewportWidth.value = innerWidth
  narrow.value = narrowScreen.matches
}
function latest() {
  const chat = active.value
  if (chat && !live) chats.value = [chat, ...chats.value.filter((c) => c.id !== chat.id)]
}
function show(name: keyof typeof titles, id = 'me') {
  if (name === 'profile' || name === 'settings') {
    pages.visit(name, id, name === 'profile' ? 'self' : 'settings', !!route.value)
    return
  }
  if (name !== 'image') pages.clear()
  selected.value = []
  find.value = ''
  groupName.value = ''
  grouping.value = false
  createError.value = ''
  dialog.value = name
}
function direct(id: string) {
  const chat = chats.value.find((c) => c.id === id)
  if (chat) {
    list.value?.switchMode('聊天')
    open(chat)
  }
}
async function start() {
  if (creating.value) return
  if (selected.value.length === 1 && !grouping.value) return direct(selected.value[0])
  if (!selected.value.length) return
  const name = groupName.value.trim() || selected.value.map((id) => people[id].name).join('、') + '和我'
  if (live) {
    if (!window.confirm('群创建后将直接添加 '+selected.value.length+' 人，新成员最多可查看入群前最近 100 条消息。')) return
    creating.value = true
    createError.value = ''
    try {
      const chat = await live.createGroup(name, [...selected.value])
      if (dialog.value === 'new') {
        list.value?.switchMode('聊天')
        open(chat)
      }
    } catch (e) {
      createError.value = live.actionError(e)
    } finally {
      creating.value = false
    }
    return
  }
  const chat = newGroup('group-' + chats.value.length, name, selected.value)
  chats.value.unshift(chat)
  list.value?.switchMode('聊天')
  open(chats.value[0])
}
function preview(file: Attachment, original = false) {
  if (file.removed || !file.url) return
  imageFile.value = file
  originalSize.value = original
  show('image')
}
function keydown(e: KeyboardEvent) {
  if (dialog.value || e.isComposing) return
  if (e.key === 'Escape' && route.value && !e.defaultPrevented) {
    e.preventDefault()
    pages.back()
    return
  }
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
    e.preventDefault()
    pages.clear()
    mobileChat.value = false
    nextTick(() => list.value?.focusSearch())
  }
}
function nudge(delta: number) {
  const current = document.querySelector('.index')!.getBoundingClientRect().width
  width.value = Math.max(260, Math.min(460, innerWidth * 0.43, current + delta))
}
function resize(e: PointerEvent) {
  const el = e.currentTarget as HTMLElement
  el.setPointerCapture(e.pointerId)
  let x = e.clientX
  el.onpointermove = (e) => {
    nudge(e.clientX - x)
    x = e.clientX
  }
  el.onlostpointercapture = () => (el.onpointermove = null)
}

onMounted(() => {
  if (live) live.notifications.view = {
    visible: (chat) => !!(showThread.value && active.value === chat && pane.value?.atLatest()),
    banner(value) {
      clearTimeout(bannerTimer)
      banner.value = value
      if (value) bannerTimer = setTimeout(() => { banner.value = undefined }, 5000)
    },
    open(kind, chat) {
      if (kind === 'contact.requested') return show('contacts')
      if (kind === 'syspush.test') return
      list.value?.switchMode('聊天')
      if (chat) {
        open(chat)
        nextTick(() => pane.value?.bottom())
      } else {
        dialog.value = undefined
        active.value = undefined
        mobileChat.value = false
        if (history.state?.airim) history.replaceState(null, '')
      }
    },
  }
  window.addEventListener('resize', viewportChanged)
  window.addEventListener('keydown', keydown)
  window.addEventListener('popstate', pop)
  pop()
})
onUnmounted(() => {
  if (live) live.notifications.view = undefined
  clearTimeout(bannerTimer)
  if (!live && people.me.avatar) {
    URL.revokeObjectURL(people.me.avatar)
    delete people.me.avatar
  }
  const background = people.me?.background?.previewUrl
  if (!live && background?.startsWith('blob:')) URL.revokeObjectURL(background)
  window.removeEventListener('resize', viewportChanged)
  clearTimeout(noticeTimer)
  window.removeEventListener('keydown', keydown)
  window.removeEventListener('popstate', pop)
  for (const c of chats.value) {
    for (const file of [...c.files, ...c.messages.map((m) => m.attachment)]) {
      if (file?.url.startsWith('blob:')) URL.revokeObjectURL(file.url)
      if (file) releaseThumbnail(file)
    }
  }
})
</script>

<template>
  <main :class="{ dark, 'mobile-chat': mobileChat, 'has-account': globalPage, 'has-peer': account && !globalPage,
    'has-detail': detail, 'replace-conversation': replaceConversation }" :style="width ? { '--list-width': width + 'px' } : undefined">
    <ChatList
      ref="list"
      :chats="ordered"
      :active="showThread && active ? active.id : ''"
      :area="route?.area"
      :dark="dark"
      @open="open"
      @theme="dark = !dark"
      @dialog="show"
      @leave="pages.clear"
      @profile="peerProfile"
      @resize="resize"
      @nudge="nudge"
    />
    <Conversation
      v-if="showThread && active"
      ref="pane"
      :key="active.id"
      :chat="active"
      :enter-sends="enterSends"
      @back="back"
      @sent="latest"
      :panel="detail"
      :covered="!!route || (!!live?.voice.state.active && !live.voice.state.mini)"
      @panel="p => p ? pages.visit(p, active!.id, 'peer') : pages.back()"
      @profile="peerProfile"
      @preview="preview"
      @toast="toast"
    />
    <section v-else-if="showThread && live" class="welcome">
      <img src="./airim.svg" alt="" />
      <h2>{{ live.state.syncing ? '正在同步会话…' : '你好，' + people.me.name }}</h2>
      <p>选择一个会话，或从通讯录开始聊天</p>
      <div>
        <button class="primary" @click="show('new')">发起聊天</button>
        <button class="link-btn" @click="show('contacts')">添加朋友</button>
      </div>
    </section>
    <AccountPages v-if="account" :route="account" :narrow="narrow" :active="showThread ? active?.id : undefined"
      v-model:draft="draft"
      v-model:dark="dark" v-model:enter-sends="enterSends"
      @visit="pages.visit" @back="pages.back" @direct="direct" />
    <Modal
      v-if="dialog"
      :key="dialog"
      :title="dialog === 'image' ? imageFile!.name : titles[dialog]"
      :lightbox="dialog === 'image'"
      @close="closeModal"
    >
      <template v-if="dialog === 'image' && imageFile">
        <div class="image-stage" @click.self="dialog = undefined">
          <img
            class="full-image"
            :class="{ original: originalSize }"
            :src="imageFile.url"
            :alt="imageFile.name"
            @click="originalSize = !originalSize"
          />
        </div>
        <footer class="image-actions">
          <button @click="originalSize = !originalSize">
            <ZoomOut v-if="originalSize" :size="18" />
            <ZoomIn v-else :size="18" />
            {{ originalSize ? '适应窗口' : '查看原图' }}
          </button>
          <span v-if="imageFile.size">{{ fileSize(imageFile.size) }}</span>
          <a :href="imageFile.url" :download="imageFile.name">
            <Download :size="18" />
            另存为
          </a>
        </footer>
      </template>
      <Directory v-else-if="dialog === 'contacts' && live" :live="live" @open="direct" />
      <template v-else-if="dialog === 'new'">
        <div v-if="live" class="new-actions">
          <button class="link-btn" @click="show('contacts')">添加朋友</button>
          <button class="link-btn" :aria-pressed="grouping" @click="grouping = !grouping">
            {{ grouping ? '取消建群' : '发起群聊' }}
          </button>
        </div>
        <div class="search-box">
          <Search :size="17" />
          <input v-model="find" placeholder="搜索好友" aria-label="搜索好友" autofocus />
        </div>
        <div class="choice-list">
          <label v-for="id in choices" :key="id" class="choice">
            <img :src="portrait(id)" class="avatar" alt="" />
            {{ people[id].name }}
            <input v-model="selected" :value="id" type="checkbox" />
            <span class="box"><Check v-if="selected.includes(id)" :size="14" /></span>
          </label>
          <div v-if="!choices.length" class="empty">没有找到好友</div>
        </div>
        <div v-if="selected.length > 1 || grouping" class="search-box group-name">
          <input v-model="groupName" placeholder="群聊名称（选填）" aria-label="群聊名称" maxlength="32" />
        </div>
        <p v-if="createError" class="form-error" role="alert">{{ createError }}</p>
        <button class="primary full" :disabled="!selected.length || creating" @click="start">
          {{
            creating
              ? '正在创建…'
              : selected.length > 1 || grouping
                ? '创建群聊（' + selected.length + '）'
                : '发起聊天'
          }}
        </button>
      </template>
      <template v-else-if="dialog === 'saved'">
        <p v-if="!saved.length" class="empty">还没有收藏的消息</p>
        <button v-for="s in saved" :key="s.message.id" class="search-hit" @click="open(s.chat, s.message)">
          <strong>{{ s.chat.name }}</strong>
          <span class="truncate">{{ content(s.message) }}</span>
        </button>
      </template>
      <template v-else-if="dialog === 'moments'">
        <section v-for="entry in moments" :key="entry.image" class="moment">
          <img :src="portrait(entry.author)" class="avatar" alt="" />
          <div>
            <strong>{{ people[entry.author].name }}</strong>
            <p>{{ entry.caption }}</p>
            <img :src="asset(entry.image + '.jpg')" :alt="entry.caption" />
            <footer>
              {{ entry.time }}
              <button
                class="icon-btn"
                :aria-pressed="entry.liked"
                aria-label="喜欢"
                @click="entry.liked = !entry.liked"
              >
                <Heart :size="17" :fill="entry.liked ? 'currentColor' : 'none'" />
              </button>
            </footer>
          </div>
        </section>
      </template>
    </Modal>
    <div v-if="notice" class="toast" role="status">{{ notice }}</div>
    <button v-if="banner && live" class="notice-banner" aria-live="polite"
      @click="live.notifications.open(banner)">
      <img class="avatar" :src="banner.icon || appIcon" alt="" />
      <span>
        <strong class="truncate">{{ banner.title }}</strong>
        <span class="truncate">{{ banner.body }}</span>
      </span>
    </button>
    <button v-if="live?.state.issue" class="toast sync-issue" role="alert" @click="live.state.issue = ''">
      {{ live.state.issue }}　×
    </button>
    <GroupVoiceOverlay v-if="live" />
  </main>
</template>
