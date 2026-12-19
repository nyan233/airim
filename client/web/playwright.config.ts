import { defineConfig } from '@playwright/test'

const baseURL = 'http://127.0.0.1:4174'

export default defineConfig({
  testDir: './tests',
  use: {
    baseURL,
    channel: process.env.AIRIM_BROWSER_CHANNEL,
    viewport: { width: 1366, height: 768 },
  },
  webServer: {
    command: 'node node_modules/vite/bin/vite.js --host 127.0.0.1 --port 4174 --strictPort --mode test',
    url: baseURL,
  },
})
