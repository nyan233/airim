<script setup lang="ts">
import { computed, ref } from 'vue'
import { Search } from '@lucide/vue'
import type { LiveSession } from './core/session'
const props = defineProps<{ live: LiveSession }>()
const emit = defineEmits<{ open: [id: string] }>()
const directory = props.live.state
const query = ref('')
const results = ref<string[]>([])
const searched = ref(false)
const error = ref('')
const busy = ref(false)
const incoming = computed(() => directory.requests.filter((r) => r.requestedBy !== directory.owner))
const outgoing = computed(
  () => new Set(directory.requests.filter((r) => r.requestedBy === directory.owner).map((r) => String(r.peerId))),
)
async function run(fn: () => Promise<void>) {
  if (busy.value) return
  busy.value = true
  error.value = ''
  try {
    await fn()
  } catch (e) {
    error.value = props.live.actionError(e)
  } finally {
    busy.value = false
  }
}
function search() {
  const name = query.value.trim()
  if (!name) return
  void run(async () => {
    results.value = await props.live.search(name)
    searched.value = true
  })
}
</script>
<template>
  <form class="people-search" @submit.prevent="search">
    <div class="search-box">
      <Search :size="16" />
      <input v-model="query" placeholder="按名字搜索用户" aria-label="按名字搜索用户" :disabled="busy" autofocus />
    </div>
    <button class="primary" :disabled="busy || !query.trim()">搜索</button>
  </form>
  <p v-if="error" class="form-error" role="alert">{{ error }}</p>
  <template v-if="incoming.length">
    <h3 class="section-label">收到的好友申请</h3>
    <div v-for="r in incoming" :key="String(r.peerId)" class="friend-row">
      <img class="avatar" :src="live.portrait(String(r.peerId))" alt="" />
      <strong class="truncate">{{ directory.people[String(r.peerId)].name }}</strong>
      <button :disabled="busy" @click="run(() => live.respond(r, false))">拒绝</button>
      <button class="link-btn" :disabled="busy" @click="run(() => live.respond(r, true))">同意</button>
    </div>
  </template>
  <h3 v-if="results.length" class="section-label">搜索结果</h3>
  <div v-for="id in results" :key="id" class="friend-row">
    <img class="avatar" :src="live.portrait(id)" alt="" />
    <span class="truncate">
      <strong>{{ directory.people[id].name }}</strong>
      <small class="truncate">{{ directory.people[id].signature || '暂无签名' }}</small>
    </span>
    <button v-if="directory.people[id].friend" class="link-btn" @click="emit('open', id)">发消息</button>
    <span v-else-if="outgoing.has(id)">已申请</span>
    <button
      v-else-if="!incoming.some((r) => String(r.peerId) === id)"
      class="link-btn"
      :disabled="busy"
      @click="run(() => live.add(id))"
    >
      申请添加
    </button>
  </div>
  <p v-if="!incoming.length && !results.length && !busy && !error" class="hint">
    {{ searched ? '未找到匹配的用户' : '暂无待处理的好友申请' }}
  </p>
</template>
