import { expect, test, type Page } from "@playwright/test";

const online = "d_" + "1".repeat(32), offline = "d_" + "2".repeat(32);
const device = { device_id: online, platform: "android", online: true, selectable: true };
const remote = { device_id: offline, platform: "ios", permission: true, fcm_available: true, selectable: true };
const user = { account: "air_user", profile: { name: "测试用户", id: 123 } };

async function open(page: Page, opts: { readOnly?: boolean; timeout?: boolean } = {}) {
  const sends: Record<string, string | number>[] = [];
  const lookups: string[] = [];
  let latest = {};
  await page.addInitScript(() => sessionStorage.setItem("airim.admin.session", "test-session"));
  await page.route("**/api/admin/*", async route => {
    const request = route.request();
    const method = request.url().split("/").pop();
    const body = request.postDataJSON();
    expect(request.headers().admin_session_id).toBe("test-session");
    expect(body.session_token).toBeUndefined();
    switch (method) {
      case "Me":
        return route.fulfill({ json: { account: { id: 7, account: "operator" } } });
      case "GetUser":
        expect(body.user_id).toBe(123);
        return route.fulfill({ json: { user } });
      case "ListUsers":
        expect(body).toEqual({ account: "air_user", limit: 1 });
        return route.fulfill({ json: { users: [user] } });
      case "ListPushTestDevices":
        expect(body.user_id).toBe(123);
        return route.fulfill({ json: {
          can_test: !opts.readOnly,
          devices: body.after_device_id ? [remote] : [
            device, { device_id: "d_" + "0".repeat(32), reason: "登录已过期" },
          ],
          next_after_device_id: body.after_device_id ? "" : online,
        } });
      case "SendPushTest":
        sends.push(body);
        latest = {
          user_id: body.user_id, device_id: body.device_id, request_id: body.request_id,
          test_id: "a".repeat(32), test_code: body.request_id.slice(0, 6).toUpperCase(),
          created_at_ms: 1800000000000, updated_at_ms: 1800000000001, expires_at_ms: 1800000120000,
          ...(body.device_id === online ? { channel: "MQTT", stage: "MQTT_SCHEDULED" } : {
            stage: "QUEUED", channel: "FCM", event_id: "sp-" + "e".repeat(64),
            location: { topic: "syspush.push.v1", partition: 2, offset: 4 },
          }),
        };
        if (opts.timeout) return route.abort("timedout");
        return route.fulfill({ json: { test: latest } });
      case "GetPushTest":
        lookups.push(body.request_id);
        expect(body).toEqual({ request_id: sends[0].request_id });
        return route.fulfill({ json: { test: {
          ...latest, ...(sends[0].device_id === online ? {} : lookups.length === 1 ? {
            stage: "RETRY", attempts: 1, last_error: { source: "syspush", code: 10001, message: "稍后重试" },
          } : { stage: "COMPLETED", attempts: 2, fcm_requests: 2, fcm_result: "accepted" }),
        } } });
      default:
        return route.fulfill({ status: 404, json: {} });
    }
  });
  await page.goto("/static/adminweb/#/syspush");
  await expect(page.getByRole("heading", { name: "系统推送测试" })).toBeVisible();
  return { sends, lookups };
}

async function search(page: Page) {
  await page.getByPlaceholder("输入完整账号").fill("air_user");
  await page.getByRole("button", { name: "查询", exact: true }).click();
  await expect(page.getByText("测试用户", { exact: true })).toBeVisible();
  await expect(page.getByRole("radio").first()).not.toBeChecked();
  await expect(page.getByRole("radio").nth(1)).toBeDisabled();
}

async function confirm(page: Page, channel: string) {
  await page.getByRole("button", { name: "发送测试通知" }).click();
  const dialog = page.getByRole("dialog");
  await expect(dialog).toContainText("AirIM 推送测试");
  await expect(dialog).toContainText(channel);
  const code = (await dialog.innerText()).match(/测试编号 ([A-F0-9]{6})，无需回复/)?.[1];
  expect(code).toHaveLength(6);
  const submit = dialog.getByRole("button", { name: "确认发送" });
  await expect(submit).toBeDisabled();
  await dialog.getByLabel("测试原因").fill("验证锁屏提醒");
  await submit.click();
  await expect(dialog).toBeHidden();
  return code;
}

test("one online device, fixed preview, new user clears selection and result", async ({ page }) => {
  const { sends } = await open(page);
  await search(page);
  await expect(page.getByRole("button", { name: "发送测试通知" })).toBeDisabled();
  await page.getByRole("radio").first().check();
  const code = await confirm(page, "MQTT");
  await expect(page.getByText("MQTT 已调度")).toBeVisible();
  expect(sends).toEqual([{
    user_id: 123, device_id: online, reason: "验证锁屏提醒", request_id: expect.stringMatching(/^[a-f0-9]{32}$/),
  }]);
  expect(String(sends[0].request_id).slice(0, 6).toUpperCase()).toBe(code);
  await expect(page.getByRole("button", { name: "复制测试编号" })).toBeVisible();
  await expect(page.getByText("FCM 请求")).toHaveCount(0);
  await page.getByPlaceholder("输入完整账号").fill("new_account");
  await expect(page.getByRole("radio")).toHaveCount(0);
  await expect(page.getByText("MQTT 已调度")).toHaveCount(0);
  await expect(page.getByRole("textbox", { name: "请求 ID" })).toHaveValue("");
});

test("offline device on next page, read-only status refresh, mobile layout", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  const { sends, lookups } = await open(page);
  await page.getByRole("search").getByText("完整账号", { exact: true }).click();
  await page.getByRole("option", { name: "用户 ID" }).click();
  await page.getByPlaceholder("输入用户 ID").fill("123");
  await page.getByRole("button", { name: "查询", exact: true }).click();
  await page.getByRole("button", { name: "加载更多设备" }).click();
  await page.getByRole("radio", { name: /iOS/ }).check();
  await confirm(page, "FCM 兜底");
  expect(sends[0].device_id).toBe(offline);
  await expect(page.getByText("推送已入队")).toBeVisible();
  await expect(page.getByText("FCM 请求")).toHaveCount(0);
  const query = page.getByRole("button", { name: "查询结果" });
  await query.click();
  await expect(page.getByText("MQ 重试中")).toBeVisible();
  await expect(page.getByText("稍后重试（syspush / 10001）")).toBeVisible();
  await query.click();
  await expect(page.getByText("消费完成", { exact: true })).toBeVisible();
  await expect(page.getByText("2 次 · 最近一次已受理")).toBeVisible();
  expect(sends).toHaveLength(1);
  expect(lookups).toHaveLength(2);
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
});

test("timed out send retains only request ID across reload and never auto-resends", async ({ page }) => {
  const { sends, lookups } = await open(page, { timeout: true });
  await search(page);
  await page.getByRole("radio").first().check();
  await confirm(page, "MQTT");
  await expect(page.getByText(/提交结果未知/)).toBeVisible();
  await page.reload();
  await expect(page.getByRole("textbox", { name: "请求 ID" })).toHaveValue(String(sends[0].request_id));
  expect(lookups).toHaveLength(0);
  await page.getByRole("button", { name: "查询结果" }).click();
  await expect(page.getByText("MQTT 已调度")).toBeVisible();
  expect(sends).toHaveLength(1);
});

test("read permission does not allow sending", async ({ page }) => {
  const { sends } = await open(page, { readOnly: true });
  await search(page);
  await expect(page.getByText(/仅能查看设备/)).toBeVisible();
  await expect(page.getByRole("button", { name: "发送测试通知" })).toHaveCount(0);
  expect(sends).toHaveLength(0);
});
