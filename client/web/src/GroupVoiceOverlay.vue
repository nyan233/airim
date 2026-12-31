<script setup lang="ts">
import { computed, ref, onUnmounted, watch } from 'vue'
import { AudioLines, Mic, MicOff, PhoneOff, Volume2, UserPlus } from '@lucide/vue'
import { workspace } from './context'
import { memberName } from './core/groups'
import { voiceError } from './core/groupVoice'
import type { Member } from './generated/group/api_pb'
import Modal from './Modal.vue'
const live = workspace().live!
const voice = live.voice
const s = voice.state
const room = computed(() => s.active?.room)
const invite = computed(() => s.invitation?.room)
const inviter = computed(() => invite.value?.members.find((m) => m.userId === invite.value?.initiatorId)?.name)
const confirming = ref(false)
const picking = ref(false)
const loading = ref(false)
const friends = ref<Member[]>([])
const sent = ref(new Set<bigint>())
const now = ref(Date.now())
const elapsed = computed(() => {
  const start = room.value?.connectedAtMs
  if (!start) return '等待其他成员加入'
  const seconds = Math.max(0, Math.floor((now.value - Number(start)) / 1000))
  return String(Math.floor(seconds / 60)).padStart(2, '0') + ':' + String(seconds % 60).padStart(2, '0')
})
let clock: ReturnType<typeof setInterval>
watch(
  () => room.value?.callId,
  (id) => {
    confirming.value = picking.value = false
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
onUnmounted(() => clearInterval(clock))
async function pick() {
  const chat = live.state.chats.find((c) => c.groupId === room.value?.groupId)
  if (!chat) return
  const id = room.value?.callId
  picking.value = loading.value = true
  friends.value = []
  const targets = Object.keys(live.state.people)
    .filter((key) => /^\d+$/.test(key) && live.state.people[key].friend)
    .map(BigInt)
  try {
    for (let i = 0; i < targets.length && picking.value && room.value?.callId === id; i += 100) {
      const r = await live.groupActions.lookup(chat, targets.slice(i, i + 100))
      if (room.value?.callId !== id) return
      friends.value.push(
        ...r.members.filter((m) => !m.isBot && !room.value?.members.some((p) => p.userId === m.userId)),
      )
    }
  } catch {
    s.issue = '无法加载群内好友'
  } finally {
    loading.value = false
  }
}
async function remind(id: bigint) {
  if (sent.value.has(id)) return
  sent.value.add(id)
  try {
    await voice.remind(id)
  } catch (e) {
    s.issue = voiceError(e)
  }
}
function minimize() {
  s.mini = true
  confirming.value = picking.value = false
}
</script>
<template>
  <Modal v-if="room && !s.mini" :title="room.groupName || '群语音'" @close="minimize">
    <div class="gv-status">
      <AudioLines :size="20" />
      <strong>群语音 · {{ room.members.length }}/50</strong>
      <span>{{ s.recovering ? '重连中…' : !s.connected ? '连接中…' : elapsed }}</span>
    </div>
    <div v-if="picking" class="invite">
      <button class="back" @click="picking = false">返回通话</button>
      <p>每场最多提醒 3 位群内好友，每人一次。其他群成员仍可加入。</p>
      <p v-if="!friends.length">{{ loading ? '正在加载…' : '没有可提醒的群内好友' }}</p>
      <div class="members">
        <div v-for="m in friends" :key="String(m.userId)" class="member">
          <span class="truncate">{{ memberName(m) }}</span>
          <button :disabled="sent.has(m.userId) || !s.active?.canRemind" @click="remind(m.userId)">
            {{ sent.has(m.userId) ? '已提交' : '提醒' }}
          </button>
        </div>
      </div>
    </div>
    <div v-else class="members">
      <div
        v-for="m in room.members"
        :key="m.identity"
        class="member"
        :class="{ speaking: s.speakers.has(m.identity) }"
      >
        <span class="initial">{{ Array.from(m.name)[0] }}</span>
        <span class="truncate">{{ m.name }}{{ live.state.owner === m.userId ? '（我）' : '' }}</span>
        <span class="activity">{{
          s.speakers.has(m.identity) ? '正在说话' : !m.connected ? '连接中' : m.mic ? '已开麦' : '已静音'
        }}</span>
        <AudioLines v-if="s.speakers.has(m.identity)" :size="17" /><Mic v-else-if="m.mic" :size="17" /><MicOff
          v-else
          :size="17"
        />
      </div>
    </div>
    <button v-if="s.blocked" class="primary full" @click="voice.startAudio()">
      <Volume2 :size="16" />点击播放声音
    </button>
    <p v-if="s.issue" role="alert">{{ s.issue }}</p>
    <p v-else-if="!s.active?.canSpeak">当前仅可收听</p>
    <p v-else-if="room.members.length === 1 && !picking">独处 2 分钟后自动结束</p>
    <div class="controls">
      <button
        class="primary"
        :disabled="!s.connected || s.recovering || s.changing || !s.active?.canSpeak"
        @click="voice.toggleMic()"
      >
        <Mic v-if="s.mic" :size="18" /><MicOff v-else :size="18" />{{ s.mic ? '静音' : '开麦' }}
      </button>
      <button v-if="s.active?.canRemind && !picking" class="secondary" @click="pick">
        <UserPlus :size="17" />提醒
      </button>
      <button class="primary leave" @click="voice.leave()"><PhoneOff :size="17" />离开</button>
    </div>
    <div v-if="confirming" class="footer">
      <p>确定结束所有人的群语音通话？</p>
      <button @click="confirming = false">取消</button>
      <button class="red" @click="voice.end()">确认结束</button>
    </div>
    <div v-else class="footer">
      <button @click="minimize">收起</button>
      <button v-if="s.active?.canEnd" class="red" @click="confirming = true">结束所有人的通话</button>
    </div>
  </Modal>
  <div v-else-if="room || invite || s.joining || s.issue" class="voice-float" role="status">
    <AudioLines :size="20" />
    <template v-if="room">
      <button class="truncate" @click="s.mini = false">
        {{ room.groupName }} · {{ s.recovering ? '重连中' : elapsed }}
      </button>
      <button
        :disabled="!s.connected || s.changing || !s.active?.canSpeak"
        :aria-label="s.mic ? '静音' : '开麦'"
        @click="voice.toggleMic()"
      >
        <Mic v-if="s.mic" :size="18" /><MicOff v-else :size="18" />
      </button>
      <button class="red" aria-label="离开群语音" @click="voice.leave()"><PhoneOff :size="18" /></button>
    </template>
    <template v-else-if="invite">
      <span class="truncate">{{ invite.groupName }} · {{ inviter }}邀请你加入群语音</span>
      <button @click="voice.dismiss()">忽略</button>
      <button @click="voice.join(invite.groupId, invite.callId)">静音加入</button>
    </template>
    <template v-else-if="s.joining">正在连接群语音…</template>
    <button v-else @click="s.issue = ''">{{ s.issue }} ×</button>
  </div>
</template>
<style scoped>
.gv-status,
.member,
.controls,
.voice-float,
.secondary {
  display: flex;
  align-items: center;
  gap: 10px;
}
.gv-status {
  color: var(--brand);
  font-size: 13px;
  padding-bottom: 12px;
}
.gv-status span {
  margin-left: auto;
  color: var(--secondary);
}
.members {
  overflow: auto;
  max-height: min(42dvh, 366px);
  margin-bottom: 12px;
}
.member {
  padding: 7px 2px;
  font-size: 14px;
  border-top: 1px solid var(--outline);
}
.member .truncate {
  flex: 1;
  min-width: 0;
}
.initial {
  width: 34px;
  line-height: 34px;
  text-align: center;
  border-radius: 50%;
  background: var(--soft);
}
.activity,
p {
  color: var(--secondary);
  font-size: 12px;
}
.speaking,
.speaking .activity,
.back,
.member button {
  color: var(--brand);
}
.speaking .initial {
  background: var(--primary);
  color: white;
}
p {
  margin: 6px 0 12px;
  text-align: center;
}
.controls {
  justify-content: center;
  margin-top: 12px;
  flex-wrap: wrap;
}
.controls button {
  min-height: 40px;
  padding: 0 14px;
  gap: 6px;
}
.secondary {
  background: var(--soft);
  color: var(--ink);
  border-radius: 9px;
}
button.primary.leave {
  background: #c44042;
}
button.primary.leave:hover {
  background: #a73034;
}
.footer {
  text-align: center;
  margin: 14px 0 -6px;
  color: var(--secondary);
}
.footer button,
.voice-float button,
.member button,
.back {
  padding: 6px 8px;
  font-size: 13px;
}
.red,
p[role='alert'] {
  color: var(--red);
}
.voice-float {
  position: fixed;
  top: 12px;
  right: 14px;
  max-width: calc(100% - 28px);
  z-index: 25;
  padding: 9px 12px;
  border-radius: 14px;
  background: var(--surface);
  color: var(--brand);
  border: 1px solid var(--outline);
  box-shadow: var(--popup-shadow);
  gap: 4px;
}
.voice-float > :not(.truncate) {
  flex-shrink: 0;
}
.voice-float .truncate {
  min-width: 0;
}
</style>
