import store from "./store";
export async function api(method, input = {}, anonymous = false) {
  const token = anonymous ? "" : store.state.token;
  let response;
  try {
    response = await fetch(`/api/admin/${method}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(token ? { ...input, session_token: token } : input),
      cache: "no-store",
      signal: AbortSignal.timeout(15000),
    });
  } catch (e) {
    throw new Error(
      e.name === "TimeoutError" ? "请求超时，请稍后重试" : "无法连接管理网关",
    );
  }
  const result = await response.json().catch(() => null);
  if (!response.ok || !result)
    throw new Error(
      `${result?.error || `HTTP ${response.status}`}${response.headers.get("X-Request-ID") ? ` · 请求 ${response.headers.get("X-Request-ID")}` : ""}`,
    );
  if (result.status?.code) {
    const { source, code, message } = result.status;
    if (source === "admin" && code === 10001 && token === store.state.token)
      store.commit("session");
    const error = new Error(
      source === "permission" && code === 10006
        ? "当前账号没有执行该操作的权限"
        : `${message || "操作失败"}（${source} / ${code}）`,
    );
    Object.assign(error, { source, code });
    throw error;
  }
  if (token && token !== store.state.token)
    throw new Error("会话已变更，请重新操作");
  return result;
}
