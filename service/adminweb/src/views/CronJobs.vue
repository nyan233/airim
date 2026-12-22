<template>
  <div class="cronjobs">
    <el-tabs v-model="tab">
      <el-tab-pane name="jobs" label="任务配置" />
      <el-tab-pane name="runs" label="执行记录" />
    </el-tabs>
    <el-card class="filter-card" shadow="never">
      <el-form inline @submit.native.prevent="search">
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
              start-placeholder="开始日期"
              end-placeholder="结束日期"
            />
          </el-form-item>
        </template>
        <el-form-item
          ><el-button native-type="submit" type="primary" icon="el-icon-search"
            >查询</el-button
          ><el-button @click="reset">重置</el-button></el-form-item
        >
      </el-form>
    </el-card>

    <data-table
      v-if="tab === 'jobs'"
      key="jobs"
      ref="table"
      title="任务配置"
      :load="loadJobs"
      first=""
      subtitle="按任务时区调度，最小周期为 1 分钟"
    >
      <template slot="tools">
        <el-button
          v-if="canWrite"
          type="primary"
          icon="el-icon-plus"
          @click="edit('create')"
          >新建任务</el-button
        >
      </template>
      <el-table-column label="任务标识 / 类型" min-width="200">
        <template slot-scope="{ row }"
          ><strong>{{ row.job_key }}</strong>
          <div class="subtle">{{ row.job_type }}</div></template
        >
      </el-table-column>
      <el-table-column label="状态" width="98">
        <template slot-scope="{ row }">
          <el-tag :type="row.enabled ? 'success' : 'info'" size="small">{{
            row.archived ? "已归档" : row.enabled ? "已启用" : "已暂停"
          }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="计划 / 时区" min-width="155">
        <template slot-scope="{ row }"
          ><code>{{ row.cron_expr }}</code>
          <div class="subtle">{{ row.time_zone }}</div></template
        >
      </el-table-column>
      <el-table-column
        label="执行器"
        prop="executor_count"
        width="80"
        align="center"
      />
      <el-table-column label="下次计划时间" min-width="174">
        <template slot-scope="{ row }">{{
          localTime(row.next_run_at_ms, row.time_zone)
        }}</template>
      </el-table-column>
      <el-table-column label="最近运行" width="112">
        <template slot-scope="{ row }">
          <el-button
            v-if="row.last_run_id"
            type="text"
            @click="detailId = row.last_run_id"
            >{{ states[row.last_run_state]?.[0] || "查看结果" }}</el-button
          >
          <span v-else class="subtle">暂无</span>
          <div
            v-if="row.active_run_id && row.active_run_id !== row.last_run_id"
          >
            <el-button type="text" @click="detailId = row.active_run_id"
              >未结束的运行</el-button
            >
          </div>
        </template>
      </el-table-column>
      <el-table-column label="操作" min-width="234">
        <template slot-scope="{ row }">
          <el-button
            type="text"
            @click="edit(canWrite && !row.archived ? 'edit' : 'view', row)"
            >{{ canWrite && !row.archived ? "编辑" : "查看" }}</el-button
          >
          <el-button
            v-if="canRun && !row.archived"
            type="text"
            :disabled="!!row.active_run_id"
            @click="edit('run', row)"
            >运行一次</el-button
          >
          <el-button type="text" @click="history(row)">记录</el-button>
          <el-button
            v-if="canWrite && !row.archived"
            type="text"
            @click="edit('archive', row)"
            >归档</el-button
          >
        </template>
      </el-table-column>
    </data-table>

    <data-table
      v-else
      key="runs"
      ref="table"
      title="执行记录"
      :load="loadRuns"
      first=""
      subtitle="按受理时间倒序，时间使用浏览器时区"
    >
      <el-table-column label="任务 / 运行编号" min-width="270">
        <template slot-scope="{ row }"
          ><strong>{{ row.job.job_key }}</strong>
          <div class="subtle">{{ row.run_id }}</div></template
        >
      </el-table-column>
      <el-table-column label="触发方式" width="98"
        ><template slot-scope="{ row }">{{
          row.trigger === "manual" ? "手动" : "计划"
        }}</template></el-table-column
      >
      <el-table-column label="受理时间" min-width="174"
        ><template slot-scope="{ row }">{{
          localTime(row.created_at_ms)
        }}</template></el-table-column
      >
      <el-table-column label="开始时间" min-width="174"
        ><template slot-scope="{ row }">{{
          localTime(row.started_at_ms)
        }}</template></el-table-column
      >
      <el-table-column label="状态" width="110"
        ><template slot-scope="{ row }"
          ><el-tag :type="states[row.state][1]" size="small">{{
            states[row.state][0]
          }}</el-tag></template
        ></el-table-column
      >
      <el-table-column label="成功分片" width="100"
        ><template slot-scope="{ row }"
          >{{ row.succeeded || 0 }} / {{ row.job.executor_count }}</template
        ></el-table-column
      >
      <el-table-column label="操作" width="85"
        ><template slot-scope="{ row }"
          ><el-button type="text" @click="detailId = row.run_id"
            >详情</el-button
          ></template
        ></el-table-column
      >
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
<script>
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
  range: null,
});
export default {
  components: { DataTable, CronEditor, CronRun },
  data: () => ({
    tab: "jobs",
    states,
    filters: blank(),
    query: {},
    types: [],
    canWrite: false,
    canRun: false,
    editor: null,
    detailId: "",
    remember: null,
    loadId: 0,
  }),
  computed: {
    choices() {
      return this.tab === "jobs"
        ? { enabled: "已启用", paused: "已暂停", archived: "已归档" }
        : Object.fromEntries(Object.entries(states).map(([k, v]) => [k, v[0]]));
    },
  },
  watch: {
    tab(value) {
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
      const { range, ...query } = this.filters;
      if (range?.length === 2) {
        query.from_ms = range[0].getTime();
        const end = new Date(range[1]);
        end.setDate(end.getDate() + 1);
        query.to_ms = end.getTime() - 1;
      }
      this.query = query;
      this.$refs.table.refresh(true);
    },
    reset() {
      this.filters = blank();
      this.search();
    },
    async loadJobs(cursor) {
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
    async loadRuns(cursor) {
      const data = await manage("runs", { ...this.query, cursor });
      this.canRun = !!data.can_run;
      return { rows: data.result?.runs, next: data.result?.next_cursor };
    },
    edit(mode, job) {
      this.editor = { mode, job };
    },
    history(job) {
      this.remember = job.job_key;
      this.tab = "runs";
    },
    saved(run) {
      this.editor = null;
      this.$refs.table.refresh();
      if (run) this.detailId = run.run_id;
    },
    closeDetail() {
      this.detailId = "";
      this.$refs.table.refresh();
    },
  },
};
</script>
<style>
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
@media (max-width: 600px) {
  .cronjobs .el-select {
    width: 100%;
  }
}
</style>
