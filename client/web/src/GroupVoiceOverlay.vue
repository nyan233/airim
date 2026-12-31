<script setup lang="ts">
import { computed, ref, onUnmounted, watch } from 'vue'
import {
  AudioLines,
  ChevronDown,
  ChevronUp,
  Clock,
  LayoutGrid,
  List,
  Mic,
  MicOff,
  Phone,
  Search,
  Volume2,
  UserRoundPlus,
} from '@lucide/vue'
import { workspace } from './context'
import { memberName } from './core/groups'
import { voiceError } from './core/groupVoice'
import type { Member } from './generated/group/api_pb'
import type { VoiceMember } from './generated/call/api_pb'
import { useVoicePhotos } from './useVoicePhotos'
import VoiceFace from './VoiceFace.vue'
import Modal from './Modal.vue'

const live = workspace().live!
const voice = live.voice
const s = voice.state
const room = computed(() => s.active?.room)
const invite = computed(() => s.invitation?.room)
const inviter = computed(() => invite.value?.members.find((m) => m.userId === invite.value?.initiatorId))
const photos = useVoicePhotos(
  () => room.value ?? invite.value,
  () => room.value?.members ?? (inviter.value ? [inviter.value] : []),
)
const manualList = ref<boolean>()
const list = computed(() => manualList.value ?? (room.value?.members.length ?? 0) > 9)
const micDisabled = computed(
  () => !s.connected || s.leaving || s.changing || (!s.mic && (s.recovering || !s.active?.canSpeak)),
)
const talking = (m: VoiceMember) => s.connected && !s.recovering && s.speakers.has(m.identity)
const open = (m: VoiceMember) => (live.state.owner === m.userId ? s.mic : m.mic)
const activity = (m: VoiceMember) =>
  talking(m) ? '正在说话' : !m.connected ? '连接中' : open(m) ? '已开麦' : '已静音'
const speaker = computed(() => room.value?.members.find(talking))
const confirming = ref(false)
const ending = ref(false)
const picking = ref(false)
const loading = ref(false)
const failed = ref(false)
const search = ref('')
const friends = ref<Member[]>([])
const sent = ref(new Set<bigint>())
const sending = ref<bigint>()
const error = ref('')
const now = ref(Date.now())
const remaining = computed(() =>
  Math.min(30, Math.max(0, Math.ceil((Number(s.invitation?.reminderUntilMs ?? 0) - now.value) / 1000))),
)
const elapsed = computed(() => {
  if (s.recovering) return '重连中…'
  if (!s.connected) return '连接中…'
  const start = room.value?.connectedAtMs
  if (!start) return '等待其他成员加入'
  const seconds = Math.max(0, Math.floor((now.value - Number(start)) / 1000))
  return String(Math.floor(seconds / 60)).padStart(2, '0') + ':' + String(seconds % 60).padStart(2, '0')
})
let clock: ReturnType<typeof setInterval>
let revision = 0
watch(
  () => room.value?.callId ?? invite.value?.callId,
  (id) => {
    ++revision
    confirming.value = picking.value = ending.value = false
    manualList.value = undefined
    sending.value = undefined
    friends.value = []
    sent.value.clear()
    clearInterval(clock)
    if (id) {
      now.value = Date.now()
      clock = setInterval(() => {
        now.value = Date.now()
      }, 1000)
    }
  },
  { immediate: true },
)
onUnmounted(() => {
  ++revision
  clearInterval(clock)
})

const targets = computed(() => {
  const q = search.value.toLowerCase().trim()
  const here = new Set(room.value?.members.map((m) => m.userId))
  return friends.value.filter(
    (m) =>
      !m.isBot &&
      m.userId !== live.state.owner &&
      !here.has(m.userId) &&
      [m.card, m.name, String(m.userId)].some((v) => v.toLowerCase().includes(q)),
  )
})
async function pick() {
  const current = ++revision
  const chat = live.state.chats.find((c) => c.groupId === room.value?.groupId)
  picking.value = loading.value = true
  error.value = search.value = ''
  failed.value = false
  friends.value = []
  const ids = Object.keys(live.state.people)
    .filter((key) => /^\d+$/.test(key) && live.state.people[key].friend)
    .map(BigInt)
  try {
    if (!chat) throw new Error()
    for (let i = 0; i < ids.length; i += 100) {
      const r = await live.groupActions.lookup(chat, ids.slice(i, i + 100))
      if (current !== revision || !picking.value) return
      friends.value.push(...r.members)
    }
  } catch {
    if (current === revision) failed.value = true
  } finally {
    if (current === revision) loading.value = false
  }
}
async function remind(id: bigint) {
  if (!s.active?.canRemind || sending.value || sent.value.has(id) || sent.value.size >= 3) return
  const current = room.value?.callId
  sending.value = id
  error.value = ''
  try {
    await voice.remind(id)
    if (current === room.value?.callId) sent.value.add(id)
  } catch (e) {
    if (current === room.value?.callId) error.value = voiceError(e)
  } finally {
    if (current === room.value?.callId) sending.value = undefined
  }
}
async function finish() {
  if (ending.value) return
  ending.value = true
  await voice.end()
  confirming.value = ending.value = false
}
function minimize() {
  s.mini = true
  confirming.value = picking.value = false
}
</script>

<template>
  <Modal v-if="room && !s.mini" class="voice-window" :title="room.groupName || '群语音'" @close="minimize">
    <template #header>
      <div class="gv-top">
        <button class="icon-btn" aria-label="收起" title="收起" @click="minimize">
          <ChevronDown :size="21" />
        </button>
        <strong
          ><AudioLines :size="17" /><span class="voice-title">群语音</span
          ><span class="short-title truncate">{{ room.groupName }}</span></strong
        >
        <button
          class="icon-btn"
          :aria-label="list ? '切换到宫格' : '切换到列表'"
          :title="list ? '切换到宫格' : '切换到列表'"
          @click="manualList = !list"
        >
          <LayoutGrid v-if="list" :size="19" /><List v-else :size="20" />
        </button>
      </div>
    </template>
    <h2 class="truncate" :title="room.groupName">{{ room.groupName }}</h2>
    <div class="gv-status">
      <strong>{{ elapsed }}</strong
      ><span>·</span>{{ room.members.length }} / 50 人
    </div>
    <div :key="String(list)" class="members" :class="list ? 'rows' : 'grid'" role="list" aria-label="通话成员">
      <div v-if="!list && room.members.length === 1" class="solo member" role="listitem">
        <VoiceFace :name="room.members[0].name" :url="photos.get(room.members[0].userId)" />
        <strong class="truncate"
          >{{ room.members[0].name }}{{ live.state.owner === room.members[0].userId ? '（我）' : '' }}</strong
        >
        <p>其他成员可以从群聊静音加入</p>
        <button v-if="s.active?.canRemind" class="add" :disabled="!s.connected" @click="pick">
          <UserRoundPlus :size="18" />提醒群友
        </button>
      </div>
      <template v-else>
        <div
          v-for="m in room.members"
          :key="m.identity"
          role="listitem"
          class="member"
          :class="{ speaking: talking(m) }"
          :title="m.name + ' · ' + activity(m)"
        >
          <div class="portrait">
            <VoiceFace :name="m.name" :url="photos.get(m.userId)" />
            <span class="badge" :class="{ open: open(m) }" aria-hidden="true">
              <AudioLines v-if="talking(m)" :size="15" /><Clock v-else-if="!m.connected" :size="13" />
              <Mic v-else-if="open(m)" :size="13" /><MicOff v-else :size="13" />
            </span>
          </div>
          <div class="label">
            <strong class="truncate">{{ m.name }}{{ live.state.owner === m.userId ? '（我）' : '' }}</strong>
            <span class="activity">{{ activity(m) }}</span>
          </div>
        </div>
      </template>
    </div>
    <div class="feedback">
      <button v-if="s.blocked" class="primary" @click="voice.startAudio()">
        <Volume2 :size="17" />点击播放声音
      </button>
      <div v-else-if="speaker" class="talking">
        <AudioLines :size="16" /><strong class="truncate">{{ speaker.name }} 正在说话</strong>
      </div>
      <p v-if="s.issue" role="alert">{{ s.issue }}</p>
      <p v-else-if="!s.active?.canSpeak">当前仅可收听</p>
      <p v-else-if="room.members.length === 1">独处 2 分钟后自动结束</p>
    </div>
    <div class="controls">
      <button :disabled="micDisabled" :class="{ muted: !s.mic }" @click="voice.toggleMic()">
        <span><Mic v-if="s.mic" :size="22" /><MicOff v-else :size="22" /></span>{{ s.mic ? '静音' : '开麦' }}
      </button>
      <button v-if="s.active?.canRemind" :disabled="!s.connected" @click="pick">
        <span><UserRoundPlus :size="22" /></span>提醒
      </button>
      <button class="leave" :disabled="ending" @click="voice.leave()">
        <span><Phone :size="22" /></span>离开
      </button>
    </div>
    <button v-if="s.active?.canEnd && s.connected" class="end-all" @click="confirming = true">
      结束所有人的通话
    </button>
  </Modal>
  <div
    v-else-if="room || invite || s.joining || s.issue"
    class="voice-float"
    :class="{ incoming: !room && invite }"
    role="status"
  >
    <template v-if="room">
      <button class="restore" aria-label="返回通话" @click="s.mini = false">
        <AudioLines :size="21" />
        <span class="truncate">{{ s.blocked ? '播放受限' : s.issue || room.groupName }}</span>
        <strong>{{ elapsed }}</strong
        ><ChevronUp :size="16" />
      </button>
      <button :disabled="micDisabled" :aria-label="s.mic ? '静音' : '开麦'" @click="voice.toggleMic()">
        <Mic v-if="s.mic" :size="19" /><MicOff v-else :size="19" />
      </button>
      <button class="leave" aria-label="离开群语音" @click="voice.leave()"><Phone :size="19" /></button>
    </template>
    <template v-else-if="invite">
      <div class="inviter">
        <VoiceFace v-if="inviter" :url="photos.get(inviter.userId)" :name="inviter.name" />
        <div>
          <strong class="truncate">{{ invite.groupName }}</strong>
          <p class="truncate">{{ inviter?.name }} 邀请你加入群语音</p>
        </div>
        <small>{{ remaining }} 秒</small>
      </div>
      <button @click="voice.dismiss()">忽略</button>
      <button
        class="primary"
        :disabled="invite.members.length >= 50 || s.invitation?.joinedElsewhere"
        @click="voice.join(invite.groupId, invite.callId)"
      >
        {{
          invite.members.length >= 50 ? '已满' : s.invitation?.joinedElsewhere ? '已在其他设备加入' : '静音加入'
        }}
      </button>
    </template>
    <template v-else-if="s.joining">正在连接群语音…</template>
    <button v-else @click="s.issue = ''">{{ s.issue }} ×</button>
  </div>

  <Modal
    v-if="room && confirming && s.active?.canEnd"
    title="结束所有人的通话？"
    :locked="ending"
    @close="confirming = false"
  >
    <p class="end-info">
      当前 {{ room.members.length }} 位成员将一起退出。如果只想自己退出，请取消后选择「离开」。
    </p>
    <div class="end-actions">
      <button :disabled="ending" @click="confirming = false">取消</button>
      <button class="primary" :disabled="ending" @click="finish">确认结束</button>
    </div>
  </Modal>
  <Modal v-if="room && picking" title="提醒群友" @close="picking = false">
    <div class="invite" @keydown.esc.stop.prevent="picking = false">
      <p>每场最多提醒 3 位群内好友，每人一次。其他群成员仍可加入。</p>
      <label
        ><Search :size="17" /><input
          v-model="search"
          type="search"
          placeholder="搜索群内好友"
          aria-label="搜索群内好友"
      /></label>
      <div class="friends">
        <div v-for="m in targets" :key="String(m.userId)" class="friend">
          <VoiceFace :name="memberName(m)" :url="m.avatarUrl" />
          <span class="truncate">{{ memberName(m) }}</span>
          <button
            :disabled="!!sending || sent.has(m.userId) || !s.active?.canRemind || sent.size >= 3"
            @click="remind(m.userId)"
          >
            {{ sent.has(m.userId) ? '已提交' : sending === m.userId ? '提交中…' : '提醒' }}
          </button>
        </div>
        <button v-if="failed" @click="pick">无法加载群内好友，点击重试</button>
        <p v-else-if="loading">正在加载…</p>
        <p v-else-if="!targets.length">{{ search ? '未找到匹配的好友' : '没有可提醒的群内好友' }}</p>
      </div>
      <p v-if="error" role="alert">{{ error }}</p>
      <div class="sent">
        已提交 {{ sent.size }}/3 <button class="primary" @click="picking = false">完成</button>
      </div>
    </div>
  </Modal>
</template>
<style scoped>
.voice-window {
  width: min(426px, calc(100vw - 24px));
  max-width: calc(100vw - 24px);
  max-height: calc(100dvh - 24px);
  background: var(--surface);
  color: var(--ink);
  border-radius: 24px;
}
.voice-window :deep(.modal-inner) {
  display: flex;
  flex-direction: column;
  height: min(616px, calc(100dvh - 24px));
  min-height: 320px;
  padding: 7px 18px 14px;
  background: linear-gradient(color-mix(in srgb, var(--strong-mint) 52%, var(--surface)), var(--surface) 45%);
}
.gv-top,
.gv-top strong,
.gv-status,
.talking,
.controls,
.friend,
.sent,
.invite label,
.voice-float,
.restore,
.inviter,
.end-actions {
  display: flex;
  align-items: center;
}
.gv-top {
  justify-content: space-between;
  margin-inline: -6px;
  color: var(--secondary);
}
.gv-top strong,
.gv-status,
.talking {
  justify-content: center;
  gap: 8px;
}
.gv-top button {
  width: 38px;
  height: 38px;
  color: var(--ink);
}
.voice-window h2 {
  font-size: 22px;
  text-align: center;
  margin: 8px 0;
  flex: none;
}
.gv-status {
  font-variant-numeric: tabular-nums;
  font-size: 14px;
  color: var(--secondary);
  margin-bottom: 14px;
}
.gv-status strong,
.speaking,
.add,
.inviter small {
  color: var(--brand);
}
.members,
.friends {
  min-height: 0;
  flex: 1;
  overflow: auto;
  overscroll-behavior: contain;
  scrollbar-width: thin;
}
.members.grid {
  --face: clamp(52px, 17vw, 68px);
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  align-content: start;
  row-gap: 26px;
  padding: 20px 0 12px;
}
.member {
  display: flex;
  align-items: center;
  min-width: 0;
  font-size: 14px;
}
.grid .member {
  flex-direction: column;
  gap: 12px;
  text-align: center;
  padding-inline: 4px;
}
.grid .solo {
  grid-column: 1 / -1;
  --face: 92px;
  padding: 14px 0;
}
.solo .truncate {
  max-width: 100%;
  font-size: 18px;
}
.solo p {
  font-size: 13px;
  color: var(--secondary);
}
.short-title {
  display: none;
}
.gv-top strong {
  min-width: 0;
}
.grid .member:first-child:nth-last-child(2),
.grid .member:first-child:nth-last-child(2) + .member {
  transform: translateX(50%);
}
.label {
  min-width: 0;
  max-width: 100%;
}
.portrait {
  position: relative;
  display: grid;
  flex: none;
  border-radius: 50%;
}
.speaking .portrait::before {
  content: '';
  position: absolute;
  inset: -5px;
  border: 2px solid var(--primary);
  border-radius: 50%;
  box-shadow: 0 0 0 5px color-mix(in srgb, var(--brand) 14%, transparent);
}
.add {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 10px 16px;
  background: var(--selected);
  border-radius: 24px;
}
.activity,
.feedback p,
.inviter p,
.invite p,
.end-info {
  color: var(--secondary);
  font-size: 13px;
  line-height: 1.6;
}
.grid .activity {
  position: absolute;
  clip-path: inset(50%);
  width: 1px;
  height: 1px;
  overflow: hidden;
}
.speaking .activity {
  color: var(--brand);
}
.rows {
  padding-inline: 10px;
  --face: 40px;
}
.rows .member {
  padding: 9px 0;
  gap: 17px;
}
.rows .label {
  display: grid;
  gap: 3px;
}
.badge {
  display: grid;
  place-items: center;
  position: absolute;
  bottom: -2px;
  right: -2px;
  width: 24px;
  height: 24px;
  border: 2px solid var(--surface);
  border-radius: 50%;
  color: #fff;
  background: #4a5a57;
}
.rows .badge {
  width: 20px;
  height: 20px;
  right: -4px;
  bottom: -4px;
}
.badge.open {
  background: var(--surface);
  color: var(--brand);
  box-shadow: var(--card-shadow);
}
.speaking .badge {
  background: #07865f;
  color: white;
}
.feedback {
  display: flex;
  align-items: center;
  justify-content: center;
  flex-flow: column;
  gap: 6px;
  text-align: center;
  padding: 9px 0 14px;
  min-height: 58px;
}
.talking {
  border-radius: 24px;
  background: var(--selected);
  color: var(--brand);
  padding: 8px 16px;
  font-size: 13px;
  max-width: 100%;
}
.controls {
  border-top: 1px solid var(--outline);
  padding-top: 16px;
  justify-content: space-around;
}
.controls button {
  flex: 1;
  display: grid;
  justify-items: center;
  gap: 8px;
  color: var(--secondary);
  font-size: 13px;
}
.controls span {
  display: grid;
  place-items: center;
  width: 52px;
  height: 52px;
  color: var(--ink);
  background: var(--soft);
  border-radius: 50%;
}
.controls button:not(:disabled):hover span {
  box-shadow: 0 0 0 4px var(--outline);
}
.controls .muted span {
  background: var(--selected);
  color: var(--brand);
}
.controls .leave span,
.end-actions .primary {
  background: #e84654;
  color: #fff;
}
.leave svg {
  transform: rotate(135deg);
}
.controls .leave,
.leave,
.end-all,
p[role='alert'] {
  color: #e74653;
}
.end-all {
  margin: 8px auto -4px;
  font-size: 13px;
  padding: 6px 18px;
}
.end-actions {
  justify-content: flex-end;
  gap: 22px;
  margin-top: 20px;
}
.end-actions .primary:hover {
  background: #cf3544;
}
.voice-float {
  position: fixed;
  right: 14px;
  top: 12px;
  max-width: calc(100% - 28px);
  padding: 5px 9px;
  z-index: 25;
  background: var(--surface);
  color: var(--brand);
  border: 1px solid var(--outline);
  box-shadow: var(--popup-shadow);
  border-radius: 16px;
  gap: 4px;
}
.voice-float button {
  min-height: 38px;
  padding-inline: 9px;
  font-size: 13px;
  border-radius: 10px;
}
.voice-float button:not(.primary):hover {
  background: var(--soft);
}
.voice-float .restore {
  min-width: 0;
  gap: 8px;
  max-width: 260px;
  font-variant-numeric: tabular-nums;
}
.restore strong {
  flex: none;
}
.voice-float.incoming {
  width: 355px;
  flex-wrap: wrap;
  justify-content: flex-end;
  padding: 14px;
  gap: 10px;
}
.inviter {
  width: 100%;
  gap: 10px;
  color: var(--ink);
}
.inviter > div {
  min-width: 0;
  flex: 1;
}
.inviter p {
  margin-top: 3px;
}
.invite label {
  background: var(--soft);
  color: var(--secondary);
  padding: 10px 12px;
  border-radius: 12px;
  gap: 8px;
  margin: 14px 0;
}
.invite label:focus-within {
  box-shadow: 0 0 0 2px var(--ring);
}
.invite input {
  min-width: 0;
  flex: 1;
  color: var(--ink);
}
.friends {
  max-height: 40dvh;
  min-height: 80px;
  --face: 38px;
}
.friend {
  gap: 10px;
  padding: 6px 0;
}
.friend .truncate {
  flex: 1;
}
.friends button {
  padding: 7px 12px;
  color: var(--brand);
  background: var(--selected);
  border-radius: 16px;
  font-size: 13px;
}
.sent {
  justify-content: space-between;
  color: var(--brand);
  font-size: 13px;
  border-top: 1px solid var(--outline);
  margin-top: 10px;
  padding-top: 14px;
}
@media (max-height: 650px) {
  .members.grid {
    --face: 54px;
    row-gap: 18px;
    padding-top: 12px;
  }
  .feedback {
    padding: 6px 0;
    min-height: 44px;
  }
  .controls {
    padding-top: 10px;
  }
  .controls span {
    width: 44px;
    height: 44px;
  }
  .voice-window h2 {
    margin: 2px 0;
    font-size: 19px;
  }
  .gv-status {
    margin-bottom: 6px;
  }
}
@media (max-height: 450px) {
  .voice-window h2,
  .voice-title {
    display: none;
  }
  .short-title {
    display: block;
  }
  .controls button {
    display: flex;
    justify-content: center;
    align-items: center;
  }
  .gv-top {
    margin-top: -6px;
  }
  .gv-status {
    margin: 0;
  }
}
</style>
