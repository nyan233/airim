<template>
  <data-table ref="table" title="最近链路" subtitle="按最后一次调用完成时间倒序 · 每页 50 条"
    :load="load" first="" class="trace-list">
    <template #tools>
      <el-checkbox :disabled="disableProbes" :model-value="search.params.include_probes" @update:model-value="$emit('probes', $event)">包含成功的 MQ 探活</el-checkbox>
    </template>
    <template #results="{ rows, busy, error, warning }">
      <el-alert v-if="warning" :title="warning" type="warning" show-icon :closable="false" />
      <div v-if="!rows.length" class="blank" role="status">
        <el-icon aria-hidden="true"><component :is="busy ? Loading : Share" /></el-icon>
        <strong>{{ busy ? '正在查询链路' : error ? '链路列表加载失败' : '没有匹配的链路' }}</strong>
        <span v-if="!busy && !error">试试扩大时间范围或放宽筛选条件。</span>
        <el-button v-if="error" link type="primary" :icon="Refresh" @click="refresh">重新查询</el-button>
      </div>
      <div v-else ref="results" class="results" aria-label="最近链路" tabindex="0">
        <div class="grid columns">
          <span>完成时间 <el-icon aria-hidden="true"><Bottom /></el-icon></span>
          <span>入口 / 请求 ID</span>
          <span>入口耗时</span>
          <span>Spans</span>
          <span>状态</span>
        </div>
        <router-link v-for="row in rows" :key="row.request_id" :to="row.detail"
          class="grid trace-row" :class="{ failed: row.error_count, visited: row.request_id === lastOpened }"
          @click="lastOpened = row.request_id">
          <time :datetime="row.last_seen" :title="row.last_seen">{{ localTime(row.last_seen) }}</time>
          <div class="identity">
            <strong :title="name(row)">{{ name(row) }}</strong>
            <span v-if="row.matched_span && row.matched_span.call_id !== row.entry?.call_id"
              class="match" :title="operation(row.matched_span)">
              <el-icon aria-hidden="true"><Right /></el-icon> {{ operation(row.matched_span) }} · {{ duration(row.matched_span.duration_ms) }}
            </span>
            <code :title="row.request_id">{{ row.request_id }}</code>
          </div>
          <span class="elapsed">
            {{ row.entry && row.root_count === 1 ? duration(row.entry.duration_ms) : '—' }}
            <span v-if="row.entry && row.root_count === 1" class="meter" aria-hidden="true">
              <span :style="{ width: row.width }" />
            </span>
          </span>
          <span class="count">{{ row.span_count }} <span>Spans</span></span>
          <span class="state" :class="{ ok: !row.error_count && row.entry?.status === 'ok' }">{{ status(row) }}</span>
          <el-icon aria-hidden="true"><ArrowRight /></el-icon>
        </router-link>
      </div>
    </template>
  </data-table>
</template>
<script lang="ts">
import type { traceListSearch } from "../observability";
import type { TraceSummary } from "../types";
import { ArrowRight, Bottom, Loading, Refresh, Right, Share } from "@element-plus/icons-vue";
import { type PropType, useTemplateRef, defineComponent } from "vue";
import DataTable from "./DataTable.vue";
import { api } from "../api";
import { bounds, duration, localTime, operation, relatedRoute } from "../observability";

export default defineComponent({
  emits: ["probes"],
  setup: () => ({
    Loading, Refresh, Share,
    tableRef: useTemplateRef<InstanceType<typeof DataTable>>("table"),
    resultsRef: useTemplateRef<HTMLDivElement>("results"),
  }),
  components: { ArrowRight, Bottom, Right, DataTable },
  props: { search: { type: Object as PropType<ReturnType<typeof traceListSearch>>, required: true }, disableProbes: Boolean },
  data: () => ({ window: null as ReturnType<typeof bounds> | null, lastOpened: "" }),
  watch: { search: "refresh" },
  methods: {
    duration, localTime, operation,
    name(row: TraceSummary) {
      if (row.root_count > 1) return row.root_count + " 个根调用";
      if (!row.entry) return row.root_count ? "入口信息缺失" : "未找到根调用";
      return operation(row.entry);
    },
    status(row: TraceSummary) {
      if (row.error_count) return row.error_count + " 个错误";
      return row.entry?.status === "ok" ? "成功" : "未知";
    },
    refresh() {
      this.tableRef?.refresh(true);
    },
    async load(cursor: string | number, paging: boolean) {
      if (!this.window || (!cursor && !paging)) this.window = bounds(this.search.range);
      // Opening a row later must still include calls at the start of this page's window.
      const interval = { period: "custom", start: this.window.start_time, end: this.window.end_time };
      const result = await api("ListRequestTraces", {
        ...this.window, ...this.search.params, limit: 50, cursor,
      });
      const traces = result.traces || [];
      const longest = Math.max(0, ...traces.map(t => t.root_count === 1 && t.entry?.duration_ms || 0));
      if (this.resultsRef) this.resultsRef.scrollTop = 0;
      return {
        rows: traces.map(t => ({
          ...t, detail: relatedRoute("traces", interval, t.request_id, t.matched_span?.call_id),
          width: 100 * (t.entry?.duration_ms || 0) / (longest || 1) + "%",
        })),
        next: result.next_cursor,
        warning: result.truncated ? "部分链路信息不完整，请缩小查询范围。" : "",
      };
    },
  },
});
</script>
<style scoped>
.trace-list { min-width: 0; }
.blank { min-height: 240px; display: grid; place-content: center; justify-items: center; gap: 12px; text-align: center; padding: 18px; }
.blank > i { color: var(--accent); font-size: 30px; }
.blank > span { font-size: 13px; color: var(--muted); }
.results { max-height: clamp(280px, calc(100vh - 425px), 860px); overflow: auto; scrollbar-width: thin; }
.results:focus-visible, .trace-row:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
.grid { display: grid; grid-template-columns: 158px minmax(0, 1fr) minmax(90px, 13%) 62px 84px 14px; gap: 18px; align-items: center; padding: 11px var(--panel-pad); font-variant-numeric: tabular-nums; }
.columns { position: sticky; top: 0; background: var(--surface); border-bottom: 1px solid var(--line); font-size: 12px; font-weight: 600; color: var(--secondary); z-index: 1; }
.trace-row { font-size: 13px; border-bottom: 1px solid var(--line); }
.trace-row:hover, .trace-row:focus-visible, .visited { background: var(--accent-soft); }
.visited { box-shadow: inset 3px 0 var(--accent); }
.trace-row:hover strong { color: var(--accent); }
.identity, .elapsed { min-width: 0; display: grid; gap: 6px; }
.identity > * { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
code, time, .elapsed { font: 13px var(--mono); }
code, .el-icon { color: var(--muted); }
.match { color: var(--accent); font-size: 12px; }
.meter { height: 4px; border-radius: 2px; background: var(--soft); }
.meter > span { display: block; height: 100%; min-width: 2px; border-radius: inherit; background: var(--accent); }
.state { display: flex; gap: 7px; align-items: center; }
.state::before { content: ""; display: block; width: 7px; height: 7px; border-radius: 50%; background: var(--muted); }
.state.ok::before { background: var(--success); }
.failed .state { color: var(--danger); }
.failed .state::before, .failed .meter > span { background: #c85054; }
.count > span { display: none; }
@media (max-width: 1100px) {
  .grid { grid-template-columns: 100px minmax(0, 1fr) 88px 46px 75px 12px; gap: 12px; padding-inline: 16px; }
  time { line-height: 1.6; }
}
@media (max-width: 600px) {
  .trace-list :deep(.list-toolbar) { flex-wrap: wrap; }
  .trace-list :deep(.list-heading) { flex: 1 0 100%; }
  .trace-list :deep(.list-toolbar .toolbar) { width: 100%; justify-content: space-between; }
}
@media (max-width: 820px) {
  .results { max-height: 65vh; }
  .columns, .meter { display: none; }
  .trace-row { grid-template-columns: auto auto 1fr 12px; gap: 8px 14px; font-size: 12px; padding: 14px 16px; }
  .identity { grid-area: 2 / 1 / 3 / -1; }
  .identity strong { font-size: 14px; }
  time { grid-area: 1 / 1 / 2 / 4; color: var(--muted); }
  .el-icon { grid-area: 1 / 4; }
  .count > span { display: inline; }
  .state { grid-column: 3 / -1; justify-self: end; }
}
</style>
