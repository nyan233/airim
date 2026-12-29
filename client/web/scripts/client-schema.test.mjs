import assert from 'node:assert/strict'
import { mkdtempSync, readdirSync, readFileSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import test from 'node:test'
import { clone, create, createFileRegistry, fromBinary, toBinary } from '@bufbuild/protobuf'
import { FileDescriptorSetSchema } from '@bufbuild/protobuf/wkt'
import { describe, project, root, wireSources } from './client-schema.mjs'

const tmp = mkdtempSync(join(tmpdir(), 'airim-schema-test-'))
let source
try {
  source = describe(tmp)
} finally {
  rmSync(tmp, { recursive: true, force: true })
}
const full = createFileRegistry(source)

for (const target of ['go', 'dart', 'web']) {
  test(target + ' keeps original wire types without internal APIs', () => {
    const { set, methods } = project(source, target)
    const registry = createFileRegistry(fromBinary(FileDescriptorSetSchema, toBinary(FileDescriptorSetSchema, set)))
    assert.deepEqual(set.file.flatMap(f => f.service.flatMap(s => s.method.map(m => s.name + '/' + m.name))).sort(),
      target === 'web' ? methods.map(m => m.parent.name + '/' + m.name).sort() : [])
    for (const file of set.file) {
      assert.doesNotMatch(file.name, /^(options|infra\/cronjob)\/|\/model\.proto$/)
      assert.equal(file.extension.length, 0)
      if (file.name.startsWith('infra/')) {
        const expected = file.package === 'airim.infra.mqtt' ? ['Notification']
          : file.package === 'airim.gateway' && target !== 'web' ? ['Status'] : []
        assert.deepEqual(file.messageType.map(m => m.name), expected)
      }
      for (const type of [...file.messageType, ...file.enumType]) {
        const name = file.package + '.' + type.name
        assert.deepEqual(registry.get(name).proto, full.get(name).proto)
      }
    }
    for (const method of methods) {
      assert.ok(registry.getMessage(method.input.typeName))
      assert.ok(registry.getMessage(method.output.typeName))
    }
    for (const name of ['airim.message.RecordCallRequest', 'airim.media.BotUploadRequest', 'airim.gateway.RouteResponse']) {
      assert.ok(full.getMessage(name))
      assert.equal(registry.get(name), undefined)
    }
    const fixtures = [
      ['airim.message.SendRequest', { peerId: 9007199254740993n, content: { body: { case: 'text', value: { text: '消息' } } } }],
      ['airim.message.MessageResponse', { status: { source: 'user', code: 10007, message: 'forwarded' } }],
      ['airim.client.RuntimeState', { conversations: [{ peerId: 42n, cursor: 100n }] }],
      ['airim.message.NotificationHint', { blockId: 0n, peerId: 9n }],
      ['airim.infra.mqtt.Notification', { eventId: 'event', payload: Uint8Array.of(1, 2) }],
    ]
    if (target !== 'web') {
      fixtures.push(['airim.media.UploadChunkRequest', { index: 3n, data: Uint8Array.of(1, 2, 3) }])
    }
    for (const [name, data] of fixtures) {
      const original = full.getMessage(name)
      const reduced = registry.getMessage(name)
      const message = create(original, data)
      const decoded = fromBinary(reduced, toBinary(original, message))
      assert.deepEqual(decoded, message)
      assert.deepEqual(fromBinary(original, toBinary(reduced, decoded)), message)
    }
  })
}

test('fails generation when a selected RPC becomes internal', () => {
  const changed = clone(FileDescriptorSetSchema, source)
  const service = changed.file.find(f => f.name === 'message/api.proto').service[0]
  service.method.find(m => m.name === 'Send').options = service.method.find(m => m.name === 'RecordCall').options
  assert.throws(() => project(changed, 'go'), /Invalid client route message\/Send/)
})

test('web RPC selection matches the calls in the core and notification modules', () => {
  const calls = new Set()
  for (const dir of ['core', 'notifications']) {
    const folder = join(root, 'client/web/src', dir)
    for (const name of readdirSync(folder).filter(n => n.endsWith('.ts'))) {
      const src = readFileSync(join(folder, name), 'utf8')
      for (const [, service, method] of src.matchAll(/\b(\w+)\.method\.(\w+)/g)) calls.add(service + '/' + method)
    }
  }
  const { methods } = project(source, 'web')
  assert.deepEqual(new Set(methods.map(m => m.parent.name + '/' + m.localName)), calls)
})

test('Go protocol helpers match their canonical sources', () => {
  for (const [name, expected] of wireSources()) {
    assert.equal(readFileSync(join(root, 'client', name), 'utf8').replaceAll('\r\n', '\n'), expected, name)
  }
})
