<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref, shallowRef } from 'vue'
import { UserRound, LockKeyhole, Eye, EyeOff, ArrowRight, LoaderCircle } from '@lucide/vue'
import { LiveSession } from './core/session'
import { explain, RpcError } from './core/client'
import { forget, storedId } from './core/vault'
import App from './App.vue'
import './live.css'

const account = ref('')
const password = ref('')
const reveal = ref(false)
const busy = ref(false)
const restoring = ref(true)
const unavailable = ref(false)
const retryId = ref('')
const elsewhere = ref(false)
const error = ref('')
const live = shallowRef<LiveSession>()
let current: LiveSession | undefined

function signedOut(message: string) {
  live.value = undefined
  current = undefined
  password.value = ''
  reveal.value = false
  error.value = message
  if (history.state?.airim) history.replaceState(null, '')
}
async function restore(takeOver = false) {
  restoring.value = true
  elsewhere.value = false
  retryId.value = ''
  error.value = ''
  try {
    const saved = await storedId().catch(() => {
      unavailable.value = true
    })
    if (!saved) return
    const session = await LiveSession.open(signedOut, saved, takeOver)
    if (!session) {
      retryId.value = saved
      elsewhere.value = true
      return
    }
    current = session
    try {
      await session.restore()
      if (current === session) live.value = session
      retryId.value = ''
    } catch (e) {
      session.close()
      if (current !== session) return
      current = undefined
      error.value = explain(e)
      if (e instanceof RpcError && e.expired) {
        await forget(saved)
        retryId.value = ''
      } else retryId.value = saved
    }
  } catch (e) {
    error.value = explain(e)
  } finally {
    restoring.value = false
  }
}
async function switchAccount() {
  try {
    await forget(retryId.value)
    retryId.value = ''
    error.value = ''
  } catch {
    error.value = '无法清除本地会话，请清除此站点数据'
  }
}
onMounted(() => restore())
async function login() {
  if (busy.value || !account.value.trim() || !password.value) return
  busy.value = true
  error.value = ''
  try {
    const session = await LiveSession.open(signedOut)
    if (!session) throw new Error('无法启动登录，请重试')
    current = session
    await session.login(account.value.trim(), password.value)
    if (current === session) live.value = session
  } catch (e) {
    current?.close()
    current = undefined
    error.value = explain(e, true)
  } finally {
    busy.value = false
    password.value = ''
    reveal.value = false
  }
}
onBeforeUnmount(() => current?.close())
</script>
<template>
  <App v-if="live" :live="live" />
  <main v-else class="login-page">
    <form class="login-box" @submit.prevent="login">
      <div class="brand">
        <img src="./airim.svg" alt="" />
        AirIM
      </div>
      <template v-if="elsewhere">
        <h1>已在另一标签页登录</h1>
        <p>切换后，原标签页将断开连接，未发送的草稿和附件不会转移。</p>
        <button type="button" class="primary full" @click="restore(true)">在此页继续</button>
      </template>
      <template v-else-if="restoring || retryId">
        <h1>{{ restoring ? '正在恢复登录…' : '暂时无法恢复登录' }}</h1>
        <LoaderCircle v-if="restoring" class="spinning" :size="22" />
        <template v-else>
          <p role="alert">{{ error }}</p>
          <button type="button" class="primary full" @click="restore()">重试</button>
          <button type="button" class="link-btn full" @click="switchAccount">清除本地会话并重新登录</button>
        </template>
      </template>
      <template v-else>
        <h1>登录</h1>
        <p>使用已有的 AirIM 账号继续聊天</p>
        <label for="account">账号</label>
        <div class="search-box">
          <UserRound :size="18" />
          <input
            id="account"
            v-model="account"
            name="account"
            autocomplete="username"
            placeholder="输入账号"
            autofocus
            :disabled="busy"
            required
          />
        </div>
        <label for="password">密码</label>
        <div class="search-box">
          <LockKeyhole :size="18" />
          <input
            id="password"
            v-model="password"
            name="password"
            :type="reveal ? 'text' : 'password'"
            autocomplete="current-password"
            placeholder="输入密码"
            :disabled="busy"
            required
          />
          <button
            type="button"
            class="icon-btn"
            :aria-label="reveal ? '隐藏密码' : '显示密码'"
            @click="reveal = !reveal"
          >
            <EyeOff v-if="reveal" :size="18" />
            <Eye v-else :size="18" />
          </button>
        </div>
        <div v-if="error" class="form-error" role="alert">{{ error }}</div>
        <button type="submit" class="primary full" :disabled="busy || !account.trim() || !password">
          {{ busy ? '正在登录…' : '登录' }}
          <LoaderCircle v-if="busy" class="spinning" :size="17" />
          <ArrowRight v-else :size="17" />
        </button>
        <small>
          {{
            unavailable ? '浏览器存储不可用，本次登录仅在当前页面有效' : '此浏览器会保持登录，共用设备用完请退出'
          }}
        </small>
      </template>
    </form>
  </main>
</template>
