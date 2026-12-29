<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import {
  BellOff,
  Bot,
  Bookmark,
  Compass,
  ListFilter,
  Moon,
  Pin,
  Plus,
  Search,
  Settings,
  Sun,
  UsersRound,
  X,
} from '@lucide/vue'
import { preview as summary, type Chat, type Message } from './chat'
import { workspace } from './context'
const { live, people, portrait } = workspace()
const preview = (chat: Chat, m?: Message) => summary(chat, m, people)
const requests = computed(() => live?.state.requests.filter((r) => r.requestedBy !== live.state.owner).length ?? 0)

const props = defineProps<{
  chats: Chat[]
  active: string
  dark: boolean
  area?: 'self' | 'settings' | 'peer'
}>()
const browsing = computed(() => !props.area || props.area === 'peer')

const emit = defineEmits<{
  open: [chat: Chat, message?: Message]
  dialog: [name: 'profile' | 'settings' | 'new' | 'moments' | 'saved' | 'contacts']
  theme: []
  leave: []
  profile: [id: string]
  resize: [event: PointerEvent]
  nudge: [amount: number]
}>()

const mode = ref<'聊天' | '通讯录' | '机器人'>('聊天')
const filters = ['全部', '未读', '群聊'] as const
const filter = ref<(typeof filters)[number]>('全部')
const onlyPinned = ref(false)
const search = ref<HTMLInputElement>()
const query = ref('')
const key = computed(() => query.value.trim().toLowerCase())
const matches = (s: string) => s.toLowerCase().includes(key.value)
const count = computed(() => props.chats.reduce((n, c) => n + c.unread, 0))
const unread = computed(() => props.chats.filter((c) => c.unread > 0).length)
const visible = computed(() => {
  if (mode.value === '通讯录')
    return props.chats
      .filter((c) => !!c.groupId || (c.kind === 'direct' && (!live || people[c.id]?.friend)))
      .sort((a, b) => a.name.localeCompare(b.name, 'zh'))
  if (mode.value === '机器人') return props.chats.filter((c) => c.kind === 'bot')
  if (key.value) return props.chats
  return props.chats.filter((c) => {
    if (onlyPinned.value && !c.pinned) return false
    if (filter.value === '未读') return c.unread
    if (filter.value === '群聊') return c.kind === 'group'
    if (live && c.kind === 'direct' && !c.messages.length && !c.greeting && !c.opened && !c.pinned) return false
    return true
  })
})
const rows = computed(() => visible.value.filter((c) => matches(c.name)))
const results = computed(() =>
  key.value
    ? visible.value.flatMap((chat) =>
        chat.messages
          .filter((m) => !m.recalled && matches(preview(chat, m)))
          .reverse()
          .map((message) => ({ chat, message })),
      )
    : [],
)

function switchMode(value: typeof mode.value) {
  emit('leave')
  mode.value = value
  query.value = ''
  filter.value = '全部'
  onlyPinned.value = false
}
function focusSearch() {
  switchMode('聊天')
  nextTick(() => search.value?.focus())
}
function choose(chat: Chat, msg?: Message) {
  if (mode.value !== '聊天' || query.value) switchMode('聊天')
  emit('open', chat, msg)
}
function firstMatch() {
  if (rows.value.length) choose(rows.value[0])
  else if (results.value.length) choose(results.value[0].chat, results.value[0].message)
}
function clearQuery() {
  query.value = ''
  search.value?.focus()
}
defineExpose({ focusSearch, switchMode })
</script>

<template>
  <nav class="rail" aria-label="主导航">
    <button class="profile" :class="{selected: area === 'self'}" title="我的资料" aria-label="我的资料" @click="emit('dialog', 'profile')">
      <img class="avatar" :src="portrait('me')" alt="" />
      <i v-if="!live || live.state.connected" class="presence" />
    </button>
    <div class="rail-main">
      <button
        class="rail-btn"
        :class="{ selected: browsing && mode === '聊天' }"
        title="聊天"
        aria-label="聊天"
        @click="switchMode('聊天')"
      >
        <svg class="chat-mark" viewBox="0 0 26 26" aria-hidden="true">
          <path
            d="M13 3C6.8 3 2 7.1 2 12.6c0 3 1.4 5.2 3.5 7l-.9 3.8 4.6-1.9c1.2.4 2.5.6 3.8.6 6 0 11-4.1 11-9.5S19.2 3 13 3Z"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linejoin="round"
          />
          <g>
            <circle cx="8" cy="12.5" r="1.3" />
            <circle cx="13" cy="12.5" r="1.3" />
            <circle cx="18" cy="12.5" r="1.3" />
          </g>
        </svg>
        <span v-if="count" class="unread badge">{{ count > 99 ? '99+' : count }}</span>
        <span class="nav-label">聊天</span>
      </button>
      <button
        class="rail-btn"
        :class="{ selected: browsing && mode === '通讯录' }"
        title="通讯录"
        aria-label="通讯录"
        @click="switchMode('通讯录')"
      >
        <UsersRound />
        <span v-if="requests" class="unread badge">{{ requests > 99 ? '99+' : requests }}</span>
        <span class="nav-label">通讯录</span>
      </button>
      <button v-if="!live" class="rail-btn" title="朋友圈" aria-label="朋友圈" @click="emit('dialog', 'moments')">
        <Compass />
        <span class="nav-label">朋友圈</span>
      </button>
      <button
        v-if="!live"
        class="rail-btn"
        :class="{ selected: browsing && mode === '机器人' }"
        title="机器人"
        aria-label="机器人"
        @click="switchMode('机器人')"
      >
        <Bot />
        <span class="nav-label">机器人</span>
      </button>
      <button class="rail-btn" title="我的收藏" aria-label="我的收藏" @click="emit('dialog', 'saved')">
        <Bookmark />
        <span class="nav-label">收藏</span>
      </button>
    </div>
    <div class="rail-foot">
      <button
        class="rail-btn"
        :title="dark ? '浅色模式' : '深色模式'"
        :aria-label="dark ? '浅色模式' : '深色模式'"
        @click="emit('theme')"
      >
        <Sun v-if="dark" />
        <Moon v-else />
      </button>
      <button class="rail-btn" :class="{selected: area === 'settings'}" title="设置" aria-label="设置" @click="emit('dialog', 'settings')">
        <Settings />
      </button>
    </div>
  </nav>
  <section class="index" :aria-label="mode">
    <div class="index-head">
      <button class="profile mobile" title="我的资料" aria-label="我的资料" @click="emit('dialog', 'profile')">
        <img class="avatar" :src="portrait('me')" alt="" />
        <i v-if="!live || live.state.connected" class="presence" />
      </button>
      <h1 v-if="mode === '聊天'" class="brand">
        <img src="./airim.svg" alt="" />
        AirIM
      </h1>
      <h1 v-else>{{ mode }}</h1>
      <button class="icon-btn mobile" title="设置" aria-label="设置" @click="emit('dialog', 'settings')"><Settings /></button>
      <button class="icon-btn new-button" title="发起聊天" aria-label="发起聊天" @click="emit('dialog', 'new')">
        <Plus />
      </button>
    </div>
    <button
      v-if="live"
      class="connection"
      :class="{ online: live.state.connected }"
      title="同步消息和通讯录"
      @click="live.sync"
    >
      <i />
      {{ live.state.connected ? '实时连接已建立' : '正在连接消息服务…' }}
      <span>{{ live.state.syncing ? '同步中' : '同步' }}</span>
    </button>
    <small v-if="live?.state.temporary" class="hint" role="status">浏览器无法保存登录状态，刷新后需重新登录</small>
    <div class="search-box">
      <Search :size="17" />
      <input
        ref="search"
        v-model="query"
        aria-label="全局搜索"
        :placeholder="mode === '聊天' ? '搜索' : '搜索' + mode"
        @keydown.enter="!$event.isComposing && firstMatch()"
        @keydown.esc="clearQuery"
      />
      <button v-if="query" aria-label="清空搜索" class="icon-btn" @click="clearQuery"><X :size="16" /></button>
      <kbd v-else>Ctrl K</kbd>
    </div>
    <div v-if="mode === '聊天' && !key" class="filters">
      <button
        v-for="tab in filters"
        :key="tab"
        :class="{ active: filter === tab }"
        :aria-pressed="filter === tab"
        @click="filter = tab"
      >
        {{ tab }}
        <span v-if="tab === '未读' && unread">{{ unread }}</span>
      </button>
      <button
        class="icon-btn"
        :class="{ active: onlyPinned }"
        title="只看置顶"
        aria-label="只看置顶"
        :aria-pressed="onlyPinned"
        @click="onlyPinned = !onlyPinned"
      >
        <Pin v-if="onlyPinned" :size="17" />
        <ListFilter v-else :size="18" />
      </button>
    </div>
    <div class="index-scroll">
      <button v-if="live && mode === '通讯录'" class="manage-friends" @click="emit('dialog', 'contacts')">
        <Plus :size="18" />
        添加朋友与好友申请
        <span v-if="requests" class="unread">{{ requests }}</span>
      </button>
      <h3 v-if="key && rows.length" class="section-label">匹配的会话</h3>
      <h3 v-if="!key && mode !== '聊天'" class="section-label">
        {{ mode === '通讯录' ? '我的好友' : '我的机器人' }} · {{ rows.length }}
      </h3>
      <button
        v-for="chat in rows"
        :key="chat.id"
        class="chat-item"
        :class="{ current: chat.id === active && mode === '聊天' }"
        :aria-current="chat.id === active"
        @click="mode === '通讯录' && !people[chat.id]?.isBot ? emit('profile', chat.id) : choose(chat)"
      >
        <span class="portrait">
          <img class="avatar" :src="portrait(chat.id)" alt="" />
          <i v-if="chat.kind === 'direct' && people[chat.id].online" class="presence" />
        </span>
        <span class="item-text">
          <span class="item-top">
            <strong class="truncate">{{ chat.name }}</strong>
            <Pin v-if="chat.pinned" :size="13" class="item-pin" aria-label="置顶" />
            <BellOff v-if="chat.muted" :size="14" aria-label="免打扰" />
            <time v-if="mode === '聊天'">{{ chat.messages.at(-1)?.time }}</time>
          </span>
          <span class="item-summary">
            <em v-if="chat.groupId && chat.messages.some((m) => m.mentionMe && m.unread)">[有人 @ 我]</em>
            <em v-if="mode === '聊天' && chat.messages.some(m => m.failure)" class="send-label failed">[发送失败]</em>
            <em v-else-if="mode === '聊天' && chat.messages.some(m => m.pending)" class="send-label">[发送中]</em>
            <span v-if="mode === '通讯录'" class="truncate">
              {{
                chat.groupId
                  ? chat.memberCount + ' 位群成员'
                  : live
                    ? people[chat.id].signature || '好友'
                    : people[chat.id].online
                      ? '在线'
                      : '离线'
              }}
            </span>
            <span v-else-if="(chat.draft || chat.files.length) && chat.id !== active" class="truncate">
              <em>[草稿]</em>
              {{ chat.draft || '[附件]' }}
            </span>
            <span v-else class="truncate">{{ preview(chat) }}</span>
            <span v-if="chat.unread && mode === '聊天'" class="unread" :class="{ quiet: chat.muted }">
              {{ chat.unread > 99 ? '99+' : chat.unread }}
            </span>
          </span>
        </span>
      </button>
      <h3 v-if="results.length" class="section-label">聊天记录</h3>
      <button
        v-for="{ chat, message } in results"
        :key="message.id"
        class="chat-item hit"
        @click="choose(chat, message)"
      >
        <img class="avatar" :src="portrait(chat.id)" alt="" />
        <span class="item-text">
          <span class="item-top">
            <strong class="truncate">{{ chat.name }}</strong>
            <time>{{ message.time }}</time>
          </span>
          <span class="item-summary truncate">{{ preview(chat, message) }}</span>
        </span>
      </button>
      <div v-if="!rows.length && !results.length" class="empty">
        {{
          key
            ? '没有匹配的会话或消息'
            : live && !live.state.syncing
              ? mode === '通讯录'
                ? '暂无好友'
                : '暂无会话'
              : live
                ? '同步中…'
                : '暂无符合条件的会话'
        }}
      </div>
    </div>
    <div
      class="resizer"
      role="separator"
      aria-label="调整会话列表宽度"
      aria-orientation="vertical"
      tabindex="0"
      @pointerdown="emit('resize', $event)"
      @keydown.left.prevent="emit('nudge', -16)"
      @keydown.right.prevent="emit('nudge', 16)"
    />
  </section>
</template>
