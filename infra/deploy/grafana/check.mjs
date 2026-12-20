// Verify the generated artifact, including the links in adminweb. Set
// PROMETHEUS_URL to exercise every panel against an internal test instance.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, readdirSync, rmdirSync, unlinkSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const dir = mkdtempSync(join(tmpdir(), "airim-grafana-"));
const ui = readFileSync(new URL("../../../service/adminweb/src/views/Monitoring.vue", import.meta.url), "utf8");
const links = new Set(Array.from(ui.matchAll(/\["([a-z]+)",/g), match => match[1]));
const prometheus = process.env.PROMETHEUS_URL;
let queries = 0, panels = 0;
try {
  execFileSync(process.execPath, [fileURLToPath(new URL("./build.mjs", import.meta.url)), dir]);
  const files = readdirSync(dir);
  assert.deepEqual(files.sort(), Array.from(links, id => id + ".json").sort());
  for (const file of files) {
    const board = JSON.parse(readFileSync(join(dir, file)));
    assert.equal(board.uid, "airim-" + file.slice(0, -5));
    const variables = new Set(board.templating.list.map(v => v.name));
    assert.ok(board.panels.length >= 4, file);
    for (const panel of board.panels) {
      panels++;
      assert.equal(panel.datasource.uid, "airim-prometheus");
      for (const {expr} of panel.targets) {
        queries++;
        const query = expr.replaceAll("$__rate_interval", "1m").replace(/\$(\w+)/g, (_, name) => {
          assert.ok(variables.has(name), file + " contains undefined variable " + name);
          return ".+";
        });
        if (!prometheus) continue;
        const response = await fetch(new URL("/api/v1/query", prometheus), {
          method: "POST", body: new URLSearchParams({query}), signal: AbortSignal.timeout(10000),
        });
        const result = await response.json();
        assert.equal(result.status, "success", file + " / " + panel.title + " / " + result.error);
      }
    }
  }
  if (prometheus) {
    for (const query of ['count(airim_storage_config_version{job="airim-rpc",service="storage"})', 'up{job="airim-rpc"}', 'airim_gateway_requests_total{job="airim-rpc"}',
      'pg_up{job="postgres"}', 'container_memory_working_set_bytes{job="containers"}']) {
      const url = new URL("/api/v1/query", prometheus);
      url.searchParams.set("query", query + " > 0");
      const result = await (await fetch(url, {signal: AbortSignal.timeout(10000)})).json();
      assert.ok(result.data?.result.length, "No active samples for " + query);
    }
  }
  console.log(files.length, "dashboards,", panels, "panels,", queries, "queries", prometheus ? "executed" : "checked offline");
} finally {
  for (const file of readdirSync(dir)) unlinkSync(join(dir, file));
  rmdirSync(dir);
}
