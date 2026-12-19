import test from "node:test";
import assert from "node:assert/strict";
import http2 from "node:http2";
import http from "node:http";
import { createProvider } from "../server.mjs";
const listen = (server) => new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
const close = (server) => new Promise(resolve => server.close(resolve));

test("plain HTTP is opt-in for a single private LAN and checks the socket peer", async () => {
  const lanCIDR = "192.168.5.0/24";
  const host = "192.168.5.80:8082";
  const grafana = { url: "http://grafana:3000", publicURL: `http://${host}/grafana/` };
  assert.throws(() => createProvider({ grafana }), /requires HTTPS/);
  for (const invalid of ["0.0.0.0/0", "10.0.0.0/7", "172.32.0.0/16", "192.168.0.0/15", "192.168.5.0", "192.168.5.0/33"]) {
    assert.throws(() => createProvider({ lanCIDR: invalid }), /private IPv4 subnet/);
  }
  for (const other of ["192.168.6.80", "example.org", "203.0.113.1"]) {
    assert.throws(() => createProvider({ lanCIDR, grafana: { ...grafana, publicURL: `http://${other}/grafana/` } }), /requires HTTPS/);
  }
  const provider = createProvider({ lanCIDR, grafana });
  let peer = "192.168.5.82";
  provider.on("connection", socket => Object.defineProperty(socket, "remoteAddress", { get: () => peer }));
  await listen(provider);
  const request = (path, headers = {}) => new Promise((resolve, reject) => {
    http.get({ hostname: "127.0.0.1", port: provider.address().port, path, headers: { host, ...headers } }, res => {
      res.resume();
      resolve(res.statusCode);
    }).on("error", reject);
  });
  try {
    assert.equal(await request("/admin/"), 200);
    peer = "::ffff:192.168.5.83";
    assert.equal(await request("/grafana/api/user"), 401);
    assert.equal(await request("/grafana/api/user", { origin: "http://other.test" }), 403);
    assert.equal(await request("/grafana/api/user", { host: "other.test" }), 403);
    peer = "192.168.6.82";
    for (const path of ["/admin/", "/api/admin/Login", "/grafana/api/user"]) {
      assert.equal(await request(path, { "x-forwarded-for": "192.168.5.83" }), 403);
    }
  } finally { await close(provider); }
});

test("monitor cookies stay scoped, check live permissions and never pass credentials or spoofed roles", async () => {
  const gateway = http2.createServer();
  let role = "Viewer", decision = null, forwarded, calls = 0;
  gateway.on("stream", (stream, headers) => {
    assert.equal(headers[":path"], "/api/admin/GetMonitorAccess");
    assert.equal(headers.admin_session_id, "adm-test");
    stream.respond({ ":status": 200 });
    stream.end(JSON.stringify(decision || {login: "airim-admin-7", role}));
  });
  const grafana = http.createServer((req, res) => {
    calls++;
    forwarded = req.headers;
    res.setHeader("Set-Cookie", "grafana_session=unexpected");
    res.end(req.url);
  });
  await listen(gateway);
  await listen(grafana);
  const origin = "https://admin.example.test";
  const provider = createProvider({
    gateway: `http://127.0.0.1:${gateway.address().port}`,
    grafana: {url: `http://127.0.0.1:${grafana.address().port}`, publicURL: origin + "/grafana/"},
  });
  await listen(provider);
  const request = (path, headers = {}, method = "GET") => new Promise((resolve, reject) => {
    const req = http.request({ hostname: "127.0.0.1", port: provider.address().port, path, method,
      headers: { host: "admin.example.test", origin, ...headers } }, res => {
      let body = "";
      res.on("data", chunk => { body += chunk; });
      res.on("end", () => resolve({ code: res.statusCode, cookie: res.headers["set-cookie"]?.[0], body }));
    });
    req.on("error", reject);
    req.end();
  });
  try {
    const page = await request("/admin/");
    assert.match(page.body, /airim-monitor/);
    assert.equal((await request("/grafana/api/user", {"x-webauth-user":"admin"})).code, 401);
    assert.equal((await request("/grafana/session", { origin: "https://other.test", ADMIN_SESSION_ID:"adm-test" }, "POST")).code, 403);
    const start = await request("/grafana/session", {ADMIN_SESSION_ID:"adm-test"}, "POST");
    assert.equal(start.code, 204);
    assert.match(start.cookie, /Path=\/grafana\/; HttpOnly; SameSite=Strict; Max-Age=3600; Secure/);
    assert.doesNotMatch(start.cookie, /adm-test/);
    const cookie = start.cookie.split(";")[0];
    assert.equal((await request("/grafana/", {cookie: cookie + "x"})).code, 401);
    const response = await request("/grafana/d/airim-rpc/airim?var-service=message", {
      cookie, "x-webauth-user":"admin", "x-webauth-role":"Admin", authorization:"spoof", ADMIN_SESSION_ID:"other",
    });
    assert.equal(response.body, "/grafana/d/airim-rpc/airim?var-service=message");
    assert.equal(response.cookie, undefined);
    assert.equal(forwarded["x-webauth-user"], "airim-admin-7");
    assert.equal(forwarded["x-webauth-role"], "Viewer");
    for (const field of ["cookie", "admin_session_id", "authorization"]) assert.equal(forwarded[field], undefined);
    role = "Editor";
    assert.equal((await request("/grafana/api/ds/query", {cookie}, "POST")).code, 200);
    assert.equal(forwarded["x-webauth-role"], "Editor");
    decision = {status: {source:"permission", code:10006}};
    assert.equal((await request("/grafana/api/user", {cookie})).code, 403);
    decision = {status: {source:"admin", code:10001}};
    assert.equal((await request("/grafana/api/user", {cookie})).code, 401);
    assert.equal(calls, 2);
  } finally {
    await close(provider); await close(grafana); await close(gateway);
  }
});

test("provider serves pages and forwards separate session headers through HTTP/2 gateway", async () => {
  const gateway = http2.createServer();
  let received;
  gateway.on("stream", (stream, headers) => {
    let body = "";
    stream.on("data", chunk => { body += chunk; });
    stream.on("end", () => {
      received = { headers, body };
      stream.respond({ ":status": 429, "content-type": "application/json", "retry-after": "3", "x-request-id": "gateway-request" });
      stream.end('{"status":{"source":"gateway","code":10004}}');
    });
  });
  await listen(gateway);
  const provider = createProvider({ gateway: `http://127.0.0.1:${gateway.address().port}` });
  await listen(provider);
  const origin = `http://127.0.0.1:${provider.address().port}`;
  try {
    const page = await fetch(origin + "/admin/");
    assert.equal(page.status, 200);
    assert.match(await page.text(), /airim/);
    assert.match(page.headers.get("content-security-policy"), /connect-src 'self'/);
    assert.equal((await fetch(origin + "/admin/server.mjs")).status, 404);
    const response = await fetch(origin + "/api/admin/Me", {
      method: "POST", headers: { ADMIN_SESSION_ID: "adm-test", IM_SESSION_ID: "im-test", "x-forwarded-for": "spoofed" }, body: "{}",
    });
    assert.equal(response.status, 429);
    assert.equal(response.headers.get("retry-after"), "3");
    assert.equal(response.headers.get("x-request-id"), "gateway-request");
    await response.json();
    assert.equal(received.headers[":path"], "/api/admin/Me");
    assert.equal(received.headers.admin_session_id, "adm-test");
    assert.equal(received.headers.im_session_id, "im-test");
    assert.notEqual(received.headers["x-forwarded-for"], "spoofed");
    assert.equal(received.body, "{}");
  } finally { await close(provider); await close(gateway); }
});

test("provider reports unavailable gateway without returning an HTML page", async () => {
  const gateway = http2.createServer(); await listen(gateway);
  const port = gateway.address().port; await close(gateway);
  const provider = createProvider({ gateway: `http://127.0.0.1:${port}` }); await listen(provider);
  try {
    const response = await fetch(`http://127.0.0.1:${provider.address().port}/api/admin/Login`, { method: "POST", body: "{}" });
    assert.equal(response.status, 502); assert.match((await response.json()).error, /业务网关/);
  } finally { await close(provider); }
});
