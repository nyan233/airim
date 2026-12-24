<template>
  <div class="logs">
    <el-card shadow="never" class="search-panel">
      <form @submit.prevent="search">
        <div class="filters">
          <time-range v-model="form.range" :class="{ wide: form.range.period === 'custom' }" />
          <label>服务
            <el-input v-model.trim="form.service" placeholder="全部服务" clearable maxlength="128" />
          </label>
          <label>实例
            <el-input v-model.trim="form.instance" placeholder="全部实例" clearable maxlength="256" />
          </label>
          <label>级别
            <el-select v-model="form.level" aria-label="日志级别" placeholder="全部级别" clearable>
              <el-option v-for="level in levels" :key="level" :label="level.toUpperCase()" :value="level" />
            </el-select>
          </label>
        </div>
        <div class="filters identifiers">
          <label>请求 ID
            <el-input v-model.trim="form.request_id" placeholder="输入 request_id" clearable maxlength="128" />
          </label>
          <label>调用 ID
            <el-input v-model.trim="form.call_id" placeholder="输入 call_id" clearable maxlength="20" />
          </label>
          <label>关键字
            <el-input v-model.trim="form.keyword" placeholder="搜索日志消息或错误" clearable maxlength="160" />
          </label>
        </div>
        <div class="actions">
          <el-checkbox v-model="form.include_access">包含 HTTP / RPC 访问日志</el-checkbox>
          <div>
            <el-button @click="reset">重置</el-button>
            <el-button type="primary" :icon="Search" aria-label="查询日志" native-type="submit">查询日志</el-button>
          </div>
        </div>
        <el-alert v-if="validation" :title="validation" type="error" :closable="false" />
      </form>
    </el-card>
    <data-table :key="revision" ref="table" title="日志记录" subtitle="按时间倒序 · 浏览器本地时间"
      :load="load" first="">
      <template #tools>
        <router-link v-if="validRequest(applied.request_id) && requestTrace" class="trace-link" :to="requestTrace">
          <el-icon aria-hidden="true"><Share /></el-icon> 查看链路
        </router-link>
      </template>
      <template #results="{ rows, busy, error, warning }">
        <el-alert v-if="warning" type="warning" :closable="false" :title="warning" />
        <div v-if="!rows.length" class="empty" role="status">
          <span v-if="busy">正在查询日志</span>
          <span v-else-if="error">请检查查询条件或稍后重试</span>
          <template v-else>
            <strong>没有匹配的日志</strong>
            <span>可调整时间范围或筛选条件后重试</span>
            <el-button v-if="!applied.include_access" link type="primary" @click="withAccess">查询时包含访问日志</el-button>
          </template>
        </div>
        <div v-else class="records">
          <div class="record-head record-grid" aria-hidden="true">
            <span>时间</span><span>级别</span><span>服务 / 实例</span><span>日志消息</span><span>请求 ID</span>
          </div>
          <article v-for="(row, i) in rows" :key="row._time + '-' + i" :class="{ opened: expanded === i }">
            <div class="record-grid">
              <button type="button" class="when" :aria-expanded="expanded === i"
                :title="row._time" @click="toggle(i)">
                <el-icon aria-hidden="true"><component :is="expanded === i ? ArrowDown : ArrowRight" /></el-icon>
                {{ localTime(row._time) }}
              </button>
              <span class="level" :data-level="row.level">{{ row.level || '—' }}</span>
              <div class="origin">
                <strong>{{ row.service || '—' }}</strong>
                <small v-if="row.instance">{{ row.instance }}</small>
              </div>
              <button class="message" type="button" :aria-expanded="expanded === i" @click="toggle(i)">
                <span>{{ row._msg || row.msg || row.error || '查看字段' }}</span>
                <small v-if="row.error && row._msg">{{ row.error }}</small>
                <small v-else-if="row.rpc_method || row.http_path">{{ row.rpc_method || row.http_path }}</small>
              </button>
              <div class="correlation">
                <router-link v-if="validRequest(row.req_id)" class="trace-link" :to="traceLink(row)"
                  :title="'查看链路 ' + row.req_id" :aria-label="'查看链路 ' + row.req_id">
                  <el-icon aria-hidden="true"><Share /></el-icon><span>{{ row.req_id }}</span>
                </router-link>
                <span v-else class="subtle">{{ row.req_id || '—' }}</span>
              </div>
            </div>
            <div v-if="expanded === i" class="detail">
              <pre tabindex="0">{{ JSON.stringify(row, null, 2) }}</pre>
            </div>
          </article>
        </div>
      </template>
    </data-table>
  </div>
</template>
<script lang="ts">
import { ArrowDown, ArrowRight, Search, Share } from "@element-plus/icons-vue";
import { useTemplateRef, defineComponent } from "vue";
import DataTable from "../components/DataTable.vue";
import TimeRange from "../components/TimeRange.vue";
import { api, asError } from "../api";
import { bounds, localTime, rangeFrom, rangeQuery, queryText, relatedRoute, validCall, validRequest } from "../observability";

const levels = ["debug", "info", "warn", "error"];
const fields = ["request_id", "call_id", "level", "service", "instance", "keyword"] as const;
function readFilters(query: Record<string, unknown>) {
  return {
    ...Object.fromEntries(fields.map((key) => [key, queryText(query[key])])) as Record<typeof fields[number], string>,
    include_access: query.include_access === "1",
    range: rangeFrom(query, query.request_id ? "24h" : "15m"),
  };
}
function validate(form: Omit<ReturnType<typeof readFilters>, "range">) {
  if (form.request_id && !validRequest(form.request_id)) throw Error("请求 ID 格式不正确");
  if (form.call_id && !validCall(form.call_id)) throw Error("调用 ID 应为非零的无符号 64 位整数");
  if (form.level && !levels.includes(form.level)) throw Error("日志级别无效");
}
export default defineComponent({
  setup: () => ({
    ArrowDown, ArrowRight, Search,
    tableRef: useTemplateRef<InstanceType<typeof DataTable>>("table"),
  }),
  components: { Share, DataTable, TimeRange },
  data() {
    return {
      levels, validation: "", revision: 0, expanded: -1, window: null as ReturnType<typeof bounds> | null,
      applied: readFilters(this.$route.query),
      form: readFilters(this.$route.query),
    };
  },
  computed: {
    requestTrace() {
      try {
        return this.traceLink(this.applied);
      } catch {
        return null;
      }
    },
  },
  watch: {
    "$route.fullPath"() {
      if (this.$route.path !== "/logs") return;
      this.form = readFilters(this.$route.query);
      this.applied = readFilters(this.$route.query);
      this.validation = "";
      this.revision++;
    },
  },
  methods: {
    validRequest,
    traceLink(row: { req_id?: string; request_id: string; call_id?: string }) {
      return relatedRoute("traces", this.applied.range, row.req_id || row.request_id, row.call_id);
    },
    localTime,
    toggle(index: string | number) {
      this.expanded = this.expanded === index ? -1 : Number(index);
    },
    reset() {
      this.form = readFilters({});
      this.search();
    },
    withAccess() {
      this.form = { ...this.applied, include_access: true };
      this.search();
    },
    search() {
      this.validation = "";
      try {
        validate(this.form);
        const query = rangeQuery(this.form.range);
        for (const key of fields) if (this.form[key]) query[key] = this.form[key];
        if (this.form.include_access) query.include_access = "1";
        const target = { path: "/logs", query };
        if (this.$router.resolve(target).fullPath === this.$route.fullPath)
          this.tableRef?.refresh(true);
        else this.$router.push(target);
      } catch (cause) {
        const e = asError(cause);
        this.validation = e.message;
      }
    },
    async load(cursor: string | number) {
      this.expanded = -1;
      const { range, ...filters } = this.applied;
      validate(filters);
      if (!cursor) this.window = bounds(range);
      const result = await api("QueryLogs", { ...this.window, ...filters, limit: 50, cursor });
      return {
        rows: (result.entries || []).map(entry => entry.fields || {}),
        next: result.next_cursor,
        warning: result.truncated ? "部分结果已截断，请缩小查询范围。" : "",
      };
    },
  },
});
</script>
<style scoped>
.search-panel { margin-bottom: 18px; }
form, .filters, .filters label { display: grid; gap: 16px; }
.filters { grid-template-columns: auto 1fr 1fr minmax(120px, .7fr); }
.filters:has(.wide), .identifiers { grid-template-columns: 1fr 1fr 1fr; }
.filters label { gap: 7px; font-size: 12px; color: var(--secondary); min-width: 0; }
.wide { grid-column: 1 / -1; }
.actions { display: flex; align-items: center; justify-content: space-between; gap: 12px; flex-wrap: wrap; }
.actions .el-checkbox { margin: 0; }
.empty { min-height: 190px; display: grid; align-content: center; gap: 9px; text-align: center; color: var(--muted); font-size: 13px; }
.empty strong { font-size: 15px; color: var(--ink); }
.record-grid {
  display: grid; grid-template-columns: 167px 62px minmax(100px, .9fr) minmax(150px, 2fr) minmax(108px, 1fr);
  align-items: center; gap: 12px; padding: 12px 20px; font-size: 13px;
  border-bottom: 1px solid var(--line); line-height: 1.5;
}
.record-head { color: var(--secondary); background: var(--canvas); font-weight: 500; }
.record-head span:first-child { padding-left: 20px; }
.record-grid > * { min-width: 0; }
article:hover, .opened { background: var(--canvas); }
button.when, button.message { text-align: left; border: 0; background: none; padding: 0; color: inherit; }
button.when { color: var(--secondary); font: 12px var(--mono); }
.when i { margin-right: 4px; color: var(--muted); }
.level { font-size: 11px; font-weight: 600; text-transform: uppercase; background: var(--soft); color: var(--secondary); padding: 2px 7px; border-radius: 6px; justify-self: start; }
.level[data-level="error"] { background: #fdf0f0; color: var(--danger); }
.level[data-level="warn"] { background: #fff4dd; color: #895000; }
.level[data-level="info"] { background: #eaf4f1; color: var(--success); }
.origin strong, small, .message span { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
small { font-size: 12px; color: var(--muted); margin-top: 3px; }
.trace-link { color: var(--accent); font-size: 13px; display: flex; align-items: center; gap: 6px; }
.trace-link:hover span, .message:hover span { text-decoration: underline; }
.correlation { overflow: hidden; }
.trace-link span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font: 12px var(--mono); }
.detail { padding: 0 20px 14px; }
.detail pre { margin: 0; padding: 15px 18px; color: #d9e7f7; background: var(--navy); border-radius: 6px; font: 12px/1.7 var(--mono); white-space: pre-wrap; overflow-wrap: anywhere; max-height: 360px; overflow: auto; }
@media (max-width: 1080px) {
  .record-head { display: none; }
  .record-grid { grid-template-columns: 1fr auto; gap: 8px; }
  .origin { grid-column: 1 / -1; display: flex; align-items: baseline; gap: 10px; }
  .message, .correlation { grid-column: 1 / -1; }
  .message span { white-space: normal; overflow-wrap: anywhere; }
  .filters { grid-template-columns: 1fr 1fr; }
}
@media (max-width: 600px) {
  .filters, .filters:has(.wide) { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .filters.identifiers { grid-template-columns: minmax(0, 1fr); }
  form, .filters, .actions { gap: 10px; }
  .filters label { gap: 5px; }
  .filters .time-range { min-width: 0; }
  .actions > div { display: flex; width: 100%; }
  .actions .el-button { flex: 1; }
  .record-grid { padding: 15px; }
  .detail { padding: 0 12px 12px; }
}
</style>
