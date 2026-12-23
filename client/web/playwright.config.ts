import { defineConfig } from '@playwright/test'

const port = Number(process.env.AIRIM_WEB_TEST_PORT || 4174)
const baseURL = `http://127.0.0.1:${port}`

export default defineConfig({
  testDir: './tests',
  use: {
    baseURL,
    channel: process.env.AIRIM_BROWSER_CHANNEL,
    viewport: { width: 1366, height: 768 },
  },
  webServer: {
    command: `node node_modules/vite/bin/vite.js --host 127.0.0.1 --port ${port} --strictPort --mode test`,
    url: baseURL,
  },
})
