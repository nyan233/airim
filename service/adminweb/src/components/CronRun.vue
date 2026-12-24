<template>
  <el-dialog
    title="执行详情"
    :model-value="true"
    width="780px"
    top="5vh"
    :close-on-click-modal="false"
    @close="$emit('close')"
  >
    <el-alert
      v-if="error"
      type="error"
      :title="error"
      show-icon
      :closable="false"
    />
    <section v-if="run" class="run">
      <div class="headline">
        <strong>{{ run.job.job_key }}</strong>
        <el-tag :type="states[run.state][1]" size="small">{{
          states[run.state][0]
        }}</el-tag>
        <span
          >{{ run.succeeded || 0 }} /
          {{ run.job.executor_count }} 分片成功</span
        >
      </div>
      <p class="subtle">{{ run.run_id }}</p>
      <dl>
        <dt>任务类型</dt>
        <dd>{{ run.job.job_type }} · 版本 {{ run.job.version }}</dd>
        <dt>触发方式</dt>
        <dd>
          {{
            run.trigger === "manual" ? "手动 · 管理员 " + run.actor_id : "计划"
          }}
        </dd>
        <dt>执行计划</dt>
        <dd>{{ run.job.cron_expr }} · {{ run.job.time_zone }}</dd>
        <dt>请求 ID</dt>
        <dd>{{ run.request_id || "—" }}</dd>
        <dt>操作号</dt>
        <dd>{{ run.operation_id || "—" }}</dd>
        <dt>分片超时</dt>
        <dd>{{ run.job.timeout_seconds }} 秒</dd>
        <dt>计划时间</dt>
        <dd>{{ localTime(run.scheduled_at_ms) }}</dd>
        <dt>受理时间</dt>
        <dd>{{ localTime(run.created_at_ms) }}</dd>
        <dt>开始时间</dt>
        <dd>{{ localTime(run.started_at_ms) }}</dd>
        <dt>结束时间</dt>
        <dd>{{ localTime(run.finished_at_ms) }}</dd>
        <dt>耗时</dt>
        <dd>
          {{
            run.finished_at_ms && run.started_at_ms
              ? (run.duration_ms || 0) + " ms"
              : "—"
          }}
        </dd>
        <dt>运行原因</dt>
        <dd>{{ run.reason || "—" }}</dd>
      </dl>
      <p v-if="run.missed_count">
        已合并 {{ run.missed_count }} 个错过的计划点，自
        {{ localTime(run.missed_from_ms) }} 起。
      </p>
      <p v-if="run.state === 'SKIPPED'">{{ run.summary }}</p>
      <p v-if="run.resolved_by">
        管理员 {{ run.resolved_by }} 于 {{ localTime(run.resolved_at_ms) }} 核对
        · {{ run.resolution }}
      </p>
      <h4>执行参数</h4>
      <pre>{{ run.params }}</pre>
      <h4>执行器明细</h4>
      <p v-if="!run.attempts?.length" class="subtle">
        {{
          run.state === "SKIPPED" ? "本轮未派发" : "等待派发，页面会自动刷新"
        }}
      </p>
      <article v-for="a in run.attempts" :key="a.request_id">
        <div class="headline">
          <strong
            >分片 {{ (a.executor_index || 0) + 1 }} · 第
            {{ a.attempt }} 次</strong
          >
          <el-tag size="small" :type="states[a.state][1]">{{
            states[a.state][0]
          }}</el-tag>
          <span>{{ a.service }} / {{ a.node_id || "未分配节点" }}</span>
        </div>
        <p v-if="a.error" class="failure">
          {{ a.error.message }}（{{ a.error.source }} / {{ a.error.code }}）
        </p>
        <p v-else-if="a.result">{{ a.result }}</p>
        <div class="subtle">
          派发 {{ preciseTime(a.dispatched_at_ms) }} · 任期 {{ a.term }} · 请求
          ID
          {{ a.request_id }}
        </div>
        <div class="subtle">
          开始 {{ preciseTime(a.started_at_ms) }} · 结束
          {{ preciseTime(a.finished_at_ms) }} ·
          {{ a.finished_at_ms ? (a.duration_ms || 0) + " ms" : "耗时未知" }}
        </div>
      </article>
      <section v-if="run.state === 'UNKNOWN' && canRun">
        <el-alert
          title="请核对所有结果未知的分片。确认后将结束本轮，允许下一次运行。"
          :closable="false"
          type="warning"
        />
        <el-input v-model.trim="reason" placeholder="填写核对依据" />
        <el-button :disabled="!reason || busy" @click="resolve('FAILED')"
          >确认失败</el-button
        >
        <el-button :disabled="!reason || busy" @click="resolve('SUCCEEDED')"
          >确认成功</el-button
        >
      </section>
    </section>
    <p v-else-if="!error">正在读取运行记录…</p>
    <template #footer>
      <el-button :loading="busy" :icon="Refresh" @click="load"
        >刷新</el-button
      >
      <el-button type="primary" @click="$emit('close')">关闭</el-button>
    </template>
  </el-dialog>
</template>
<script lang="ts">
import type { Run } from "../types";
import { asError } from "../api";
import { Refresh } from "@element-plus/icons-vue";
import { defineComponent } from "vue";
import { manage, localTime, states } from "../cronjobs";
export default defineComponent({
  emits: ["close"],
  setup: () => ({ Refresh }),
  props: { id: String, canRun: Boolean },
  data: () => ({ disposed: false, timer: undefined as number | undefined, states, run: null as Run | null, error: "", reason: "", busy: false }),
  mounted() {
    this.load();
  },
  beforeUnmount() {
    this.disposed = true;
    clearTimeout(this.timer);
  },
  methods: {
    localTime,
    preciseTime(ms: number) {
      return ms
        ? localTime(ms) + "." + String(ms % 1000).padStart(3, "0")
        : "—";
    },
    async load() {
      if (this.busy) return;
      clearTimeout(this.timer);
      this.busy = true;
      this.error = "";
      try {
        const data = await manage("detail", { run_id: this.id });
        if (this.disposed) return;
        this.run = data.result.run;
        if (["RUNNING", "PENDING"].includes(this.run.state))
          this.timer = window.setTimeout(() => this.load(), 2000);
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
    async resolve(state: string) {
      try {
        this.busy = true;
        await manage("resolve", {
          run_id: this.id,
          state,
          reason: this.reason,
        });
        this.busy = false;
        await this.load();
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
  },
});
</script>
<style scoped>
.run {
  overflow-wrap: anywhere;
  line-height: 1.6;
}
.headline {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 14px;
  align-items: center;
}
dl {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr) auto minmax(0, 1fr);
  gap: 10px 14px;
}
dt,
.subtle {
  color: var(--muted);
  font-size: 13px;
}
dd {
  margin: 0;
  font-variant-numeric: tabular-nums;
}
pre,
article {
  margin: 8px 0 12px;
  padding: 12px 16px;
  border: 1px solid var(--line);
  border-radius: 8px;
}
pre {
  white-space: pre-wrap;
  background: var(--canvas);
  overflow-wrap: anywhere;
}
h4 {
  margin: 20px 0 8px;
}
.failure {
  color: var(--danger);
}
.el-input {
  margin: 10px 0;
}
@media (max-width: 600px) {
  dl {
    grid-template-columns: auto minmax(0, 1fr);
  }
}
</style>
