<script setup lang="ts">
import { computed, ref, onMounted, onUnmounted, watch } from 'vue'
import { Download, LoaderCircle, RotateCw, Image } from '@lucide/vue'
import { workspace } from './context'
import { fileSize, type Message, type Chat, type Attachment } from './chat'

const props = defineProps<{ chat: Chat; row: Message; compact?: boolean }>()
const emit = defineEmits<{ preview: [file: Attachment]; resized: [] }>()
const { live } = workspace()
const file = computed(() => props.row.attachment!)
const root = ref<HTMLElement>()
const visible = ref(false)
let observer: IntersectionObserver
onMounted(() => {
  observer = new IntersectionObserver(
    (entries) => {
      visible.value = entries.some((e) => e.isIntersecting)
    },
    { rootMargin: '160px' },
  )
  observer.observe(root.value!)
})
onUnmounted(() => observer.disconnect())
watch(
  () => [visible.value, props.row.remoteId],
  () => {
    if (visible.value && props.row.remoteId) void live?.media.load(props.chat, props.row)
  },
)
async function open() {
  if (file.value?.image && file.value.url) return emit('preview', file.value)
  if (!props.row.remoteId || file.value?.progress !== undefined) return
  await live?.media.load(props.chat, props.row, true)
  if (file.value?.image && file.value.url) emit('preview', file.value)
}
function invalidImage() {
  const item = file.value
  if (!item || item.removed) return
  URL.revokeObjectURL(item.url)
  item.url = ''
  item.image = false
}
const label = computed(() => {
  const f = file.value
  if (f.error) return '重试下载 ' + f.name
  if (f.image && f.url) return '预览 ' + f.name
  return (f.image ? '加载 ' : '下载 ') + f.name
})
const status = computed(() => {
  const item = file.value
  if (item.error) return item.error + ' · 点击重试'
  if (item.progress !== undefined) return item.progress ? '下载中 ' + item.progress + '%' : '正在加载…'
  if (!item.size) return '获取附件信息'
  return fileSize(item.size) + (item.image ? ' · 点击加载' : '')
})
</script>
<template>
  <div ref="root" class="attachment-view" :class="{ compact }">
    <button v-if="file.image && file.url" class="photo" :aria-label="label" @click="open">
      <img :src="file.url" :alt="file.name" @load="emit('resized')" @error="invalidImage" />
    </button>
    <button
      v-else
      class="bubble document"
      :aria-label="label"
      :disabled="file.progress !== undefined || !row.remoteId"
      @click="open"
    >
      <span v-if="file.image" class="doc-icon"><Image :size="20" /></span>
      <span v-else-if="file.name.toLowerCase().endsWith('.pdf')" class="pdf-icon">PDF</span>
      <span v-else class="doc-icon">
        {{ file.name.includes('.') ? file.name.split('.').at(-1)?.slice(0, 4).toUpperCase() : 'FILE' }}
      </span>
      <span class="file-info">
        <strong class="truncate">{{ file.name }}</strong>
        <small :class="{ 'send-error': file.error }">{{ status }}</small>
      </span>
      <span class="download">
        <LoaderCircle v-if="file.progress !== undefined" class="spinning" :size="17" />
        <RotateCw v-else-if="file.error" :size="17" />
        <Download v-else :size="17" />
      </span>
    </button>
    <div v-if="!compact && row.text" class="attachment-caption">{{ row.text }}</div>
  </div>
</template>
