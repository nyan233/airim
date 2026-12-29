import type { Responses } from "./types";

export function asError(value: unknown): Error & { source?: string; code?: number; httpStatus?: number } {
  return value instanceof Error ? value : new Error(String(value));
}

import { state, setSession } from "./store";
export async function api<M extends keyof Responses>(method: M, input: object = {}, anonymous = false): Promise<Responses[M]> {
  const token = anonymous ? "" : state.token;
  let response;
  try {
    response = await fetch(`/api/admin/${method}`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        ...(token ? { ADMIN_SESSION_ID: token } : {}),
      },
      body: JSON.stringify(
        Object.fromEntries(Object.entries(input).filter(([key]) => key !== "session_token")),
      ),
      cache: "no-store",
      signal: AbortSignal.timeout(15000),
    });
  } catch (e) {
    throw new Error(
      e instanceof Error && e.name === "TimeoutError" ? "请求超时，请稍后重试" : "无法连接业务网关",
    );
  }
  const result = await response.json().catch(() => null);
  const httpStatus = response.status;
  const requestId = response.headers.get("X-Request-ID");
  const retryAfter = response.headers.get("Retry-After");
  const requestSuffix = !response.ok && requestId ? ` · 请求 ${requestId}` : "";
  if (result?.status?.code) {
    const { source, code, message } = result.status;
    if (
      ((httpStatus === 200 && source === "admin" && code === 10001) ||
        (httpStatus === 401 && source === "gateway" && code === 10007)) &&
      token === state.token
    )
      setSession();
    let detail = `${message || "操作失败"}（${source} / ${code}）`;
    if (source === "gateway" && code === 10007 && httpStatus === 401)
      detail = "管理员会话已过期，请重新登录";
    else if (source === "gateway" && code === 10004 && httpStatus === 429)
      detail = /^[1-9][0-9]*$/.test(retryAfter || "")
        ? `请求过于频繁，请等待 ${retryAfter} 秒后重试`
        : "请求过于频繁，请稍后重试";
    else if (source === "gateway" && code === 10005 && httpStatus === 503)
      detail = "业务网关暂不可用，请稍后重试";
    else if (source === "permission" && code === 10006)
      detail = "当前账号没有执行该操作的权限";
    else if (source === "call" && method === "ManageCallRelay" && code === 10004)
      detail = "中继策略已被其他管理员更新，请重新读取后再修改";
    else if (source === "call" && method === "ManageCallRelay" && code === 10000)
      detail = "请检查中继配额、带宽和凭据有效期";
    else if (source === "admin" && method === "SendPushTest" && code === 10007)
      detail = "测试过于频繁，每位管理员每秒一次，同一设备每 5 秒一次";
    else if (source === "admin" && method === "SendPushTest" && code === 10004)
      detail = "此请求 ID 已用于其他测试，请核对原记录";
    else if (source === "admin" && method === "GetPushTest" && code === 10003)
      detail = "未找到当前管理员的测试记录，请稍后查询或核对请求 ID";
    else if (source === "admin" && code === 10006 && ["ListRequestTraces", "QueryRequestTrace", "QueryLogs"].includes(method))
      detail = "日志服务未配置，请检查 admin 的 VictoriaLogs 连接设置";
    throw Object.assign(new Error(detail + requestSuffix), {
      source,
      code,
      httpStatus,
      requestId,
      retryAfter,
    });
  }
  if (!response.ok || !result)
    throw Object.assign(
      new Error((result?.error || `HTTP ${httpStatus}`) + requestSuffix),
      { httpStatus, requestId, retryAfter },
    );
  if (token && token !== state.token)
    throw new Error("会话已变更，请重新操作");
  return result;
}
