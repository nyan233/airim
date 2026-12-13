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
    requests.push({ method, body });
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
    if (options.override) response = options.override(method, body, response);
    await route.fulfill({ json: response });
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
    session_token: "test-session",
  });

  await page.getByRole("button", { name: "全部复制" }).click();
  await expect
    .poll(() => page.evaluate(() => navigator.clipboard.readText()))
    .toBe([availableCode, secondCode].join("\n"));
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
