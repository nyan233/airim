<script setup lang="ts">
import { computed, ref, onMounted, onUnmounted, watch } from 'vue'
import { Download, RotateCw, Image } from '@lucide/vue'
import MediaProgressRing from './MediaProgressRing.vue'
import { workspace } from './context'
import { fileSize, type Message, type Chat, type Attachment } from './chat'

const props = defineProps<{ chat: Chat; row: Message; compact?: boolean }>()
const emit = defineEmits<{ preview: [file: Attachment]; resized: []; menu: [event: PointerEvent] }>()
const { live } = workspace()
const file = computed(() => props.row.attachment!)
const root = ref<HTMLElement>()
const visible = ref(false)
let observer: IntersectionObserver | undefined
onMounted(() => {
  if (!live) return
  observer = new IntersectionObserver(
    (entries) => {
      visible.value = entries.some((e) => e.isIntersecting)
    },
    { rootMargin: '160px' },
  )
  observer.observe(root.value!)
})
let press: ReturnType<typeof setTimeout> | undefined
let held = false
function startPress(e: PointerEvent) {
  cancelPress()
  held = false
  if (props.compact || e.pointerType === 'mouse' || !e.isPrimary) return
  press = setTimeout(() => {
    held = true
    emit('menu', e)
  }, 480)
}
function cancelPress() {
  clearTimeout(press)
}
function finishTouch(e: TouchEvent) {
  // A touch can produce a compatibility click on the menu that just opened.
  if (held && e.cancelable) e.preventDefault()
}
onUnmounted(() => {
  observer?.disconnect()
  cancelPress()
})
watch(
  () => [visible.value, props.row.remoteId],
  () => {
    if (visible.value && props.row.remoteId) void live?.media.load(props.chat, props.row)
  },
)
async function open(e: MouseEvent) {
  if (held && e.detail) return
  const item = file.value
  if (!item || item.removed) return
  if (item.image && item.url) return emit('preview', item)
  if (!props.row.remoteId || item.progress !== undefined) return
  await live?.media.load(props.chat, props.row, true)
  if (root.value && item === file.value && !item.removed && item.image && item.url) emit('preview', item)
}
function invalidImage() {
  const item = file.value
  if (!item || item.removed) return
  URL.revokeObjectURL(item.url)
  item.url = ''
  item.image = false
}
const status = computed(() => {
  const item = file.value
  if (item.error) return item.error + ' · 点击重试'
  if (item.progress !== undefined) return item.progress ? '下载中 ' + item.progress + '%' : '正在加载…'
  if (!item.size) return '获取附件信息'
  return item.image ? '点击加载图片' : fileSize(item.size)
})
const label = computed(() => {
  const f = file.value
  if (f.progress !== undefined) return status.value + ' ' + f.name
  if (f.error) return '重试下载 ' + f.name
  if (f.image && f.url) return '预览 ' + f.name
  return (f.image ? '加载 ' : '下载 ') + f.name
})
</script>
<template>
  <div ref="root" class="attachment-view" :class="{ compact }">
    <button
      v-if="file.image"
      class="photo"
      :aria-label="label"
      @click="open"
      @pointerdown="startPress"
      @pointerup="cancelPress"
      @pointercancel="cancelPress"
      @pointerleave="cancelPress"
      @touchend="finishTouch"
    >
      <img
        v-if="file.url"
        :src="file.url"
        :alt="file.name"
        draggable="false"
        @load="emit('resized')"
        @error="invalidImage"
      />
      <span v-else class="photo-placeholder" :class="{ 'send-error': file.error }">
        <MediaProgressRing
          v-if="file.progress !== undefined"
          label="图片下载进度"
          :value="file.progress || undefined"
        />
        <RotateCw v-else-if="file.error" :size="20" />
        <Image v-else :size="20" />
        {{ status }}
      </span>
    </button>
    <button
      v-else
      class="bubble document"
      :aria-label="label"
      :aria-busy="file.progress !== undefined"
      :disabled="file.progress !== undefined || !row.remoteId"
      @click="open"
    >
      <span v-if="file.name.toLowerCase().endsWith('.pdf')" class="pdf-icon">PDF</span>
      <span v-else class="doc-icon">
        {{ file.name.includes('.') ? file.name.split('.').at(-1)?.slice(0, 4).toUpperCase() : 'FILE' }}
      </span>
      <span class="file-info">
        <strong class="truncate">{{ file.name }}</strong>
        <small :class="{ 'send-error': file.error }">{{ status }}</small>
      </span>
      <span class="download">
        <MediaProgressRing
          v-if="file.progress !== undefined"
          label="附件下载进度"
          :value="file.progress || undefined"
        />
        <RotateCw v-else-if="file.error" :size="17" />
        <Download v-else :size="17" />
      </span>
    </button>
    <div v-if="!compact && row.text" class="attachment-caption">{{ row.text }}</div>
  </div>
</template>

<style scoped>
.document[aria-busy="true"] { opacity: 1; cursor: progress }
</style>
