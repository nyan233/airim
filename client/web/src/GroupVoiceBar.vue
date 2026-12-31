<script setup lang="ts">
import { computed, shallowRef, onMounted, onUnmounted, watch } from 'vue'
import { AudioLines, RefreshCw } from '@lucide/vue'
import { workspace } from './context'
import { RpcError } from './core/client'
import { ErrorCode, type GroupVoiceResponse } from './generated/call/api_pb'
import Modal from './Modal.vue'
import VoiceFace from './VoiceFace.vue'
import { useVoicePhotos } from './useVoicePhotos'
const props = defineProps<{ groupId: string }>()
const live = workspace().live!
const voice = live.voice
const s = voice.state
const preview = shallowRef<GroupVoiceResponse>()
const here = computed(() => s.active?.room?.groupId === props.groupId)
const room = computed(() => (here.value ? undefined : preview.value?.room))
const show = shallowRef(false)
const failed = shallowRef(false)
const expanded = shallowRef(false)
const name = computed(
  () => room.value?.groupName || live.state.chats.find((c) => c.groupId === props.groupId)?.name,
)
const photos = useVoicePhotos(
  () => room.value,
  () => (here.value ? [] : (room.value?.members.slice(0, show.value ? 50 : 3) ?? [])),
)
const blocked = shallowRef<string[]>([])
const warn = computed(() => room.value?.members.some((m) => blocked.value.includes(String(m.userId))))
const canJoin = computed(
  () => !full.value && !preview.value?.joinedElsewhere && !s.active && !s.joining && !s.leaving,
)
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
async function confirmEntry() {
  const snapshot = room.value
  expanded.value = false
  blocked.value = []
  if (snapshot) {
    const ids = await live.blocked().catch(() => undefined)
    if (!ids) {
      s.issue = '无法核对屏蔽名单，请稍后重试'
      return
    }
    if (room.value?.callId !== snapshot.callId || here.value) return
    blocked.value = ids
  }
  show.value = true
}
function enter() {
  if (!canJoin.value) return
  show.value = false
  void voice.join(props.groupId, room.value?.callId)
}
watch(
  () => s.active?.room?.callId,
  () => {
    preview.value = undefined
    show.value = false
    ++revision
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
    v-if="!here && (failed || (preview && (room || preview.canSpeak || last)))"
    class="voice-bar"
    :class="{ ongoing: !!room }"
  >
    <AudioLines :size="22" />
    <span class="truncate">{{ room ? '群语音 · ' + room.members.length + '/50' : last || '群语音' }}</span>
    <div v-if="room && !preview?.joinedElsewhere" class="previews">
      <VoiceFace
        v-for="m in room.members.slice(0, 3)"
        :key="String(m.userId)"
        :url="photos.get(m.userId)"
        :name="m.name"
      />
    </div>
    <button v-if="failed" @click="refresh"><RefreshCw :size="14" /> 重新加载</button>
    <button v-else-if="preview?.joinedElsewhere" disabled>已在其他设备加入</button>
    <button
      v-else-if="room || preview?.canSpeak"
      :class="{ join: room }"
      :disabled="!canJoin"
      @click="confirmEntry"
    >
      {{ full ? '已满' : room ? '静音加入' : '发起群语音' }}
    </button>
  </div>
  <Modal v-if="show" title="群语音" @close="show = false">
    <div class="admission">
      <AudioLines :size="34" />
      <h2 class="truncate">{{ name }}</h2>
      <template v-if="room">
        <p class="count">{{ room.members.length }} / 50 人</p>
        <div class="roster">
          <div v-for="m in room.members.slice(0, expanded ? 50 : 5)" :key="String(m.userId)" :title="m.name">
            <VoiceFace :name="m.name" :url="photos.get(m.userId)" />
            <span class="truncate">{{ m.name }}</span>
          </div>
        </div>
        <button v-if="!expanded && room.members.length > 5" class="expand" @click="expanded = true">
          查看全部 {{ room.members.length }} 人
        </button>
      </template>
      <p>群内成员都可以加入，最多 50 人。默认关麦，不会呼叫全群。</p>
      <p v-if="warn" role="alert">你屏蔽的成员在场。加入后，你们仍能听到彼此的声音。</p>
      <div class="entry-actions">
        <button @click="show = false">取消</button>
        <button class="primary" :disabled="!canJoin" @click="enter">
          {{ full ? '已满' : room ? '静音加入' : '发起群语音' }}
        </button>
      </div>
    </div>
  </Modal>
</template>
<style scoped>
.voice-bar {
  display: flex;
  align-items: center;
  color: var(--secondary);
  gap: 9px;
  padding: 4px var(--space);
  min-height: 48px;
  font-size: 13px;
  background: var(--surface);
  border-bottom: 1px solid var(--outline);
}
.voice-bar.ongoing {
  background: var(--selected);
  color: var(--brand);
  font-weight: 600;
}
.voice-bar button,
.voice-bar svg,
.expand,
.count {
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
.voice-bar .join {
  background: #07865f;
  color: white;
  min-height: 34px;
  padding: 0 16px;
  font-size: 13px;
  border-radius: 24px;
}
.join:hover:not(:disabled) {
  background: #056d4e;
}
.previews {
  display: flex;
  padding-left: 7px;
  --face: 26px;
}
.previews > * {
  margin-left: -7px;
  border: 2px solid var(--selected);
}
.admission {
  text-align: center;
}
.admission > svg {
  color: var(--brand);
  margin: 0 auto 10px;
}
.admission h2 {
  font-size: 20px;
}
.admission p {
  margin: 12px 0;
  color: var(--secondary);
  line-height: 1.7;
  overflow-wrap: anywhere;
}
.admission [role='alert'] {
  color: var(--red);
}
.roster {
  display: flex;
  justify-content: center;
  flex-wrap: wrap;
  row-gap: 12px;
  max-height: 32dvh;
  overflow: auto;
  font-size: 12px;
}
.roster > div {
  width: 20%;
  padding: 0 3px;
}
.roster .truncate {
  margin-top: 4px;
}
.expand {
  margin: 10px auto 0;
  padding: 4px 12px;
}
.entry-actions {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
  margin-top: 18px;
}
.entry-actions > :first-child {
  border-radius: 9px;
  background: var(--soft);
}
@media (max-width: 355px) {
  .previews {
    display: none;
  }
}
</style>
