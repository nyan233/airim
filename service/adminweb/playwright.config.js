import { defineConfig } from "@playwright/test";
export default defineConfig({
  testDir: "tests",
  fullyParallel: true,
  use: {
    baseURL: "http://127.0.0.1:4173",
    viewport: { width: 1440, height: 1000 },
  },
  webServer: {
    command: "node tests/serve.mjs",
    url: "http://127.0.0.1:4173/admin/",
    reuseExistingServer: false,
  },
});
