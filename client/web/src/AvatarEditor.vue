<script setup lang="ts">
import { onUnmounted, ref, watch } from 'vue'
import { RotateCcw, ZoomIn } from '@lucide/vue'
import { workspace } from './context'
import MediaProgressRing from './MediaProgressRing.vue'

const props = defineProps<{ file: File; background?: boolean; saveImage?: (png: Blob, id: string) => Promise<void> }>()
const ratio = props.background ? 2.5 : 1
const progress = ref<number>()
const emit = defineEmits<{ replace: []; close: []; saving: [busy: boolean] }>()
const { live, people } = workspace()
const canvas = ref<HTMLCanvasElement>()
const zoom = ref(1)
const ready = ref(false)
const busy = ref(false)
const error = ref('')
let image: ImageBitmap | undefined
let left = 0
let top = 0
let side = 0
let pending: { png: Blob; requestId: string; fileId?: string } | undefined
let closed = false

type Point = { x: number; y: number }
const center = { x: 0.5, y: 0.5 }
const pointers = new Map<number, Point>()
const clamp = (n: number, min: number, max: number) => Math.max(min, Math.min(n, max))

// Only export the visible crop, without the original photo metadata.
function draw() {
  const target = canvas.value!
  const ctx = target.getContext('2d')!
  ctx.fillStyle = 'white'
  ctx.fillRect(0, 0, target.width, target.height)
  ctx.imageSmoothingQuality = 'high'
  ctx.drawImage(image!, left, top, side, side / ratio, 0, 0, target.width, target.height)
  pending = undefined
}
function reset() {
  zoom.value = 1
  side = Math.min(image!.width, image!.height * ratio)
  left = (image!.width - side) / 2
  top = (image!.height - side / ratio) / 2
  draw()
}
// Keep the source pixel under the finger in place while zooming.
function adjust(scale: number, from = center, to = from) {
  if (!image || busy.value) return
  zoom.value = clamp(scale, 1, 4)
  const next = Math.min(image.width, image.height * ratio) / zoom.value
  left = clamp(left + from.x * side - to.x * next, 0, image.width - next)
  top = clamp(top + (from.y * side - to.y * next) / ratio, 0, image.height - next / ratio)
  side = next
  draw()
}
function point(e: MouseEvent) {
  const box = canvas.value!.getBoundingClientRect()
  return { x: (e.clientX - box.left) / box.width, y: (e.clientY - box.top) / box.height }
}
function start(e: PointerEvent) {
  if (busy.value || e.button !== 0 || pointers.size >= 2) return
  canvas.value!.setPointerCapture(e.pointerId)
  pointers.set(e.pointerId, point(e))
}
function move(e: PointerEvent) {
  const from = pointers.get(e.pointerId)
  if (!from) return
  const to = point(e)
  pointers.set(e.pointerId, to)
  for (const [id, other] of pointers) {
    if (id === e.pointerId) continue
    const distance = (p: Point) => Math.hypot(p.x - other.x, (p.y - other.y) / ratio)
    const midpoint = (p: Point) => ({ x: (p.x + other.x) / 2, y: (p.y + other.y) / 2 })
    if (distance(from) > 0) adjust(zoom.value * distance(to) / distance(from), midpoint(from), midpoint(to))
    return
  }
  adjust(zoom.value, from, to)
}
function pan(e: KeyboardEvent) {
  const delta: Record<string, Point> = {
    ArrowLeft: { x: -0.05, y: 0 }, ArrowRight: { x: 0.05, y: 0 },
    ArrowUp: { x: 0, y: -0.05 }, ArrowDown: { x: 0, y: 0.05 },
  }
  if (!delta[e.key]) return
  e.preventDefault()
  adjust(zoom.value, { x: 0, y: 0 }, delta[e.key])
}

watch(() => props.file, async (file, _, onCleanup) => {
  let stale = false
  onCleanup(() => (stale = true))
  busy.value = true
  ready.value = false
  error.value = ''
  try {
    if (!/^image\/(png|jpeg|webp|avif)$/i.test(file.type)) throw new Error('请选择 JPG、PNG、WebP 或 AVIF 图片')
    if (file.size > 20 * 1024 * 1024) throw new Error('请选择 20 MiB 以内的图片')
    const next = await createImageBitmap(file)
    if (stale) return next.close()
    if (next.width > 10000 || next.height > 10000 || next.width * next.height > 32000000) {
      next.close()
      throw new Error('请降低图片分辨率后重试')
    }
    image?.close()
    image = next
    pointers.clear()
    reset()
    ready.value = true
  } catch (e) {
    if (!stale) error.value = e instanceof Error && !(e instanceof DOMException) ? e.message : '无法读取图片，请换一张'
  } finally {
    if (!stale) busy.value = false
  }
}, { immediate: true })

async function save() {
  if (busy.value || !ready.value) return
  busy.value = true
  error.value = ''
  emit('saving', true)
  try {
    if (!pending) {
      const png = await new Promise<Blob | null>((resolve) => canvas.value!.toBlob(resolve, 'image/png'))
      if (closed) return
      if (!png) throw new Error('无法生成图片，请换一张')
      pending = { png, requestId: live ? crypto.randomUUID() : '' }
    }
    if (props.saveImage) await props.saveImage(pending.png,pending.requestId)
    else if (props.background) {
      if (live) {
        pending.fileId ??= await live.uploadBackground(pending.png, pending.requestId, (v) => progress.value = 100 * v)
        if (closed) return
        await live.saveBackground({ fileId: pending.fileId })
      } else {
        const old = people.me.background?.previewUrl
        people.me.background = { previewUrl: URL.createObjectURL(pending.png) }
        if (old?.startsWith('blob:')) URL.revokeObjectURL(old)
      }
    } else if (live) await live.saveAvatar(pending.png, pending.requestId)
    else {
      if (people.me.avatar) URL.revokeObjectURL(people.me.avatar)
      people.me.avatar = URL.createObjectURL(pending.png)
    }
    if (!closed) emit('close')
  } catch (e) {
    error.value = live ? live.actionError(e) : '保存失败，请重试'
  } finally {
    busy.value = false
    progress.value = undefined
    emit('saving', false)
  }
}
onUnmounted(() => {
  closed = true
  emit('saving', false)
  image?.close()
})
</script>

<template>
  <div class="avatar-editor" :aria-busy="busy">
    <canvas
      v-show="ready"
      ref="canvas"
      :width="background ? 1500 : 1024"
      :height="background ? 600 : 1024"
      :class="{ banner: background }"
      tabindex="0"
      :aria-label="(background ? '背景预览' : '新头像预览') + '，拖动或按方向键调整位置'"
      @pointerdown="start"
      @pointermove="move"
      @lostpointercapture="pointers.delete($event.pointerId)"
      @wheel.prevent="adjust(zoom - $event.deltaY / 400, point($event))"
      @keydown="pan"
    />
    <template v-if="ready">
      <p>拖动图片调整位置，用双指或滑块缩放。</p>
      <div class="crop-tools">
        <ZoomIn :size="19" />
        <input
          type="range"
          :aria-label="background ? '缩放背景' : '缩放头像'"
          :aria-valuetext="Math.round(zoom * 100) + '%'"
          min="1" max="4" step="0.01" :value="zoom" :disabled="busy"
          @input="adjust(($event.target as HTMLInputElement).valueAsNumber)"
        />
        <output>{{ zoom.toFixed(1) }}×</output>
        <button :disabled="busy" @click="reset"><RotateCcw :size="15" />重置</button>
      </div>
    </template>
    <p v-else-if="busy" role="status">正在读取图片…</p>
    <p v-if="error" role="alert">{{ error }}</p>
    <MediaProgressRing v-if="busy" label="处理中" :value="progress" />
    <footer>
      <button :disabled="busy" @click="emit('replace')">换一张</button>
      <button :disabled="busy" @click="emit('close')">取消</button>
      <button class="primary" :disabled="busy || !ready" @click="save">
        {{ busy && ready ? '处理中…' : background ? '保存并展示' : '保存头像' }}
      </button>
    </footer>
  </div>
</template>

<style scoped>
.avatar-editor { color: var(--secondary) }
canvas {
  display: block;
  width: min(100%, 360px, max(160px, 88dvh - 248px));
  height: auto;
  margin: auto;
  outline: 1px solid #0002;
  outline-offset: -1px;
  cursor: grab;
  touch-action: none;
}
canvas:active { cursor: grabbing }
canvas.banner { width: 100%; border-radius: 12px }
footer { flex-wrap: wrap }
p { margin-top: 12px; font-size: 13px; line-height: 1.5; text-align: center }
p[role=alert] { color: var(--red) }
.crop-tools, footer, button { display: flex; align-items: center; gap: 10px }
.crop-tools { margin: 6px 0 12px; font-size: 13px }
input { flex: 1; min-width: 0; height: 44px; cursor: pointer; accent-color: var(--primary) }
input:focus-visible { outline: 2px solid var(--brand) }
output { font-variant-numeric: tabular-nums }
button { gap: 5px; min-height: 44px; padding: 0 8px; border-radius: 9px }
button:not(.primary):not(:disabled):hover { background: var(--hover) }
footer { border-top: 1px solid var(--outline); padding-top: 14px }
footer button:first-child { margin-right: auto; color: var(--brand) }
footer .primary { min-height: 44px; padding-inline: 14px }
</style>
