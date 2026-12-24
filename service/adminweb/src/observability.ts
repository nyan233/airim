import type { Span } from "./types";
export interface TimeRange { period: string; start: string; end: string }
const periods: Record<string, number> = { "15m": 15, "1h": 60, "24h": 1440 };
export const validRequest = (id: unknown): id is string => typeof id === "string" && /^[A-Za-z0-9._-]{1,128}$/.test(id);
export const validCall = (id: unknown): id is string => typeof id === "string" && /^[1-9]\d{0,19}$/.test(id) &&
  (id.length < 20 || id <= "18446744073709551615");

export function queryText(value: unknown) {
  return typeof value === "string" ? value : "";
}

function localDateTime(date: Date) {
  return new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 23);
}

export function localTime(value: string) {
  const date = new Date(value);
  return isNaN(date.getTime()) ? value || "—" : localDateTime(date).slice(5).replace("T", " ");
}

export function operation(span: Span) {
  return span.rpc_method || [span.http_method, span.http_path].filter(Boolean).join(" ") || span.service || "未知操作";
}

export function rangeFrom(query: Record<string, unknown>, fallback: string): TimeRange {
  const period = queryText(query.range) || fallback;
  const now = new Date();
  function input(value: unknown, defaultTime: Date) {
    if (!value && period !== "custom") return localDateTime(defaultTime);
    const date = new Date(queryText(value));
    return isNaN(date.getTime()) ? "" : localDateTime(date);
  }
  return {
    period,
    start: input(query.start_time, new Date(now.getTime() - 3600000)),
    end: input(query.end_time, now),
  };
}

export function bounds(range: TimeRange) {
  if (Object.hasOwn(periods, range.period)) {
    const now = Date.now();
    return {
      start_time: new Date(now - periods[range.period] * 60000).toISOString(),
      end_time: new Date(now).toISOString(),
    };
  }
  const start = new Date(range.start), end = new Date(range.end);
  if (range.period !== "custom" || !(start < end) || end.getTime() - start.getTime() > 86400000)
    throw Error("请选择有效的起止时间，单次查询范围不超过 24 小时");
  return { start_time: start.toISOString(), end_time: end.toISOString() };
}

export function rangeQuery(range: TimeRange): Record<string, string> {
  const times = bounds(range);
  return { range: range.period, ...(range.period === "custom" ? times : {}) };
}

const traceFields = ["service", "operation", "min_duration_ms", "max_duration_ms", "has_error"] as const;
const maxDurationMS = 2 ** 63 / 1e6; // Go time.Duration uses signed 64-bit nanoseconds.

export function traceFilters(query: Record<string, unknown> = {}) {
  return {
    ...Object.fromEntries(traceFields.map(key => [key, queryText(query[key]).trim()])) as Record<typeof traceFields[number], string>,
    include_probes: query.include_probes === "1",
  };
}

// Keep the route, API parameters and applied filters together. Unsubmitted
// edits must not affect the next page of an existing result set.
export function traceListSearch(range: TimeRange, filters: ReturnType<typeof traceFilters>) {
  const query = rangeQuery(range);
  const params: {
    include_probes: boolean;
    has_error?: boolean;
    min_duration_ms?: number;
    max_duration_ms?: number;
    service?: string;
    operation?: string;
  } = { include_probes: filters.include_probes };
  if (filters.include_probes) query.include_probes = "1";
  for (const key of traceFields) {
    const value = filters[key];
    if (!value) continue;
    query[key] = value;
    if (key === "has_error") {
      if (!["true", "false"].includes(value)) throw Error("请选择有效的错误状态");
      params[key] = value === "true";
    } else if (key === "min_duration_ms" || key === "max_duration_ms") {
      if (!/^(?:\d+\.?\d*|\.\d+)$/.test(value) || Number(value) >= maxDurationMS)
        throw Error("请输入有效的非负耗时，单位为毫秒");
      params[key] = Number(value);
    } else {
      if (new TextEncoder().encode(value).length > (key === "service" ? 128 : 512))
        throw Error(key === "service" ? "服务名称过长" : "接口关键字过长");
      params[key] = value;
    }
  }
  if (params.min_duration_ms != null && params.max_duration_ms != null && params.min_duration_ms > params.max_duration_ms) throw Error("最小耗时不能大于最大耗时");
  return { range, query, params };
}

export function relatedRoute(page: string, range: TimeRange, requestID: string, callID?: string) {
  const query: Record<string, string> = { ...rangeQuery(range), request_id: requestID };
  if (validCall(callID)) query.call_id = callID;
  return { path: "/" + page, query };
}

export function duration(ms = 0) {
  if (ms > 0 && ms < 0.001) return Math.round(ms * 1e6) + " ns";
  if (ms > 0 && ms < 1) return +(ms * 1000).toFixed(1) + " μs";
  if (ms >= 1000) return +(ms / 1000).toFixed(3) + " s";
  return +ms.toFixed(3) + " ms";
}

// Only use known synchronous boundaries: the gateway waits for its routed RPC
// and admin handlers await their direct RPCs. A general parent ID alone says
// nothing about completion order (e.g. a message delivered through MQ).
export function alignSynchronousCalls(spans: Span[]) {
  const byID = new Map(spans.map(s => [s.call_id, s]));
  const positions = new Map<string, number>();
  function align(s: Span, parent: Span) {
    const slack = (parent.duration_ms || 0) - (s.duration_ms || 0);
    const start = positions.get(parent.call_id) ?? parent.offset_ms ?? 0;
    const delta = (s.offset_ms || 0) - start;
    if (slack >= 0 && (delta < 0 || delta > slack))
      positions.set(s.call_id, start + slack / 2);
  }
  // Process the two levels in order even if a worker clock precedes the root.
  const admins = new Set<string>();
  for (const s of spans) {
    const parent = byID.get(s.call_from_id);
    if (parent?.service !== "gateway" || parent.http_status !== 200 || s.from_service !== "gateway" ||
        !s.rpc_method || parent.http_path !== "/api/" + s.rpc_method.replace(".", "/")) continue;
    align(s, parent);
    if (s.service === "admin" && s.status === "ok") admins.add(s.call_id);
  }
  for (const s of spans) {
    if (admins.has(s.call_from_id) && s.from_service === "admin" && s.rpc_method && s.status === "ok")
      align(s, byID.get(s.call_from_id)!);
  }
  if (!positions.size) return spans;
  const offset = (s: Span) => positions.get(s.call_id) ?? s.offset_ms ?? 0;
  const first = Math.min(...spans.map(offset));
  return spans.map(s => ({ ...s, offset_ms: offset(s) - first, aligned: positions.has(s.call_id) }))
    .sort((a, b) => a.offset_ms - b.offset_ms);
}

// Build the tree by ID, independent of completion order or clock differences.
// Traverse iteratively to handle deep fan-outs and isolate malformed cycles.
interface TraceNode { span: Span; children: TraceNode[]; color: number }
export function traceTree(spans: Span[]) {
  const nodes = new Map<string, TraceNode>();
  const services = new Map<string, number>();
  for (const span of spans) {
    if (!services.has(span.service)) services.set(span.service, services.size % 7);
    nodes.set(span.call_id, { span, children: [], color: services.get(span.service)! });
  }
  const roots: TraceNode[] = [];
  for (const node of nodes.values()) {
    const parent = nodes.get(node.span.call_from_id);
    if (parent) parent.children.push(node);
    else roots.push(node);
  }
  const rows: (TraceNode & { depth: number })[] = [], seen = new Set<TraceNode>();
  let cycle = false;
  for (const root of [...roots, ...nodes.values()]) {
    if (seen.has(root)) continue;
    const stack = [{ node: root, depth: 0 }];
    while (stack.length) {
      const { node, depth } = stack.pop()!;
      if (seen.has(node)) {
        cycle = true;
        continue;
      }
      seen.add(node);
      rows.push({ ...node, depth });
      for (let i = node.children.length - 1; i >= 0; i--)
        stack.push({ node: node.children[i], depth: depth + 1 });
    }
  }
  return { rows, cycle, services: services.size };
}
