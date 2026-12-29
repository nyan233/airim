<template>
  <div class="receipt">
    <div v-if="test" class="card-heading">
      <strong>{{ stages[test.stage] || "结果未知" }}</strong>
      <el-tag v-if="test.channel" type="info">{{ test.channel }}</el-tag>
    </div>
    <dl>
      <template v-for="[label, value] in references" :key="label">
        <dt>{{ label }}</dt>
        <dd class="reference">
          <code>{{ value }}</code>
          <el-button text size="small" :aria-label="'复制' + label" @click="copy(value)">
            <console-icon name="copy" />
          </el-button>
        </dd>
      </template>
      <template v-if="test">
        <dt>用户 ID</dt><dd>{{ test.user_id }}</dd>
        <dt>设备 ID</dt><dd><code>{{ test.device_id }}</code></dd>
        <dt>创建时间</dt><dd>{{ time(test.created_at_ms) }}</dd>
        <template v-if="test.updated_at_ms">
          <dt>分发时间</dt><dd>{{ time(test.updated_at_ms) }}</dd>
        </template>
        <dt>截止时间</dt><dd>{{ time(test.expires_at_ms) }}</dd>
        <template v-if="test.location">
          <dt>MQ 位置</dt>
          <dd>{{ test.location.topic }} · 分区 {{ test.location.partition || 0 }} · 偏移 {{ test.location.offset || 0 }}</dd>
          <template v-if="test.attempts">
            <dt>消费尝试</dt><dd>{{ test.attempts }} 次</dd>
          </template>
        </template>
        <template v-if="test.next_retry_at_ms">
          <dt>下次重试</dt><dd>{{ time(test.next_retry_at_ms) }}</dd>
        </template>
        <template v-if="test.fcm_requests && test.fcm_result">
          <dt>FCM 请求</dt><dd>{{ test.fcm_requests }} 次 · 最近一次{{ outcomes[test.fcm_result] || "结果未知" }}</dd>
        </template>
      </template>
    </dl>
    <p v-if="test?.detail">{{ test.detail }}</p>
    <p v-if="test?.last_error?.code" class="danger-text">
      {{ test.last_error.message }}（{{ test.last_error.source }} / {{ test.last_error.code }}）
    </p>
    <p v-if="test" class="hint">
      <template v-if="test.stage === 'COMPLETED'">消费完成也可能是通知已过期或绑定已失效。</template>请在真机核对通知展示和点击效果。
    </p>
  </div>
</template>

<script setup lang="ts">
import { computed } from "vue";
import { ElMessage } from "element-plus";
import type { PushTest } from "../types";

const props = defineProps<{ requestId: string; test?: PushTest }>();
const stages: Record<string, string> = {
  MQTT_SCHEDULED: "MQTT 已调度", QUEUED: "推送已入队", RETRY: "MQ 重试中", BLOCKED: "MQ 已阻塞",
  COMPLETED: "消费完成", SKIPPED: "已跳过", UNKNOWN: "结果未知",
};
const outcomes: Record<string, string> = {
  accepted: "已受理", rejected: "已拒绝", unregistered: "绑定失效", retry: "等待重试", unknown: "结果未知",
};
const references = computed(() => {
  const rows = [["请求 ID", props.requestId]];
  if (props.test) {
    rows.unshift(["测试编号", props.test.test_code]);
    rows.push(["测试 ID", props.test.test_id]);
    if (props.test.event_id) rows.push(["事件 ID", props.test.event_id]);
  }
  return rows;
});

function time(ms: number) {
  return new Date(ms).toLocaleString("zh-CN");
}

async function copy(value: string) {
  try {
    if (navigator.clipboard) await navigator.clipboard.writeText(value);
    else {
      // The console can run on plain HTTP without the clipboard API.
      const field = document.createElement("textarea");
      const previous = document.activeElement as HTMLElement;
      field.value = value;
      field.style.cssText = "position:fixed;opacity:0";
      document.body.append(field);
      field.select();
      try {
        if (!document.execCommand("copy")) throw Error();
      } finally {
        field.remove();
        previous?.focus();
      }
    }
    ElMessage.success("已复制");
  } catch {
    ElMessage.error("复制失败，请选中内容手动复制");
  }
}
</script>

<style scoped>
.receipt { margin: 20px 0; overflow-wrap: anywhere; }
.receipt .card-heading { background: var(--mint-tint); padding: 12px 14px; border-radius: 9px; color: var(--accent-text); }
dl {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr);
  align-items: center;
  gap: 10px 16px;
  font-size: 13px;
  margin: 16px 0;
}
dt { color: var(--muted); }
dd { margin: 0; }
.reference { display: flex; align-items: center; gap: 6px; }
.reference code { user-select: all; }
.reference { word-break: break-all; }
.reference:first-of-type code { font-weight: 600; }
.reference .el-button { padding: 4px; height: auto; }
.reference .console-icon { width: 15px; height: 15px; }
</style>
