import http from "node:http";
import { createCipheriv, createDecipheriv, randomBytes } from "node:crypto";
import { readFileSync } from "node:fs";

const lifetime = 3600;
const prefix = "/grafana/";
const aad = Buffer.from("airim/grafana/v1");

// A sealed cookie works across adminweb replicas. It carries no permissions.
// Only this provider can reopen it, and only for GetMonitorAccess.
function seal(key, token) {
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", key, iv);
  cipher.setAAD(aad);
  const data = cipher.update(JSON.stringify([Date.now() + lifetime * 1000, token]));
  return Buffer.concat([iv, data, cipher.final(), cipher.getAuthTag()]).toString("base64url");
}

function unseal(key, value) {
  try {
    const data = Buffer.from(value, "base64url");
    if (value !== data.toString("base64url")) return "";
    const cipher = createDecipheriv("aes-256-gcm", key, data.subarray(0, 12));
    cipher.setAAD(aad);
    cipher.setAuthTag(data.subarray(-16));
    const body = Buffer.concat([cipher.update(data.subarray(12, -16)), cipher.final()]);
    const [expires, token] = JSON.parse(body.toString());
    if (expires > Date.now()) return token;
  } catch { /* Invalid, rotated or missing cookie. */ }
  return "";
}

function checkAccess(connection, token, peer) {
  return new Promise((resolve, reject) => {
    const request = connection().request({
      ":method": "POST", ":path": "/api/admin/GetMonitorAccess",
      "content-type": "application/json", admin_session_id: token, "x-forwarded-for": peer,
    });
    let code, body = "";
    request.setTimeout(8000, () => request.destroy(new Error("gateway timeout")));
    request.on("error", reject);
    request.on("response", headers => { code = headers[":status"]; });
    request.setEncoding("utf8");
    request.on("data", data => {
      body += data;
      if (body.length > 8192) request.destroy(new Error("invalid response"));
    });
    request.on("end", () => {
      try {
        const identity = JSON.parse(body);
        const status = identity.status;
        if (code === 200 && !status?.code && /^airim-admin-[1-9]\d*$/.test(identity.login)
            && ["Viewer", "Editor", "Admin"].includes(identity.role)) {
          return resolve({ identity });
        }
        const unauthenticated = code === 401 || (status?.source === "admin" && status.code === 10001);
        const denied = (status?.source === "permission" && status.code === 10006) ||
          (status?.source === "admin" && [10002, 10005].includes(status.code));
        resolve({ code: unauthenticated ? 401 : denied ? 403 : code === 429 ? 429 : 503 });
      } catch (error) { reject(error); }
    });
    request.end("{}");
  });
}

function fail(res, status) {
  const message = {
    401: "监控会话已失效，请从管理台重新打开看板。",
    403: "没有监控访问权限，请联系管理员。",
    429: "监控请求过于频繁，请稍后重试。",
    502: "Grafana 暂时不可用，请稍后重试。",
    503: "无法验证管理会话，请稍后重试。",
  }[status];
  res.writeHead(status, { "Content-Type": "text/plain; charset=utf-8" });
  res.end(message);
}

function forward(req, res, upstream, origin, identity) {
  // Never copy client credentials, forwarded IP, organization or identity headers.
  const headers = {
    host: origin.host, "x-forwarded-proto": origin.protocol.slice(0, -1),
    "x-webauth-user": identity.login, "x-webauth-role": identity.role,
  };
  for (const name of ["accept", "accept-encoding", "content-type", "content-length", "origin", "user-agent"]) {
    if (req.headers[name]) headers[name] = req.headers[name];
  }
  const request = http.request(upstream, { method: req.method, path: req.url, headers }, response => {
    const outgoing = {};
    for (const name of ["content-type", "content-encoding", "content-length", "content-disposition",
      "location", "x-frame-options", "content-security-policy", "vary", "retry-after"]) {
      if (response.headers[name]) outgoing[name] = response.headers[name];
    }
    res.writeHead(response.statusCode, outgoing);
    response.on("error", () => res.destroy());
    response.pipe(res);
  });
  request.on("error", () => res.headersSent ? res.destroy() : fail(res, 502));
  request.setTimeout(60000, () => request.destroy(new Error("Grafana timeout")));
  res.on("close", () => request.destroy());
  req.on("error", () => request.destroy());
  req.pipe(request);
}

export function createMonitor(connection, { url, publicURL, keyFile }, lan) {
  const upstream = new URL(url);
  const origin = new URL(publicURL);
  if (upstream.protocol !== "http:" || upstream.pathname !== "/" || upstream.search || upstream.hash ||
      upstream.username || upstream.password || !["https:", "http:"].includes(origin.protocol) ||
      origin.pathname !== prefix || origin.search || origin.hash || origin.username || origin.password)
    throw new Error("Expected internal Grafana HTTP origin and public /grafana/ URL");
  const secure = origin.protocol === "https:";
  if (!secure && !["localhost", "127.0.0.1", "[::1]"].includes(origin.hostname) && !lan?.check(origin.hostname))
    throw new Error("Grafana requires HTTPS outside localhost or the configured development LAN");
  const key = keyFile ? readFileSync(keyFile, "utf8").trim() : randomBytes(32).toString("hex");
  if (!/^[\da-f]{64}$/i.test(key)) throw new Error("Monitor key must be 32 bytes in hex");
  const secret = Buffer.from(key, "hex");
  const name = secure ? "__Secure-airim_monitor" : "airim_monitor";
  const cookie = (value, age) => name + "=" + value + "; Path=" + prefix +
    "; HttpOnly; SameSite=Strict; Max-Age=" + age + (secure ? "; Secure" : "");
  return async (req, res) => {
    res.setHeader("Cache-Control", "no-store");
    const start = req.url === prefix + "session";
    const unsafe = !["GET", "HEAD"].includes(req.method);
    if ((start && req.method !== "POST") || req.headers.host !== origin.host ||
        ((unsafe || req.headers.origin) && req.headers.origin !== origin.origin)
        || req.headers["sec-fetch-site"] === "cross-site") return fail(res, 403);
    const part = req.headers.cookie?.split(/;\s*/).find(item => item.startsWith(name + "="));
    const token = start ? req.headers.admin_session_id : unseal(secret, part?.slice(name.length + 1));
    if (!token) return fail(res, 401);
    try {
      const { identity, code } = await checkAccess(connection, token, req.socket.remoteAddress);
      if (!identity) {
        if (code === 401 || code === 403) res.setHeader("Set-Cookie", cookie("", 0));
        return fail(res, code);
      }
      if (start) {
        res.setHeader("Set-Cookie", cookie(seal(secret, token), lifetime));
        res.writeHead(204).end();
        return;
      }
      forward(req, res, upstream, origin, identity);
    } catch { fail(res, 503); }
  };
}
