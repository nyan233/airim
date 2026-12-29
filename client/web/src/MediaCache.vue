<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { Check, File, Film, Image, Images, Mic } from '@lucide/vue'
import { fileSize, type Chat } from './chat'
import { categories, type CacheKind, type Usage } from './core/vault'
import type { MediaTransfer } from './core/media'

const props = defineProps<{ media: MediaTransfer; chats: Chat[] }>()
const labels = { image: '图片原图', thumbnail: '缩略图', audio: '语音与音频', video: '视频', file: '文件' }
const icons = { image: Images, thumbnail: Image, audio: Mic, video: Film, file: File }
const usage = ref<Usage>()
const selected = ref<CacheKind[]>([])
const busy = ref(true)
const error = ref('')
const confirming = ref(false)
const feedback = ref('')
const available = computed(() => categories.filter(k => usage.value?.[k].count))
const all = computed(() => selected.value.length === available.value.length)
function bytes(kinds: readonly CacheKind[], source = usage.value) {
  return kinds.reduce((sum, k) => sum + (source?.[k].bytes ?? 0), 0)
}
async function refresh(clear = false) {
  if (clear && (!confirming.value || !selected.value.length || busy.value)) return
  busy.value = true
  confirming.value = false
  feedback.value = error.value = ''
  try {
    if (clear) {
      const previous = await props.media.clear(new Set(selected.value), props.chats)
      feedback.value = '已清理 ' + fileSize(bytes(selected.value, previous))
    }
    selected.value = []
    usage.value = await props.media.usage()
  } catch {
    usage.value = undefined
    error.value = '无法访问此账号的缓存，请检查浏览器的站点存储权限后重试。'
  } finally {
    busy.value = false
  }
}
onMounted(() => refresh())
</script>

<template>
  <section class="cache-panel" :aria-busy="busy">
    <p v-if="busy" role="status">正在处理…</p>
    <template v-else-if="error">
      <p role="alert">{{ error }}</p>
      <button class="link-btn" @click="refresh()">重试</button>
    </template>
    <template v-else-if="confirming">
      <h3>清理所选媒体缓存？</h3>
      <p>{{ selected.map(k => labels[k]).join(' · ') }}</p>
      <p>已过期的附件清理后可能无法重新下载。聊天记录和已另存的文件会保留。</p>
      <footer>
        <button class="link-btn" @click="confirming = false">取消</button>
        <button class="primary destructive" @click="refresh(true)">确认清理 {{ fileSize(bytes(selected)) }}</button>
      </footer>
    </template>
    <template v-else-if="usage">
      <strong class="total">{{ fileSize(bytes(categories)) }}</strong>
      <p>仅统计当前账号的聊天附件。缓存总量只受浏览器可用空间限制。</p>
      <p v-if="feedback" class="feedback" role="status">{{ feedback }}</p>
      <p v-if="!available.length" class="empty">暂无媒体缓存</p>
      <template v-else>
        <label v-for="k in categories" :key="k" class="choice" :class="{ inactive: !usage[k].count }">
          <input v-model="selected" type="checkbox" :value="k" :disabled="!usage[k].count" />
          <span class="box"><Check :size="14" /></span>
          <component :is="icons[k]" :size="17" aria-hidden="true" />
          <span>{{ labels[k] }}</span>
          <small>{{ usage[k].count }} 项 · {{ fileSize(usage[k].bytes) }}</small>
        </label>
        <footer>
          <button class="link-btn" @click="selected = all ? [] : [...available]">{{ all ? '取消全选' : '全选' }}</button>
          <button class="primary" :disabled="!selected.length" @click="confirming = true">
            清理 {{ selected.length ? fileSize(bytes(selected)) : '' }}
          </button>
        </footer>
      </template>
    </template>
  </section>
</template>

<style scoped>
.cache-panel p { color: var(--secondary); line-height: 1.65; font-size: 13px; margin: 10px 0 16px }
.cache-panel .total { font-size: 30px; font-weight: 600; letter-spacing: -.02em }
.cache-panel .feedback { color: var(--primary) }
.choice { gap: 9px; flex-wrap: wrap; padding: 8px 0 }
.choice .box { margin-left: 0 }
.choice input:not(:checked) + .box svg { visibility: hidden }
.choice small { margin-left: auto; color: var(--secondary); font-variant-numeric: tabular-nums }
.inactive { opacity: .55; cursor: default }
footer { display: flex; align-items: center; justify-content: space-between; margin-top: 16px; gap: 8px; flex-wrap: wrap }
footer .destructive, footer .destructive:not(:disabled):hover { background: #bb3539 }
</style>
