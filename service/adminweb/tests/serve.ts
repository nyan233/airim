import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { resolve, extname, sep } from "node:path";
const root = resolve("dist");
createServer(async (req, res) => {
  try {
    const path = resolve(
      root,
      decodeURIComponent((req.url ?? "").split("?")[0]).replace(/^\/static\/adminweb\//, "") ||
        "index.html",
    );
    if (!path.startsWith(root + sep)) {
      res.writeHead(404).end();
      return;
    }
    const data = await readFile(path);
    res.setHeader(
      "Content-Type",
      {
        ".html": "text/html",
        ".js": "text/javascript",
        ".css": "text/css",
        ".woff": "font/woff",
        ".ttf": "font/ttf",
      }[extname(path)] || "application/octet-stream",
    );
    res.setHeader(
      "Content-Security-Policy",
      "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
    );
    res.end(data);
  } catch {
    res.writeHead(404).end();
  }
}).listen(Number(process.env.AIRIM_ADMIN_TEST_PORT || 4173), "127.0.0.1");
