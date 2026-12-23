import { execFileSync } from 'node:child_process'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const web = fileURLToPath(new URL('../', import.meta.url))
process.chdir(web)
const pb = resolve('../../pb')
const inputs = new Set([
  'client/bindings.proto',
  'client/runtime.proto',
  'group/api.proto',
  'media/api.proto',
  'infra/gateway/api.proto',
])
for (const file of inputs) {
  const source = readFileSync(join(pb, file), 'utf8')
  for (const [, dependency] of source.matchAll(/^import\s+"([^"]+)";/gm)) {
    if (!dependency.startsWith('google/protobuf/')) inputs.add(dependency)
  }
}
const plugin = resolve('node_modules/.bin/protoc-gen-es' + (process.platform === 'win32' ? '.cmd' : ''))
mkdirSync('src/generated', { recursive: true })
execFileSync(
  'protoc',
  ['-I', pb, '--plugin=protoc-gen-es=' + plugin, '--es_out=src/generated', '--es_opt=target=ts', ...inputs],
  { stdio: 'inherit' },
)

if (!process.argv.includes('--proto-only')) {
  const version = process.env.VITE_RUNTIME_VERSION || ''
  if (version && !/^[A-Za-z0-9_-][A-Za-z0-9_.-]*$/.test(version)) throw new Error('Invalid runtime version')
  const runtime = resolve('public/runtime', version)
  mkdirSync(runtime, { recursive: true })
  const opts = { cwd: '..', env: { ...process.env, GOOS: 'js', GOARCH: 'wasm' } }
  const goRoot = execFileSync('go', ['env', 'GOROOT'], opts).toString().trim()
  execFileSync(
    'go',
    [
      'build',
      '-trimpath',
      '-buildvcs=false',
      '-ldflags=-s -w',
      '-o',
      join(runtime, 'airim.wasm'),
      './cmd/airim-wasm',
    ],
    { ...opts, stdio: 'inherit' },
  )
  writeFileSync(join(runtime, 'wasm_exec.js'), readFileSync(join(goRoot, 'lib/wasm/wasm_exec.js')))
}
