import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { brotliCompressSync, constants, gzipSync } from 'node:zlib'
import { defineConfig, loadEnv, type Plugin } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'

// Vite keeps HTML icon links as external files unless explicitly inlined.
const offlineIcons: Plugin = {
  name: 'airim-offline-icons',
  transformIndexHtml: {
    order: 'pre',
    handler: html => html.replace('/src/apple-touch-icon.png', '/src/apple-touch-icon.png?inline'),
  },
}

const compress: Plugin = {
  name: 'airim-compress',
  apply: 'build',
  writeBundle({ dir }, bundle) {
    for (const name of Object.keys(bundle)) {
      if (!dir || !/\.(js|css)$/.test(name)) continue
      const path = join(dir, name)
      const data = readFileSync(path)
      writeFileSync(path + '.gz', gzipSync(data, { level: 9 }))
      writeFileSync(
        path + '.br',
        brotliCompressSync(data, { params: { [constants.BROTLI_PARAM_QUALITY]: 10 } }),
      )
    }
  },
}

export default defineConfig(({ mode }) => ({
  publicDir: false,
  server: {
    proxy: {
      '^/api/(?!admin/)': {
        target: loadEnv(mode, '../../env/web', 'AIRIM_WEB_').AIRIM_WEB_GATEWAY || 'http://127.0.0.1:8080',
        changeOrigin: true,
      },
    },
  },
  plugins: [vue(), mode === 'offline' ? [offlineIcons, viteSingleFile()] : compress],
}))
