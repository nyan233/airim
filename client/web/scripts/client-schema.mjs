import { execFileSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import { basename, dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { create, createFileRegistry, fromBinary, getOption } from '@bufbuild/protobuf'
import { FileDescriptorSetSchema } from '@bufbuild/protobuf/wkt'

export const root = fileURLToPath(new URL('../../../', import.meta.url))

// The Go SDK exposes these routes to the TUI and native bindings. Keep this
// explicit: adding a public RPC on the server does not opt any client into it.
const routes = {
  bot: 'ListMarket GetBot PreviewInvitation InstallBot UpdatePermissions RemoveBot ListInstallations GetInteractions InvokeCommand InvokeCallback',
  call: 'Invite Accept Reject Hangup Signal Sync StartGroupVoice JoinGroupVoice GetGroupVoice SyncGroupVoice SetGroupVoiceMic LeaveGroupVoice EndGroupVoice RemindGroupVoice DismissGroupVoice',
  contact: 'Get Apply Respond Remove Update List',
  group: 'SearchMembers LookupMembers SetMyCard Create Get Update AddMember RemoveMember SetMember ListMembers ListMyGroups BindSubscriptions',
  key: 'Publish Revoke List',
  media: 'PreUpload CompleteUpload Get',
  message: 'Send Revoke ListBlocks CancelStream Sync BatchSync History ConfirmSync CheckStatus MarkRead GetReadState ListConversations ListGroupConversations',
  timeline: 'GetSettings SetSettings GetPeerPermission SetPeerPermission PublishPost RevokePost GetPost ListFeed ListUserPosts ListLikes ListComments SetLike AddComment ListNotifications MarkNotificationsRead CheckVisibility',
  user: 'RegisterPushEndpoint UnregisterPushEndpoint Register Login Logout SearchProfiles IssueContactQR ResolveContactQR GetProfile GetMyProfile UpdateProfile ApplyAvatarUpload SetAvatar RefreshSession GetChatDefaults SetChatDefaults GetConversationPreferences SetConversationPreferences ListBlockedUsers',
}

// The browser calls these methods directly using protobuf-es descriptors.
const browser = {
  call: 'StartGroupVoice JoinGroupVoice GetGroupVoice SyncGroupVoice SetGroupVoiceMic LeaveGroupVoice EndGroupVoice RemindGroupVoice DismissGroupVoice',
  contact: 'Apply Get List Respond Update',
  group: 'SearchMembers LookupMembers SetMyCard Get Update SetMember RemoveMember AddMember BindSubscriptions Create ListMyGroups',
  media: 'CompleteUpload Get PreUpload',
  message: 'CheckStatus ConfirmSync GetReadState ListConversations ListGroupConversations MarkRead Revoke Send Sync',
  user: 'RegisterPushEndpoint UnregisterPushEndpoint ApplyAvatarUpload GetChatDefaults GetConversationPreferences GetMyProfile GetProfile IssueContactQR ListBlockedUsers Login Logout SearchProfiles SetAvatar SetChatDefaults SetConversationPreferences UpdateProfile',
}

export function describe(tmp) {
  const out = join(tmp, 'full.pb')
  const includes = process.env.PROTOC_INCLUDE ? ['-I', process.env.PROTOC_INCLUDE] : []
  execFileSync('protoc', [
    '-I', '.', ...includes, '--include_imports', '--include_source_info', '--descriptor_set_out=' + out,
    'client/protocol.proto', 'client/runtime.proto', 'client/bindings.proto', 'client/storage.proto', 'client/desktop_ipc.proto', 'google/protobuf/empty.proto',
    'infra/gateway/api.proto', ...Object.keys(routes).map(name => name + '/api.proto'),
  ], { cwd: join(root, 'pb') })
  return fromBinary(FileDescriptorSetSchema, readFileSync(out))
}

// Keep the original top-level declaration, including oneofs, map entries,
// reserved tags and optional presence. Follow references across files.
export function project(source, target) {
  const web = target === 'web'
  const registry = createFileRegistry(source)
  const keep = new Set()
  const imports = new Map()
  const methods = []
  function reference(file, type) {
    if (file !== type.file) {
      if (!imports.has(file.proto)) imports.set(file.proto, new Set())
      imports.get(file.proto).add(type.file.proto.name)
    }
    visit(type)
  }
  function visit(type) {
    while (type.parent) type = type.parent
    if (keep.has(type.proto)) return
    keep.add(type.proto)
    if (type.kind !== 'message') return
    function fields(message) {
      for (const field of message.fields) {
        const ref = field.message ?? field.enum
        if (ref) reference(type.file, ref)
      }
      message.nestedMessages.forEach(fields)
    }
    fields(type)
  }
  function use(name) {
    const type = registry.get(name)
    if (!type) throw new Error('Missing client protobuf type ' + name)
    visit(type)
  }
  const kind = registry.getExtension('airim.service_kind')
  const visibility = registry.getExtension('airim.visibility')
  const rawHTTP = registry.getExtension('airim.raw_http')
  for (const [name, list] of Object.entries(web ? browser : routes)) {
    const service = registry.getService('airim.' + name + '.' + name)
    if (!service || kind.enum.value[getOption(service, kind)]?.name !== 'SERVICE_KIND_BIZ') {
      throw new Error('Not a business service: ' + name)
    }
    const available = new Set(routes[name]?.split(' '))
    if (!web || ['user', 'message', 'media', 'group', 'call'].includes(name)) use('airim.' + name + '.ErrorCode')
    for (const rpc of list.split(' ')) {
      const method = service.methods.find(m => m.name === rpc)
      if (!available.delete(rpc) || method?.methodKind !== 'unary' ||
          visibility.enum.value[getOption(method, visibility)]?.name !== 'METHOD_VISIBILITY_EXTERNAL' ||
          getOption(method, rawHTTP)) {
        throw new Error('Invalid client route ' + name + '/' + rpc)
      }
      reference(service.file, method.input)
      reference(service.file, method.output)
      methods.push(method)
    }
  }

  // MQTT payloads are opaque bytes in Notification. Errors are forwarded by
  // source and numeric code, so neither is reachable from the RPC fields.
  use('airim.message.NotificationHint')
  use('airim.contact.NotificationHint')
  use('airim.gateway.ErrorCode')
  if (web) {
    use('airim.client.RuntimeState')
    use('airim.client.ServiceError')
    use('airim.infra.mqtt.Notification')
  } else {
    for (const type of registry) {
      if (type.file.proto.package === 'airim.client') visit(type)
    }
    use('airim.contact.ContactAcceptedHint')
    // Local streaming operations use Any between the host and Go. The
    // corresponding upload/download requests never go through the gateway.
    use('airim.media.UploadChunkRequest')
    use('airim.media.DownloadChunkRequest')
    use('airim.media.ChunkResponse')
    use('airim.common.ErrorCode')
    use('airim.gateway.Status')
    if (target === 'dart') {
      use('google.protobuf.Empty')
      use('airim.mq.ErrorCode')
      use('airim.infra.mqtt.ErrorCode')
    }
  }

  const set = create(FileDescriptorSetSchema)
  for (const file of source.file) {
    const messageType = file.messageType.filter(m => keep.has(m))
    const enumType = file.enumType.filter(e => keep.has(e))
    if (!messageType.length && !enumType.length) continue
    const service = []
    if (web) {
      for (const s of file.service) {
        const method = methods.filter(m => m.parent.proto === s).map(m => ({ ...m.proto, options: undefined }))
        if (method.length) service.push({ ...s, method, options: undefined })
      }
    }
    const dependency = file.dependency.filter(name => imports.get(file)?.has(name))
    let options = file.options
    if (!file.name.startsWith('google/') && !file.name.startsWith('client/')) {
      const pkg = file.name === 'common/error.proto' ? 'rpcerror' : basename(dirname(file.name)) + ';pb'
      options = { ...options, goPackage: 'github.com/nyan233/airim/client/pb/' + pkg }
    }
    set.file.push({
      ...file, messageType, enumType, service, dependency, options,
      extension: [], publicDependency: [], weakDependency: [],
      sourceCodeInfo: comments(file, messageType, enumType),
    })
  }
  // Resolve the reduced graph separately, before invoking any generators.
  createFileRegistry(set)
  return { set, methods }
}

// Keep the standalone Go SDK's wire helpers in sync with the server. Only
// these source files are shared, never service handlers or storage secrets.
export function* wireSources() {
  const sources = [
    ['infra/rpc/rpcerror', 'pb/rpcerror', 'error.go'],
    ['infra/filetransfer', 'internal/filetransfer', 'crypto.go'],
    ['infra/service/mqtt/connectauth', 'internal/connectauth', 'connect.go', 'json_native.go', 'json_portable.go'],
    ['service/message/client/pb', 'pb/message', 'content_json.go', 'content_json_native.go', 'content_json_portable.go'],
    ['service/timeline/client/pb', 'pb/timeline', 'content.go', 'content_json_native.go', 'content_json_portable.go'],
  ]
  for (const [from, to, ...files] of sources) {
    for (const name of files) {
      const path = from + '/' + name
      const header = '// Code generated by build-core.mjs from ' + path + '. DO NOT EDIT.\n\n'
      const source = readFileSync(join(root, path), 'utf8').replaceAll('\r\n', '\n')
      yield [to + '/' + name.replace('.go', '_gen.go'), header + source]
    }
  }
}

// SourceCodeInfo paths refer to declaration indices in the unfiltered file.
function comments(file, messages, enums) {
  if (!file.sourceCodeInfo) return
  const location = []
  for (const loc of file.sourceCodeInfo.location) {
    const [tag, index, ...rest] = loc.path
    const next = tag === 4 ? messages.indexOf(file.messageType[index])
      : tag === 5 ? enums.indexOf(file.enumType[index]) : -1
    if (next !== -1) location.push({ ...loc, path: [tag, next, ...rest] })
  }
  return { ...file.sourceCodeInfo, location }
}
