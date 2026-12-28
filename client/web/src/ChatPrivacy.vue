<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { CheckCheck, LockKeyhole } from '@lucide/vue'
import type { LiveSession } from './core/session'

const props = defineProps<{ live: LiveSession; peer?: string }>()
const settings = ref<Awaited<ReturnType<LiveSession['chatPrivacy']>>>()
const busy = ref(false)
const error = ref('')
const fields = [
  { key: 'shareReadReceipts', label: '共享已读回执', icon: CheckCheck, reset: 'inheritShareReadReceipts' },
  { key: 'e2ee', label: '端到端加密', icon: LockKeyhole, reset: 'inheritE2ee' },
] as const

async function update(patch?: Parameters<LiveSession['chatPrivacy']>[1]) {
  if (busy.value) return
  busy.value = true
  error.value = ''
  try {
    settings.value = await props.live.chatPrivacy(props.peer, patch)
  } catch (e) {
    error.value = props.live.actionError(e)
  } finally {
    busy.value = false
  }
}
onMounted(() => update())
</script>

<template>
  <section class="privacy" :aria-busy="busy">
    <h3>{{ peer ? '会话与隐私' : '私聊默认设置' }}</h3>
    <p v-if="!peer">新好友和未单独设置的私聊会跟随这里的选择。</p>
    <p v-if="busy && !settings" role="status">正在加载…</p>
    <template v-if="settings">
      <div v-for="field in fields" :key="field.key">
        <button
          class="setting"
          role="switch"
          :aria-checked="settings[field.key]"
          :disabled="busy"
          @click="update({ [field.key]: !settings[field.key] })"
        >
          <component :is="field.icon" />
          {{ field.label }}
          <i class="switch" />
        </button>
        <p v-if="peer" class="scope">
          <template v-if="settings[`${field.key}Overridden`]">
            仅此会话
            <button
              class="link-btn"
              :aria-label="field.label + '恢复账号默认'"
              :disabled="busy"
              @click="update({ [field.reset]: true })"
            >恢复账号默认</button>
          </template>
          <template v-else>跟随账号</template>
        </p>
        <p v-if="field.key === 'shareReadReceipts'">双方开启后才会显示已读状态。</p>
        <p v-else>开启后请用桌面或手机客户端发送。网页版暂不支持加密发送。</p>
      </div>
    </template>
    <p v-if="error" role="alert" class="form-error">
      {{ error }}
      <button class="link-btn" :disabled="busy" @click="update()">重新加载</button>
    </p>
  </section>
</template>

<style scoped>
.privacy { padding: 14px 0; border-bottom: 1px solid var(--outline) }
dialog .privacy { border-top: 1px solid var(--outline) }
.privacy h3 { margin: 0 0 4px; font-size: 14px }
.privacy p { margin: 0; font-size: 12px; line-height: 1.6; color: var(--secondary) }
.privacy .scope { display: flex; align-items: center; justify-content: space-between; color: var(--brand) }
.privacy .link-btn { font-size: inherit; min-height: 30px }
.privacy button:disabled { opacity: .65 }
</style>
