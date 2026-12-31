<script setup lang="ts">
import { computed, shallowRef, onMounted, onUnmounted, watch } from 'vue'
import { AudioLines, RefreshCw } from '@lucide/vue'
import { workspace } from './context'
import { RpcError } from './core/client'
import { ErrorCode, type GroupVoiceResponse } from './generated/call/api_pb'
import Modal from './Modal.vue'
const props = defineProps<{ groupId: string }>()
const live = workspace().live!
const voice = live.voice
const s = voice.state
const preview = shallowRef<GroupVoiceResponse>()
const here = computed(() => s.active?.room?.groupId === props.groupId)
const room = computed(() => (here.value ? s.active?.room : preview.value?.room))
const show = shallowRef(false)
const failed = shallowRef(false)
const full = computed(() => (room.value?.members.length ?? 0) >= 50)
const last = computed(() => {
  const r = preview.value?.lastCall
  if (!r) return ''
  const n = Math.floor(Number(r.endedAtMs - r.connectedAtMs) / 1000)
  return '上次群语音 ' + Math.floor(n / 60) + ':' + String(n % 60).padStart(2, '0')
})
let timer: ReturnType<typeof setInterval>
let revision = 0
async function refresh() {
  if (here.value || document.hidden) return
  const current = ++revision
  try {
    const r = await voice.preview(props.groupId)
    if (current !== revision) return
    if (show.value && r.room?.callId !== preview.value?.room?.callId) show.value = false
    preview.value = r
    failed.value = false
  } catch (e) {
    if (current !== revision) return
    failed.value = !(
      e instanceof RpcError &&
      e.status.source === 'call' &&
      e.status.code === ErrorCode.CALL_VOICE_DISABLED
    )
    preview.value = undefined
    show.value = false
  }
}
const warn = shallowRef(false)
async function confirmEntry() {
  const snapshot = room.value
  warn.value = false
  if (snapshot) {
    const blocked = await live.blocked().catch(() => undefined)
    if (!blocked) {
      s.issue = '无法核对屏蔽名单，请稍后重试'
      return
    }
    if (room.value?.callId !== snapshot.callId || here.value) return
    warn.value = snapshot.members.some((m) => blocked.includes(String(m.userId)))
  }
  show.value = true
}
function enter() {
  show.value = false
  void voice.join(props.groupId, room.value?.callId)
}
watch(
  () => s.active?.room?.callId,
  () => {
    if (!here.value) void refresh()
  },
)
onMounted(() => {
  void refresh()
  timer = setInterval(refresh, 7000)
  document.addEventListener('visibilitychange', refresh)
})
onUnmounted(() => {
  ++revision
  clearInterval(timer)
  document.removeEventListener('visibilitychange', refresh)
})
</script>
<template>
  <div
    v-if="here || failed || (preview && (room || preview.canSpeak || last))"
    class="voice-bar"
    :class="{ ongoing: !!room }"
  >
    <AudioLines :size="18" />
    <span class="truncate">{{ room ? '群语音 · ' + room.members.length + '/50' : last || '群语音' }}</span>
    <button v-if="here" @click="s.mini = false">返回通话</button>
    <button v-else-if="failed" @click="refresh"><RefreshCw :size="14" /> 重新加载</button>
    <button v-else-if="preview?.joinedElsewhere" disabled>已在其他设备加入</button>
    <button
      v-else-if="room || preview?.canSpeak"
      :disabled="full || !!s.active || s.joining || s.leaving"
      @click="confirmEntry"
    >
      {{ full ? '已满' : room ? '静音加入' : '发起群语音' }}
    </button>
  </div>
  <Modal v-if="show" title="群语音" @close="show = false">
    <p>群内成员都可以加入，最多 50 人。默认关麦，不会呼叫全群。</p>
    <p v-if="warn" role="alert">你屏蔽的成员在场。加入后，你们仍能听到彼此的声音。</p>
    <p v-if="room" class="roster">{{ room.members.map((m) => m.name).join('、') }}</p>
    <button class="primary full" :disabled="full || s.joining" @click="enter">
      {{ room ? '静音加入' : '发起群语音' }}
    </button>
  </Modal>
</template>
<style scoped>
.voice-bar {
  display: flex;
  align-items: center;
  color: var(--secondary);
  gap: 9px;
  padding: 0 var(--space);
  min-height: 40px;
  font-size: 13px;
  background: var(--surface);
  border-bottom: 1px solid var(--outline);
}
.voice-bar.ongoing {
  background: var(--selected);
}
.voice-bar button,
.voice-bar svg {
  color: var(--brand);
  flex-shrink: 0;
}
.voice-bar button {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-left: auto;
  min-height: 38px;
  font-weight: 600;
}
p {
  margin: 0 0 16px;
  color: var(--secondary);
  line-height: 1.7;
  overflow-wrap: anywhere;
}
.roster {
  max-height: 32dvh;
  overflow: auto;
}
</style>
