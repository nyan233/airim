import {
  create,
  fromJson,
  toJson,
  ScalarType,
  type DescMessage,
  type DescMethodUnary,
  type JsonObject,
  type MessageInitShape,
  type MessageShape,
} from '@bufbuild/protobuf'
import { parse, stringify } from 'lossless-json'
import { ServiceErrorSchema, type ServiceError } from '../generated/client/protocol_pb'
import {ErrorCode as GroupError} from '../generated/group/api_pb'
import { ErrorCode as UserError } from '../generated/user/api_pb'
import { ErrorCode as MessageError } from '../generated/message/api_pb'
import { ErrorCode as MediaError } from '../generated/media/api_pb'
import { ErrorCode as GatewayError } from '../generated/infra/gateway/api_pb'

export class RpcError extends Error {
  constructor(readonly status: ServiceError, readonly definitive = true) {
    super(status.message)
  }
  get expired() {
    const { source, code, httpStatus } = this.status
    return (
      (source === 'user' && code === UserError.USER_UNAUTHENTICATED) ||
      (source === 'gateway' && code === GatewayError.GATEWAY_UNAUTHENTICATED) ||
      httpStatus === 401
    )
  }
}
export function explain(error: unknown, login = false) {
  if (!(error instanceof RpcError)) return error instanceof Error ? error.message : '通信失败，请重试'
  const { source, code, message, httpStatus, retryAfter } = error.status
  if (error.expired) return login ? '账号或密码不正确' : '登录已失效，请重新登录'
  if (httpStatus === 429 || (source === 'gateway' && code === GatewayError.GATEWAY_RATE_LIMITED))
    return retryAfter ? '操作频繁，请在 ' + retryAfter + ' 秒后重试' : '操作频繁，请稍后重试'
  if (source === 'user' && code === UserError.USER_ACCOUNT_DISABLED) return '此账号已停用'
  if (source === 'group') {
    if (code === GroupError.GROUP_VERSION_CONFLICT) return '群资料或成员身份已变化，请刷新后重新确认'
    if (code === GroupError.GROUP_FORBIDDEN) return '你已不在群内或没有操作权限'
    if (code === GroupError.GROUP_MENTION_TARGET_INVALID) return '提及的成员已离群，请重新选择'
    if (code === GroupError.GROUP_FULL) return '群人数已达上限'
    if (code === GroupError.GROUP_REQUEST_CONFLICT) return '操作内容已变化，请重新提交'
  }
  if (source === 'media') {
    if (code === MediaError.MEDIA_FORBIDDEN || code === MediaError.MEDIA_NOT_FOUND)
      return '附件不可用或已被撤回'
    if (code === MediaError.MEDIA_UNAVAILABLE) return '媒体服务暂不可用，请稍后重试'
    if (code === MediaError.MEDIA_INVALID_ARGUMENT) return '文件名、类型或大小不符合要求'
    if (code === MediaError.MEDIA_CONFLICT) return '文件上传进度不一致，请重试'
  }
  if (source === 'message' && code === MessageError.MESSAGE_FORBIDDEN)
    return '消息被拒收，请检查好友关系或群发言权限'
  if (source === 'message' && code === MessageError.MESSAGE_E2EE_REQUIRED)
    return '此会话已开启端到端加密，请使用桌面或手机客户端发送'
  if (source === 'message' && code === MessageError.MESSAGE_REVOKE_EXPIRED) return '已超过可撤回时间'
  if (source === 'client' || httpStatus >= 500) return '连接服务失败，请检查网络或网关配置'
  return message || '请求失败（' + source + ' ' + code + '）'
}

// Proto JSON represents int64s as strings. The Go HTTP gateway requires
// unquoted decimal numbers, including IDs larger than Number.MAX_SAFE_INTEGER.
function wire(schema: DescMessage, json: JsonObject): Record<string, unknown> {
  const result: Record<string, unknown> = {}
  for (const f of schema.fields) {
    const v = json[f.name]
    if (v === undefined || f.name === 'session_token') continue
    const convert = (item: unknown): unknown => {
      if (f.message) return wire(f.message, item as JsonObject)
      return f.scalar === ScalarType.INT64 || f.scalar === ScalarType.UINT64 ? BigInt(String(item)) : item
    }
    result[f.name] = Array.isArray(v) ? v.map(convert) : convert(v)
  }
  return result
}

export async function readBody(response: Response, limit: number, onBytes?: (size: number) => boolean) {
  const reader = response.body?.getReader()
  if (!reader) throw new Error('响应内容为空')
  const chunks: Uint8Array[] = []
  let size = 0
  for (;;) {
    const { done, value } = await reader.read()
    if (done) break
    size += value.length
    if (size > limit) {
      void reader.cancel().catch(() => {})
      throw new Error('响应内容超出限制')
    }
    if (onBytes && !onBytes(size)) {
      void reader.cancel().catch(() => {})
      throw new DOMException('传输已取消', 'AbortError')
    }
    chunks.push(value)
  }
  const bytes = new Uint8Array(size)
  let offset = 0
  for (const chunk of chunks) {
    bytes.set(chunk, offset)
    offset += chunk.length
  }
  return bytes
}

export async function request<I extends DescMessage, O extends DescMessage>(
  method: DescMethodUnary<I, O>,
  value: MessageInitShape<I>,
  token: string,
  signal: AbortSignal,
): Promise<MessageShape<O>> {
  const input = toJson(method.input, create(method.input, value), {
    useProtoFieldName: true,
    enumAsInteger: true,
  })
  const headers = new Headers({ 'Content-Type': 'application/json' })
  if (token && method.input.fields.some((f) => f.name === 'session_token'))
    headers.set('IM_SESSION_ID', token)
  const body = stringify(wire(method.input, input as JsonObject))
  let response: Response
  try {
    response = await fetch('/api/' + method.parent.name + '/' + method.name, {
      method: 'POST',
      headers,
      body,
      redirect: 'error',
      cache: 'no-store',
      signal: AbortSignal.any([signal, AbortSignal.timeout(15000)]),
    })
  } catch {
    throw new Error('连接服务失败，请检查网络或网关配置')
  }
  let data: JsonObject = {}
  try {
    const bytes = await readBody(response, response.status === 200 ? 32 << 20 : 64 << 10)
    const decoded = parse(new TextDecoder().decode(bytes), null, (raw) =>
      Number.isSafeInteger(Number(raw)) ? Number(raw) : raw,
    )
    if (!decoded || typeof decoded !== 'object' || Array.isArray(decoded)) throw new Error()
    data = decoded as JsonObject
  } catch {
    if (response.status === 200) throw new Error('无法读取网关响应')
  }
  signal.throwIfAborted()
  const status = fromJson(ServiceErrorSchema, data.status ?? {}, { ignoreUnknownFields: true })
  if (response.status !== 200 || status.code) {
    const definitive = !!status.source && status.code !== 0
    if (response.status !== 200) {
      status.source ||= 'gateway'
      status.httpStatus = response.status
      status.requestId = response.headers.get('X-Request-ID') ?? ''
      status.retryAfter = response.headers.get('Retry-After') ?? ''
    }
    throw new RpcError(status, definitive)
  }
  return fromJson(method.output, data, { ignoreUnknownFields: true })
}
