<template>
  <div class="push-workspace">
    <el-card shadow="never">
      <template #header>
        <div class="card-heading">
          <h3>查找 IM 用户</h3>
          <span class="subtle">单设备测试</span>
        </div>
      </template>
      <form class="lookup" role="search" @submit.prevent="findUser">
        <el-select v-model="by" aria-label="查找方式" :disabled="sending" @change="query = ''; clearUser()">
          <el-option label="完整账号" value="account" />
          <el-option label="用户 ID" value="id" />
        </el-select>
        <el-input v-model="query" :prefix-icon="Search" clearable :disabled="sending"
          :placeholder="by === 'id' ? '输入用户 ID' : '输入完整账号'" @input="clearUser" />
        <el-button native-type="submit" type="primary" :disabled="sending || !query.trim()" :loading="loading">查询</el-button>
      </form>
      <div v-if="user" class="person">
        <span class="avatar" aria-hidden="true">{{ Array.from(user.profile.name || user.account)[0] }}</span>
        <div><strong>{{ user.profile.name || "未设置昵称" }}</strong>
          <p class="subtle">{{ user.account }} · ID {{ user.profile.id }}</p></div>
        <el-tag :type="user.disabled ? 'danger' : 'success'" size="small">
          {{ user.disabled ? "已禁用" : "正常" }}
        </el-tag>
      </div>
      <p v-if="error" role="alert" class="danger-text hint">{{ error }}</p>
      <p v-if="!user" class="hint">测试只发送给所选设备，不会生成聊天记录或改变未读数。</p>

      <template v-else>
        <div class="card-heading devices-heading">
          <h3>选择设备</h3>
          <el-button text :icon="Refresh" :disabled="busy" @click="loadDevices()">刷新设备</el-button>
        </div>
        <p v-if="!loading && !error && !devices.length" class="subtle">暂无登记设备</p>
        <div v-else role="radiogroup" aria-label="选择设备" class="devices">
          <label v-for="d in devices" :key="d.device_id" class="device"
            :class="{ selected: deviceId === d.device_id, unavailable: !d.selectable }">
            <input v-model="deviceId" type="radio" name="device" :value="d.device_id"
              :disabled="busy || !d.selectable || user.disabled" />
            <span>
              <span class="card-heading">
                <strong>{{ platform(d) }}</strong>
                <span :class="{ online: d.online }"><i class="small-dot" /> MQTT {{ d.online ? "在线" : "离线" }}</span>
              </span>
              <code>{{ d.device_id }}</code>
              <span class="subtle capabilities">
                <span>最近在线　{{ d.last_seen_at_ms ? new Date(d.last_seen_at_ms).toLocaleString("zh-CN") : "未知" }}</span>
                <span>通知权限　{{ d.permission == null ? "未知" : d.permission ? "允许" : "关闭" }}</span>
                <span>FCM　{{ d.fcm_available ? "可用" : "不可用" }}</span>
              </span>
              <span v-if="d.reason" class="hint">{{ d.reason }}</span>
            </span>
          </label>
        </div>
        <el-button v-if="next" class="more" :disabled="busy" @click="loadDevices(next)">加载更多设备</el-button>
        <p v-if="!loading && !error && !canTest" class="hint">当前账号仅能查看设备和测试结果。</p>
        <div v-else class="send">
          <span class="subtle">{{ selected ? "预计通道　" + expected : "按设备连接状态自动选择通道" }}</span>
          <el-button type="primary" :icon="Promotion" :disabled="!canSend" @click="preview">发送测试通知</el-button>
        </div>
      </template>
    </el-card>

    <el-card ref="receipt" shadow="never" aria-live="polite">
      <template #header>
        <div class="card-heading"><h3>测试结果</h3><span class="subtle">仅限本人发起的测试</span></div>
      </template>
      <form class="lookup result-lookup" @submit.prevent="lookup">
        <el-input v-model="requestId" aria-label="请求 ID" placeholder="输入请求 ID" clearable
          :disabled="sending || checking" @input="result = undefined; warning = ''" />
        <el-button native-type="submit" :loading="checking" :disabled="sending || !requestId.trim()">查询结果</el-button>
      </form>
      <p v-if="warning" class="danger-text hint" role="alert">{{ warning }}</p>
      <push-test-result v-if="result || validId.test(requestId)" :test="result" :request-id="requestId" />
      <div v-else class="waiting">
        <console-icon name="syspush" />
        <strong>等待发送测试通知</strong>
        <p>发送后，请在真机核对测试编号。</p>
      </div>
      <p class="hint">查询结果或刷新页面不会重新发送通知。</p>
    </el-card>

    <el-dialog v-model="confirming" title="确认发送测试通知" width="474px" @closed="revealResult"
      :show-close="!sending" :close-on-click-modal="false" :close-on-press-escape="!sending">
      <form v-if="user && selected" @submit.prevent="send">
        <strong>{{ user.profile.name || "未设置昵称" }}</strong>　{{ user.account }} · ID {{ user.profile.id }}
        <p class="target">{{ platform(selected) }}　<code>{{ selected.device_id }}</code></p>
        <p>预计通道　{{ expected }}</p>
        <p v-if="selected.permission === false" class="hint">设备上次报告通知权限已关闭，系统可能不展示通知。</p>
        <section class="notification">
          <img :src="logo" alt="" width="36" height="36" />
          <div><strong>AirIM 推送测试</strong><p>测试编号 {{ draftId.slice(0, 6).toUpperCase() }}，无需回复</p></div>
        </section>
        <label for="push-reason">测试原因</label>
        <el-input id="push-reason" v-model="reason" class="reason" :disabled="sending" placeholder="填写本次测试原因"
          required maxlength="120" autocomplete="off" />
        <p class="hint">原因将写入审计记录，请勿填写凭据。发送时会重新检查设备连接。</p>
        <div class="dialog-actions">
          <el-button :disabled="sending" @click="confirming = false">取消</el-button>
          <el-button native-type="submit" type="primary" :loading="sending" :disabled="!reason.trim() || !canSend">确认发送</el-button>
        </div>
      </form>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, ref, useTemplateRef } from "vue";
import { Promotion, Refresh, Search } from "@element-plus/icons-vue";
import { api, asError } from "../api";
import { state } from "../store";
import type { PushTest, PushTestDevice, User } from "../types";
import PushTestResult from "../components/PushTestResult.vue";
import logo from "../console.svg?inline";

const user = ref<User>(), by = ref("account"), query = ref(""), error = ref("");
const devices = ref<PushTestDevice[]>([]), next = ref(""), deviceId = ref("");
const loading = ref(false), canTest = ref(false), checking = ref(false), sending = ref(false);
const confirming = ref(false), draftId = ref(""), reason = ref("");
const requestId = ref(""), result = ref<PushTest>(), warning = ref("");
const receipt = useTemplateRef("receipt");
const selected = computed(() => devices.value.find(d => d.device_id === deviceId.value));
const expected = computed(() => selected.value?.online ? "MQTT" : "FCM 兜底");
const busy = computed(() => loading.value || sending.value || checking.value);
const canSend = computed(() => !busy.value && canTest.value && !user.value?.disabled && selected.value?.selectable === true);
const storageKey = "airim.admin.pushRequest." + state.account?.id;
const validId = /^[0-9a-f]{32}$/;
let revision = 0;

try {
  const id = sessionStorage.getItem(storageKey);
  if (id && validId.test(id)) requestId.value = id;
} catch {}

function remember(id: string) {
  requestId.value = id;
  try {
    if (id) sessionStorage.setItem(storageKey, id);
    else sessionStorage.removeItem(storageKey);
  } catch {}
}

function platform(device: PushTestDevice) {
  const names: Record<string, string> = { android: "Android", ios: "iOS", macos: "macOS", windows: "Windows", web: "Web" };
  return device.platform ? names[device.platform.toLowerCase()] || device.platform : "未知";
}

function clearUser() {
  revision++;
  loading.value = false;
  user.value = undefined;
  error.value = next.value = deviceId.value = "";
  devices.value = [];
  canTest.value = false;
  warning.value = "";
  result.value = undefined;
  remember("");
}

async function findUser() {
  const text = query.value.trim();
  if (sending.value || loading.value || !text) return;
  clearUser();
  const version = revision;
  loading.value = true;
  try {
    let target: User | undefined;
    if (by.value === "id") {
      if (!/^[1-9]\d*$/.test(text) || !Number.isSafeInteger(Number(text))) throw Error("请输入有效的用户 ID");
      target = (await api("GetUser", { user_id: Number(text) })).user;
    } else {
      const response = await api("ListUsers", { account: text, limit: 1 });
      target = response.users?.find(u => u.account.toLowerCase() === text.toLowerCase());
    }
    if (version !== revision) return;
    if (!target) throw Error("未找到该用户");
    user.value = target;
    await loadDevices();
  } catch (e) {
    if (version === revision) error.value = asError(e).message;
  } finally {
    if (version === revision) loading.value = false;
  }
}

async function loadDevices(cursor = "") {
  if (!user.value) return;
  const version = revision;
  loading.value = true;
  error.value = "";
  canTest.value = false;
  if (!cursor) {
    devices.value = [];
    deviceId.value = next.value = "";
  }
  try {
    const page = await api("ListPushTestDevices", {
      user_id: user.value.profile.id, after_device_id: cursor, limit: 20,
    });
    if (version !== revision) return;
    devices.value.push(...(page.devices || []));
    next.value = page.next_after_device_id || "";
    canTest.value = !!page.can_test;
  } catch (e) {
    if (version === revision) error.value = asError(e).message;
  } finally {
    if (version === revision) loading.value = false;
  }
}

function preview() {
  if (!canSend.value) return;
  draftId.value = Array.from(crypto.getRandomValues(new Uint8Array(16)), n => n.toString(16).padStart(2, "0")).join("");
  reason.value = "";
  confirming.value = true;
}

function revealResult() {
  if (draftId.value === requestId.value && matchMedia("(max-width: 1150px)").matches)
    receipt.value?.$el.scrollIntoView({ block: "start" });
}

async function send() {
  if (!confirming.value || !canSend.value || !user.value || !reason.value.trim()) return;
  sending.value = true;
  warning.value = "";
  result.value = undefined;
  remember(draftId.value);
  try {
    result.value = (await api("SendPushTest", {
      user_id: user.value.profile.id, device_id: deviceId.value, request_id: draftId.value, reason: reason.value.trim(),
    })).test;
  } catch (e) {
    const err = asError(e);
    warning.value = err.source ? err.message : "提交结果未知，请保留请求 ID 并查询结果。";
  } finally {
    sending.value = false;
    confirming.value = false;
  }
}

async function lookup() {
  const id = requestId.value.trim(), version = revision;
  if (sending.value || checking.value) return;
  if (!validId.test(id)) {
    warning.value = "请求 ID 应为 32 位小写十六进制字符";
    return;
  }
  remember(id);
  checking.value = true;
  warning.value = "";
  result.value = undefined;
  try {
    const reply = await api("GetPushTest", { request_id: id });
    if (version === revision) result.value = reply.test;
  } catch (e) {
    if (version === revision) warning.value = asError(e).message;
  } finally {
    checking.value = false;
  }
}
</script>

<style scoped>
.push-workspace {
  display: grid;
  grid-template-columns: minmax(0, 1.17fr) minmax(0, 1fr);
  align-items: start;
  gap: 18px;
}
.lookup { display: grid; grid-template-columns: 112px minmax(0, 1fr) auto; gap: 8px; }
.result-lookup { grid-template-columns: minmax(0, 1fr) auto; }
.person, .send, .notification { display: flex; align-items: center; gap: 12px; }
.person { overflow-wrap: anywhere; margin-top: 18px; }
.avatar {
  display: grid;
  place-items: center;
  flex: none;
  width: 38px;
  height: 38px;
  border-radius: 50%;
  color: var(--accent-text);
  background: var(--accent-selected);
}
.person .el-tag { margin-left: auto; flex: none; }
.person p, .notification p { margin-top: 4px; }
.devices-heading, .send { margin-top: 20px; }
.devices { display: grid; gap: 8px; max-height: max(48vh, 405px); overflow-y: auto; }
.device {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr);
  gap: 12px;
  padding: 14px;
  border: 1px solid var(--line);
  border-radius: 10px;
  cursor: pointer;
}
.device.selected { background: var(--mint-tint); border-color: var(--accent-border); }
.device.unavailable { color: var(--muted); background: var(--canvas); cursor: not-allowed; }
.device:focus-within { outline: 2px solid var(--accent); outline-offset: -2px; }
.device input { margin: 3px 0 0; width: 15px; height: 15px; accent-color: var(--accent); }
.device code { display: block; margin: 5px 0 9px; font-size: 12px; overflow-wrap: anywhere; }
.device .card-heading > span { font-size: 12px; }
.online { color: var(--success); }
.capabilities { display: flex; gap: 6px 16px; flex-wrap: wrap; }
.more { width: 100%; margin-top: 10px; }
.send { justify-content: space-between; flex-wrap: wrap; }
.waiting { text-align: center; padding: 52px 0; color: var(--muted); }
.waiting .console-icon { width: 34px; height: 34px; margin: 0 auto 14px; color: var(--accent); }
.waiting strong { color: var(--ink); }
.waiting p { font-size: 13px; margin-top: 6px; }
.target { margin: 10px 0; }
.notification { margin: 20px 0; padding: 16px; background: var(--mint-tint); border-radius: var(--radius); }
.reason { margin-top: 8px; }
@media (max-width: 1150px) {
  .push-workspace { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 520px) {
  .lookup:not(.result-lookup) { grid-template-columns: minmax(0, 1fr) auto; }
  .lookup .el-select { grid-column: span 2; }
  .send .el-button { width: 100%; }
}
</style>
