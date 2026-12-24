import { execFileSync } from 'node:child_process'
import { mkdirSync, readFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const web = fileURLToPath(new URL('../', import.meta.url))
process.chdir(web)
const pb = resolve('../../pb')
const inputs = new Set([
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
