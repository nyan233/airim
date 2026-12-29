<script setup lang="ts">
import { computed, ref, onMounted, onUnmounted, watch } from 'vue'
import { Download, RotateCw, Image, X } from '@lucide/vue'
import MediaProgressRing from './MediaProgressRing.vue'
import { workspace } from './context'
import { fileSize, releaseThumbnail, type Message, type Chat, type Attachment } from './chat'

const props = defineProps<{ chat: Chat; row: Message; compact?: boolean }>()
const emit = defineEmits<{ preview: [file: Attachment]; resized: []; menu: [event: PointerEvent] }>()
const { live } = workspace()
const file = computed(() => props.row.attachment!)
const transferring = computed(() => !props.compact &&
  ['queued', 'uploading', 'verifying'].includes(props.row.sending ?? ''))
const video = ref('')
watch(() => file.value?.file, (source, _, cleanup) => {
  video.value = ''
  if (props.compact || !source?.type.startsWith('video/')) return
  const url = URL.createObjectURL(source)
  video.value = url
  cleanup(() => URL.revokeObjectURL(url))
}, { immediate: true })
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
  () => [visible.value, props.row.remoteId, file.value?.downloaded],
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
function invalidImage(event: Event) {
  const item = file.value
  if (!item || item.removed) return
  const failed = (event.target as HTMLImageElement).currentSrc
  if (failed === item.thumbnailUrl || !item.url) {
    releaseThumbnail(item)
    return
  }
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
  <div ref="root" class="attachment-view" :class="{ compact, transferring }">
    <div v-if="video" class="video-draft">
      <video muted playsinline preload="metadata" :src="video" />
      <small class="truncate">{{ file.name }} · {{ fileSize(file.size) }}</small>
    </div>
    <button
      v-else-if="file.image"
      class="photo"
      :aria-label="label"
      :aria-busy="file.progress !== undefined"
      @click="open"
      @pointerdown="startPress"
      @pointerup="cancelPress"
      @pointercancel="cancelPress"
      @pointerleave="cancelPress"
      @touchend="finishTouch"
    >
      <img
        v-if="file.url || file.thumbnailUrl"
        :class="{ thumbnail: !file.url }"
        :src="file.url || file.thumbnailUrl"
        :alt="file.name"
        referrerpolicy="no-referrer"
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
      <span
        v-if="file.thumbnailUrl && !file.url && (file.progress !== undefined || file.error)"
        class="photo-overlay"
      >
        <span class="photo-transfer">
          <RotateCw v-if="file.error" :size="20" />
          <template v-else>
            <MediaProgressRing label="图片下载进度" :value="file.progress || undefined" />
            <span v-if="file.progress" aria-hidden="true">{{ file.progress }}%</span>
          </template>
        </span>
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
      <span v-if="!transferring" class="download">
        <MediaProgressRing
          v-if="file.progress !== undefined"
          label="附件下载进度"
          :value="file.progress || undefined"
        />
        <RotateCw v-else-if="file.error" :size="17" />
        <Download v-else :size="17" />
      </span>
    </button>
    <button
      v-if="transferring" class="upload-ring" :class="{ overlay: file.image || !!video }"
      :aria-label="'取消上传 ' + file.name" title="取消上传"
      :aria-description="row.uploadProgress == null ? '正在上传' : '已上传 ' + Math.floor(row.uploadProgress) + '%'"
      @click.stop="live?.cancelUpload(row)"
    >
      <MediaProgressRing
        :label="'上传 ' + file.name"
        :value="row.sending === 'uploading' ? row.uploadProgress : undefined"
      />
      <X class="cancel-icon" :size="17" aria-hidden="true" />
    </button>
    <div v-if="!compact && row.text" class="attachment-caption">{{ row.text }}</div>
  </div>
</template>

<style scoped>
.transferring { position: relative; max-width: 100% }
.video-draft { width: min(280px, 54cqw); aspect-ratio: 16 / 9; position: relative; background: #1f2d30; border-radius: 10px; overflow: hidden }
.video-draft video { width: 100%; height: 100%; object-fit: cover; pointer-events: none }
.video-draft small { position: absolute; bottom: 6px; left: 6px; max-width: calc(100% - 12px); background: #0008; color: white; padding: 2px 6px; border-radius: 4px }
.transferring .photo { min-width: 60px; min-height: 60px }
.transferring .document { padding-right: 62px; opacity: 1 }
.upload-ring {
  display: grid; place-items: center; position: absolute; right: 10px; top: 50%; transform: translateY(-50%);
  width: 44px; height: 44px; background: rgb(7 157 116 / 4%); border-radius: 50%; color: var(--brand);
}
.upload-ring > * { grid-area: 1 / 1 }
.upload-ring .media-ring { width: 100%; height: 100%; stroke-width: 1.3; color: inherit; opacity: .72 }
.upload-ring.overlay {
  width: 52px; height: 52px; right: 50%; transform: translate(50%, -50%);
  background: rgb(12 29 29 / 18%); color: white;
}
.overlay > * { filter: drop-shadow(0 1px 1px rgb(0 14 16 / 45%)) }
.overlay .media-ring { opacity: .82 }
.overlay:is(:hover, :focus-visible) { background: rgb(12 29 29 / 34%) }
@media (hover: hover) and (pointer: fine) {
  .upload-ring:not(:hover,:focus-visible) .cancel-icon { visibility: hidden }
}
.document[aria-busy="true"] { opacity: 1; cursor: progress }
.photo { position: relative }
.photo[aria-busy="true"] { cursor: progress }
.photo-overlay {
  position: absolute; inset: 0; display: grid; place-items: center;
  container-type: size; pointer-events: none;
}
.photo-transfer {
  display: grid; place-items: center; width: min(60px, 94cqmin); aspect-ratio: 1;
  border-radius: 50%; background: rgb(0 0 0 / 65%); color: #fff;
  font-size: min(12px, 19cqmin); font-weight: 600; font-variant-numeric: tabular-nums;
}
.photo-transfer > * { grid-area: 1 / 1 }
.photo-transfer .media-ring { width: 80%; height: 80%; color: inherit; stroke-width: 1.8 }
</style>
