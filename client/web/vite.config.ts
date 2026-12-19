import { defineConfig, loadEnv } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'

export default defineConfig(({ mode }) => ({
  publicDir: mode === 'offline' ? false : 'public',
  server: {
    proxy: {
      '^/api/(user|message|contact|group|timeline|key|media|bot)/': {
        target: loadEnv(mode, '../../env/web', 'AIRIM_WEB_').AIRIM_WEB_GATEWAY || 'http://127.0.0.1:8080',
        changeOrigin: true,
      },
    },
  },
  plugins: [vue(), mode === 'offline' && viteSingleFile()],
}))
