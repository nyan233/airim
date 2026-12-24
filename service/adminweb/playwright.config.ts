import { defineConfig } from "@playwright/test";
const baseURL = `http://127.0.0.1:${process.env.AIRIM_ADMIN_TEST_PORT || 4173}`;
export default defineConfig({
  testDir: "tests",
  testMatch: "**/*.spec.ts",
  fullyParallel: true,
  use: {
    channel: process.env.AIRIM_BROWSER_CHANNEL || undefined,
    baseURL,
    viewport: { width: 1440, height: 1000 },
  },
  webServer: {
    command: "node tests/serve.ts",
    url: `${baseURL}/static/adminweb/`,
    reuseExistingServer: false,
  },
});
