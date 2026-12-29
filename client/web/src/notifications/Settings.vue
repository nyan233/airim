<script setup lang="ts">
import { Bell, Cloud } from '@lucide/vue'
import type { LiveSession } from '../core/session'

const props = defineProps<{ live: LiveSession }>()
const notices = props.live.notifications
const state = notices.state
</script>

<template>
  <section class="notification-options" :aria-busy="state.busy">
    <button class="setting" role="switch" :aria-checked="state.enabled"
      :disabled="live.state.temporary || state.busy || state.permission === 'unsupported' ||
        state.permission === 'denied' && !state.enabled"
      @click="notices.configure(!state.enabled)">
      <Bell />接收系统通知<i class="switch" />
    </button>
    <p v-if="live.state.temporary">当前是临时会话。允许浏览器保存站点数据后，重新登录即可开启通知。</p>
    <p v-else-if="state.permission === 'unsupported'">当前环境不支持系统通知，请使用支持通知的浏览器通过 HTTPS 访问。</p>
    <p v-else-if="state.permission === 'denied'">浏览器已阻止通知。请在地址栏的站点设置中允许通知，再回来开启。</p>
    <p v-else>页面在后台时提醒新消息和好友申请。系统通知会显示会话名称、未读数和最新消息摘要。</p>
    <div class="setting-group">
      <button class="setting" role="switch" :aria-checked="state.remote"
        :disabled="state.busy || !state.configured || !state.enabled"
        @click="notices.configure(undefined, !state.remote)">
        <Cloud />离线提醒<i class="switch" />
      </button>
      <p v-if="!state.configured">此站点尚未配置 Google FCM。保持页面打开并联网即可接收实时提醒。</p>
      <p v-else>实时连接断开后可通过 Google FCM 接收提醒。开启后，安装标识和通知摘要会经由 Google 处理。完全退出浏览器后可能无法收到。</p>
    </div>
    <p role="status">{{ live.state.connected ? '实时连接正常' : '实时连接已断开' }} · {{
      state.busy ? '正在更新…' : state.bound ? '离线提醒已就绪' : state.enabled ? '仅实时提醒' : '通知已关闭'
    }}</p>
    <p v-if="state.issue" role="alert" class="form-error">
      {{ state.issue }}
      <button class="link-btn" :disabled="state.busy" @click="notices.configure()">重试</button>
    </p>
  </section>
</template>

<style scoped>
.notification-options p:not(.form-error) {
  color: var(--secondary);
  line-height: 1.65;
  font-size: 13px;
  padding: 2px 0 8px;
}
</style>
