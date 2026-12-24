<template>
  <div class="cronjobs">
    <page-header>
      <el-button v-if="tab === 'jobs' && canWrite" type="primary" :icon="Plus" aria-label="新建任务"
        @click="edit('create')">新建任务</el-button>
    </page-header>
    <el-tabs v-model="tab">
      <el-tab-pane name="jobs" label="任务配置" />
      <el-tab-pane name="runs" label="执行记录" />
    </el-tabs>
    <el-card class="filter-card" shadow="never">
      <el-form inline @submit.prevent="search">
        <el-form-item label="任务标识" for="cron-key">
          <el-input
            id="cron-key"
            v-model.trim="filters.job_key"
            clearable
            placeholder="完整 job_key"
          />
        </el-form-item>
        <el-form-item v-if="tab === 'jobs'" label="类型">
          <el-select
            v-model="filters.job_type"
            clearable
            placeholder="全部类型"
            aria-label="任务类型"
          >
            <el-option
              v-for="t in types"
              :key="t.job_type"
              :value="t.job_type"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-select
            v-model="filters.state"
            clearable
            placeholder="全部状态"
            aria-label="状态筛选"
          >
            <el-option
              v-for="(name, key) in choices"
              :key="key"
              :label="name"
              :value="key"
            />
          </el-select>
        </el-form-item>
        <template v-if="tab === 'runs'">
          <el-form-item label="触发方式">
            <el-select
              v-model="filters.trigger"
              clearable
              placeholder="全部方式"
              aria-label="触发方式"
            >
              <el-option label="手动" value="manual" /><el-option
                label="计划"
                value="scheduled"
              />
            </el-select>
          </el-form-item>
          <el-form-item label="运行编号" for="cron-id">
            <el-input
              id="cron-id"
              v-model.trim="filters.run_id"
              clearable
              placeholder="完整 run_id"
            />
          </el-form-item>
          <el-form-item label="受理日期">
            <el-date-picker
              v-model="filters.range"
              type="daterange"
              popper-class="cron-calendar"
              start-placeholder="开始日期"
              end-placeholder="结束日期"
            />
          </el-form-item>
        </template>
        <el-form-item>
          <el-button type="primary" native-type="submit" :icon="Search" aria-label="查询">查询</el-button>
          <el-button @click="reset">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <data-table
      v-if="tab === 'jobs'"
      key="jobs"
      ref="table"
      aria-label="任务配置"
      :load="loadJobs"
      :filtered="filtered"
      first=""
      subtitle="按任务时区调度，最小周期为 1 分钟"
    >
      <template #records="{ rows }">
        <table class="record-table detail-table jobs">
          <thead>
            <tr>
              <th>任务标识 / 类型</th><th>状态</th><th>计划 / 时区</th><th>执行器</th>
              <th>下次计划时间</th><th>最近运行</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in rows" :key="row.job_key">
              <td class="record-name">
                <strong>{{ row.job_key }}</strong>
                <div class="subtle">{{ row.job_type }}</div>
              </td>
              <td class="record-status">
                <el-tag :type="row.enabled ? 'success' : 'info'">
                  {{ row.archived ? "已归档" : row.enabled ? "已启用" : "已暂停" }}
                </el-tag>
              </td>
              <td data-label="计划 / 时区">
                <div><code>{{ row.cron_expr }}</code><span class="subtle zone">{{ row.time_zone }}</span></div>
              </td>
              <td data-label="执行器">{{ row.executor_count }}</td>
              <td data-label="下次计划时间">{{ localTime(row.next_run_at_ms, row.time_zone) }}</td>
              <td data-label="最近运行">
                <div>
                  <el-button v-if="row.last_run_id" link type="primary" @click="detailId = row.last_run_id">
                    {{ states[row.last_run_state]?.[0] || "查看结果" }}
                  </el-button>
                  <span v-else class="subtle">暂无</span>
                  <div v-if="row.active_run_id && row.active_run_id !== row.last_run_id">
                    <el-button link type="primary" @click="detailId = row.active_run_id">未结束的运行</el-button>
                  </div>
                </div>
              </td>
              <td class="record-actions">
                <el-button link type="primary" @click="edit(canWrite && !row.archived ? 'edit' : 'view', row)">
                  {{ canWrite && !row.archived ? "编辑" : "查看" }}
                </el-button>
                <el-button v-if="canRun && !row.archived" link type="primary" :disabled="!!row.active_run_id"
                  @click="edit('run', row)">运行一次</el-button>
                <el-button link type="primary" @click="history(row)">记录</el-button>
                <el-button v-if="canWrite && !row.archived" link type="primary" class="danger-text"
                  @click="edit('archive', row)">归档</el-button>
              </td>
            </tr>
          </tbody>
        </table>
      </template>
    </data-table>

    <data-table v-else key="runs" ref="table" aria-label="执行记录"
      :load="loadRuns" :filtered="filtered" first="" subtitle="按受理时间倒序，时间使用浏览器时区">
      <template #records="{ rows }">
        <table class="record-table detail-table runs">
          <thead>
            <tr>
              <th>任务 / 运行编号</th><th>触发方式</th><th>受理时间</th>
              <th>开始时间</th><th>状态</th><th>成功分片</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in rows" :key="row.run_id">
              <td class="record-name">
                <strong>{{ row.job.job_key }}</strong>
                <div class="subtle">{{ row.run_id }}</div>
              </td>
              <td data-label="触发方式">{{ row.trigger === "manual" ? "手动" : "计划" }}</td>
              <td data-label="受理时间">{{ localTime(row.created_at_ms) }}</td>
              <td data-label="开始时间">{{ localTime(row.started_at_ms) }}</td>
              <td class="record-status"><el-tag :type="states[row.state][1]">{{ states[row.state][0] }}</el-tag></td>
              <td data-label="成功分片">{{ row.succeeded || 0 }} / {{ row.job.executor_count }}</td>
              <td class="record-actions"><el-button link type="primary" @click="detailId = row.run_id">详情</el-button></td>
            </tr>
          </tbody>
        </table>
      </template>
    </data-table>

    <cron-editor
      v-if="editor"
      v-bind="editor"
      :types="types"
      @close="editor = null"
      @saved="saved"
    />
    <cron-run
      v-if="detailId"
      :id="detailId"
      :can-run="canRun"
      @close="closeDetail"
    />
  </div>
</template>
<script lang="ts">
import type { EditorMode } from "../cronjobs";
import type { Job, JobType, Run } from "../types";
import { Plus, Search } from "@element-plus/icons-vue";
import { useTemplateRef, defineComponent } from "vue";
import DataTable from "../components/DataTable.vue";
import CronEditor from "../components/CronEditor.vue";
import CronRun from "../components/CronRun.vue";
import { manage, localTime, states } from "../cronjobs";
const blank = () => ({
  job_key: "",
  state: "",
  job_type: "",
  trigger: "",
  run_id: "",
  range: null as [Date, Date] | null,
});
export default defineComponent({
  setup: () => ({
    Plus, Search,
    tableRef: useTemplateRef<InstanceType<typeof DataTable>>("table"),
  }),
  components: { DataTable, CronEditor, CronRun },
  data: () => ({
    tab: "jobs",
    states,
    filters: blank(),
    query: {} as Record<string, string | number>,
    types: [] as JobType[],
    canWrite: false,
    canRun: false,
    editor: null as { mode: EditorMode; job?: Job } | null,
    detailId: "",
    remember: null as string | null,
    loadId: 0,
  }),
  computed: {
    filtered() { return Object.values(this.query).some(Boolean); },
    choices() {
      return this.tab === "jobs"
        ? { enabled: "已启用", paused: "已暂停", archived: "已归档" }
        : Object.fromEntries(Object.entries(states).map(([k, v]) => [k, v[0]]));
    },
  },
  watch: {
    tab(value: string) {
      this.filters =
        value === "runs" && this.remember
          ? { ...blank(), job_key: this.remember }
          : blank();
      this.remember = null;
      this.query = { job_key: this.filters.job_key };
    },
  },
  methods: {
    localTime,
    search() {
      const { range, ...filters } = this.filters;
      const query: Record<string, string | number> = filters;
      if (range?.length === 2) {
        query.from_ms = range[0].getTime();
        const end = new Date(range[1]);
        end.setDate(end.getDate() + 1);
        query.to_ms = end.getTime() - 1;
      }
      this.query = query;
      this.tableRef?.refresh(true);
    },
    reset() {
      this.filters = blank();
      this.search();
    },
    async loadJobs(cursor: string | number) {
      const seq = ++this.loadId;
      const data = await manage("list", { ...this.query, cursor });
      const result = data.result || {};
      if (seq === this.loadId) {
        this.types = result.types || [];
        this.canWrite = !!data.can_write;
        this.canRun = !!data.can_run;
      }
      return { rows: result.jobs, next: result.next_cursor };
    },
    async loadRuns(cursor: string | number) {
      const data = await manage("runs", { ...this.query, cursor });
      this.canRun = !!data.can_run;
      return { rows: data.result?.runs, next: data.result?.next_cursor };
    },
    edit(mode: EditorMode, job?: Job) {
      this.editor = { mode, job };
    },
    history(job: Job) {
      this.remember = job.job_key;
      this.tab = "runs";
    },
    saved(run?: Run) {
      this.editor = null;
      this.tableRef?.refresh();
      if (run) this.detailId = run.run_id;
    },
    closeDetail() {
      this.detailId = "";
      this.tableRef?.refresh();
    },
  },
});
</script>
<style>
.cronjobs .el-tabs__header { margin-bottom: 16px; }
.cronjobs .el-tabs__item { font-size: 14px; }
.cronjobs .filter-card .el-input { width: 180px; max-width: 100%; }
.cronjobs .filter-card .el-select .el-input { width: 100%; }
.cronjobs .filter-card .el-date-editor { width: 278px; }
@media (max-width: 680px) {
  .cron-calendar .el-date-range-picker {
    width: min(342px, calc(100vw - 20px));
    max-height: min(460px, 63vh);
    overflow: auto;
  }
  .cron-calendar .el-picker-panel__body { min-width: 0; display: block; }
  .cron-calendar .el-date-range-picker__content { width: 100%; padding: 10px; }
  .cron-calendar .el-date-range-picker__content.is-left { border: 0; border-bottom: 1px solid var(--line); }
  .cron-calendar .el-date-range-picker__header .el-picker-panel__icon-btn { padding: 5px; margin: 0; }
}
.cronjobs .el-dialog {
  display: flex;
  flex-direction: column;
  max-height: 90vh;
  max-height: 90dvh;
  margin-bottom: 5vh;
}
.cronjobs .el-dialog__body {
  overflow-y: auto;
}
.cronjobs .el-dialog__header,
.cronjobs .el-dialog__footer {
  flex-shrink: 0;
}
</style>
<style scoped>
.zone { display: block; }
.cronjobs code {
  font-size: 13px;
  font-weight: 600;
  letter-spacing: 0.03em;
}
.cronjobs .subtle {
  font-size: 12px;
  line-height: 1.5;
  overflow-wrap: anywhere;
}
.cronjobs .el-date-editor {
  max-width: 100%;
}
.cronjobs .el-select {
  width: 170px;
}
@media (max-width: 700px) {
  .zone { display: inline; margin-left: 8px; }
  .cronjobs .el-select, .cronjobs .filter-card :deep(.el-input) {
    width: 100%;
  }
}
</style>
