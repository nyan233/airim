<template>
  <div class="traces">
    <el-card shadow="never" class="search-panel">
      <form @submit.prevent="search">
        <el-button v-if="detail" :icon="Back" aria-label="返回列表" @click="backToList">返回列表</el-button>
        <label class="request-field">请求 ID（可选）
          <el-input v-model.trim="requestID" placeholder="输入 request_id" maxlength="128" clearable @clear="detail ? backToList() : search()" />
        </label>
        <div class="time-filter">
          <time-range :model-value="range" @update:model-value="changeRange" />
          <button type="button" v-if="!detail && !requestID" class="filter-toggle" :aria-expanded="filtersOpen"
            aria-controls="trace-filters" @click="filtersOpen = !filtersOpen">
            <el-icon aria-hidden="true"><Operation /></el-icon> 筛选条件{{ filterCount ? '（' + filterCount + '）' : '' }}
            <el-icon aria-hidden="true"><component :is="filtersOpen ? ArrowUp : ArrowDown" /></el-icon>
          </button>
          <div class="actions">
            <el-button v-if="!detail" @click="resetFilters">重置筛选</el-button>
            <el-button type="primary" :icon="Search" aria-label="查询链路" native-type="submit" :loading="busy">查询链路</el-button>
          </div>
        </div>
        <div v-if="!detail && !requestID" id="trace-filters" class="list-filters" :class="{ open: filtersOpen }">
          <label>服务
            <el-input v-model.trim="filters.service" placeholder="全部服务" maxlength="128" clearable />
          </label>
          <label>接口
            <el-input v-model.trim="filters.operation" placeholder="RPC 方法或 HTTP 路径关键字" maxlength="512" clearable />
          </label>
          <div class="duration-field">
            <span>入口耗时（ms）</span>
            <div>
              <el-input v-model.trim="filters.min_duration_ms" placeholder="最小" aria-label="最小耗时（毫秒）" inputmode="decimal" clearable />
              <span>至</span>
              <el-input v-model.trim="filters.max_duration_ms" placeholder="最大" aria-label="最大耗时（毫秒）" inputmode="decimal" clearable />
            </div>
          </div>
          <label>错误状态
            <el-select v-model="filters.has_error" placeholder="全部状态" clearable @change="search">
              <el-option label="全部状态" value="" />
              <el-option label="有错误" value="true" />
              <el-option label="无错误" value="false" />
            </el-select>
          </label>
        </div>
        <p v-else-if="!detail" class="subtle">按请求 ID 和时间范围精确查询，清空 ID 可继续筛选列表。</p>
      </form>
      <el-alert v-if="validation" :title="validation" type="error" show-icon :closable="false" />
    </el-card>

    <el-alert v-if="error" type="error" :title="error" show-icon :closable="false" />
    <trace-list v-if="list" v-show="!detail" ref="list" :search="list" :disable-probes="!!requestID" @probes="setProbes" />
    <section v-if="detail" v-loading="busy" class="trace-card" :aria-busy="busy">
      <div v-if="activeID" class="request-heading">
        <div class="request-name">
          <strong>{{ entryName }}</strong>
          <span>{{ activeID }}</span>
        </div>
        <router-link :to="logs()" class="log-link"><el-icon aria-hidden="true"><Document /></el-icon> 查看请求日志</router-link>
      </div>
      <el-alert v-if="warning" type="warning" :title="warning" show-icon :closable="false" />
      <div v-if="!spans.length" class="empty" role="status">
        <template v-if="!busy">
          <el-icon aria-hidden="true"><Share /></el-icon>
          <strong>{{ error ? '链路查询失败' : '没有匹配的调用' }}</strong>
          <p v-if="!error">请核对时间范围。访问记录可能尚未写入，可稍后重新查询。</p>
          <el-button v-if="activeID" link type="primary" :icon="Refresh" @click="load">重新查询</el-button>
        </template>
      </div>
      <template v-else>
        <dl class="summary">
          <div><dt>入口耗时</dt><dd>{{ entry ? duration(entry.duration_ms) : '—' }}</dd></div>
          <div><dt>{{ aligned ? "对齐后跨度" : "观测跨度" }}</dt><dd>{{ duration(total) }}</dd></div>
          <div><dt>服务数</dt><dd>{{ tree.services }}</dd></div>
          <div><dt>Spans</dt><dd>{{ spans.length }}</dd></div>
          <div><dt>错误</dt><dd :class="{ failure: failures }">{{ failures }}</dd></div>
        </dl>
        <div v-if="alignedSpans !== rawSpans" class="clock-note">
          <span>节点时钟存在偏差。{{ aligned ? "超出父调用区间的同步 RPC 按区间居中估算，耗时保持原值。" : "当前按各节点的原始时间展示。" }}</span>
          <el-button link type="primary" @click="rawTime = !rawTime">{{ aligned ? "查看原始时间轴" : "对齐时间轴" }}</el-button>
        </div>
        <div class="tools">
          <h3>调用时间轴</h3>
          <el-button link type="primary" :icon="Refresh" @click="load">刷新</el-button>
          <el-button link type="primary" :disabled="!expandable" @click="toggleAll">
            {{ collapsed.length ? '全部展开' : '全部折叠' }}
          </el-button>
        </div>
        <div class="waterfall" tabindex="0" aria-label="调用时间轴">
          <div class="span-grid axis">
            <span>服务 / 操作</span>
            <div class="ticks"><span v-for="n in 5" :key="n">{{ duration(total * (n - 1) / 4) }}</span></div>
            <span>耗时</span>
          </div>
          <article v-for="{ span, depth, children, color } in visible" :key="span.call_id"
            class="span-row" :class="{ selected: selected === span.call_id }"
            :style="{ '--service-color': colors[color], '--depth': Math.min(depth, 8) }">
            <div class="span-grid">
              <div class="identity">
                <button v-if="children.length" class="fold" type="button"
                  :aria-label="(collapsed.includes(span.call_id) ? '展开 ' : '折叠 ') + operation(span)"
                  :aria-expanded="!collapsed.includes(span.call_id)" @click="toggle(span.call_id)">
                  <el-icon aria-hidden="true"><component :is="collapsed.includes(span.call_id) ? CaretRight : CaretBottom" /></el-icon>
                </button>
                <span v-else class="leaf" />
                <button type="button" class="operation" :title="operation(span)" :aria-expanded="selected === span.call_id"
                  @click="select(span.call_id)">
                  <strong>{{ span.service || '未知服务' }}</strong>
                  <span>{{ operation(span) }}</span>
                </button>
                <span v-if="span.parent_missing" class="orphan" title="父调用缺失">缺父调用</span>
                <span v-if="span.status === 'error'" class="failed"><el-icon aria-hidden="true"><WarningFilled /></el-icon> 失败</span>
              </div>
              <button class="track" type="button" :title="tooltip(span)" :aria-label="tooltip(span)"
                :aria-expanded="selected === span.call_id" @click="select(span.call_id)">
                <span class="bar" :style="barStyle(span)" />
              </button>
              <span class="elapsed">{{ duration(span.duration_ms) }}</span>
            </div>
            <div v-if="selected === span.call_id" class="span-detail">
              <div class="detail-title">
                <strong>{{ operation(span) }}</strong>
                <router-link :to="logs(span.call_id)" class="log-link">查看此调用日志 <el-icon aria-hidden="true"><Right /></el-icon></router-link>
              </div>
              <dl>
                <div><dt>状态</dt><dd :class="{ failure: span.status === 'error' }">{{ status(span) }}</dd></div>
                <div><dt>服务实例</dt><dd>{{ span.instance || '—' }}</dd></div>
                <div><dt>调用来源</dt><dd>{{ span.from_service || '—' }}</dd></div>
                <div><dt>调用 ID</dt><dd>{{ span.call_id }}</dd></div>
                <div><dt>父调用 ID</dt><dd>{{ span.call_from_id === '0' ? '根调用' : span.call_from_id || '未知' }}</dd></div>
                <div><dt>{{ span.aligned ? "估算偏移" : "开始偏移" }} / 耗时</dt><dd>{{ duration(span.offset_ms) }} / {{ duration(span.duration_ms) }}</dd></div>
                <div class="full"><dt>节点开始时间（UTC）{{ span.estimated_start ? ' · 推算' : '' }}</dt><dd>{{ span.start_time }}</dd></div>
              </dl>
            </div>
          </article>
        </div>
        <p class="timeline-note">横轴从最早一次调用开始，色条表示各服务的执行耗时。点击调用可查看详情。</p>
      </template>
    </section>
  </div>
</template>
<script lang="ts">
import type { Span } from "../types";
import { ArrowDown, ArrowUp, Back, CaretBottom, CaretRight, Document, Operation, Refresh, Right, Search, Share, WarningFilled } from "@element-plus/icons-vue";
import { useTemplateRef, defineComponent } from "vue";
import { api, asError } from "../api";
import TimeRange from "../components/TimeRange.vue";
import TraceList from "../components/TraceList.vue";
import { alignSynchronousCalls, bounds, duration, operation, queryText, rangeFrom, rangeQuery,
  relatedRoute, traceFilters, traceListSearch, traceTree, validRequest } from "../observability";

export default defineComponent({
  setup: () => ({
    ArrowDown, ArrowUp, Back, CaretBottom, CaretRight, Refresh, Search,
    listRef: useTemplateRef<InstanceType<typeof TraceList>>("list"),
  }),
  components: { Document, Operation, Right, Share, WarningFilled, TimeRange, TraceList },
  data: () => ({
    requestID: "", range: rangeFrom({}, "24h"), activeID: "", appliedRange: null as ReturnType<typeof rangeFrom> | null,
    list: null as ReturnType<typeof traceListSearch> | null, filters: traceFilters(), filtersOpen: false,
    sequence: 0, busy: false, error: "", validation: "", collapsed: [] as string[],
    rawSpans: [] as Span[], rawTime: false, truncated: false, skipped: 0,
    colors: ["var(--accent)", "#2181a6", "#8754ba", "#bc6c19", "#577842", "#ac4778", "#74634e"],
  }),
  computed: {
    filterCount() {
      const p = this.list?.params || { include_probes: false };
      return [p.service, p.operation, p.min_duration_ms ?? p.max_duration_ms, p.has_error]
        .filter(value => value != null).length;
    },
    detail() {
      return !!queryText(this.$route.query.request_id);
    },
    alignedSpans() {
      return alignSynchronousCalls(this.rawSpans);
    },
    aligned() {
      return !this.rawTime && this.alignedSpans !== this.rawSpans;
    },
    spans() {
      return this.aligned ? this.alignedSpans : this.rawSpans;
    },
    selected() {
      return queryText(this.$route.query.call_id);
    },
    lookup() {
      const { call_id, ...query } = this.$route.query;
      return JSON.stringify(query);
    },
    tree() {
      return traceTree(this.spans);
    },
    roots() {
      return this.spans.filter(s => s.call_from_id === "0");
    },
    entry() {
      return this.roots.length === 1 ? this.roots[0] : null;
    },
    entryName() {
      if (this.entry) return this.operation(this.entry);
      return this.roots.length > 1 ? this.roots.length + " 个根调用" : "请求 ID";
    },
    failures() {
      return this.spans.filter(s => s.status === "error").length;
    },
    total() {
      return this.spans.reduce((n, s) => Math.max(n, (s.offset_ms || 0) + (s.duration_ms || 0)), 0);
    },
    expandable() {
      return this.tree.rows.filter(r => r.children.length).map(r => r.span.call_id);
    },
    visible() {
      let hiddenBelow = Infinity;
      const collapsed = new Set(this.collapsed);
      return this.tree.rows.filter(({ depth, span }) => {
        if (depth > hiddenBelow) return false;
        hiddenBelow = collapsed.has(span.call_id) ? depth : Infinity;
        return true;
      });
    },
    warning() {
      const notices = [];
      if (this.truncated) notices.push("已达到查询上限，链路不完整");
      if (this.skipped) notices.push("已跳过 " + this.skipped + " 条无效记录");
      if (this.spans.some(s => s.parent_missing)) notices.push("部分父调用缺失");
      if (this.tree.cycle) notices.push("调用关系存在循环");
      if (this.roots.length > 1) notices.push("该请求 ID 包含多个根调用，已分开展示");
      if (this.selected && this.spans.length && !this.spans.some(s => s.call_id === this.selected))
        notices.push("未找到指定的调用，已展示可用链路");
      return notices.join("。");
    },
  },
  watch: {
    lookup: { immediate: true, handler() {
      if (this.$route.path === "/traces") this.load();
    } },
    selected(id: string) {
      if (id) this.reveal();
    },
  },
  beforeUnmount() {
    this.sequence++;
  },
  methods: {
    duration, operation,
    status(s: Span) {
      const parts = [s.status === "ok" ? "成功" : s.status === "error" ? "失败" : "未知"];
      if (s.http_status) parts.push("HTTP " + s.http_status);
      if (s.error_code) parts.push((s.error_source || s.service) + " / " + s.error_code);
      return parts.join(" · ");
    },
    tooltip(s: Span) {
      return this.operation(s) + " · 偏移 " + duration(s.offset_ms) + " · 耗时 " + duration(s.duration_ms) + " · " + this.status(s);
    },
    barStyle(s: Span) {
      return {
        left: Math.min(100, 100 * (s.offset_ms || 0) / (this.total || 1)) + "%",
        width: 100 * (s.duration_ms || 0) / (this.total || 1) + "%",
      };
    },
    logs(id?: string) {
      return relatedRoute("logs", this.appliedRange ?? this.range, this.activeID, id);
    },
    toggle(id: string) {
      this.collapsed = this.collapsed.includes(id) ? this.collapsed.filter(x => x !== id) : [...this.collapsed, id];
    },
    toggleAll() {
      this.collapsed = this.collapsed.length ? [] : this.expandable;
    },
    select(id: string) {
      const query = { ...this.$route.query };
      if (id === this.selected) delete query.call_id;
      else query.call_id = id;
      this.$router.replace({ path: "/traces", query });
    },
    reveal() {
      this.$nextTick(() => {
        this.$el?.querySelector?.(".span-row.selected")?.scrollIntoView({ block: "nearest" });
      });
    },
    changeRange(range: ReturnType<typeof rangeFrom>) {
      this.range = range;
      if (range.period !== "custom" && !this.detail && !this.requestID) this.search();
    },
    backToList() {
      const query = this.list?.query || (this.appliedRange ? rangeQuery(this.appliedRange) : {});
      this.$router.push({ path: "/traces", query });
    },
    resetFilters() {
      this.requestID = "";
      this.filters = traceFilters();
      this.search();
    },
    setProbes(enabled: boolean) {
      this.filters.include_probes = enabled;
      this.search();
    },
    search() {
      try {
        this.validation = "";
        if (!this.requestID) {
          const next = traceListSearch(this.range, this.filters);
          if (!this.detail && this.sameList(next)) this.listRef?.refresh();
          else this.$router.push({ path: "/traces", query: next.query });
          return;
        }
        if (!validRequest(this.requestID)) throw Error("请输入有效的请求 ID");
        const target = relatedRoute("traces", this.range, this.requestID, this.activeID === this.requestID ? this.selected : "");
        if (this.$router.resolve(target).fullPath === this.$route.fullPath) this.load();
        else this.$router.push(target);
      } catch (cause) {
        const e = asError(cause);
        this.validation = e.message;
      }
    },
    sameList(next: ReturnType<typeof traceListSearch>) {
      return JSON.stringify(this.list?.query) === JSON.stringify(next.query);
    },
    async load() {
      const seq = ++this.sequence;
      const query = this.$route.query;
      this.requestID = queryText(query.request_id);
      this.range = rangeFrom(query, "24h");
      this.activeID = this.error = this.validation = "";
      this.busy = this.truncated = false;
      this.skipped = 0;
      this.rawSpans = [];
      this.rawTime = false;
      this.collapsed = [];
      try {
        if (!this.requestID) {
          this.filters = traceFilters(query);
          const next = traceListSearch(this.range, this.filters);
          if (!this.sameList(next)) this.list = next;
          return;
        }
        if (!validRequest(this.requestID)) throw Error("请求 ID 格式不正确");
        const window = bounds(this.range);
        this.activeID = this.requestID;
        this.appliedRange = this.range;
        this.busy = true;
        const result = await api("QueryRequestTrace", { request_id: this.activeID, ...window });
        if (seq !== this.sequence) return;
        this.rawSpans = result.spans || [];
        this.truncated = !!result.truncated;
        this.skipped = result.skipped || 0;
        if (this.selected) this.reveal();
      } catch (cause) {
        const e = asError(cause);
        if (seq === this.sequence) {
          if (!this.requestID) this.list = null;
          this.error = e.message;
        }
      } finally {
        if (seq === this.sequence) this.busy = false;
      }
    },
  },
});
</script>
<style scoped>
.traces { display: grid; gap: 18px; grid-template-columns: minmax(0, 1fr); }
form, .time-filter, .tools, .request-heading, .detail-title { display: flex; align-items: center; flex-wrap: wrap; gap: 16px; }
form, .time-filter { align-items: flex-end; }
.request-field { flex: 1 1 260px; }
form label, .duration-field { display: grid; gap: 7px; color: var(--secondary); font-size: 12px; min-width: 0; }
.actions { display: flex; }
.list-filters, form > p { width: 100%; }
.list-filters { display: grid; grid-template-columns: minmax(130px, 1fr) minmax(220px, 1.6fr) minmax(210px, 1.25fr) minmax(125px, .8fr); gap: 16px; }
.duration-field > div { display: flex; align-items: center; gap: 8px; }
.duration-field .el-input, .list-filters .el-select { min-width: 0; }
.time-filter { min-width: 0; }
.filter-toggle { display: none; }
form + .el-alert { margin-top: 14px; }
.trace-card { min-width: 0; border: 1px solid var(--line); background: var(--surface); border-radius: var(--radius); overflow: hidden; }
.request-heading, .detail-title { justify-content: space-between; }
.request-heading { padding: var(--panel-pad); }
.request-name { min-width: 0; display: grid; gap: 6px; overflow-wrap: anywhere; font-size: 16px; }
.request-name span { font: 13px var(--mono); color: var(--muted); user-select: all; }
.log-link { font-size: 13px; color: var(--accent); white-space: nowrap; display: inline-flex; align-items: center; gap: 6px; }
.log-link:hover { text-decoration: underline; }
.empty { min-height: 300px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 12px; text-align: center; padding: 20px; }
.empty > i { font-size: 32px; margin-bottom: 5px; color: var(--accent); }
.empty p { color: var(--muted); line-height: 1.6; font-size: 13px; }
dl, dd { margin: 0; }
dt, .timeline-note { color: var(--muted); font-size: 12px; }
dd { margin-top: 6px; overflow-wrap: anywhere; font-variant-numeric: tabular-nums; }
.summary { display: grid; grid-template-columns: repeat(5, 1fr); border-block: 1px solid var(--line); padding: 18px 0; }
.summary > div { padding: 0 24px; border-right: 1px solid var(--line); }
.summary > div:last-child { border: 0; }
.summary dd { font-size: 20px; font-weight: 600; }
.failure { color: var(--danger); }
.clock-note { display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 4px 24px; font-size: 13px; line-height: 1.6; background: #fff7e5; color: #80540e; }
.tools { padding: 12px 24px; }
.tools h3 { margin-right: auto; }
.tools .el-button { margin: 0; }
.waterfall { overflow: auto; max-height: 65vh; scrollbar-width: thin; }
.waterfall:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
.span-grid { display: grid; grid-template-columns: minmax(235px, 32%) minmax(0, 1fr) 88px; gap: 16px; align-items: center; padding: 0 24px; }
.axis { position: sticky; top: 0; z-index: 2; background: var(--surface); color: var(--secondary); padding-block: 12px; font-size: 12px; font-weight: 600; border-block: 1px solid var(--line); }
.axis > :last-child, .elapsed { text-align: right; }
.ticks { display: flex; justify-content: space-between; font: 11px var(--mono); }
.span-row { border-bottom: 1px solid var(--line); }
.span-row:hover { background: var(--canvas); }
.selected { background: var(--accent-soft); box-shadow: inset 3px 0 var(--service-color); scroll-margin-top: 44px; }
.identity { display: flex; gap: 6px; align-items: center; padding: 11px 0 11px calc(12px * var(--depth)); min-width: 0; }
.span-row button { border: 0; padding: 0; background: none; color: inherit; }
.fold, .leaf { flex: 0 0 20px; color: var(--muted); }
.fold { height: 28px; border-radius: 5px; }
.fold:hover { background: var(--accent-selected); }
.operation { text-align: left; min-width: 0; }
.operation > * { display: block; white-space: nowrap; text-overflow: ellipsis; overflow: hidden; }
.operation strong { font-size: 13px; }
.operation strong::before { content: ""; background: var(--service-color); display: inline-block; width: 8px; height: 8px; margin-right: 7px; border-radius: 50%; }
.operation span { font: 12px/1.5 var(--mono); margin-top: 3px; color: var(--muted); }
.failed, .orphan { flex-shrink: 0; font-size: 11px; padding: 3px 6px; background: #fff4dd; color: #895000; border-radius: 4px; }
.failed { color: #ac2934; background: #ffeaed; }
.span-row .track { position: relative; width: 100%; height: 100%; min-height: 32px; background: linear-gradient(90deg, var(--line) 1px, transparent 1px) 0 0 / 25% 100%; border-right: 1px solid var(--line); }
.bar { position: absolute; display: block; height: 16px; top: calc(50% - 8px); min-width: 2px; max-width: 100%; background: var(--service-color); border-radius: 3px; opacity: .83; }
.selected .bar, .track:hover .bar { opacity: 1; }
.elapsed { font: 13px var(--mono); }
.span-detail { font-size: 13px; padding: 16px 24px 20px 50px; border-top: 1px solid var(--line); }
.detail-title strong { overflow-wrap: anywhere; }
.span-detail dl { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; margin-top: 18px; }
.span-detail dd { font-family: var(--mono); }
.full { grid-column: 1 / -1; }
.timeline-note { margin: 14px 24px; line-height: 1.7; }
@media (max-width: 1100px) {
  .list-filters { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
@media (max-width: 1020px) {
  .summary > div { padding: 0 14px; }
  .summary dd { font-size: 17px; }
  .span-grid { grid-template-columns: minmax(200px, 34%) minmax(0, 1fr) 74px; padding-inline: 14px; gap: 10px; }
  .ticks span:nth-child(even) { display: none; }
}
@media (max-width: 720px) {
  .request-heading, .span-detail { padding: 16px; }
  form, .list-filters { gap: 12px; }
  .time-filter { display: contents; }
  .actions, form .el-button { width: 100%; }
  .actions { order: 1; }
  .filter-toggle { display: flex; align-items: center; gap: 6px; color: var(--accent); background: none; border: none; padding: 4px 0; font-size: 13px; }
  .list-filters:not(.open) { display: none; }
  .list-filters { grid-template-columns: minmax(0, 1fr); }
  .tools { padding: 10px 16px; gap: 12px; }
  .summary { grid-template-columns: repeat(3, minmax(0, 1fr)); row-gap: 14px; }
  .summary > div { border: none; }
  .summary dd { font-size: 15px; }
  .span-grid { grid-template-columns: minmax(0, 1fr) auto; gap: 0 10px; }
  .axis > :first-child, .axis > :last-child { display: none; }
  .ticks, .track { grid-column: 1 / -1; }
  .identity { padding: 12px 0 0 calc(6px * var(--depth)); }
  .elapsed { grid-area: 1 / 2; }
  .track { margin: 3px 0 6px; }
  .bar { height: 12px; top: calc(50% - 6px); }
  .span-detail dl { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .timeline-note { margin: 14px 16px; }
}
</style>
