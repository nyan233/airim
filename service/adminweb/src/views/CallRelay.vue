<template>
  <div class="relay">
    <el-alert v-if="error" type="error" :title="error" :closable="false" />
    <el-card shadow="never">
      <template #header>
        <div class="heading">
          <h3>中继策略 <small v-if="state">版本 {{ version }}</small></h3>
          <div class="actions">
            <el-tag v-if="state && !writable" type="info">只读</el-tag>
            <el-button :loading="loading" :disabled="saving" @click="read">刷新配置</el-button>
            <el-button v-if="writable" type="primary" :disabled="loading" @click="edit">调整策略</el-button>
          </div>
        </div>
      </template>
      <el-skeleton v-if="!state && loading" :rows="5" animated />
      <template v-if="state">
        <el-alert v-if="!state.configured" title="当前服务未配置 UDP 中继地址" type="warning" :closable="false" />
        <dl class="settings">
          <div><dt>签发 TURN 凭据</dt><dd>{{ policy.enabled ? '开启' : '关闭' }}</dd></div>
          <div v-for="field in fields" :key="field.key">
            <dt>{{ field.label }}</dt><dd>{{ display(policy, field) }}</dd>
          </div>
        </dl>
        <p>关闭签发不会立即切断已有中继。配额按 TURN 分配计数，收发带宽分别计算，直连通话不受影响。</p>
      </template>
    </el-card>

    <el-dialog v-model="editing" title="调整中继策略" width="min(640px, 95vw)"
      :close-on-click-modal="false" :close-on-press-escape="!saving" :show-close="!saving" destroy-on-close>
      <el-form novalidate label-position="top" :disabled="saving" @submit.prevent="save">
        <el-form-item label="签发 TURN 凭据">
          <el-switch v-model="draft.enabled" aria-label="签发 TURN 凭据" />
          <span class="hint">{{ draft.enabled ? '允许通话参与设备申请中继' : '停止新签发，保留直连' }}</span>
        </el-form-item>
        <div class="editor">
          <el-form-item v-for="field in fields" :key="field.key" :label="field.label + '（' + field.unit + '）'">
            <el-input-number :model-value="toInput(draft, field)" :aria-label="field.label"
              :min="field.min" :max="field.max" :step="field.bandwidth ? 0.001 : 1" :precision="field.bandwidth ? 3 : 0" controls-position="right"
              @update:model-value="update(field, $event)" />
            <small>原值 {{ display(original, field) }}</small>
          </el-form-item>
        </div>
        <p>带宽填 0 表示不限。设置节点容量时，请同时设置单会话上限。调低配额优先限制新分配。</p>
        <el-form-item label="变更原因" required>
          <el-input v-model.trim="reason" placeholder="说明调整原因" maxlength="128" />
        </el-form-item>
        <el-alert v-if="issue" type="error" :title="issue" :closable="false" />
        <div class="dialog-actions">
          <el-button @click="editing = false">取消</el-button>
          <el-button type="primary" native-type="submit" :loading="saving">保存策略</el-button>
        </div>
      </el-form>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from "vue";
import { ElMessage } from "element-plus";
import { api, asError } from "../api";
import type { RelayPolicy, RelayState } from "../types";

interface Field {
  key: Exclude<keyof RelayPolicy, "enabled">;
  label: string;
  unit: string;
  min: number;
  max: number;
  bandwidth?: boolean;
}
const fields: Field[] = [
  { key: "credential_seconds", label: "凭据有效期", unit: "秒", min: 120, max: 7200 },
  { key: "grants_per_minute", label: "新凭据签发上限", unit: "次/分钟", min: 1, max: 600 },
  { key: "user_quota", label: "每个 TURN 用户的配额", unit: "份", min: 1, max: 65535 },
  { key: "total_quota", label: "节点总配额", unit: "份", min: 1, max: 65535 },
  { key: "session_kbps", label: "单会话带宽", unit: "Mbps", min: 0, max: 1000, bandwidth: true },
  { key: "capacity_kbps", label: "节点带宽预算", unit: "Mbps", min: 0, max: 10000, bandwidth: true },
];
const state = ref<RelayState>(), writable = ref(false), editing = ref(false);
const saving = ref(false), loading = ref(false), error = ref(""), issue = ref(""), reason = ref("");
const version = computed(() => Number(state.value?.version || 0));
const policy = computed<RelayPolicy>(() => ({
  enabled: false, credential_seconds: 0, grants_per_minute: 0, user_quota: 0, total_quota: 0,
  session_kbps: 0, capacity_kbps: 0, ...state.value?.policy,
}));
const draft = ref({ ...policy.value }), original = ref({ ...policy.value });
function toInput(p: RelayPolicy, f: Field) { return p[f.key] / (f.bandwidth ? 1000 : 1); }
function display(p: RelayPolicy, f: Field) {
  return f.bandwidth && !p[f.key] ? "不限" : toInput(p, f) + " " + f.unit;
}
function update(f:Field, v:number|undefined|null) {
  draft.value[f.key] = v == null ? NaN : Math.round(v * (f.bandwidth ? 1000 : 1));
}
let base = 0;
async function read() {
  if (loading.value || saving.value || editing.value) return;
  loading.value = true;
  try {
    const r = await api("ManageCallRelay");
    state.value = r.state;
    writable.value = !!r.can_write;
    error.value = "";
  } catch (e) { error.value = asError(e).message; }
  finally { loading.value = false; }
}
function edit() {
  base = version.value;
  original.value = { ...policy.value };
  draft.value = { ...policy.value };
  reason.value = issue.value = "";
  editing.value = true;
}
async function save() {
  if (saving.value || !writable.value) return;
  const p = draft.value;
  if (!reason.value) { issue.value = "请填写变更原因"; return; }
  if (fields.some(f => !Number.isFinite(p[f.key]))) { issue.value = "请填写所有限额"; return; }
  if (p.user_quota > p.total_quota) { issue.value = "每个用户的配额不能大于节点总配额"; return; }
  if (p.capacity_kbps && (!p.session_kbps || p.session_kbps > p.capacity_kbps)) {
    issue.value = "单会话带宽须大于零且不能超过节点带宽预算"; return;
  }
  saving.value = true;
  try {
    const result = await api("ManageCallRelay", { policy: p, reason: reason.value, expected_version: base });
    state.value = result.state;
    writable.value = !!result.can_write;
    editing.value = false;
    error.value = "";
    ElMessage.success("中继策略已保存");
  } catch (e) { issue.value = asError(e).message; }
  finally { saving.value = false; }
}
onMounted(read);
</script>

<style scoped>
.relay { display: grid; gap: 16px; min-width: 0; }
.relay :deep(.el-card) { min-width: 0; margin: 0; }
.heading, .actions, .editor { display: flex; align-items: center; flex-wrap: wrap; gap: 14px; }
.heading { justify-content: space-between; }
h3 { margin: 0; }
small, p, .hint, dt { color: var(--muted); font-weight: 400; font-size: 13px; }
small, .hint { margin-left: 8px; }
p { margin: 14px 0 0; line-height: 1.6; }
.actions { gap: 10px; }
.actions :deep(.el-button + .el-button) { margin-left: 0; }
.settings { margin: 0; }
.settings > div {
  display: flex; justify-content: space-between; align-items: baseline; gap: 12px;
  padding: 14px 0; border-bottom: 1px solid var(--fine);
}
dd { margin: 0; font-weight: 600; font-variant-numeric: tabular-nums; }
.editor { align-items: start; }
.editor :deep(.el-form-item) { flex: 1 1 235px; margin-bottom: 0; }
.editor :deep(.el-input-number) { width: 138px; }
.dialog-actions { margin-top: 16px; }
</style>
