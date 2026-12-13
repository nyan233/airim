import http from "node:http";
import http2 from "node:http2";
import { readFile, stat } from "node:fs/promises";
import { resolve, extname, sep } from "node:path";
import { pathToFileURL } from "node:url";

// This provider serves the UI and forwards HTTP only to the common gateway.
// It has no service discovery, RPC credentials, or admin authorization logic.
export function createProvider({ directory = "dist", gateway = "http://127.0.0.1:8080" } = {}) {
  const root = resolve(directory);
  const upstreamURL = new URL(gateway);
  if (!["http:", "https:"].includes(upstreamURL.protocol) || upstreamURL.username || upstreamURL.password || upstreamURL.pathname !== "/" || upstreamURL.search || upstreamURL.hash)
    throw new Error("ADMIN_API_URL must be an HTTP(S) gateway origin");
  let session;
  const sessions = new Set();
  function connection() {
    if (!session || session.closed || session.destroyed) {
      session = http2.connect(upstreamURL);
      const current = session;
      sessions.add(current);
      current.on("error", () => {});
      current.on("close", () => sessions.delete(current));
      current.on("goaway", () => { current.close(); });
    }
    return session;
  }
  const types = { ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8", ".woff": "font/woff", ".woff2": "font/woff2", ".ttf": "font/ttf", ".svg": "image/svg+xml", ".png": "image/png", ".ico": "image/x-icon" };
  const server = http.createServer(async (req, res) => {
    res.setHeader("X-Content-Type-Options", "nosniff");
    if (req.url.startsWith("/api/")) {
      if (req.method !== "POST") { res.writeHead(405, { Allow: "POST" }); res.end(); return; }
      const headers = { ":method": "POST", ":path": req.url, "content-type": "application/json" };
      // Discard client forwarding headers; the gateway must explicitly trust this provider.
      headers["x-forwarded-for"] = req.socket.remoteAddress;
      for (const name of ["admin_session_id", "im_session_id", "x-request-id"]) {
        if (req.headers[name]) headers[name] = req.headers[name];
      }
      let upstream;
      const fail = () => {
        if (!res.headersSent) {
          res.writeHead(502, { "Content-Type": "application/json" });
          res.end(JSON.stringify({ error: "无法连接业务网关" }));
        } else res.destroy();
      };
      try {
        upstream = connection().request(headers);
        upstream.setTimeout(15000, () => upstream.destroy(new Error("gateway timeout")));
        upstream.on("error", fail);
        upstream.on("response", (received) => {
          const forwarded = {};
          for (const name of ["content-type", "x-request-id", "retry-after", "allow"]) {
            if (received[name]) forwarded[name] = received[name];
          }
          res.writeHead(received[":status"], forwarded);
          upstream.pipe(res);
        });
        req.on("error", () => upstream.destroy());
        res.on("close", () => { if (!upstream.closed) upstream.close(); });
        req.pipe(upstream);
      } catch { fail(); }
      return;
    }
    if (req.method !== "GET" && req.method !== "HEAD") { res.writeHead(405); res.end(); return; }
    if (req.url === "/healthz") { res.end("ok"); return; }
    if (req.url === "/" || req.url === "/admin") { res.writeHead(301, { Location: "/admin/" }); res.end(); return; }
    try {
      const pathname = decodeURIComponent(req.url.split("?")[0]);
      if (!pathname.startsWith("/admin/")) throw new Error("not found");
      const relative = pathname.slice(7) || "index.html";
      const file = resolve(root, relative);
      const type = types[extname(file)];
      if (!file.startsWith(root + sep) || !type || !(await stat(file)).isFile()) throw new Error("not found");
      res.writeHead(200, {
        "Content-Type": type,
        "Cache-Control": "no-cache",
        "Referrer-Policy": "no-referrer",
        "Content-Security-Policy": "default-src 'self'; script-src 'self'; connect-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
      });
      res.end(req.method === "HEAD" ? undefined : await readFile(file));
    } catch { if (!res.headersSent) res.writeHead(404); res.end(); }
  });
  server.on("close", () => { for (const current of sessions) current.destroy(); });
  return server;
}

if (import.meta.url === pathToFileURL(process.argv[1] || "").href) {
  const server = createProvider({ directory: process.env.ADMINWEB_DIR || "dist", gateway: process.env.ADMIN_API_URL || "http://127.0.0.1:8080" });
  server.listen(Number(process.env.PORT || 8080), process.env.HOST || "0.0.0.0");
  for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => { server.close(); server.closeIdleConnections(); });
}
