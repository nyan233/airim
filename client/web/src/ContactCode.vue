<script setup lang="ts">
import { onMounted, ref } from 'vue'
import type { LiveSession } from './core/session'
import MediaProgressRing from './MediaProgressRing.vue'

const props = defineProps<{ live: LiveSession }>()
const image = ref('')
const expires = ref('')
const busy = ref(false)
const error = ref('')
async function load(refresh = false) {
  if (busy.value || (refresh && !confirm('刷新后之前分享的二维码会立即失效，继续刷新？'))) return
  busy.value = true
  error.value = image.value = ''
  try {
    const { default: encode } = await import('qrcode-generator')
    const { bytes, expires: until } = await props.live.myCode(refresh)
    // The native scanner reads one raw byte segment, not UTF-8 or a URL.
    const qr = encode(0, 'M')
    qr.addData(String.fromCharCode(...bytes), 'Byte')
    qr.make()
    const canvas = document.createElement('canvas')
    const ctx = canvas.getContext('2d')!
    const n = qr.getModuleCount()
    canvas.width = canvas.height = (n + 8) * 8
    ctx.fillStyle = 'white'
    ctx.fillRect(0,0,canvas.width,canvas.height)
    ctx.fillStyle = 'black'
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
      if (qr.isDark(y,x)) ctx.fillRect((x+4)*8,(y+4)*8,8,8)
    }
    image.value = canvas.toDataURL()
    expires.value = new Date(until).toLocaleString()
  } catch (e) {
    error.value = props.live.actionError(e)
  } finally { busy.value = false }
}
onMounted(() => load())
</script>

<template>
  <div class="account-block qr">
    <MediaProgressRing v-if="busy" label="正在获取二维码" />
    <template v-if="image">
      <strong>{{ live.state.people.me.name }}</strong>
      <img :src="image" alt="我的二维码" />
      <p>有效期至 {{ expires }}</p>
      <a class="primary" :href="image" download="AirIM-QR.png">保存图片</a>
    </template>
    <p v-if="error" role="alert">{{ error }}</p>
    <button v-if="!busy" class="link-btn" @click="load(!!image)">{{ image ? '刷新二维码' : '重试' }}</button>
  </div>
</template>
<style scoped>
.qr { display:grid; justify-items:center; gap:16px; overflow-wrap:anywhere }
.qr img { width:min(100%,320px); image-rendering:pixelated }
</style>
