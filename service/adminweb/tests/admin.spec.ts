import { test, expect, type Locator, type Page, type Route } from "@playwright/test";
import type { Account, Invitation, Job, RateLimit, Role, TraceSummary } from "../src/types";

interface RequestBody extends Record<string, unknown> {
  account: string;
  start_time: string;
  end_time: string;
  limit: RateLimit;
  sql: string;
  json: string;
  request: {
    action: string;
    job: Job;
    operation_id: string;
    params: string;
    reason: string;
    job_key: string;
    from_ms: number;
    to_ms: number;
  };
  options: { after_role_id: string; include_deleted: boolean; user_id: number };
}
interface Call {
  method: string;
  body: RequestBody;
  headers: Record<string, string>;
}
interface MockOptions {
  account?: Partial<Account>;
  override?(method: string, body: RequestBody, fallback: { accounts?: Account[]; roles?: Role[] }): unknown;
  http?(method: string, body: RequestBody): Parameters<Route["fulfill"]>[0] | undefined;
}

const account = { id: 1, account: "root", root: true };
const services = [
  "user",
  "contact",
  "message",
  "group",
  "media",
  "key",
  "admin",
  "database",
].map((name, i) => ({ name, ports: [{ kind: "rpc", port: 7100 + i }] }));
async function mock(page: Page, options: MockOptions = {}) {
  const requests: Call[] = [];
  await page.route("**/api/admin/*", async (route) => {
    const method = route.request().url().split("/").pop()!,
      body: RequestBody = route.request().postDataJSON();
    const headers = route.request().headers();
    expect(body.session_token).toBeUndefined();
    expect(headers.im_session_id).toBeUndefined();
    requests.push({ method, body, headers });
    const responses: Record<string, object> = {
      Login: {
        session_token: "test-session",
        account: options.account || account,
      },
      Me: { account: options.account || account },
      ChangePassword: { session_token: "changed-session", account },
      Logout: {},
      ListServices: { services },
      GetMQTTStatus: {
        node: { ready: true, online_devices: 42, node_id: "mqtt-01" },
      },
      GetPermissionStatus: { ready: true },
      ListUsers: {
        users: [
          {
            account: "alice",
            profile: { id: 101, name: "Alice" },
            disabled: false,
          },
        ],
        next_after_id: body.after_id ? 0 : 101,
      },
      GetUser: {
        user: {
          account: "alice",
          profile: { id: 101, name: "Alice" },
          disabled: false,
        },
      },
      ListAccounts: {
        accounts: [
          account,
          { id: 2, account: "operator", must_change_password: true },
        ],
      },
      ListRoles: {
        roles: [
          {
            role_id: "operator",
            name: "运维管理员",
            permissions: ["admin.infra.read"],
            version: 1,
          },
        ],
      },
      GetAccountRole: { role_id: "operator", version: 2 },
      DiscoverService: {
        nodes: [{ node_id: "node-01", address: "10.0.0.2:7100" }],
      },
      GetNodeMetrics: { prometheus_text: "airim_requests_total 128" },
      ListMQTopics: {
        result: { topics: [{ name: "device.events", partitions: 8, mode: 1 }] },
      },
      GetMQTopicStats: {
        result: {
          stored_bytes: 1024,
          partitions: [{ partition: 0, pending: 12, inflight: 2 }],
        },
      },
      ListMQTTDevices: {
        devices: [
          {
            device_id: "device-01",
            online: true,
            status: 1,
            node_id: "mqtt-01",
          },
        ],
      },
      QueryLogs: {},
      ListRequestTraces: {},
      QueryRequestTrace: {},
      GetServiceConfig: { exists: true, version: 7, json: '{"enabled":true}' },
      PutServiceConfig: { version: 8 },
    };
    const fallback = responses[method] || {};
    const response = options.override ? await options.override(method, body, fallback) : fallback;
    await route.fulfill({ json: response, ...options.http?.(method, body) });
  });
  return requests;
}

const traceID = "req-234feb71f71645ab9e65a2ef44b9de8f";
const callID = "18446744073709551615";
const traceTime = "2026-12-23T01:20:41.146123456Z";
const traceSpans = [
  { call_id: "1", call_from_id: "0", service: "gateway", http_method: "POST", http_path: "/api/message/Send", http_status: 200, duration_ms: 120 },
  { call_id: "2", call_from_id: "1", service: "message", rpc_method: "message.Send", offset_ms: 5, duration_ms: 105 },
  { call_id: "3", call_from_id: "2", service: "user", rpc_method: "user.GetProfile", offset_ms: 9, duration_ms: 15 },
  { call_id: "4", call_from_id: "2", service: "database", rpc_method: "database.Insert", offset_ms: 16, duration_ms: 34 },
  { call_id: "5", call_from_id: "2", service: "mq", rpc_method: "mq.Publish", offset_ms: 55, duration_ms: 52 },
  { call_id: callID, call_from_id: "5", service: "mqtt", rpc_method: "mqtt.Push", offset_ms: 76, duration_ms: 64,
    status: "error", error_source: "mqtt", error_code: 10002, from_service: "mq", instance: "mqtt.1" },
].map(s => ({ start_time: traceTime, status: "ok", ...s }));
const logRow = { _time: traceTime, _msg: "设备推送失败", service: "mqtt", instance: "mqtt.1", level: "error",
  req_id: traceID, call_id: callID, error: "设备离线" };

test("recent traces page by request and retain the current page when opening a waterfall", async ({ page }) => {
  const rows: (Partial<Omit<TraceSummary, "entry">> & { entry?: typeof traceSpans[number] })[] = Array.from({ length: 50 }, (_, i) => ({
    request_id: i === 0 ? traceID : "req-" + String(i).padStart(32, "0"),
    last_seen: traceTime, span_count: 6, root_count: 1, error_count: i === 0 ? 1 : 0,
    entry: { ...traceSpans[0], duration_ms: 120 / (i + 1) },
  }));
  rows[1].entry = traceSpans[2];
  rows[2] = { request_id: "orphan", span_count: 3, last_seen: traceTime };
  const requests = await mock(page, { override(method, body, response) {
    if (method === "ListRequestTraces") {
      if (body.cursor) return { traces: rows.map(t => ({ ...t, request_id: t.request_id + "-next" })) };
      return { traces: rows, next_cursor: "page-two" };
    }
    if (method === "QueryRequestTrace") return { spans: traceSpans };
    return response;
  } });
  const pages = () => requests.filter(r => r.method === "ListRequestTraces").map(r => r.body);
  await login(page);
  await page.goto("/static/adminweb/#/traces");
  const links = page.locator(".trace-row");
  await expect(links).toHaveCount(50);
  expect(pages()[0]).toMatchObject({ cursor: "", limit: 50, include_probes: false });
  expect(Date.parse(pages()[0].end_time) - Date.parse(pages()[0].start_time)).toBe(86400000);
  expect(requests.some(r => r.method === "QueryRequestTrace")).toBe(false);
  await expect(links.first()).toContainText("1 个错误");
  await expect(links.first()).toContainText("120 ms");
  await expect(links.nth(2)).toContainText("未找到根调用");
  await page.screenshot({ path: "test-results/traces-list.png" });
  await page.getByRole("button", { name: "下一页" }).click();
  await expect(page.locator(".table-footer")).toContainText("第 2 页");
  await expect(links.first()).toContainText(traceID + "-next");
  expect(pages()[1]).toEqual({ ...pages()[0], cursor: "page-two" });
  const lastID = rows[49].request_id + "-next";
  await links.last().click();
  await expect(page.locator(".span-row")).toHaveCount(6);
  await expect(page.locator(".request-name")).toContainText(lastID);
  const { start_time, end_time } = pages()[1];
  expect(requests.find(r => r.method === "QueryRequestTrace")!.body).toEqual({ request_id: lastID, start_time, end_time });
  await expect(page).toHaveURL(/range=custom/);
  await page.getByRole("button", { name: "返回列表" }).click();
  await expect(page.locator(".time-range .el-select__placeholder:visible")).toContainText("最近 24 小时");
  await expect(page.locator(".trace-row.visited")).toBeInViewport();
  await expect(page.locator(".table-footer")).toContainText("第 2 页");
  expect(pages()).toHaveLength(2);
  await page.getByRole("button", { name: "上一页" }).click();
  await expect(links.first()).toContainText(traceID);
  await expect(links.first()).toBeInViewport();
  expect(pages()[2]).toEqual(pages()[0]);
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(page.locator(".main-container")).toHaveCSS("margin-left", "0px");
  await page.screenshot({ path: "test-results/traces-list-mobile.png" });
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);
  await links.first().click();
  await expect(page.locator(".request-name")).toContainText(traceID);
  await page.goBack();
  await expect(links.first()).toBeVisible();
  expect(pages()).toHaveLength(3);
});

test("trace time presets, custom interval and probe visibility work with an empty request ID", async ({ page }) => {
  const requests = await mock(page, { override(method, body, response) {
    if (method === "ListRequestTraces" && body.include_probes)
      return { traces: [{ request_id: traceID, last_seen: traceTime, span_count: 1, root_count: 1,
        entry: { ...traceSpans[2], rpc_method: "mq.GetNodeStatus" } }] };
    return response;
  } });
  const pages = () => requests.filter(r => r.method === "ListRequestTraces").map(r => r.body);
  await login(page);
  await page.goto("/static/adminweb/#/traces");
  await expect(page.getByText("没有匹配的链路")).toBeVisible();
  const select = async (text: string) => {
    await page.locator(".time-range .el-select").click();
    await page.locator(".el-select-dropdown__item:visible").getByText(text, { exact: true }).click();
  };
  await select("最近 15 分钟");
  await expect.poll(() => pages().length).toBe(2);
  expect(Date.parse(pages()[1].end_time) - Date.parse(pages()[1].start_time)).toBe(900000);
  await select("自定义");
  const dates = page.locator("input[type=datetime-local]");
  await dates.first().fill("2026-12-20T00:15");
  await dates.last().fill("2026-12-23T01:45");
  await page.getByRole("button", { name: "查询链路" }).click();
  await expect(page.getByText(/不超过 24 小时/)).toBeVisible();
  expect(pages()).toHaveLength(2);
  await dates.first().fill("2026-12-23T00:15");
  await page.getByRole("button", { name: "查询链路" }).click();
  await expect.poll(() => pages().length).toBe(3);
  await page.getByText("包含成功的 MQ 探活").click();
  await expect(page.locator(".trace-row")).toContainText("mq.GetNodeStatus");
  expect(pages()[3]).toEqual({ ...pages()[2], include_probes: true });
  const { start_time, end_time } = pages()[3];
  expect(Date.parse(end_time) - Date.parse(start_time)).toBe(5400000);
  await page.locator(".trace-row").click();
  await expect(page.getByText("没有匹配的调用")).toBeVisible();
  expect(requests.find(r => r.method === "QueryRequestTrace")!.body).toMatchObject({ request_id: traceID, start_time, end_time });
  await page.getByPlaceholder("输入 request_id").fill("");
  await page.getByRole("button", { name: "查询链路" }).click();
  await expect(page.locator(".trace-row")).toBeVisible();
  expect(pages()).toHaveLength(4);
});

test("trace filters page on the applied criteria and open the matched downstream call", async ({ page }) => {
  const requests = await mock(page, { override(method, body, response) {
    if (method === "ListRequestTraces") return {
      traces: [{ request_id: body.cursor ? "filtered-2" : traceID, last_seen: traceTime,
        root_count: 1, span_count: 6, error_count: 1, entry: traceSpans[0],
        matched_span: body.operation ? traceSpans[5] : undefined }],
      next_cursor: body.cursor ? "" : "filtered-page",
    };
    if (method === "QueryRequestTrace") return { spans: traceSpans };
    return response;
  } });
  const pages = () => requests.filter(r => r.method === "ListRequestTraces").map(r => r.body);
  await login(page);
  await page.goto("/static/adminweb/#/traces?range=1h");
  await expect(page.locator(".trace-row")).toBeVisible();
  await page.getByPlaceholder("全部服务").fill("mqtt");
  const method = page.getByPlaceholder("RPC 方法或 HTTP 路径关键字");
  await method.fill("Push");
  await page.getByPlaceholder("最小", { exact: true }).fill("100.25");
  await page.getByPlaceholder("最大", { exact: true }).fill("150");
  await page.locator(".list-filters .el-select").click();
  await page.locator(".el-select-dropdown__item:visible").getByText("有错误", { exact: true }).click();
  await expect(page.locator(".trace-row .match")).toContainText("mqtt.Push");
  await expect(page.locator(".trace-row .elapsed")).toContainText("120 ms");
  await expect(page.locator(".trace-row .match")).toContainText("64 ms");
  expect(pages()[1]).toMatchObject({ service: "mqtt", operation: "Push", min_duration_ms: 100.25,
    max_duration_ms: 150, has_error: true, cursor: "" });
  const filtered = page.url();
  await method.fill("draft");
  await page.getByRole("button", { name: "下一页" }).click();
  await expect(page.locator(".trace-row")).toContainText("filtered-2");
  expect(pages()[2]).toEqual({ ...pages()[1], cursor: "filtered-page" });
  await page.locator(".trace-row").click();
  await expect(page.locator(".span-detail")).toContainText("mqtt.Push");
  await expect(page.locator(".span-row")).toHaveCount(6);
  await expect(page).toHaveURL(new RegExp("call_id=" + callID));
  expect(requests.find(r => r.method === "QueryRequestTrace")!.body).toEqual({
    request_id: "filtered-2", start_time: pages()[1].start_time, end_time: pages()[1].end_time,
  });
  await page.getByRole("button", { name: "返回列表" }).click();
  await expect(page).toHaveURL(filtered);
  await expect(method).toHaveValue("Push");
  await expect(page.locator(".table-footer")).toContainText("第 2 页");
  expect(pages()).toHaveLength(3);
  await page.screenshot({path:"test-results/trace-filters.png"});
  await page.locator(".list-filters .el-select").click();
  await page.locator(".el-select-dropdown__item:visible").getByText("无错误", {exact:true}).click();
  await expect.poll(() => pages().length).toBe(4);
  expect(pages()[3]).toMatchObject({ cursor: "", has_error: false, service: "mqtt" });
  await page.reload();
  await expect(method).toHaveValue("Push");
  await expect.poll(() => pages().length).toBe(5);
  expect(pages()[4]).toMatchObject({ cursor: "", has_error: false, min_duration_ms: 100.25 });
  await page.getByRole("button", { name: "重置筛选" }).click();
  await expect.poll(() => pages().length).toBe(6);
  expect(pages()[5]).toEqual({ cursor: "", include_probes: false, limit: 50,
    start_time: expect.any(String), end_time: expect.any(String) });
  expect(Date.parse(pages()[5].end_time) - Date.parse(pages()[5].start_time)).toBe(3600000);
});

test("mobile trace filters validate duration and distinguish zero from omitted bounds", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const requests = await mock(page);
  const pages = () => requests.filter(r => r.method === "ListRequestTraces").map(r => r.body);
  await login(page);
  await page.goto("/static/adminweb/#/traces");
  await expect(page.getByText("没有匹配的链路")).toBeVisible();
  const toggle = page.getByRole("button", { name: /筛选条件/ });
  await toggle.click();
  const min = page.getByPlaceholder("最小", { exact: true });
  const max = page.getByPlaceholder("最大", { exact: true });
  const submit = page.getByRole("button", { name: "查询链路" });
  await min.fill("-1");
  await submit.click();
  await expect(page.getByText(/请输入有效的非负耗时/)).toBeVisible();
  await min.fill("1.5");
  await max.fill("0");
  await submit.click();
  await expect(page.getByText("最小耗时不能大于最大耗时")).toBeVisible();
  expect(pages()).toHaveLength(1);
  await min.fill("");
  await submit.click();
  await expect.poll(() => pages().length).toBe(2);
  expect(pages()[1].max_duration_ms).toBe(0);
  expect(pages()[1].min_duration_ms).toBeUndefined();
  await expect(toggle).toContainText("（1）");
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(390);
  await page.screenshot({ path: "test-results/trace-filters-mobile.png" });
});

test("clock alignment is reversible and preserves downstream timing and the node timestamp", async ({ page }) => {
  const gateway = { ...traceSpans[0], duration_ms: 10 };
  const rpc = { ...traceSpans[1], from_service: "gateway", offset_ms: 22, duration_ms: 6 };
  const asyncCall = { ...traceSpans[2], offset_ms: 11, duration_ms: 3, from_service: "message" };
  await mock(page, { override(method, body, response) {
    if (method !== "QueryRequestTrace") return response;
    if (body.request_id === "behind")
      return { spans: [{ ...rpc, offset_ms: 0 }, { ...gateway, offset_ms: 12 }] };
    if (body.request_id === "two-workers") return { spans: [
      { ...rpc, offset_ms: 0, service: "admin", rpc_method: "admin.ListUsers" },
      { ...gateway, offset_ms: 12, http_path: "/api/admin/ListUsers" },
      { ...asyncCall, offset_ms: 48, duration_ms: 2, from_service: "admin", rpc_method: "user.AdminListUsers" },
    ] };
    return { spans: [gateway, asyncCall, rpc] };
  } });
  await login(page);
  await page.goto("/static/adminweb/#/traces?request_id=ahead&call_id=2");
  await expect(page.locator(".clock-note")).toContainText("节点时钟存在偏差");
  await expect(page.locator(".summary")).toContainText("14 ms");
  await expect(page.locator(".span-detail")).toContainText("2 ms / 6 ms");
  await expect(page.locator(".span-detail")).toContainText(traceTime);
  await page.getByRole("button", {name:"查看原始时间轴"}).click();
  await expect(page.locator(".summary")).toContainText("28 ms");
  await expect(page.locator(".span-detail")).toContainText("22 ms / 6 ms");
  await page.getByRole("button", {name:"对齐时间轴"}).click();
  await expect(page.locator(".span-detail")).toContainText("2 ms / 6 ms");
  await page.goto("/static/adminweb/#/traces?request_id=behind&call_id=2");
  await expect(page.locator(".summary")).not.toContainText("14 ms");
  await expect(page.locator(".span-detail")).toContainText("2 ms / 6 ms");
  await expect(page.locator(".span-row.selected .bar")).toHaveAttribute("style", /left: 20%/);
  await expect(page.locator(".span-row.selected .bar")).toHaveAttribute("style", /width: 60%/);
  await page.goto("/static/adminweb/#/traces?request_id=two-workers&call_id=3");
  await expect(page.locator(".span-detail")).toContainText("4 ms / 2 ms");
  await expect(page.locator(".span-row.selected .bar")).toHaveAttribute("style", /left: 40%/);
  await page.getByRole("button", {name:"查看原始时间轴"}).click();
  await expect(page.locator(".span-detail")).toContainText("48 ms / 2 ms");
});

test("observability links retain the request, selected span and time window", async ({ page }) => {
  const errors: string[] = [];
  page.on("pageerror", error => errors.push(error.message));
  const requests = await mock(page, { override(method, _body, r) {
    if (method === "QueryRequestTrace") return { spans: traceSpans };
    if (method === "QueryLogs") return { entries: [{ fields: logRow },
      { fields: { _time: traceTime, level: "info", service: "mqtt", _msg: "清理离线会话" } }] };
    return r;
  } });
  await login(page);
  const menu = page.locator(".sidebar-container");
  await expect(menu.getByText("可观测性")).toBeVisible();
  await expect(menu.getByText("Metrics")).toHaveCount(0);
  await openMenuPage(page, "可观测性", "Traces");
  await expect(page.getByText("最近链路", { exact: true })).toBeVisible();
  await page.getByPlaceholder("输入 request_id").fill(traceID);
  await page.getByRole("button", { name: "查询链路" }).click();
  await expect(page.locator(".span-row")).toHaveCount(6);
  await expect(page.locator(".summary")).toContainText("120 ms");
  await expect(page.locator(".summary")).toContainText("140 ms");
  await page.getByRole("button", { name: "折叠 message.Send" }).click();
  await expect(page.locator(".span-row")).toHaveCount(2);
  await page.getByRole("button", { name: "全部展开" }).click();
  await page.locator(".operation").filter({ hasText: "mqtt.Push" }).click();
  await expect(page.locator(".span-detail")).toContainText("mqtt / 10002");
  await expect(page.locator(".span-detail")).toContainText(callID);
  expect(requests.filter(r => r.method === "QueryRequestTrace")).toHaveLength(1);
  await page.screenshot({path: "test-results/traces.png", fullPage: true});
  await page.getByRole("link", { name: "查看此调用日志" }).click();
  await expect(page.getByPlaceholder("输入 request_id")).toHaveValue(traceID);
  await expect(page.getByPlaceholder("输入 call_id")).toHaveValue(callID);
  await expect(page.locator(".message").first()).toContainText("设备推送失败");
  expect(requests.filter(r => r.method === "QueryLogs").at(-1)!.body).toMatchObject({
    request_id: traceID, call_id: callID, include_access: false,
  });
  await expect(page.locator(".span-row")).toHaveCount(0);
  await expect(page.locator(".records a")).toHaveCount(1);
  await page.locator(".message").first().click();
  await expect(page.locator(".detail pre")).toContainText(callID);
  await page.screenshot({path: "test-results/logs.png", fullPage: true});
  await page.setViewportSize({width:390, height:844});
  await expect.poll(() => page.evaluate(() => document.body.scrollWidth - innerWidth)).toBeLessThanOrEqual(0);
  await page.screenshot({path: "test-results/logs-mobile.png", fullPage: true});
  await page.locator(".records a").click();
  await expect(page.locator(".span-detail")).toContainText(callID);
  expect(requests.filter(r => r.method === "QueryRequestTrace").at(-1)!.body.request_id).toBe(traceID);
  await expect.poll(() => page.evaluate(() => document.body.scrollWidth - innerWidth)).toBeLessThanOrEqual(0);
  await page.screenshot({path: "test-results/traces-mobile.png", fullPage: true});
  await page.reload();
  await expect(page.locator(".span-detail")).toContainText(callID);
  await page.getByRole("link", { name: "查看请求日志" }).click();
  await expect(page.getByPlaceholder("输入 call_id")).toHaveValue("");
  await expect(page.getByPlaceholder("输入 request_id")).toHaveValue(traceID);
  await page.getByRole("link", { name: "查看链路", exact: true }).click();
  await expect(page.locator(".span-row")).toHaveCount(6);
  await expect(page.locator(".span-row.selected")).toHaveCount(0);
  expect(errors).toEqual([]);
});

test("log filters, cursor reset and historical trace link", async ({ page }) => {
  const requests = await mock(page, { override(method, body, r) {
    if (method === "QueryLogs") return body.cursor
      ? { entries: [{ fields: { ...logRow, _msg:"第二页" } }] }
      : { entries: [{ fields: logRow }], next_cursor:"opaque" };
    if (method === "QueryRequestTrace") return { spans: [{ ...traceSpans.at(-1), parent_missing: true }], truncated: true };
    return r;
  } });
  await login(page);
  await page.goto("/static/adminweb/#/logs?range=custom&start_time=2026-12-23T00:00:00.000Z&end_time=2026-12-23T02:00:00.000Z");
  await page.getByRole("button", { name: "下一页" }).click();
  await expect(page.locator(".message")).toContainText("第二页");
  await page.getByPlaceholder("全部服务").fill("mqtt");
  await page.getByPlaceholder("全部实例").fill("mqtt.1");
  await page.getByRole("combobox", { name: "日志级别" }).press("Enter");
  await page.getByText("ERROR", {exact:true}).filter({ visible:true }).last().click();
  await page.getByPlaceholder("搜索日志消息或错误").fill("离线");
  await page.getByText("包含 HTTP / RPC 访问日志").click();
  await page.getByRole("button", { name:"查询日志" }).click();
  await expect(page.locator(".message")).toContainText("设备推送失败");
  const last = requests.filter(r => r.method === "QueryLogs").at(-1)!.body;
  expect(last).toMatchObject({ service:"mqtt", instance:"mqtt.1", level:"error", keyword:"离线", include_access:true, cursor:"" });
  await page.locator(".records a").click();
  await expect(page.getByText(/部分父调用缺失/)).toBeVisible();
  const trace = requests.filter(r=>r.method==="QueryRequestTrace").at(-1)!.body;
  expect(trace).toMatchObject({request_id:traceID, start_time:last.start_time, end_time:last.end_time});
  await page.goBack();
  await expect(page.getByPlaceholder("搜索日志消息或错误")).toHaveValue("离线");
  await expect(page.getByPlaceholder("全部服务")).toHaveValue("mqtt");
});

test("observability distinguishes no data, invalid ID, and permission denial", async ({page}) => {
  const requests = await mock(page, { override(method, body, r) {
    if (method === "QueryRequestTrace" && body.request_id === "blocked-request")
      return {status:{source:"permission",code:10006,message:"denied"}};
    return r;
  } });
  await login(page);
  await page.goto("/static/adminweb/#/logs?request_id=blocked-request");
  await expect(page.getByText("没有匹配的日志")).toBeVisible();
  await page.getByRole("link", {name:"查看链路", exact:true}).click();
  await expect(page.getByText("当前账号没有执行该操作的权限")).toBeVisible();
  await page.getByPlaceholder("输入 request_id").fill("bad id");
  await page.getByRole("button", {name:"查询链路"}).click();
  await expect(page.getByText("请输入有效的请求 ID")).toBeVisible();
  expect(requests.filter(r => r.method==="QueryRequestTrace")).toHaveLength(1);
  await page.getByPlaceholder("输入 request_id").fill("valid-id");
  await page.getByRole("button", {name:"查询链路"}).click();
  await expect(page.getByText("没有匹配的调用")).toBeVisible();
  await expect(page.getByText("当前账号没有执行该操作的权限")).toHaveCount(0);
});
async function login(page: Page) {
  await page.goto("/static/adminweb/");
  await page.getByPlaceholder("输入管理员账号").fill("root");
  await page
    .getByPlaceholder("输入密码", { exact: true })
    .fill("a-test-password");
  await page.getByRole("button", { name: /登录工作台/ }).click();
  await expect(
    page.getByRole("heading", { name: "工作台", exact: true }),
  ).toBeVisible();
}

async function openMenuPage(page: Page, group: string, title: string) {
  const nav = page.getByRole("navigation", { name: "管理导航" });
  await nav.getByRole("button", { name: group, exact: true }).click();
  await nav.getByRole("link", { name: title, exact: true }).click();
}

test("call relay only edits configuration and preserves units and versions", async ({ page }) => {
  let revision = 3;
  const requests = await mock(page, {
    override(method, body, fallback) {
      if (method !== "ManageCallRelay") return fallback;
      if (body.policy) revision++;
      return { can_write: true, state: {
        version: revision, configured: true,
        policy: body.policy || {enabled: true, grants_per_minute: 12, credential_seconds: 600,
          user_quota: 6, total_quota: 32, session_kbps: 4000, capacity_kbps: 50000},
      }};
    },
  });
  await login(page);
  await openMenuPage(page, "服务管理", "通话中继");
  await expect(page.getByText("版本 3", { exact: true })).toBeVisible();
  await expect(page.getByText("4 Mbps", { exact: true })).toBeVisible();
  await expect(page.getByText(/通话与中继用量|节点生效状态|活跃通话/)).toHaveCount(0);
  await page.getByRole("button", {name:"调整策略"}).click();
  const dialog = page.getByRole("dialog");
  const field = dialog.getByRole("spinbutton", {name: /单会话带宽/});
  await field.fill("2.5");
  await field.blur();
  await dialog.getByRole("button",{name:"保存策略"}).click();
  await expect(dialog.getByText("请填写变更原因")).toBeVisible();
  await dialog.getByPlaceholder("说明调整原因").fill("调整中继带宽");
  await dialog.getByRole("button",{name:"保存策略"}).click();
  await expect(page.getByText("中继策略已保存")).toBeVisible();
  await expect(page.getByText("版本 4", { exact: true })).toBeVisible();
  await expect(page.getByText("2.5 Mbps", { exact: true })).toBeVisible();
  expect(requests.find(r => r.method==="ManageCallRelay" && r.body.policy)?.body)
    .toMatchObject({expected_version:3, reason:"调整中继带宽",policy:{session_kbps:2500}});
});

test("call relay read-only view reloads only on request", async ({page}) => {
  await page.clock.install();
  const requests = await mock(page, {override(method, _body, fallback) {
    return method==="ManageCallRelay" ? {state:{version:4,policy:{enabled:true}}} : fallback;
  }});
  await login(page);
  await openMenuPage(page, "服务管理", "通话中继");
  await expect(page.getByText("只读", { exact: true })).toBeVisible();
  const reads = () => requests.filter(r => r.method === "ManageCallRelay").length;
  await page.clock.fastForward(31000);
  expect(reads()).toBe(1);
  await page.getByRole("button", {name:"刷新配置"}).click();
  await expect.poll(reads).toBe(2);
  await expect(page.getByRole("button",{name:"调整策略"})).toHaveCount(0);
});

test("sidebar groups toggle by keyboard and follow shortcuts, reloads and history", async ({ page }) => {
  await mock(page);
  await login(page);
  const nav = page.getByRole("navigation", { name: "管理导航" });
  const accounts = nav.getByRole("button", { name: "账号与权限" });
  const services = nav.getByRole("button", { name: "服务管理" });
  const nodes = nav.getByRole("link", { name: "服务节点" });
  await expect(nav.getByRole("button")).toHaveText(["账号与权限", "服务管理", "可观测性", "系统运维"]);
  await expect(nav.getByRole("link")).toHaveText(["工作台"]);

  await accounts.press("Enter");
  await expect(accounts).toHaveAttribute("aria-expanded", "true");
  await page.keyboard.press("Tab");
  await expect(nav.getByRole("link", { name: "IM 用户" })).toBeFocused();
  await services.press("Space");
  await expect(accounts).toHaveAttribute("aria-expanded", "false");
  await expect(nodes).toBeVisible();
  await services.click();
  await expect(nodes).toBeHidden();
  await expect(page).toHaveURL(/#\/overview$/);

  await page.getByRole("link", { name: "全部服务" }).click();
  await expect(services).toHaveAttribute("aria-expanded", "true");
  await expect(nodes).toHaveAttribute("aria-current", "page");
  await page.reload();
  await expect(nodes).toBeVisible();
  await expect(page.getByText("database", { exact: true })).toBeVisible();
  await expect(page.locator(".el-loading-mask:visible")).toHaveCount(0);
  await page.screenshot({ path: "test-results/sidebar-services.png", animations: "disabled" });
  await services.click();
  await expect(services).toHaveAttribute("aria-current", "true");
  await openMenuPage(page, "账号与权限", "IM 用户");
  await expect(nav.getByRole("link", { name: "IM 用户" })).toHaveAttribute("aria-current", "page");
  await page.goBack();
  await expect(nodes).toHaveAttribute("aria-current", "page");
  await expect(accounts).toHaveAttribute("aria-expanded", "false");
});

test("slow trace responses cannot replace a newer request and malformed graphs remain inspectable", async ({page}) => {
  let release!: () => void;
  const wait = new Promise<void>(resolve => { release = resolve; });
  const requests = await mock(page, { async override(method, body, r) {
    if (method !== "QueryRequestTrace") return r;
    if (body.request_id === "old-request") {
      await wait;
      return { spans: traceSpans };
    }
    return { spans: [
      { ...traceSpans[0], call_id: "9", http_path: "/new" },
      { ...traceSpans[0], call_id: "10", http_path: "/other" },
      { ...traceSpans[1], call_id: "11", call_from_id: "12" },
      { ...traceSpans[2], call_id: "12", call_from_id: "11" },
    ] };
  }});
  await login(page);
  await page.goto("/static/adminweb/#/traces?request_id=old-request");
  await expect.poll(() => requests.some(r => r.method === "QueryRequestTrace")).toBe(true);
  await page.goto("/static/adminweb/#/traces?request_id=new-request");
  await expect(page.locator(".span-row")).toHaveCount(4);
  await expect(page.getByText(/调用关系存在循环/)).toContainText("多个根调用");
  const done = page.waitForResponse(r => r.url().endsWith("/QueryRequestTrace"));
  release();
  await done;
  await expect(page.locator(".span-row")).toHaveCount(4);
  await expect(page.locator(".request-name")).toContainText("new-request");
  await expect(page.getByText("mqtt.Push")).toHaveCount(0);
});

test("monitor links open directly and preserve node filters on desktop and mobile", async ({ page }) => {
  await mock(page);
  await page.route("**/static/adminweb/", async route => {
    const response = await route.fetch();
    const html = (await response.text()).replace("</head>", '<meta name="airim-monitor" content="enabled"></head>');
    await route.fulfill({ response, body: html });
  });
  let denied = false;
  await page.context().route("**/grafana/**", async route => {
    expect(route.request().method()).toBe("GET");
    expect(route.request().url()).not.toContain("test-session");
    if (denied) return route.fulfill({ status: 403, contentType: "text/plain", body: "Forbidden" });
    expect(route.request().headers().admin_session_id).toBeUndefined();
    return route.fulfill({ contentType: "text/html", body: "<h1>Grafana</h1>" });
  });
  await login(page);
  await openMenuPage(page, "可观测性", "Metrics");
  await expect(page).toHaveURL(/#\/metrics$/);
  await page.goto("/static/adminweb/#/monitor");
  await expect(page).toHaveURL(/#\/metrics$/);
  await expect(page.locator(".board")).toHaveCount(12);
  await page.screenshot({path: "test-results/monitor.png", fullPage: true});
  for (const width of [1440, 390]) {
    await page.setViewportSize({width, height: width === 390 ? 844 : 1000});
    await expect.poll(() => page.evaluate(() => document.body.scrollWidth - innerWidth)).toBeLessThanOrEqual(0);
    const icon = await page.locator(".board > i svg").first().boundingBox();
    expect(icon?.width).toBeGreaterThanOrEqual(16);
    const link = page.getByRole("button", {name: width === 390 ? "文件存储" : "PostgreSQL"});
    const target = page.context().waitForEvent("page");
    await link.click();
    const tab = await target;
    await tab.waitForURL(width === 390 ? "**/grafana/d/airim-storage/**" : "**/grafana/d/airim-postgres/**");
    expect(await tab.evaluate(() => sessionStorage.getItem("airim.admin.session"))).toBeNull();
    await tab.close();
  }
  await page.screenshot({path:"test-results/monitor-mobile.png", fullPage:true});
  await page.goto("/static/adminweb/#/services");
  await page.getByRole("button", {name: /发现节点/}).first().click();
  const node = page.getByRole("button", {name:"历史监控"});
  const target = page.context().waitForEvent("page");
  await node.click();
  const tab = await target;
  await tab.waitForURL("**/grafana/d/airim-rpc/**");
  expect(tab.url()).toContain("var-service=user&var-instance=node-01");
  await tab.close();
  denied = true;
  const deniedPage = page.context().waitForEvent("page");
  await node.click();
  const rejected = await deniedPage;
  await expect(rejected.locator("body")).toContainText("Forbidden");
  await rejected.close();
  await expect(page.getByText("node-01", {exact:true})).toBeVisible();
});

test("login, navigation, cursor pagination and user mutation", async ({
  page,
}) => {
  const errors: string[] = [];
  page.on("pageerror", (e) => errors.push(e.message));
  const requests = await mock(page);
  await login(page);
  await expect(page.locator(".metric-number").nth(1)).toHaveText("42");
  await expect(page.locator(".sidebar-container")).toHaveCSS("background-color", "rgb(255, 255, 255)");
  await expect(page.locator(".service-summary th").first()).toHaveCSS("background-color", "rgb(255, 255, 255)");
  await page.screenshot({ path: "test-results/dashboard.png", fullPage: true });
  await openMenuPage(page, "账号与权限", "IM 用户");
  await expect(page.getByText("Alice", { exact: true })).toBeVisible();
  await page.getByRole("button", { name: "下一页" }).click();
  await expect
    .poll(
      () =>
        requests.filter((r) => r.method === "ListUsers").at(-1)!.body.after_id,
    )
    .toBe(101);
  await page.getByRole("button", { name: /编辑/ }).click();
  const dialog = page.getByRole("dialog");
  await dialog.locator("input").first().fill("Alice New");
  await dialog.locator("textarea").fill("更新昵称");
  await page.screenshot({ path: "test-results/user-dialog.png", animations: "disabled" });
  await dialog.getByRole("button", { name: "保存", exact: true }).click();
  await expect
    .poll(() =>
      requests.some(
        (r) =>
          r.method === "UpdateUser" &&
          r.body.name === "Alice New" &&
          r.body.reason === "更新昵称",
      ),
    )
    .toBe(true);
  expect(errors).toEqual([]);
});
test("forced password change and non-root access", async ({ page }) => {
  const requests = await mock(page, {
    account: {
      id: 2,
      account: "operator",
      root: false,
      must_change_password: true,
    },
  });
  await page.goto("/static/adminweb/");
  await page.getByPlaceholder("输入管理员账号").fill("operator");
  await page
    .getByPlaceholder("输入密码", { exact: true })
    .fill("temporary-password");
  await page.getByRole("button", { name: /登录工作台/ }).click();
  await expect(page.getByRole("heading", { name: "设置新密码" })).toBeVisible();
  await expect(page.locator(".sidebar-container")).toHaveCount(0);
  expect(requests.some((r) => r.method === "ListServices")).toBe(false);
  const inputs = page.locator(".auth-box input");
  await inputs.nth(0).fill("temporary-password");
  await inputs.nth(1).fill("new-password-123");
  await inputs.nth(2).fill("new-password-123");
  await page.getByRole("button", { name: "保存新密码" }).click();
  await expect(page.locator(".sidebar-container")).toBeVisible();
});
test("operations, versioned configuration and permission error", async ({
  page,
}) => {
  const requests = await mock(page, {
    override: (m, _b, r) =>
      m === "PutServiceConfig"
        ? {
            status: {
              source: "admin",
              code: 10005,
              message: "version conflict",
            },
          }
        : r,
  });
  await login(page);
  for (const [id, title] of [
    ["admins", "管理员"],
    ["roles", "角色权限"],
    ["services", "服务节点"],
    ["queues", "队列与设备"],
    ["traces", "Traces"],
    ["logs", "Logs"],
    ["config", "服务配置"],
  ]) {
    await page.goto("/static/adminweb/#/" + id);
    await expect(
      page.getByRole("heading", { name: title, exact: true }),
    ).toBeVisible();
  }
  await page.getByPlaceholder("例如 user").fill("user");
  await page.getByPlaceholder("输入配置名").fill("settings");
  await page.getByRole("button", { name: "读取配置" }).click();
  await page.getByPlaceholder("说明配置调整的原因").fill("调整配置");
  await page.getByRole("button", { name: "保存配置" }).click();
  await expect(page.getByText(/version conflict/)).toBeVisible();
  expect(
    requests.find((r) => r.method === "PutServiceConfig")!.body.expected_version,
  ).toBe(7);
  await page.goto("/static/adminweb/#/services");
  await page
    .getByRole("button", { name: /发现节点/ })
    .first()
    .click();
  await expect(page.getByText("node-01", { exact: true })).toBeVisible();
  await page.getByRole("button", { name: "运行指标" }).click();
  await expect(page.getByText("airim_requests_total 128")).toBeVisible();
});
test("mobile navigation, restricted routes and expired sessions", async ({
  page,
}) => {
  let expired = false;
  await mock(page, {
    account: { id: 2, account: "operator", root: false },
    override: (m, _b, r) =>
      expired && m === "ListUsers"
        ? {
            status: {
              source: "admin",
              code: 10001,
              message: "session expired",
            },
          }
        : r,
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.getByRole("button", { name: "切换导航" }).click();
  await expect(page.locator(".sidebar-container")).toHaveClass(/mobile-open/);
  const nav = page.getByRole("navigation", { name: "管理导航" });
  await nav.getByRole("button", { name: "服务管理" }).click();
  await expect(nav.getByRole("link", { name: "服务节点" })).toBeVisible();
  await expect(nav.getByText("服务配置")).toHaveCount(0);
  await nav.getByRole("button", { name: "账号与权限" }).click();
  await expect(nav.getByRole("link", { name: "服务节点" })).toBeHidden();
  await expect(nav.getByText("管理员", { exact: true })).toHaveCount(0);
  await nav.getByRole("link", { name: "IM 用户" }).click();
  await expect(page.locator(".sidebar-container")).not.toHaveClass(/mobile-open/);
  await expect(page.getByText("Alice", { exact: true })).toBeVisible();
  await page.getByRole("button", { name: "切换导航" }).click();
  await expect(nav.getByRole("link", { name: "IM 用户" })).toHaveAttribute("aria-current", "page");
  await page.screenshot({ path: "test-results/mobile-nav.png", animations: "disabled" });
  await page.keyboard.press("Escape");
  await page.goto("/static/adminweb/#/config");
  await expect(page.getByText("此页面仅根管理员可访问")).toBeVisible();
  expired = true;
  await page.goto("/static/adminweb/#/users");
  await expect(page.getByRole("heading", { name: "欢迎回来" })).toBeVisible();
  await expect(page.locator(".auth-page")).toHaveCSS("background-color", "rgb(255, 255, 255)");
  await expect(page.locator(".auth-page")).toHaveCSS("background-image", "none");
  await page.screenshot({
    path: "test-results/mobile-login.png",
    fullPage: true,
  });
});

test("generate, copy, filter, paginate and disable invitation codes", async ({
  page,
  context,
}) => {
  const availableCode = "f3e450b1a160c1d2";
  const secondCode = "f4e450b1a160c1d2";
  const used = {
    code: "00aabbccddeeff11",
    created_at: 1700000000,
    used_at: 1700000100,
    used_by_user_id: 101,
  };
  const invitations: Invitation[] = [];
  const requests = await mock(page, {
    override(method, body, response) {
      if (method === "GenerateInvitationCodes") {
        invitations.push(
          ...[availableCode, secondCode].map((code) => ({
            code,
            created_at: 1700000000,
          })),
        );
        return { invitations };
      }
      if (method === "ListInvitationCodes") {
        if (body.state === "used") return { invitations: [used] };
        if (body.code) {
          return {
            invitations: invitations.filter((item) => item.code === body.code),
          };
        }
        if (body.after_code) return { invitations };
        return { invitations: [used], next_after_code: used.code };
      }
      if (method === "DisableInvitationCode") {
        invitations[0].disabled = true;
        return { invitation: invitations[0] };
      }
      return response;
    },
  });
  await context.grantPermissions(["clipboard-read", "clipboard-write"]);
  await login(page);
  await openMenuPage(page, "账号与权限", "邀请码");
  await expect(
    page.getByRole("heading", { name: "邀请码", exact: true })
  ).toBeVisible();
  const table = page.locator(".table-card");
  await expect(table.getByText("已使用", { exact: true })).toBeVisible();
  await expect(table.getByText("101", { exact: true })).toBeVisible();
  await expect(
    table.getByRole("button", { name: "禁用", exact: true })
  ).toHaveCount(0);

  await page.getByRole("button", { name: "生成邀请码" }).click();
  const dialog = page.getByRole("dialog");
  await expect(dialog.locator('input[type="number"]')).toHaveValue("1");
  await dialog.locator('input[type="number"]').fill("101");
  await dialog.locator("textarea").fill(" 内测用户注册 ");
  await dialog.getByRole("button", { name: "生成", exact: true }).click();
  await expect(dialog.getByText("生成数量须为 1–100 的整数")).toBeVisible();
  expect(
    requests.some(({ method }) => method === "GenerateInvitationCodes")
  ).toBe(false);
  await dialog.locator('input[type="number"]').fill("2");
  await dialog.getByRole("button", { name: "生成", exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "已生成 2 个邀请码" })
  ).toBeVisible();
  expect(
    requests.find(({ method }) => method === "GenerateInvitationCodes")!.body
  ).toEqual({
    count: 2,
    reason: "内测用户注册",
  });

  await page.getByRole("button", { name: "全部复制" }).click();
  await expect
    .poll(async () => (await page.evaluate(() => navigator.clipboard.readText())).split(/\r?\n/))
    .toEqual([availableCode, secondCode]);
  await page.getByRole("button", { name: "下一页" }).click();
  await expect(table.getByText(availableCode)).toBeVisible();
  expect(
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)!
      .body.after_code
  ).toBe(used.code);
  await page.getByRole("button", { name: "上一页" }).click();
  await expect(table.getByText(used.code)).toBeVisible();
  await table.getByRole("button", { name: "复制邀请码 " + used.code }).click();
  await expect
    .poll(() => page.evaluate(() => navigator.clipboard.readText()))
    .toBe(used.code);

  const status = page.getByRole("group", { name: "按状态筛选" });
  await status.getByRole("button", { name: "已使用" }).click();
  await expect(status.getByRole("button", { name: "已使用" })).toHaveAttribute("aria-pressed", "true");
  await expect(page.getByRole("button", { name: "下一页" })).toBeDisabled();
  expect(
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)!
      .body.state
  ).toBe("used");
  await page.getByRole("button", { name: "重置" }).click();
  await expect(page.getByRole("button", { name: "下一页" })).toBeEnabled();

  await page
    .getByPlaceholder("输入完整邀请码")
    .fill(availableCode.toUpperCase());
  await page.getByRole("button", { name: "查询" }).click();
  await expect(table.getByText(availableCode)).toBeVisible();
  expect(
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)!
      .body
  ).toMatchObject({
    code: availableCode,
    after_code: "",
  });
  await table.getByRole("button", { name: "禁用", exact: true }).click();
  await expect(dialog.getByText(availableCode, { exact: false })).toBeVisible();
  await dialog.locator("textarea").fill("邀请已撤回");
  await dialog.getByRole("button", { name: "确认禁用" }).click();
  await expect(table.getByText("已禁用", { exact: true })).toBeVisible();
  expect(
    requests.find(({ method }) => method === "DisableInvitationCode")!.body
  ).toMatchObject({
    code: availableCode,
    reason: "邀请已撤回",
  });
  await expect(
    table.getByRole("button", { name: "禁用", exact: true })
  ).toHaveCount(0);
});

test("invitation permission errors are shown and list can recover", async ({
  page,
}) => {
  let denyRead = true;
  const denied = { status: { source: "permission", code: 10006 } };
  await mock(page, {
    account: { id: 2, account: "operator", root: false },
    override(method, _body, response) {
      if (method === "ListInvitationCodes")
        return denyRead ? denied : { invitations: [] };
      if (method === "GenerateInvitationCodes") return denied;
      return response;
    },
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.getByRole("button", { name: "切换导航" }).click();
  await openMenuPage(page, "账号与权限", "邀请码");
  await expect(page.getByText("当前账号没有执行该操作的权限")).toBeVisible();
  await expect(page.getByText("数据加载失败，请重试")).toBeVisible();

  denyRead = false;
  await page.getByRole("button", { name: "刷新列表" }).click();
  await expect(page.getByText("暂无数据", { exact: true })).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(
    390
  );
  await page.getByRole("button", { name: "生成邀请码" }).click();
  const dialog = page.getByRole("dialog");
  await dialog.locator("textarea").fill("内测用户注册");
  await dialog.getByRole("button", { name: "生成", exact: true }).click();
  await expect(dialog.getByText("当前账号没有执行该操作的权限")).toBeVisible();
  await expect(dialog.locator("textarea")).toHaveValue("内测用户注册");
});

function results(columns: string[], values: (string | null)[][], truncated = false) {
  return {
    database: "database", columns, truncated,
    rows: values.map(row => ({
      cells: row.map(value => value === null ? { is_null: true } : { value }),
    })),
  };
}

function catalogResponse(method: string, body: RequestBody, response: object) {
  if (method !== "ExecuteSQL") return response;
  if (body.sql === "SHOW TABLES;")
    return results(["Table"], [["contacts"], ["users"], ['note"items']]);
  if (body.sql.startsWith("SHOW COLUMNS"))
    return results(["Name", "Type", "Nullable", "PrimaryKey"], [
      ["id", "INTEGER", "false", "true"], ["nickname", "TEXT", "true", "false"],
    ]);
  return results(["id", "value", "value", "active"],
    [["9007199254740993", null, "", "false"], ["2", "NULL", "<img src=x>", "true"]]);
}

async function editSQL(page: Page, sql: string) {
  const editor = page.getByRole("textbox", { name: "SQL 语句" });
  await editor.click();
  await editor.press("ControlOrMeta+a");
  await page.keyboard.insertText(sql);
  return editor;
}

test("SQL catalog, completion, preview and positional results", async ({ page }) => {
  const errors: string[] = [];
  page.on("pageerror", e => errors.push(e.message));
  const requests = await mock(page, { override: catalogResponse });
  await login(page);
  await openMenuPage(page, "系统运维", "SQL 控制台");
  const catalog = page.getByRole("region", { name: "数据库目录" });
  await expect(catalog.getByText("database")).toBeVisible();
  await catalog.getByPlaceholder("筛选表名").fill("USER");
  await expect(catalog.getByText("contacts")).toHaveCount(0);
  await catalog.getByRole("button", { name: "users", exact: true }).click();
  await expect(catalog.getByText("nickname")).toBeVisible();
  const editor = await editSQL(page, "sel");
  await page.getByRole("button", { name: "补全" }).click();
  await page.getByRole("option", { name: /SELECT/i }).first().click();
  await expect(editor).toHaveText("SELECT");
  await page.keyboard.insertText(" nick");
  await page.getByRole("button", { name: "补全" }).click();
  await page.getByRole("option", { name: /nickname/ }).click();
  await page.keyboard.insertText(" FROM use");
  await page.getByRole("button", { name: "补全" }).click();
  await page.getByRole("option", { name: /users/ }).click();
  await expect(editor).toHaveText("SELECT nickname FROM users");
  await editor.press("ControlOrMeta+Enter");
  const table = page.getByRole("table", { name: "SQL 查询结果" });
  await expect(table.getByRole("cell", { name: "9007199254740993" })).toBeVisible();
  await expect(table.getByRole("columnheader", { name: "value" })).toHaveCount(2);
  await expect(table.getByText("空字符串")).toBeVisible();
  await expect(table.locator("em").getByText("NULL")).toHaveCount(1);
  await expect(table.getByText("<img src=x>")).toBeVisible();
  await expect(table.locator("img")).toHaveCount(0);
  await catalog.getByPlaceholder("筛选表名").fill("");
  await catalog.getByRole("button", { name: '预览 note"items' }).click();
  await expect(page.getByText('SELECT * FROM "note""items" LIMIT 100;')).toBeVisible();
  await expect(editor).toHaveText("SELECT nickname FROM users");
  await page.getByRole("button", { name: "载入编辑器" }).click();
  await expect(editor).toHaveText('SELECT * FROM "note""items" LIMIT 100;');
  const calls = requests.filter(r => r.method === "ExecuteSQL");
  expect(calls.map(c => c.body.sql)).toEqual([
    "SHOW TABLES;", 'SHOW COLUMNS FROM "users"', "SELECT nickname FROM users",
    'SELECT * FROM "note""items" LIMIT 100;',
  ]);
  expect(calls.every(c => c.headers.admin_session_id === "test-session" && !c.body.write)).toBe(true);
  expect(errors).toEqual([]);
  await expect(page.locator(".sql-catalog .db-name .el-icon svg")).toBeVisible();
  await page.screenshot({ path: "test-results/sql-console.png", fullPage: true });
});

test("SQL changes require confirmation and failures keep the draft", async ({ page }) => {
  const uncertain = "UPDATE users SET active = false WHERE id = 1";
  const requests = await mock(page, {
    http(method, body) {
      if (method === "ExecuteSQL" && body.sql === uncertain) return { status: 504 };
    },
    override(method, body, response) {
      if (method === "ExecuteSQL") {
        if (body.sql === uncertain) return { error: "upstream request timed out" };
        if (body.write) return { rows_affected: "1", last_insert_id: "9007199254740993" };
        if (body.sql === "SELECT nope")
          return { status: { source: "database", code: 4, message: "unknown column" } };
        if (body.sql === "SELECT 0") return results(["n"], []);
        if (body.sql === "SELECT 1") return results(["n"], [["1"]], true);
      }
      return catalogResponse(method, body, response);
    },
  });
  await login(page);
  await openMenuPage(page, "系统运维", "SQL 控制台");
  const sql = "/* test */ INSERT INTO users (id) VALUES (1)";
  const editor = await editSQL(page, sql);
  await editor.press("ControlOrMeta+Enter");
  const dialog = page.getByRole("dialog");
  await expect(dialog.locator("textarea:disabled")).toHaveValue(sql);
  expect(requests.some(r => r.body.sql === sql)).toBe(false);
  await dialog.getByRole("button", { name: "取消" }).click();
  await page.getByRole("button", { name: /^运行/ }).click();
  await dialog.locator("textarea:enabled").fill(" 测试写入 ");
  await dialog.getByRole("button", { name: "确认执行" }).click();
  await expect(page.getByText("插入 ID", { exact: false })).toBeVisible();
  expect(requests.filter(r => r.body.write).map(r => r.body)).toEqual([
    { sql, write: true, reason: "测试写入" },
  ]);
  await editSQL(page, "SELECT nope");
  await editor.press("ControlOrMeta+Enter");
  await expect(page.getByText(/unknown column.*database \/ 4/)).toBeVisible();
  await expect(editor).toHaveText("SELECT nope");
  await editSQL(page, "SELECT 0");
  await editor.press("ControlOrMeta+Enter");
  await expect(page.getByText("查询成功，没有匹配的记录")).toBeVisible();
  await editSQL(page, "SELECT 1");
  await editor.press("ControlOrMeta+Enter");
  await expect(page.getByText(/结果已截断/)).toBeVisible();
  await editSQL(page, uncertain);
  await editor.press("ControlOrMeta+Enter");
  await dialog.locator("textarea:enabled").fill("测试超时");
  await dialog.getByRole("button", { name: "确认执行" }).click();
  await expect(dialog.getByText(/写入结果未确认/)).toBeVisible();
  await dialog.getByRole("button", { name: "取消" }).click();
  await expect(editor).toHaveText(uncertain);
  expect(requests.filter(r => r.body.sql === uncertain)).toHaveLength(1);
});

test("SQL ignores stale fields and runs only the selection once", async ({ page }) => {
  let finishColumns!: () => void, finishQuery!: () => void;
  const slowColumns = new Promise<void>(resolve => { finishColumns = resolve; });
  const slowQuery = new Promise<void>(resolve => { finishQuery = resolve; });
  const requests = await mock(page, {
    async override(method, body, response) {
      if (body.sql === 'SHOW COLUMNS FROM "users"') {
        await slowColumns;
        return results(["Name", "Type", "Nullable", "PrimaryKey"], [
          ["old_field", "TEXT", "true", "false"],
        ]);
      }
      if (body.sql === "SELECT 42") {
        await slowQuery;
        return results(["n"], [["42"]]);
      }
      return catalogResponse(method, body, response);
    },
  });
  await login(page);
  await openMenuPage(page, "系统运维", "SQL 控制台");
  const catalog = page.getByRole("region", { name: "数据库目录" });
  await catalog.getByRole("button", { name: "users", exact: true }).click();
  await expect(catalog.getByText("正在读取字段…")).toBeVisible();
  await catalog.getByRole("button", { name: "contacts", exact: true }).click();
  await expect(catalog.getByText("nickname")).toBeVisible();
  finishColumns();
  const editor = await editSQL(page, "DELETE FROM users;\nSELECT 42");
  await editor.press("Shift+Home");
  await expect(page.getByRole("button", { name: "运行选中" })).toBeVisible();
  await editor.press("ControlOrMeta+Enter");
  await expect(page.getByText("执行中…")).toBeVisible();
  await editor.press("ControlOrMeta+Enter");
  finishQuery();
  await expect(page.getByRole("cell", { name: "42" })).toBeVisible();
  await expect(catalog.getByText("old_field")).toHaveCount(0);
  expect(requests.filter(r => r.body.sql === "SELECT 42")).toHaveLength(1);
  expect(requests.some(r => r.body.sql?.includes("DELETE"))).toBe(false);
});

test("SQL console is root-only on direct navigation", async ({ page }) => {
  const requests = await mock(page, { account: { account: "operator", root: false } });
  await login(page);
  await expect(page.locator(".sidebar-container").getByText("SQL 控制台")).toHaveCount(0);
  await page.goto("/static/adminweb/#/sql");
  await expect(page.getByText("此页面仅根管理员可访问")).toBeVisible();
  expect(requests.some(r => r.method === "ExecuteSQL")).toBe(false);
});

test("SQL mobile catalog recovery and wide results", async ({ page }) => {
  let offline = true;
  await mock(page, {
    override(method, body, response) {
      if (method === "ExecuteSQL" && offline)
        return { status: { source: "gateway", code: 10005 } };
      return catalogResponse(method, body, response);
    },
    http(method) {
      if (method === "ExecuteSQL" && offline) return { status: 503 };
    },
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.getByRole("button", { name: "切换导航" }).click();
  await openMenuPage(page, "系统运维", "SQL 控制台");
  await expect(page.getByText(/业务网关暂不可用/)).toBeVisible();
  offline = false;
  await page.getByRole("button", { name: "重新加载" }).click();
  await page.getByRole("button", { name: "预览 users" }).click();
  await expect(page.getByRole("cell", { name: "9007199254740993" })).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
  await page.screenshot({ path: "test-results/sql-mobile.png", fullPage: true });
});

test("gateway route filters and versioned limits", async ({ page }) => {
  const message = {
    route: "message/Send",
    kind: 2,
    visibility: 2,
    default_limit: { rate_per_second: 500, burst: 500 },
    effective_limit: { rate_per_second: 500, burst: 500 },
    version: 0,
    overridden: false,
  };
  const infra = { route: "database/Query", kind: 1, visibility: 1 };
  const internal = { route: "user/ValidateSession", kind: 2, visibility: 1 };
  const requests = await mock(page, {
    override(method, body, response) {
      if (method === "ListGatewayRoutes") {
        if (body.service === "message") return { routes: [message] };
        if (body.after_route) return { routes: [message, internal] };
        return { routes: [infra], next_route: infra.route };
      }
      if (method === "UpdateGatewayRateLimit") {
        if (body.version === 0) {
          message.version = 1;
          return {
            status: {
              source: "gateway",
              code: 10003,
              message: "version conflict",
            },
          };
        }
        message.version++;
        message.overridden = true;
        message.effective_limit = body.limit;
        return { route: message };
      }
      if (method === "ResetGatewayRateLimit") {
        message.version++;
        message.overridden = false;
        message.effective_limit = message.default_limit;
        return { route: message };
      }
      return response;
    },
  });
  await login(page);
  await openMenuPage(page, "服务管理", "接口限流");
  await expect(page.getByText(infra.route, { exact: true })).toBeVisible();
  await expect(
    page.getByRole("button", { name: "编辑", exact: true }),
  ).toHaveCount(0);
  await page.getByRole("button", { name: "下一页" }).click();
  const messageRow = page.getByRole("row").filter({ hasText: message.route });
  const internalRow = page.getByRole("row").filter({ hasText: internal.route });
  await expect(messageRow.getByRole("button", { name: "编辑" })).toBeVisible();
  await expect(internalRow.getByRole("button", { name: "编辑" })).toHaveCount(
    0,
  );
  await page.getByPlaceholder("输入完整服务名").fill("message");
  await page.getByPlaceholder("输入完整方法名").fill("Send");
  await page.getByRole("button", { name: "查询" }).click();
  await expect(internalRow).toHaveCount(0);
  expect(
    requests.filter((r) => r.method === "ListGatewayRoutes").at(-1)!.body,
  ).toMatchObject({
    after_route: "",
    service: "message",
    method: "Send",
  });

  const dialog = page.getByRole("dialog");
  async function saveLimit() {
    await messageRow.getByRole("button", { name: "编辑" }).click();
    await expect(dialog.locator('input[type="number"]').first()).toHaveValue(
      "500",
    );
    await dialog.locator('input[type="number"]').first().fill("600");
    await dialog.locator('input[type="number"]').nth(1).fill("800");
    await dialog.locator("textarea").fill(" 上调消息容量 ");
    await dialog.getByRole("button", { name: "保存", exact: true }).click();
  }
  await saveLimit();
  await expect(
    dialog.getByText("限流配置已变更。请关闭此弹窗，从列表重新打开后再提交。"),
  ).toBeVisible();
  await dialog.getByRole("button", { name: "取消" }).click();
  await saveLimit();
  await expect(messageRow.getByText("600 次/秒 / 800 次")).toBeVisible();
  await expect(messageRow.getByText("已覆盖")).toBeVisible();
  expect(
    requests.filter((r) => r.method === "UpdateGatewayRateLimit").at(-1)!.body,
  ).toEqual({
    route: message.route,
    version: 1,
    limit: { rate_per_second: 600, burst: 800 },
    reason: "上调消息容量",
  });

  await messageRow.getByRole("button", { name: "恢复默认" }).click();
  await expect(dialog.getByText("恢复为 500 次/秒 / 500 次。")).toBeVisible();
  await dialog.locator("textarea").fill("恢复服务默认");
  await dialog.getByRole("button", { name: "确认恢复" }).click();
  await expect(messageRow.getByText("默认", { exact: true })).toBeVisible();
  await expect(messageRow.getByText("500 次/秒 / 500 次")).toHaveCount(2);
  expect(
    requests.find((r) => r.method === "ResetGatewayRateLimit")!.body,
  ).toMatchObject({
    route: message.route,
    version: 2,
    reason: "恢复服务默认",
  });
});

test("gateway throttling and temporary errors preserve the admin session", async ({
  page,
}) => {
  let throttle = true;
  let unavailable = false;
  const requests = await mock(page, {
    override(method, _body, response) {
      if (method === "ListInvitationCodes" && throttle) {
        return {
          status: {
            source: "gateway",
            code: 10004,
            message: "rate limit exceeded",
          },
        };
      }
      if (method === "Me" && unavailable) {
        return {
          status: {
            source: "gateway",
            code: 10005,
            message: "rate limiter unavailable",
          },
        };
      }
      return response;
    },
    http(method): Parameters<Route["fulfill"]>[0] {
      if (method === "ListInvitationCodes" && throttle) {
        return {
          status: 429,
          headers: { "Retry-After": "2", "X-Request-ID": "limited-request" },
        };
      }
      if (method === "Me" && unavailable) {
        return { status: 503, headers: { "X-Request-ID": "startup-request" } };
      }
    },
  });
  await login(page);
  await openMenuPage(page, "账号与权限", "邀请码");
  await expect(
    page.getByText("请求过于频繁，请等待 2 秒后重试 · 请求 limited-request"),
  ).toBeVisible();
  await expect(
    page.getByRole("heading", { name: "邀请码", exact: true }),
  ).toBeVisible();
  expect(
    requests.filter(({ method }) => method === "ListInvitationCodes"),
  ).toHaveLength(1);
  throttle = false;
  await page.getByRole("button", { name: "刷新列表" }).click();
  await expect(page.getByText("暂无数据", { exact: true })).toBeVisible();
  expect(
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)!
      .headers.admin_session_id,
  ).toBe("test-session");

  unavailable = true;
  await page.reload();
  await expect(
    page.getByText("业务网关暂不可用，请稍后重试 · 请求 startup-request"),
  ).toBeVisible();
  await expect(page.getByRole("heading", { name: "欢迎回来" })).toHaveCount(0);
  expect(requests.filter(({ method }) => method === "Me")).toHaveLength(1);
  expect(
    await page.evaluate(() => sessionStorage.getItem("airim.admin.session")),
  ).toBe("test-session");
  unavailable = false;
  await page.getByRole("button", { name: "重新验证" }).click();
  await expect(
    page.getByRole("heading", { name: "邀请码", exact: true }),
  ).toBeVisible();
  expect(
    requests.filter(({ method }) => method === "Me").at(-1)!.headers.admin_session_id,
  ).toBe("test-session");
  expect(requests.filter(({ method }) => method === "Login")).toHaveLength(1);
});

test("object storage switches new uploads without disclosing credentials", async ({ page }) => {
  const config = {
    routes: { im: "im-local", admin: "admin-local" },
    targets: {
      "im-local": { scope: "im", provider: "seaweedfs", bucket: "airim-im", region: "us-east-1" },
      "admin-local": { scope: "admin", provider: "seaweedfs", bucket: "airim-admin", region: "us-east-1" },
      "im-cloud": { scope: "im", provider: "oss", bucket: "im-files", region: "cn-hangzhou" },
    },
  };
  const calls = await mock(page, { override(method, body, response) {
    if (method !== "ManageStorage") return response;
    if (body.action === "versions") return { json: JSON.stringify({"storage-1":config.routes.im==="im-cloud"?3:2}) };
    if (body.action === "save") config.routes = JSON.parse(body.json).routes;
    return { version: body.action === "save" ? 3 : 2, json: JSON.stringify(config) };
  }});
  await login(page);
  await page.goto("/static/adminweb/#/storage");
  await expect(page.getByText("版本 2")).toBeVisible();
  await page.locator(".routes .el-select").first().click();
  await page.locator(".el-select-dropdown:visible").getByText("im-cloud").click();
  await page.getByLabel("变更原因").fill("切换 IM 写入桶");
  await page.getByRole("button", { name: "测试连接" }).click();
  await expect(page.getByText("连接测试通过")).toBeVisible();
  await page.getByRole("button", { name: "保存配置" }).click();
  await expect(page.getByText("版本 3")).toBeVisible();
  await expect(page.getByText("全部生效")).toBeVisible();
  const saved = calls.find(r => r.method === "ManageStorage" && r.body.action === "save");
  expect(saved!.body.version).toBe(2);
  expect(JSON.parse(saved!.body.json)).toEqual({routes:{im:"im-cloud",admin:"admin-local"},targets:{}});
  await page.setViewportSize({width:390,height:844});
  await page.getByRole("button", { name: /新增目标/ }).click();
  await expect(page.locator("#target-secret_key")).toHaveAttribute("type","password");
  expect(await page.evaluate(() => document.body.scrollWidth <= window.innerWidth)).toBeTruthy();
});

test("cronjob preview, paused manual run, lost response and execution record", async ({
  page,
}, testInfo) => {
  const errors: string[] = [];
  page.on("pageerror", (err) => errors.push(err.message));
  const types = [
    {
      job_type: "cronjob.probe",
      description: "执行器连通性检查",
      max_executors: 16,
      example_params: "{}",
    },
  ];
  let job!: Job, run!: { operation_id: string } & Record<string, unknown>;
  const calls = await mock(page, {
    override(method, body, fallback) {
      if (method !== "ManageCronJobs") return fallback;
      const q = body.request;
      let result;
      switch (q.action) {
        case "list":
          result = { types, jobs: job ? [job] : [] };
          break;
        case "preview":
          if (q.job.cron_expr.split(" ").length !== 5) {
            return {
              status: {
                source: "cronjob",
                code: 10000,
                message: "请输入五段 crontab 表达式",
              },
            };
          }
          result = {
            preview_ms: [0, 1, 2, 3, 4].map((i) =>
              Date.UTC(2026, 11, 24, 0, i),
            ),
          };
          break;
        case "save":
          job = { ...q.job, version: 1 };
          result = { job };
          break;
        case "run":
          run = {
            job,
            run_id: "run-1",
            operation_id: q.operation_id,
            params: q.params,
            reason: q.reason,
            created_at_ms: Date.UTC(2026, 11, 23),
            state: "SUCCEEDED",
            succeeded: 1,
            trigger: "manual",
            actor_id: 1,
            attempts: [
              {
                state: "SUCCEEDED",
                attempt: 1,
                service: "cronjob",
                node_id: "worker-1",
                term: 42,
                request_id: "run-1/0000/0001",
                result: "探针执行成功",
              },
            ],
          };
          return {
            status: { source: "admin", code: -1, message: "response lost" },
          };
        case "detail":
          result = { run };
          break;
        case "runs":
          result = { runs: [run] };
          break;
        default:
          throw new Error(q.action);
      }
      return { result, can_write: true, can_run: true };
    },
  });
  await login(page);
  await openMenuPage(page, "系统运维", "定时任务");
  const button = (name: string) => page.getByRole("button", { name, exact: true });
  await page.getByRole("button", { name: /新建任务/ }).click();
  await page.locator("#job-key").fill("daily-check");
  await page.locator("#job-expr").fill("0 * * * * *");
  await expect(page.getByText(/请输入五段/)).toBeVisible();
  await expect(button("创建任务")).toBeDisabled();
  await page.locator("#job-expr").fill("* * * * *");
  await page.locator("#job-reason").fill("创建探针");
  await expect(page.locator(".cron-preview time")).toHaveCount(5);
  await page.screenshot({ path: testInfo.outputPath("editor.png") });
  await button("创建任务").click();
  await expect(
    page.locator("tbody").getByText("已暂停", { exact: true }),
  ).toBeVisible();
  await button("运行一次").click();
  await expect(page.getByText(/本次运行结束后仍保持暂停/)).toBeVisible();
  await page.locator("#job-params").fill('{"label":"once"}');
  await page.locator("#job-reason").fill("手动测试");
  await button("确认运行").click();
  await button("核对并重试").click();
  await expect(page.getByText("探针执行成功")).toBeVisible();
  await expect(page.locator(".run pre")).toHaveText('{"label":"once"}');
  expect(job.params).toBe("{}");
  expect(job.enabled).toBe(false);
  const requests = calls
    .filter((r) => r.method === "ManageCronJobs")
    .map((r) => r.body.request);
  expect(requests.filter((r) => r.action === "run")).toHaveLength(1);
  expect(
    requests.find((r) => r.action === "detail" && r.operation_id)?.operation_id,
  ).toBe(run.operation_id);
  expect(run.operation_id).toMatch(/^[a-f0-9]{32}$/);
  await page.setViewportSize({ width: 390, height: 844 });
  await expect
    .poll(() => page.evaluate(() => document.body.scrollWidth - innerWidth))
    .toBeLessThanOrEqual(0);
  await page.screenshot({ path: testInfo.outputPath("detail-mobile.png") });
  await page.locator(".el-dialog__footer").getByText("关闭").click();
  await button("记录").click();
  await expect(page.getByText("run-1", { exact: true })).toBeVisible();
  expect(
    calls.find((r) => r.body.request?.action === "runs")!.body.request.job_key,
  ).toBe(job.job_key);
  await page.getByPlaceholder("开始日期").click();
  const calendar = page.locator(".cron-calendar");
  await expect(calendar).toBeVisible();
  await expect.poll(() => calendar.evaluate(el => {
    const { left, right } = el.getBoundingClientRect();
    return left >= 0 && right <= innerWidth && el.scrollWidth <= el.clientWidth;
  })).toBe(true);
  await calendar.locator(".is-left td.available").nth(1).click();
  await calendar.locator(".is-right td.available").nth(3).click();
  await expect(calendar).toBeHidden();
  await button("查询").click();
  await expect.poll(() => {
    const range = calls.filter(r => r.body.request?.action === "runs").at(-1)?.body.request;
    return !!range && range.from_ms < range.to_ms;
  }).toBe(true);
  expect(errors).toEqual([]);
});

test("cronjob read-only operators can see history but cannot modify or run", async ({
  page,
}) => {
  await mock(page, {
    override(method, _body, fallback) {
      if (method !== "ManageCronJobs") return fallback;
      return {
        result: {
          jobs: [
            {
              job_key: "daily-check",
              job_type: "cronjob.probe",
              params: "{}",
              executor_count: 1,
              cron_expr: "0 0 * * *",
              time_zone: "UTC",
              timeout_seconds: 60,
              version: 1,
            },
          ],
        },
      };
    },
  });
  await login(page);
  await page.goto("/static/adminweb/#/cronjobs");
  await expect(
    page.getByRole("button", { name: "查看", exact: true }),
  ).toBeVisible();
  await expect(
    page.getByRole("button", { name: /运行一次|归档|编辑|新建任务/ }),
  ).toHaveCount(0);
  await page.getByRole("button", { name: "记录", exact: true }).click();
  await expect(page.getByText("暂无数据")).toBeVisible();
});

test("public upload refreshes a failed part without sending admin credentials", async ({ page }) => {
  const put: (string | null)[] = [];
  let grants = 0;
  const calls = await mock(page, { override(method, body, response) {
    if (method !== "ManageStorage") return response;
    if (body.action === "apply") {
      grants++;
      const url = (number: number) => page.url().split("/static/")[0] +
        "/objects/part?X-Amz-Signature=fixture&partNumber=" + number;
      return { json: JSON.stringify({ upload_id: "task", parts: [
        { number: 1, size: 3, ...(grants === 1 ? { upload_url: url(1) } : { uploaded: true, etag: '"first"' }) },
        { number: 2, size: 2, upload_url: url(2) },
      ] }) };
    }
    if (body.action === "confirm") return { json: JSON.stringify({ file_url: "https://objects.example.com/public/done" }) };
    return { version: 1, json: JSON.stringify({ targets: {}, routes: {} }) };
  }});
  await page.route("**/objects/part?*", async (route) => {
    const req = route.request();
    expect(req.method()).toBe("PUT");
    const headers = await req.allHeaders();
    for (const key of ["admin_session_id", "cookie", "authorization"]) expect(headers[key]).toBeUndefined();
    put.push(req.postData());
    await route.fulfill({
      status: put.length === 2 ? 403 : 200,
      headers: { ETag: put.length === 1 ? '"first"' : '"second"' },
      body: "",
    });
  });
  await login(page);
  await page.goto("/static/adminweb/#/storage");
  await page.getByLabel("选择公开文件").setInputFiles({
    name: "example.bin", mimeType: "application/octet-stream", buffer: Buffer.from("abcde"),
  });
  await expect(page.getByLabel("公开链接")).toHaveValue("https://objects.example.com/public/done");
  expect(put).toEqual(["abc", "de", "de"]);
  const applied = calls.filter(r => r.body.action === "apply");
  expect(applied).toHaveLength(2);
  expect(applied[1].body.request_id).toEqual(applied[0].body.request_id);
  expect(calls.find(r => r.body.action === "confirm")!.body.etags).toEqual(['"first"', '"second"']);
});

test("recent pages keep log filters and close without affecting the sidebar", async ({ page }) => {
  const calls = await mock(page);
  await login(page);
  await page.goto("/static/adminweb/#/logs?service=mqtt&request_id=" + traceID);
  await expect(page.getByPlaceholder("全部服务")).toHaveValue("mqtt");
  await page.getByRole("button", { name: "收起导航" }).click();
  const nav = page.getByRole("navigation", { name: "管理导航" });
  await expect(nav.getByRole("button")).toHaveCount(0);
  await page.setViewportSize({ width: 390, height: 844 });
  await page.getByRole("button", { name: "切换导航" }).click();
  await expect(nav.getByRole("button", { name: "可观测性" })).toHaveAttribute("aria-expanded", "true");
  await page.setViewportSize({ width: 1024, height: 768 });
  await expect(nav.getByRole("button")).toHaveCount(0);
  await nav.getByRole("link", { name: "IM 用户" }).click();
  await expect(page.getByText("alice", { exact: true })).toBeVisible();
  const recent = page.getByRole("navigation", { name: "已访问页面" });
  await page.getByRole("button", { name: "最近访问" }).click();
  await recent.getByRole("link", { name: "Logs" }).click();
  await expect(page.getByPlaceholder("输入 request_id")).toHaveValue(traceID);
  await expect(page.getByPlaceholder("全部服务")).toHaveValue("mqtt");
  await page.getByRole("button", { name: "最近访问" }).click();
  await recent.getByRole("button", { name: "关闭Logs" }).click();
  await expect(page).toHaveURL(/#\/overview$/);
  await page.getByRole("button", { name: "切换导航" }).click();
  await expect(nav.getByRole("link", { name: "Logs" })).toBeVisible();
  await page.getByRole("button", { name: "最近访问" }).click();
  await expect(recent).toBeVisible();
  await expect(recent.getByRole("link", { name: "Logs" })).toHaveCount(0);
  await expect(recent.getByRole("link", { name: "工作台" })).toBeFocused();
  await page.keyboard.press("Escape");
  await expect(recent).toBeHidden();

  await page.setViewportSize({ width: 390, height: 844 });
  const toggle = page.getByRole("button", { name: "切换导航" });
  await toggle.click();
  await page.keyboard.press("Escape");
  await expect(toggle).toBeFocused();
  await toggle.click();
  await page.getByRole("button", { name: /账号菜单/ }).click();
  await page.getByText("修改密码", { exact: true }).click();
  await expect(page.getByLabel("当前密码")).toBeVisible();
  await toggle.click();
  await page.getByRole("button", { name: /账号菜单/ }).click();
  await page.getByText("退出登录", { exact: true }).click();
  await expect(page.getByPlaceholder("输入管理员账号")).toBeVisible();
  expect(calls.filter(r => r.method === "Logout")).toHaveLength(1);
});

test("invitation details adapt to narrow screens and a lost generation response preserves the form", async ({ page }) => {
  const invitations = Array.from({ length: 20 }, (_, i) => ({
    code: (0x9a78ca3e21d8bf60n - BigInt(i) * 0x1656868ea7a01n).toString(16),
    created_at: 1798079896 - i * 1320,
    disabled: i % 5 === 4,
    ...(i % 5 === 1 ? { used_at: 1798080000 - i * 1320, used_by_user_id: 28042 - i } : {}),
  }));
  await mock(page, { override(method, _body, response) {
    return method === "ListInvitationCodes" ? { invitations } : response;
  } });
  let attempts = 0;
  await page.route("**/api/admin/GenerateInvitationCodes", route => {
    attempts++;
    return route.abort();
  });
  await login(page);
  await page.goto("/static/adminweb/#/invitations");
  const rows = page.locator(".code-table tbody tr");
  await expect(rows).toHaveCount(invitations.length);
  for (const [width, height, minRows] of [[1440, 1000, 14], [1366, 768, 10], [390, 844, 6]]) {
    await page.setViewportSize({ width, height });
    const count = await rows.evaluateAll(items => items.filter(el => {
      const { top, bottom } = el.getBoundingClientRect();
      return top >= 0 && bottom <= innerHeight;
    }).length);
    expect(count).toBeGreaterThanOrEqual(minRows);
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(width);
    if (width !== 1366) await page.screenshot({ path: "test-results/invitations-" + width + ".png", animations: "disabled" });
  }
  const used = rows.nth(1);
  await expect(used.getByText("28041")).toBeHidden();
  await used.getByRole("button", { name: "使用详情" }).click();
  await expect(used.getByText("28041")).toBeVisible();
  await used.getByRole("button", { name: "收起" }).click();
  await expect(used.getByText("28041")).toBeHidden();
  const generate = page.getByRole("button", { name: "生成邀请码" });
  await generate.click();
  const dialog = page.getByRole("dialog");
  await dialog.getByLabel("变更原因").fill("内部测试");
  await dialog.getByRole("button", { name: "生成", exact: true }).click();
  await expect(dialog.getByText(/请先刷新列表核对/)).toBeVisible();
  await expect(dialog.getByLabel("变更原因")).toHaveValue("内部测试");
  await dialog.getByRole("button", { name: "取消" }).click();
  await expect(generate).toBeFocused();
  expect(attempts).toBe(1);
});

test("mobile operations show topic partitions and query a user's devices", async ({ page }) => {
  const calls = await mock(page);
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.goto("/static/adminweb/#/queues");
  await page.getByRole("button", { name: "分区统计" }).click();
  await expect(page.getByText("存储 1024 字节")).toBeVisible();
  expect(calls.find(r => r.method === "GetMQTopicStats")!.body.topic).toBe("device.events");
  await page.getByPlaceholder("输入用户 ID").fill("101");
  await page.getByRole("button", { name: "查询设备" }).click();
  await expect(page.getByText("device-01")).toBeVisible();
  expect(calls.find(r => r.method === "ListMQTTDevices")!.body.options.user_id).toBe(101);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});

async function openRoleDropdown(dialog: Locator) {
  const input = dialog.getByLabel("分配角色");
  await input.click();
  const menu = dialog.locator(".el-select-dropdown");
  await expect(menu).toBeVisible();
  const control = await dialog.locator(".role-select .el-select__wrapper").boundingBox();
  await expect.poll(async () => {
    const box = await menu.boundingBox();
    return !!control && !!box && Math.abs(box.width - control.width) <= 2 && box.x >= 0 && box.x + box.width <= await dialog.page().evaluate(() => innerWidth);
  }).toBe(true);
}

test("administrator list shows roles, unassigned accounts and independent retry states", async ({ page }) => {
  let failed = false;
  const calls = await mock(page, { override(method, body, response) {
    if (method === "ListAccounts") return { accounts: [
      ...(response.accounts || []),
      { id: 3, account: "reviewer", disabled: true },
      { id: 4, account: "support" },
      { id: 5, account: "oncall" },
    ] };
    if (method === "GetAccountRole") {
      if (body.account_id === 3) return { role_id: "audit" };
      if (body.account_id === 4) return {};
      if (body.account_id === 5 && !failed) {
        failed = true;
        return { status: { source: "permission", code: 10006, message: "no access" } };
      }
    }
    if (method === "ListRoles") return { roles: [...(response.roles || []), { role_id: "audit", name: "审计员" }] };
    return response;
  } });
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  const rows = page.locator(".admin-table tbody tr");
  const roles = rows.locator(".current-role");
  await expect(page.getByRole("columnheader", { name: "当前角色" })).toBeVisible();
  await expect(roles).toHaveText([/超级管理员.*superadmin/, /运维管理员.*operator/, /审计员.*audit/, /未分配角色/, /读取失败/]);
  expect(calls.filter(r => r.method === "GetAccountRole").map(r => r.body.account_id).sort()).toEqual([2, 3, 4, 5]);
  expect(calls.filter(r => r.method === "ListRoles")).toHaveLength(1);
  await roles.last().getByRole("button", { name: "重试" }).click();
  await expect(roles.last()).toContainText("运维管理员");
  expect(calls.filter(r => r.method === "ListAccounts")).toHaveLength(1);
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(roles.nth(1).getByText("当前角色")).toBeVisible();
  await expect(roles.nth(1).getByText("运维管理员")).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});

test("administrator list limits background reads and keeps role IDs when names are unavailable", async ({ page }) => {
  let release!: () => void;
  const pending = new Promise<void>(resolve => { release = resolve; });
  const calls = await mock(page, { async override(method, body, response) {
    if (method === "ListAccounts") {
      if (body.after_id === 9) return { accounts: [{ account: "last", id: 10 }] };
      return { accounts: Array.from({ length: 8 }, (_, i) => ({ account: "user" + i, id: i + 2 })), next_after_id: 9 };
    }
    if (method === "GetAccountRole") {
      if (body.account_id === 10) return { role_id: "support" };
      await pending;
    }
    if (method === "ListRoles") return { status: { source: "permission", code: 10006, message: "no access" } };
    return response;
  } });
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  const requests = () => calls.filter(r => r.method === "GetAccountRole");
  await expect.poll(() => requests().length).toBe(4);
  await page.getByRole("button", { name: "下一页" }).click();
  await expect(page.locator(".current-role code")).toHaveText("support");
  release();
  await page.waitForLoadState("networkidle");
  await expect(page.locator(".current-role code")).toHaveText("support");
  expect(requests()).toHaveLength(5);
});

test("late administrator role reads cannot overwrite a saved revocation", async ({ page }) => {
  let release!: () => void, reads = 0;
  const waiting = new Promise<void>(resolve => { release = resolve; });
  const calls = await mock(page, { async override(method, _body, response) {
    if (method === "GetAccountRole" && ++reads === 1) await waiting;
    if (method === "SetAccountRole") return { version: 3 };
    return response;
  } });
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  const row = page.locator(".admin-table tbody tr").last();
  await expect(row.locator(".current-role")).toContainText("读取中");
  await expect.poll(() => reads).toBe(1);
  await row.getByRole("button", { name: "设置角色" }).click();
  const dialog = page.getByRole("dialog");
  await openRoleDropdown(dialog);
  await dialog.getByText("撤销角色授权").click();
  await dialog.getByLabel("变更原因").fill("岗位调整");
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog).toBeHidden();
  await expect(row.locator(".current-role")).toContainText("未分配角色");
  const late = page.waitForResponse("**/api/admin/GetAccountRole");
  release();
  await (await late).finished();
  await expect(row.locator(".current-role")).toContainText("未分配角色");
  expect(calls.filter(r => r.method === "ListAccounts")).toHaveLength(1);
});

test("administrator and role actions retain version checks and protected accounts", async ({ page }) => {
  const calls = await mock(page, { override(method, body, response) {
    if (method !== "ListRoles") return response;
    if (body.options.after_role_id === "operator") return { roles: [
      { role_id: "superadmin", name: "超级管理员", builtin: true },
      { role_id: "support", name: "客服专员" },
    ] };
    return { roles: [{ role_id: "old", name: "历史角色", deleted: true }, ...(response.roles || [])], next_after_role_id: "operator" };
  } });
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  const dialog = page.getByRole("dialog");
  const admins = page.locator("tbody tr");
  await expect(admins.filter({ hasText: "root" }).getByRole("button")).toHaveCount(0);
  await admins.filter({ hasText: "operator" }).getByRole("button", { name: "设置角色" }).click();
  const select = dialog.getByLabel("分配角色");
  await expect(dialog.locator(".role-select .el-select__placeholder:visible")).toContainText("运维管理员 · operator");
  await openRoleDropdown(dialog);
  await expect(dialog.getByText("客服专员")).toBeVisible();
  await expect(dialog.getByText(/超级管理员|历史角色/)).toHaveCount(0);
  await select.fill("客服");
  await expect(dialog.locator(".role-option:visible")).toHaveCount(1);
  await dialog.getByText("客服专员").click();
  await expect(dialog.locator(".role-select .el-select__placeholder:visible")).toContainText("客服专员 · support");
  await dialog.getByLabel("变更原因").fill("轮班交接");
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog).toBeHidden();
  expect(calls.find(r => r.method === "SetAccountRole")!.body).toMatchObject({
    account_id: 2, role_id: "support", expected_version: 2, reason: "轮班交接",
  });
  await expect(admins.last().locator(".current-role")).toContainText("客服专员");
  await page.goto("/static/adminweb/#/roles");
  await page.getByRole("button", { name: "编辑" }).click();
  await expect(dialog.getByLabel("角色 ID")).toBeDisabled();
  await expect(dialog.getByRole("checkbox", { name: "查看服务、队列、设备和监控" })).toBeChecked();
  await dialog.getByRole("button", { name: /账号与权限/ }).click();
  await dialog.getByRole("checkbox", { name: "查看邀请码" }).check();
  await dialog.getByLabel("变更原因").fill("查看邀请码");
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog).toBeHidden();
  expect(calls.find(r => r.method === "PutRole")!.body.role).toMatchObject({
    role_id: "operator", expected_version: 1, permissions: ["admin.infra.read", "admin.invitations.read"],
  });
});

test("administrator role dropdown supports revocation on mobile and preserves edits on conflict", async ({ page }) => {
  const calls = await mock(page, { override(method, _body, response) {
    if (method === "SetAccountRole")
      return { status: { source: "permission", code: 10003, message: "subject changed" } };
    return response;
  } });
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  const button = page.getByRole("button", { name: "设置角色" });
  await button.click();
  const dialog = page.getByRole("dialog");
  await openRoleDropdown(dialog);
  await expect(dialog.getByText("撤销角色授权")).toBeVisible();
  await dialog.getByText("撤销角色授权").click();
  await expect(dialog.getByText(/保存后将撤销/)).toBeVisible();
  await dialog.getByLabel("变更原因").fill("岗位调整");
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog.getByText(/角色或授权已变更/)).toBeVisible();
  await expect(dialog.locator(".role-select .el-select__placeholder:visible")).toContainText("撤销角色授权");
  await expect(dialog.getByLabel("变更原因")).toHaveValue("岗位调整");
  expect(calls.find(r => r.method === "SetAccountRole")!.body).toMatchObject({
    account_id: 2, role_id: "", expected_version: 2, reason: "岗位调整",
  });
  await dialog.getByRole("button", { name: "取消" }).click();
  await expect(button).toBeFocused();
  await button.click();
  await expect(dialog.locator(".role-select .el-select__placeholder:visible")).toContainText("运维管理员 · operator");
  await dialog.getByRole("button", { name: "取消" }).click();
  expect(calls.filter(r => r.method === "SetAccountRole")).toHaveLength(1);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});

test("administrator role dropdown retries failed reads and never sends typed search text", async ({ page }) => {
  let attempts = 0;
  const calls = await mock(page, { override(method, _body, response) {
    if (method === "GetAccountRole") return { version: 4 };
    if (method === "ListRoles" && ++attempts === 1)
      return { status: { source: "permission", code: 10006, message: "no access" } };
    return response;
  } });
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  const button = page.getByRole("button", { name: "设置角色" });
  await button.click();
  await expect(page.getByText("当前账号没有执行该操作的权限")).toBeVisible();
  const dialog = page.getByRole("dialog");
  await expect(dialog).toBeHidden();
  await button.click();
  const select = dialog.getByLabel("分配角色");
  await expect(select).toHaveValue("");
  await select.click();
  await expect(dialog.getByText("撤销角色授权")).toHaveCount(0);
  await select.fill("unlisted");
  await expect(dialog.getByText("没有匹配的角色")).toBeVisible();
  await select.press("Enter");
  await dialog.getByLabel("变更原因").fill("补充授权");
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog.getByText("请选择要分配的角色")).toBeVisible();
  expect(calls.some(r => r.method === "SetAccountRole")).toBe(false);
  await select.click();
  await select.fill("OPERATOR");
  await dialog.getByText("运维管理员").click();
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog).toBeHidden();
  expect(calls.find(r => r.method === "SetAccountRole")!.body).toMatchObject({
    account_id: 2, role_id: "operator", expected_version: 4, reason: "补充授权",
  });
  await expect(page.locator(".current-role").last()).toContainText("运维管理员");
});

test("role permission menu selects groups and searches across groups without submitting", async ({ page }) => {
  const calls = await mock(page);
  await login(page);
  await page.goto("/static/adminweb/#/roles");
  await page.getByRole("button", { name: "新建角色" }).click();
  const dialog = page.getByRole("dialog");
  await dialog.getByLabel("角色 ID").fill("support");
  await dialog.getByLabel("显示名称").fill("客服");
  await dialog.getByLabel("变更原因").fill("客服轮岗");
  const group = dialog.getByRole("checkbox", { name: "全选本组" });
  await expect(dialog.getByText("已选 0 项")).toBeVisible();
  await group.check();
  await expect(dialog.getByText("已选 5 项")).toBeVisible();
  await dialog.getByRole("checkbox", { name: "查看邀请码" }).uncheck();
  await expect(group).toHaveJSProperty("indeterminate", true);
  await group.check();
  await group.uncheck();
  await expect(dialog.getByText("已选 0 项")).toBeVisible();
  const search = dialog.getByLabel("搜索权限");
  await search.fill("ADMIN.");
  await expect(dialog.getByRole("checkbox")).toHaveCount(26);
  await search.fill("admin.call.");
  await expect(dialog.getByRole("checkbox", { name: "查看通话中继配置" })).toBeVisible();
  await expect(dialog.getByRole("checkbox", { name: "调整中继配额和带宽" })).toBeVisible();
  await search.fill("admin.syspush.");
  await expect(dialog.getByRole("checkbox", { name: "查看测试设备和推送结果" })).toBeVisible();
  await expect(dialog.getByRole("checkbox", { name: "发送单设备测试通知" })).toBeVisible();
  await search.fill("重试");
  await search.press("Enter");
  await dialog.getByRole("checkbox", { name: "重试机器人投递" }).check();
  await search.fill("admin.invitations.read");
  await dialog.getByRole("checkbox", { name: "查看邀请码" }).check();
  await search.fill("无此权限");
  await expect(dialog.getByText(/没有匹配的权限/)).toBeVisible();
  await search.press("Escape");
  await expect(dialog.getByRole("checkbox", { name: "查看邀请码" })).toBeChecked();
  await expect(dialog.getByText("已选 2 项")).toBeVisible();
  expect(calls.some(r => r.method === "PutRole")).toBe(false);
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog).toBeHidden();
  expect(calls.find(r => r.method === "PutRole")!.body).toMatchObject({
    reason: "客服轮岗",
    role: { role_id: "support", name: "客服", expected_version: 0, permissions: ["admin.bots.retry", "admin.invitations.read"] },
  });
});

test("role permission drafts preserve unlisted grants on mobile and can be cleared explicitly", async ({ page }) => {
  const calls = await mock(page, { override(method, body, response) {
    if (method !== "ListRoles") return response;
    return { roles: [
      { role_id: "superadmin", name: "超级管理员", permissions: ["*"], version: 1 },
      { role_id: "legacy", name: "原有角色", permissions: ["custom.read", "admin.infra.read"], version: 7 },
      { role_id: "archived", name: "已归档", permissions: ["admin.users.read"], version: 9, deleted: true },
    ].filter(role => body.options.include_deleted || !role.deleted) };
  } });
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.goto("/static/adminweb/#/roles");
  await expect(page.getByText("全部权限")).toBeVisible();
  const edit = page.getByRole("button", { name: "编辑", exact: true });
  await edit.click();
  const dialog = page.getByRole("dialog");
  const other = dialog.getByRole("button", { name: /其他权限/ });
  const custom = dialog.getByRole("checkbox", { name: "custom.read" });
  await expect(dialog.getByText("已选 2 项")).toBeVisible();
  await other.click();
  await custom.uncheck();
  await expect(custom).not.toBeChecked();
  await dialog.getByRole("button", { name: "取消" }).click();
  await expect(dialog).toBeHidden();
  await edit.click();
  await expect(dialog.getByRole("checkbox", { name: "查看服务、队列、设备和监控" })).toBeChecked();
  await dialog.getByRole("checkbox", { name: "查看服务、队列、设备和监控" }).uncheck();
  await other.click();
  await expect(custom).toBeChecked();
  await dialog.getByLabel("变更原因").fill("只保留已有自定义权限");
  await dialog.getByRole("button", { name: "保存" }).click();
  await expect(dialog).toBeHidden();
  await page.getByText("含已删除").click();
  await page.getByRole("button", { name: "恢复", exact: true }).click();
  await dialog.getByRole("checkbox", { name: "查看 IM 用户" }).uncheck();
  await dialog.getByLabel("变更原因").fill("仅恢复角色");
  await dialog.getByRole("button", { name: "确认恢复" }).click();
  await expect(dialog).toBeHidden();
  expect(calls.filter(r => r.method === "PutRole").map(r => r.body.role)).toEqual([
    { role_id: "legacy", name: "原有角色", expected_version: 7, permissions: ["custom.read"] },
    { role_id: "archived", name: "已归档", expected_version: 9, permissions: [] },
  ]);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});

test("role permissions remain read-only for non-root administrators", async ({ page }) => {
  await mock(page, { account: { id: 2, account: "operator", root: false } });
  await login(page);
  await page.goto("/static/adminweb/#/roles");
  await expect(page.getByText("查看服务、队列、设备和监控")).toBeVisible();
  await expect(page.getByRole("button", { name: /新建角色|编辑|删除|恢复/ })).toHaveCount(0);
});

async function newAdminForm(page: Page) {
  await login(page);
  await page.goto("/static/adminweb/#/admins");
  await page.getByRole("button", { name: "新建管理员" }).click();
  const dialog = page.getByRole("dialog");
  await dialog.getByLabel("账号").fill("new_admin");
  await dialog.getByLabel("临时密码").fill("a-test-password");
  return dialog;
}

test("new administrator validates the grant before creation and uses the returned account ID", async ({ page }) => {
  let created: Account | undefined;
  const calls = await mock(page, { override(method, body, response) {
    if (method === "ListAccounts") return { accounts: created ? [account, created] : [account] };
    if (method === "CreateAccount") {
      created = { id: 42, account: body.account, must_change_password: true };
      return { account: created };
    }
    if (method === "ListRoles") return { roles: [
      ...(response.roles || []), { role_id: "superadmin", name: "超级管理员" },
      { role_id: "retired", name: "已删除", deleted: true },
    ] };
    return response;
  } });
  const dialog = await newAdminForm(page);
  await expect(dialog.getByLabel("授权原因")).toHaveCount(0);
  await openRoleDropdown(dialog);
  await expect(dialog.getByText(/超级管理员|已删除|撤销角色授权/)).toHaveCount(0);
  await dialog.getByLabel("分配角色").fill("运维");
  await dialog.getByText("运维管理员").click();
  const reason = dialog.getByLabel("授权原因");
  const submit = dialog.getByRole("button", { name: "创建并授权" });
  await reason.fill("岗".repeat(171));
  await submit.click();
  await expect(dialog.getByText(/不能超过 512 字节/)).toBeVisible();
  expect(calls.some(r => r.method === "CreateAccount")).toBe(false);
  await reason.fill("值班轮换");
  await submit.click();
  await expect(dialog).toBeHidden();
  const writes = calls.filter(r => ["CreateAccount", "SetAccountRole"].includes(r.method));
  expect(writes.map(r => r.method)).toEqual(["CreateAccount", "SetAccountRole"]);
  expect(Object.keys(writes[0].body).sort()).toEqual(["account", "password"]);
  expect(writes[1].body).toEqual({ account_id: 42, role_id: "operator", expected_version: 0, reason: "值班轮换" });
  await expect(page.locator(".admin-table tr").filter({ hasText: "new_admin" })).toContainText("运维管理员");
});

test("new administrator can skip roles and recover from an unavailable role list", async ({ page }) => {
  let loads = 0;
  const calls = await mock(page, { override(method, body, response) {
    if (method === "ListAccounts") return { accounts: [account] };
    if (method === "ListRoles" && ++loads === 1)
      return { status: { source: "permission", code: 10006, message: "no access" } };
    if (method === "CreateAccount") return { account: { id: 55, account: body.account } };
    return response;
  } });
  await page.setViewportSize({ width: 390, height: 844 });
  const dialog = await newAdminForm(page);
  await expect(dialog.getByLabel("分配角色")).toBeDisabled();
  await dialog.getByRole("button", { name: "重新加载" }).click();
  await openRoleDropdown(dialog);
  await dialog.getByText("运维管理员").click();
  await expect(dialog.getByLabel("授权原因")).toBeVisible();
  await openRoleDropdown(dialog);
  await dialog.getByText("暂不分配角色").click();
  await expect(dialog.getByLabel("授权原因")).toHaveCount(0);
  await dialog.getByRole("button", { name: "创建", exact: true }).click();
  await expect(dialog).toBeHidden();
  expect(calls.filter(r => r.method === "CreateAccount")).toHaveLength(1);
  expect(calls.some(r => r.method === "SetAccountRole")).toBe(false);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
});

test("new administrator retries only the failed grant and checks for an already applied role", async ({ page }) => {
  let writes = 0;
  const calls = await mock(page, { override(method, body, response) {
    if (method === "ListAccounts") return { accounts: [account] };
    if (method === "CreateAccount") return { account: { id: 91, account: body.account } };
    if (method === "SetAccountRole") {
      writes++;
      return { status: { source: "gateway", code: 10005, message: "unavailable" } };
    }
    if (method === "GetAccountRole") return writes === 1 ? {} : { role_id: "operator", version: 1 };
    return response;
  } });
  const dialog = await newAdminForm(page);
  await openRoleDropdown(dialog);
  await dialog.getByText("运维管理员").click();
  await dialog.getByLabel("授权原因").fill("临时值班");
  await dialog.getByRole("button", { name: "创建并授权" }).click();
  await expect(dialog.getByText(/账号已创建/)).toBeVisible();
  await expect(dialog.getByLabel("临时密码")).toHaveCount(0);
  await expect(dialog.getByLabel("授权原因")).toHaveValue("临时值班");
  await expect(dialog.locator(".role-select .el-select__placeholder:visible")).toContainText("运维管理员 · operator");
  const retry = dialog.getByRole("button", { name: "重试授权" });
  await retry.click();
  await expect.poll(() => writes).toBe(2);
  await retry.click();
  await expect(dialog).toBeHidden();
  expect(calls.filter(r => r.method === "CreateAccount")).toHaveLength(1);
  expect(calls.filter(r => r.method === "GetAccountRole").map(r => r.body.account_id)).toEqual([91, 91]);
  expect(writes).toBe(2);
});

test("new administrator never grants a role when creation is rejected", async ({ page }) => {
  const calls = await mock(page, { override(method, _body, response) {
    if (method === "CreateAccount") return { status: { source: "admin", code: 10005, message: "already exists" } };
    return response;
  } });
  const dialog = await newAdminForm(page);
  await openRoleDropdown(dialog);
  await dialog.getByText("运维管理员").click();
  await dialog.getByLabel("授权原因").fill("交接");
  await dialog.getByRole("button", { name: "创建并授权" }).click();
  await expect(dialog.getByText(/already exists/)).toBeVisible();
  await expect(dialog.getByLabel("账号")).toHaveValue("new_admin");
  expect(calls.some(r => r.method === "SetAccountRole")).toBe(false);
});

test("new administrator retry does not overwrite a concurrent role change", async ({ page }) => {
  const calls = await mock(page, { override(method, body, response) {
    if (method === "ListAccounts") return { accounts: [account] };
    if (method === "CreateAccount") return { account: { id: 90, account: body.account } };
    if (method === "SetAccountRole") return { status: { source: "permission", code: 10003, message: "conflict" } };
    if (method === "GetAccountRole") return { role_id: "support", version: 1 };
    return response;
  } });
  const dialog = await newAdminForm(page);
  await openRoleDropdown(dialog);
  await dialog.getByText("运维管理员").click();
  await dialog.getByLabel("授权原因").fill("临时值班");
  await dialog.getByRole("button", { name: "创建并授权" }).click();
  await dialog.getByRole("button", { name: "重试授权" }).click();
  await expect(dialog.getByText(/角色授权已变更/)).toBeVisible();
  expect(calls.filter(r => r.method === "CreateAccount")).toHaveLength(1);
  expect(calls.filter(r => r.method === "SetAccountRole")).toHaveLength(1);
});
