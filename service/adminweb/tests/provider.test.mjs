import test from "node:test";
import assert from "node:assert/strict";
import http2 from "node:http2";
import { createProvider } from "../server.mjs";
const listen = (server) => new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
const close = (server) => new Promise(resolve => server.close(resolve));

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
