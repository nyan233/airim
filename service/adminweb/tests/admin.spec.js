import { test, expect } from "@playwright/test";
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
async function mock(page, options = {}) {
  const requests = [];
  await page.route("**/api/admin/*", async (route) => {
    const method = route.request().url().split("/").pop(),
      body = route.request().postDataJSON();
    const headers = route.request().headers();
    expect(body.session_token).toBeUndefined();
    expect(headers.im_session_id).toBeUndefined();
    requests.push({ method, body, headers });
    let response = {};
    const responses = {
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
      QueryRequestLogs: {
        calls: [{ call_id: "c1", service: "user" }],
        entries: [{ fields: { message: "request complete" } }],
      },
      GetServiceConfig: { exists: true, version: 7, json: '{"enabled":true}' },
      PutServiceConfig: { version: 8 },
    };
    response = responses[method] || {};
    if (options.override) response = await options.override(method, body, response);
    await route.fulfill({ json: response, ...options.http?.(method, body) });
  });
  return requests;
}
async function login(page) {
  await page.goto("/admin/");
  await page.getByPlaceholder("输入管理员账号").fill("root");
  await page
    .getByPlaceholder("输入密码", { exact: true })
    .fill("a-test-password");
  await page.getByRole("button", { name: /登录工作台/ }).click();
  await expect(
    page.getByRole("heading", { name: "工作台", exact: true }),
  ).toBeVisible();
}
test("monitor links use scoped sessions and preserve node filters on desktop and mobile", async ({ page }) => {
  await mock(page);
  await page.route("**/admin/", async route => {
    const response = await route.fetch();
    const html = (await response.text()).replace("</head>", '<meta name="airim-monitor" content="enabled"></head>');
    await route.fulfill({ response, body: html });
  });
  let denied = false;
  await page.context().route("**/grafana/**", async route => {
    if (route.request().url().endsWith("/session")) {
      expect(route.request().headers().admin_session_id).toBe("test-session");
      return route.fulfill({status: denied ? 403 : 204});
    }
    expect(route.request().headers().admin_session_id).toBeUndefined();
    return route.fulfill({ contentType: "text/html", body: "<h1>Grafana</h1>" });
  });
  await login(page);
  await page.getByText("监控中心", {exact: true}).click();
  await expect(page.locator(".board")).toHaveCount(12);
  await page.screenshot({path: "test-results/monitor.png", fullPage: true});
  for (const width of [1440, 390]) {
    await page.setViewportSize({width, height: width === 390 ? 844 : 1000});
    await expect.poll(() => page.evaluate(() => document.body.scrollWidth - innerWidth)).toBeLessThanOrEqual(0);
    const link = page.getByRole("button", {name: width === 390 ? "文件存储" : "PostgreSQL"});
    const target = page.context().waitForEvent("page");
    await link.click();
    const tab = await target;
    await tab.waitForURL(width === 390 ? "**/grafana/d/airim-storage/**" : "**/grafana/d/airim-postgres/**");
    expect(await tab.evaluate(() => sessionStorage.getItem("airim.admin.session"))).toBeNull();
    await tab.close();
  }
  await page.screenshot({path:"test-results/monitor-mobile.png", fullPage:true});
  await page.goto("/admin/#/services");
  await page.getByRole("button", {name: /发现节点/}).first().click();
  const node = page.getByRole("button", {name:"历史监控"});
  const target = page.context().waitForEvent("page");
  await node.click();
  const tab = await target;
  await tab.waitForURL("**/grafana/d/airim-rpc/**");
  expect(tab.url()).toContain("var-service=user&var-instance=node-01");
  await tab.close();
  denied = true;
  await node.click();
  await expect(page.getByText(/没有监控访问权限/)).toBeVisible();
  await expect(page.getByText("node-01", {exact:true})).toBeVisible();
});

test("login, navigation, cursor pagination and user mutation", async ({
  page,
}) => {
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  const requests = await mock(page);
  await login(page);
  await expect(page.locator(".metric-number").nth(1)).toHaveText("42");
  await page.screenshot({ path: "test-results/dashboard.png", fullPage: true });
  await page
    .locator(".sidebar-container")
    .getByText("IM 用户", { exact: true })
    .click();
  await expect(page.getByText("Alice", { exact: true })).toBeVisible();
  await page.getByRole("button", { name: "下一页" }).click();
  await expect
    .poll(
      () =>
        requests.filter((r) => r.method === "ListUsers").at(-1).body.after_id,
    )
    .toBe(101);
  await page.getByRole("button", { name: /编辑/ }).click();
  const dialog = page.getByRole("dialog");
  await dialog.locator("input").first().fill("Alice New");
  await dialog.locator("textarea").fill("更新昵称");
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
  await page.goto("/admin/");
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
    override: (m, b, r) =>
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
    ["logs", "请求日志"],
    ["config", "服务配置"],
  ]) {
    await page.goto("/admin/#/" + id);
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
    requests.find((r) => r.method === "PutServiceConfig").body.expected_version,
  ).toBe(7);
  await page.goto("/admin/#/services");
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
    override: (m, b, r) =>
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
  await expect(
    page.locator(".sidebar-container").getByText("服务配置"),
  ).toHaveCount(0);
  await page
    .locator(".sidebar-container")
    .getByText("IM 用户", { exact: true })
    .click();
  await expect(page.locator(".sidebar-container")).not.toHaveClass(
    /mobile-open/,
  );
  await page.goto("/admin/#/config");
  await expect(page.getByText("此页面仅根管理员可访问")).toBeVisible();
  expired = true;
  await page.goto("/admin/#/users");
  await expect(page.getByRole("heading", { name: "欢迎回来" })).toBeVisible();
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
  const invitations = [];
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
  await page.locator(".sidebar-container").getByText("邀请码").click();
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
    requests.find(({ method }) => method === "GenerateInvitationCodes").body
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
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)
      .body.after_code
  ).toBe(used.code);
  await page.getByRole("button", { name: "上一页" }).click();
  await expect(table.getByText(used.code)).toBeVisible();
  await table.getByRole("button", { name: "复制邀请码 " + used.code }).click();
  await expect
    .poll(() => page.evaluate(() => navigator.clipboard.readText()))
    .toBe(used.code);

  await page.getByPlaceholder("全部状态").click();
  await page
    .locator(".el-select-dropdown")
    .getByText("已使用", { exact: true })
    .click();
  await page.getByRole("button", { name: "查询" }).click();
  await expect(page.getByRole("button", { name: "下一页" })).toBeDisabled();
  expect(
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)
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
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)
      .body
  ).toMatchObject({
    code: availableCode,
    after_code: "",
  });
  await table.getByRole("button", { name: "禁用", exact: true }).click();
  await expect(dialog.getByText(availableCode, { exact: false })).toBeVisible();
  await dialog.locator("textarea").fill("邀请已撤回");
  await dialog.getByRole("button", { name: "确认禁用" }).click();
  expect(
    requests.find(({ method }) => method === "DisableInvitationCode").body
  ).toMatchObject({
    code: availableCode,
    reason: "邀请已撤回",
  });
  await expect(table.getByText("已禁用", { exact: true })).toBeVisible();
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
    override(method, body, response) {
      if (method === "ListInvitationCodes")
        return denyRead ? denied : { invitations: [] };
      if (method === "GenerateInvitationCodes") return denied;
      return response;
    },
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page);
  await page.getByRole("button", { name: "切换导航" }).click();
  await page.locator(".sidebar-container").getByText("邀请码").click();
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

function results(columns, values, truncated = false) {
  return {
    database: "database", columns, truncated,
    rows: values.map(row => ({
      cells: row.map(value => value === null ? { is_null: true } : { value }),
    })),
  };
}

function catalogResponse(method, body, response) {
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

async function editSQL(page, sql) {
  const editor = page.getByRole("textbox", { name: "SQL 语句" });
  await editor.click();
  await editor.press("ControlOrMeta+a");
  await page.keyboard.insertText(sql);
  return editor;
}

test("SQL catalog, completion, preview and positional results", async ({ page }) => {
  const errors = [];
  page.on("pageerror", e => errors.push(e.message));
  const requests = await mock(page, { override: catalogResponse });
  await login(page);
  await page.locator(".sidebar-container").getByText("SQL 控制台").click();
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
  await page.locator(".sidebar-container").getByText("SQL 控制台").click();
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
  let finishColumns, finishQuery;
  const slowColumns = new Promise(resolve => { finishColumns = resolve; });
  const slowQuery = new Promise(resolve => { finishQuery = resolve; });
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
  await page.locator(".sidebar-container").getByText("SQL 控制台").click();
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
  await page.goto("/admin/#/sql");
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
  await page.locator(".sidebar-container").getByText("SQL 控制台").click();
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
  await page.locator(".sidebar-container").getByText("接口限流").click();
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
    requests.filter((r) => r.method === "ListGatewayRoutes").at(-1).body,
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
    requests.filter((r) => r.method === "UpdateGatewayRateLimit").at(-1).body,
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
    requests.find((r) => r.method === "ResetGatewayRateLimit").body,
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
    override(method, body, response) {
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
    http(method) {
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
  await page.locator(".sidebar-container").getByText("邀请码").click();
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
    requests.filter(({ method }) => method === "ListInvitationCodes").at(-1)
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
    requests.filter(({ method }) => method === "Me").at(-1).headers.admin_session_id,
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
  await page.goto("/admin/#/storage");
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
  expect(saved.body.version).toBe(2);
  expect(JSON.parse(saved.body.json)).toEqual({routes:{im:"im-cloud",admin:"admin-local"},targets:{}});
  await page.setViewportSize({width:390,height:844});
  await page.getByRole("button", { name: /新增目标/ }).click();
  await expect(page.locator("#target-secret_key")).toHaveAttribute("type","password");
  expect(await page.evaluate(() => document.body.scrollWidth <= window.innerWidth)).toBeTruthy();
});

test("cronjob preview, paused manual run, lost response and execution record", async ({
  page,
}, testInfo) => {
  const errors = [];
  page.on("pageerror", (err) => errors.push(err.message));
  const types = [
    {
      job_type: "cronjob.probe",
      description: "执行器连通性检查",
      max_executors: 16,
      example_params: "{}",
    },
  ];
  let job, run;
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
  await page.getByText("定时任务", { exact: true }).click();
  const button = (name) => page.getByRole("button", { name, exact: true });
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
    calls.find((r) => r.body.request?.action === "runs").body.request.job_key,
  ).toBe(job.job_key);
  expect(errors).toEqual([]);
});

test("cronjob read-only operators can see history but cannot modify or run", async ({
  page,
}) => {
  await mock(page, {
    override(method, body, fallback) {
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
  await page.goto("/admin/#/cronjobs");
  await expect(
    page.getByRole("button", { name: "查看", exact: true }),
  ).toBeVisible();
  await expect(
    page.getByRole("button", { name: /运行一次|归档|编辑|新建任务/ }),
  ).toHaveCount(0);
  await page.getByRole("button", { name: "记录", exact: true }).click();
  await expect(page.getByText("暂无数据")).toBeVisible();
});
