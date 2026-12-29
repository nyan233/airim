<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { BellOff, ChevronRight, Download, Pin, Search, X } from '@lucide/vue'
import { content, type Attachment, type Chat } from './chat'
import { workspace } from './context'
import AttachmentView from './AttachmentView.vue'
import ChatPrivacy from './ChatPrivacy.vue'
import GroupDetails from './GroupDetails.vue'
const { live, people, portrait } = workspace()

const props = defineProps<{ mode: 'details' | 'search'; chat: Chat; target?: string; photo?: boolean }>()
const emit = defineEmits<{
  close: []
  search: []
  jump: [id: number]
  profile: [id: string]
  preview: [file: Attachment]
}>()
const query = ref('')
const input = ref<HTMLInputElement>()
const results = computed(() =>
  props.chat.messages
    .filter(
      (m) =>
        !m.recalled && (people[m.from].name + content(m)).toLowerCase().includes(query.value.trim().toLowerCase()),
    )
    .reverse(),
)
const media = computed(() => props.chat.messages.flatMap((m) => m.attachment || []).reverse())
onMounted(() => input.value?.focus())
</script>

<template>
  <aside class="details" aria-label="会话侧边栏" @keydown.esc.stop="emit('close')">
    <header>
      <h2>{{ mode === 'search' ? '查找聊天记录' : chat.groupId ? '群详情' : '聊天详情' }}</h2>
      <button aria-label="关闭侧边栏" class="icon-btn" @click="emit('close')"><X :size="20" /></button>
    </header>
    <div v-if="mode === 'search'" class="detail-body">
      <div class="search-box">
        <Search :size="16" />
        <input
          ref="input"
          v-model="query"
          aria-label="查找当前会话"
          placeholder="搜索消息、文件或成员"
          @keydown.enter="!$event.isComposing && results.length && emit('jump', results[0].id)"
        />
      </div>
      <button v-for="m in results" :key="m.id" class="search-hit" @click="emit('jump', m.id)">
        <span class="item-top">
          <strong>{{ people[m.from].name }}</strong>
          <time>{{ m.time }}</time>
        </span>
        <span class="truncate">{{ content(m) }}</span>
      </button>
      <div v-if="!results.length" class="empty">没有找到相关消息</div>
    </div>
    <div v-else class="detail-body">
      <GroupDetails
        v-if="live && chat.groupId"
        :chat="chat"
        :target="target"
        :photo="photo"
        @close="emit('close')"
        @search="emit('search')"
      />
      <template v-else>
        <h3 v-if="chat.kind === 'group'" class="section-label">群成员 · {{ chat.members.length }}</h3>
        <div class="member-grid">
          <button v-for="id in chat.members" :key="id" @click="emit('profile', id)">
            <img class="avatar" :src="portrait(id)" alt="" />
            {{ people[id].name }}
          </button>
        </div>
        <div class="setting-group">
          <button class="setting" @click="emit('search')">
            <Search />
            查找聊天记录
            <ChevronRight class="end" />
          </button>
          <button class="setting" role="switch" :aria-checked="!!chat.pinned" @click="chat.pinned = !chat.pinned">
            <Pin />
            置顶聊天
            <i class="switch" />
          </button>
          <button
            v-if="!live"
            class="setting"
            role="switch"
            :aria-checked="!!chat.muted"
            @click="chat.muted = !chat.muted"
          >
            <BellOff />
            消息免打扰
            <i class="switch" />
          </button>
        </div>
        <ChatPrivacy
          v-if="live && chat.kind === 'direct' && !people[chat.id]?.isBot"
          :key="chat.id"
          :live="live"
          :peer="chat.id"
        />
      </template>
      <h3 v-if="media.length" class="section-label">图片与文件</h3>
      <div v-if="live" class="live-files">
        <template v-for="row in chat.messages.slice().reverse()" :key="row.id">
          <AttachmentView
            v-if="row.attachment"
            :row="row"
            :chat="chat"
            compact
            @preview="emit('preview', $event)"
          />
        </template>
      </div>
      <template v-else>
        <div class="media-grid">
          <button v-for="f in media.filter((f) => f.image)" :key="f.url" @click="emit('preview', f)">
            <img :src="f.url" :alt="f.name" />
          </button>
        </div>
        <a
          v-for="f in media.filter((f) => !f.image)"
          :key="f.url"
          :href="f.url"
          :download="f.name"
          class="setting"
        >
          <span class="truncate">{{ f.name }}</span>
          <Download class="end" />
        </a>
      </template>
    </div>
  </aside>
</template>
