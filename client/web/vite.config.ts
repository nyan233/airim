import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { brotliCompressSync, constants, gzipSync } from 'node:zlib'
import { build } from 'esbuild'
import { defineConfig, loadEnv, type Plugin } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'

// Classic workers also run in browsers without module worker support. Keep the
// entry stable, under the deployed IM scope, and never fetch SDKs from a CDN.
function notificationWorker(mode: string): Plugin {
  const supplied = loadEnv(mode, '.', 'VITE_FIREBASE_')
  const keys = ['API_KEY', 'PROJECT_ID', 'APP_ID', 'MESSAGING_SENDER_ID']
  const env = Object.fromEntries(keys.map((key) => {
    const name = 'VITE_FIREBASE_' + key
    return [name, supplied[name]]
  }))
  const entries = new Map([['firebase-messaging-sw.js', 'worker']])
  if (env.VITE_FIREBASE_PROJECT_ID) entries.set('firebase-receive.js', 'firebase-receive')
  const bundle = async (name: string) => {
    const result = await build({
      entryPoints: [join('src', 'notifications', name + '.ts')],
      bundle: true, platform: 'browser', write: false, minify: true, target: 'es2022',
      loader: { '.png': 'dataurl' },
      define: { 'import.meta.env': JSON.stringify(env) },
    })
    return result.outputFiles[0].contents
  }
  return {
    name: 'airim-notification-worker',
    async generateBundle() {
      for (const [fileName, name] of entries)
        this.emitFile({ type: 'asset', fileName, source: await bundle(name) })
    },
    configureServer(server) {
      server.middlewares.use(async (req, res, next) => {
        const name = entries.get((req.url || '').split('?')[0].slice(server.config.base.length))
        if (!name) return next()
        try {
          res.setHeader('Content-Type', 'text/javascript')
          res.setHeader('Cache-Control', 'no-cache')
          res.end(await bundle(name))
        } catch (e) {
          next(e)
        }
      })
    },
  }
}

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

const pkg = JSON.parse(readFileSync(new URL('./package.json', import.meta.url), 'utf8')) as {
  version: string
}

export default defineConfig(({ mode }) => ({
  define: { __APP_VERSION__: JSON.stringify(pkg.version) },
  publicDir: false,
  server: {
    proxy: {
      '^/api/(?!admin/)': {
        target: loadEnv(mode, '../../env/web', 'AIRIM_WEB_').AIRIM_WEB_GATEWAY || 'http://127.0.0.1:8080',
        changeOrigin: true,
      },
    },
  },
  plugins: [vue(), mode === 'offline' ? [offlineIcons, viteSingleFile()] : [notificationWorker(mode), compress]],
}))
