import test from "node:test";
import assert from "node:assert/strict";
import { createServer as createTCPServer } from "node:net";
import { createServer } from "vite";
import config from "../vite.config.ts";

test("unreachable management gateway returns an actionable JSON 502", async () => {
  const reserved = createTCPServer();
  await new Promise<void>((resolve) => reserved.listen(0, "127.0.0.1", resolve));
  const address = reserved.address();
  assert(address && typeof address !== "string");
  const unavailablePort = address.port;
  await new Promise<void>((resolve) => reserved.close(() => resolve()));
  const server = await createServer({
    ...config,
    configFile: false,
    logLevel: "silent",
    server: {
      ...config.server,
      host: "127.0.0.1",
      port: 0,
      proxy: {
        "/api": {
          ...config.server.proxy["/api"],
          target: `http://127.0.0.1:${unavailablePort}`,
        },
      },
    },
  });
  try {
    await server.listen();
    const bound = server.httpServer?.address();
    assert(bound && typeof bound !== "string");
    const port = bound.port;
    const response = await fetch(`http://127.0.0.1:${port}/api/admin/Login`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: "{}",
      signal: AbortSignal.timeout(5000),
    });
    assert.equal(response.status, 502);
    assert.match(response.headers.get("content-type") || "", /application\/json/);
    assert.match((await response.json()).error, /业务网关.*ADMIN_API_URL/);
  } finally {
    await server.close();
  }
});
