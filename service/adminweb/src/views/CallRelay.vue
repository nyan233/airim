<template>
  <div class="relay">
    <el-alert v-if="error" type="error" :title="error" :closable="false" />
    <el-card shadow="never">
      <template #header>
        <div class="heading">
          <h3>通话与中继用量</h3>
          <el-button :loading="loading" :disabled="saving" @click="read()">刷新</el-button>
        </div>
      </template>
      <el-skeleton v-if="!state && loading" :rows="2" animated />
      <template v-if="state">
        <div class="metrics">
          <div v-for="[name, value] in metrics" :key="name">
            <span>{{ name }}</span><strong>{{ value }}</strong>
          </div>
        </div>
        <p>直连通话不占中继带宽。双端中继通常至少占两份分配，换网期间可能临时增加。每 10 秒更新。</p>
      </template>
    </el-card>

    <template v-if="state">
      <el-card shadow="never">
        <template #header>
          <div class="heading">
            <h3>中继策略 <small>版本 {{ version }}</small></h3>
            <el-button v-if="writable" type="primary" @click="edit">调整策略</el-button>
            <el-tag v-else type="info">只读</el-tag>
          </div>
        </template>
        <el-alert v-if="!state.configured" title="当前服务未配置可用的 UDP 中继地址" type="warning" :closable="false" />
        <div class="settings">
          <div><span>签发 TURN 凭据</span><strong>{{ policy.enabled ? '开启' : '关闭' }}</strong></div>
          <div v-for="field in fields" :key="field.key">
            <span>{{ field.label }}</span><strong>{{ display(policy, field) }}</strong>
          </div>
        </div>
        <p>凭据按账号与设备限制签发。配额按 TURN 分配计数，收发带宽分别计算。关闭签发不会立即切断已有中继。</p>
      </el-card>

      <el-card shadow="never">
        <template #header><div class="heading"><h3>节点生效状态</h3>
          <el-tag :type="applied ? 'success' : 'warning'">{{ summary }}</el-tag>
        </div></template>
        <el-table v-if="nodes.length" :data="nodes" row-key="name">
          <el-table-column prop="name" label="节点" min-width="170" />
          <el-table-column label="状态" min-width="125"><template #default="{ row }">
            <el-tag :type="matches(row as RelayNode) ? 'success' : row.state === 'failed' ? 'danger' : 'info'">{{ label(row as RelayNode) }}</el-tag>
          </template></el-table-column>
          <el-table-column label="已应用版本" min-width="110"><template #default="{ row }">{{ row.applied_version ?? 0 }}</template></el-table-column>
          <el-table-column label="分配数" min-width="90"><template #default="{ row }">{{ isRelay(row as RelayNode) ? row.allocations || 0 : '—' }}</template></el-table-column>
          <el-table-column label="接收 / 发送 (Mbps)" min-width="165"><template #default="{ row }">
            {{ isRelay(row as RelayNode) ? mbps(row.rx_bytes_per_second) + ' / ' + mbps(row.tx_bytes_per_second) : '—' }}
          </template></el-table-column>
          <el-table-column label="上次上报" min-width="120"><template #default="{ row }">{{ new Date(Number(row.observed_at_ms)).toLocaleTimeString() }}</template></el-table-column>
        </el-table>
        <el-empty v-else description="暂无节点上报，无法确认生效状态" />
      </el-card>
    </template>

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
import { computed, onMounted, onUnmounted, ref } from "vue";
import { ElMessage } from "element-plus";
import { api, asError } from "../api";
import type { RelayNode, RelayPolicy, RelayState } from "../types";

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
  { key: "user_quota", label: "每个 TURN 用户", unit: "份", min: 1, max: 65535 },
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
const nodes = computed(() => state.value?.nodes || []);
const isRelay = (n: RelayNode) => n.name.startsWith("turn/");
const matches = (n: RelayNode) => n.state === "applied" && Number(n.applied_version || 0) === version.value;
const label = (n: RelayNode) => matches(n) ? "已生效" : ({
  failed: "加载失败", offline: "上报超时", unmanaged: "使用本机配置", starting: "启动中",
} as Record<string,string>)[n.state] || "应用中";
const applied = computed(() => nodes.value.some(isRelay) && nodes.value.some(n => !isRelay(n)) && nodes.value.every(matches));
const summary = computed(() => {
  if (nodes.value.some(n => n.state === "failed" || n.state === "offline")) return "部分节点异常";
  if (!version.value) return "尚未发布策略";
  if (!nodes.value.some(isRelay)) return "等待中继节点上报";
  return applied.value ? "已上报节点均已生效" : "已保存，等待应用";
});
const mbps = (bytes = 0) => (bytes / 125000).toFixed(2);
const metrics = computed(() => {
  const active = nodes.value.filter(n => isRelay(n) && n.state !== "offline" && n.state !== "failed");
  const sum = (key: "allocations" | "rx_bytes_per_second" | "tx_bytes_per_second") =>
    active.reduce((v,n) => v + Number(n[key] || 0), 0);
  return [
    ["活跃通话", state.value?.active_calls || 0], ["直连通话", state.value?.direct_calls || 0],
    ["中继通话", state.value?.relayed_calls || 0], ["中继分配", active.length ? sum("allocations") : "—"],
    ["接收 Mbps", active.length ? mbps(sum("rx_bytes_per_second")) : "—"],
    ["发送 Mbps", active.length ? mbps(sum("tx_bytes_per_second")) : "—"],
  ];
});
function toInput(p: RelayPolicy, f: Field) { return p[f.key] / (f.bandwidth ? 1000 : 1); }
function display(p: RelayPolicy, f: Field) {
  return f.bandwidth && !p[f.key] ? "不限" : toInput(p, f) + " " + f.unit;
}
function update(f:Field, v:number|undefined|null) {
  draft.value[f.key] = v == null ? NaN : Math.round(v * (f.bandwidth ? 1000 : 1));
}
let timer: number, revision = 0, base = 0;
async function read() {
  if (loading.value || saving.value || editing.value) return;
  const id = ++revision;
  loading.value = true;
  try {
    const r = await api("ManageCallRelay");
    if (revision !== id) return;
    state.value = r.state;
    writable.value = !!r.can_write;
    error.value = "";
  } catch (e) { if (revision === id) error.value = asError(e).message; }
  finally { loading.value = false; }
}
function edit() {
  ++revision;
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
    ElMessage.success("策略已保存，请查看节点生效状态");
  } catch (e) { issue.value = asError(e).message; }
  finally { saving.value = false; }
}
onMounted(() => { void read(); timer = window.setInterval(() => { if (!document.hidden) void read(); }, 10000); });
onUnmounted(() => { ++revision; window.clearInterval(timer); });
</script>

<style scoped>
.relay { display: grid; gap: 16px; min-width: 0; }
.relay :deep(.el-card) { min-width: 0; margin: 0; }
.heading, .metrics, .settings, .editor { display: flex; align-items: center; flex-wrap: wrap; gap: 14px; }
.heading { justify-content: space-between; }
h3 { margin: 0; }
small, p, .hint, span { color: var(--muted); font-weight: 400; font-size: 13px; }
small, .hint { margin-left: 8px; }
p { margin: 14px 0 0; line-height: 1.6; }
.metrics > div, .settings > div { flex: 1 0 120px; display: grid; gap: 8px; }
.metrics strong { color: var(--accent-text); font-size: 24px; font-variant-numeric: tabular-nums; }
.settings { margin-top: 12px; }
.settings > div { flex-basis: 185px; border-bottom: 1px solid var(--fine); padding: 4px 0 12px; }
.editor { align-items: start; }
.editor :deep(.el-form-item) { flex: 1 1 235px; margin-bottom: 0; }
.editor :deep(.el-input-number) { width: 138px; }
.dialog-actions { margin-top: 16px; }
</style>
