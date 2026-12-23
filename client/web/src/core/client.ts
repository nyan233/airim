import {
  create,
  fromBinary,
  toBinary,
  type DescMessage,
  type MessageInitShape,
  type MessageShape,
} from '@bufbuild/protobuf'
import { anyPack, anyUnpack, EmptySchema } from '@bufbuild/protobuf/wkt'
import { InvokeRequestSchema, InvokeResponseSchema, type ServiceError } from '../generated/client/protocol_pb'
import { RuntimeEventSchema, RuntimeStateSchema, type RuntimeEvent } from '../generated/client/runtime_pb'
import { RuntimeCredentialsSchema } from '../generated/client/bindings_pb'
import { ErrorCode as UserError } from '../generated/user/api_pb'
import { ErrorCode as MessageError } from '../generated/message/api_pb'
import { ErrorCode as MediaError } from '../generated/media/api_pb'
import { ErrorCode as GatewayError } from '../generated/infra/gateway/api_pb'

export class RpcError extends Error {
  constructor(readonly status: ServiceError) {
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
  if (source === 'media') {
    if (code === MediaError.MEDIA_FORBIDDEN || code === MediaError.MEDIA_NOT_FOUND) return '附件不可用或已被撤回'
    if (code === MediaError.MEDIA_UNAVAILABLE) return '媒体服务暂不可用，请稍后重试'
    if (code === MediaError.MEDIA_INVALID_ARGUMENT) return '文件名、类型或大小不符合要求'
    if (code === MediaError.MEDIA_CONFLICT) return '文件上传进度不一致，请重试'
  }
  if (source === 'message' && code === MessageError.MESSAGE_FORBIDDEN)
    return '消息被拒收，请检查好友关系或群发言权限'
  if (source === 'message' && code === MessageError.MESSAGE_REVOKE_EXPIRED) return '已超过可撤回时间'
  if (source === 'client' || httpStatus >= 500) return '连接服务失败，请检查网络或网关配置'
  return message || '请求失败（' + source + ' ' + code + '）'
}

type Pending = { resolve: (result: Uint8Array) => void; reject: (e: Error) => void }

export class Client {
  private worker = new Worker(new URL('./worker.ts', import.meta.url), { type: 'module' })
  private sequence = 0
  private pending = new Map<number, Pending>()
  private stopped = false
  onEvent?: (event: RuntimeEvent) => void
  onFailure?: () => void
  onTemporary?: () => void

  constructor(sessionId: string, initialState?: Uint8Array) {
    this.worker.onmessage = ({ data }) => {
      if (data.temporary) return this.onTemporary?.()
      if (data.event) return this.onEvent?.(fromBinary(RuntimeEventSchema, data.event))
      if (data.failed && !data.id) return this.stop(true)
      const call = this.pending.get(data.id)
      this.pending.delete(data.id)
      if (data.failed) call?.reject(new Error('通信核心调用失败'))
      else call?.resolve(data.result)
    }
    this.worker.onerror = () => this.stop(true)
    const objectOrigin = document.querySelector<HTMLMetaElement>('meta[name="airim-objects"]')?.content
    this.worker.postMessage({ sessionId, initialState, objectOrigin })
  }
  private request(bytes?: Uint8Array) {
    return new Promise<Uint8Array>((resolve, reject) => {
      if (this.stopped) return reject(new Error('无法启动通信核心，请刷新页面重试'))
      const id = ++this.sequence
      this.pending.set(id, { resolve, reject })
      this.worker.postMessage({ id, bytes }, bytes ? [bytes.buffer] : [])
    })
  }
  private stop(failed = false) {
    if (this.stopped) return
    this.stopped = true
    this.worker.terminate()
    for (const call of this.pending.values()) call.reject(new Error('通信核心已关闭，请重新登录'))
    this.pending.clear()
    if (failed) this.onFailure?.()
  }
  async close() {
    this.onEvent = undefined
    this.onFailure = undefined
    const timeout = setTimeout(() => this.stop(), 2000)
    try {
      await this.request()
    } catch {
      /* Worker has already exited. */
    } finally {
      clearTimeout(timeout)
      this.stop()
    }
  }
  async call<I extends DescMessage, O extends DescMessage>(
    route: string,
    input: I,
    value: MessageInitShape<I>,
    output: O,
  ): Promise<MessageShape<O>> {
    const request = anyPack(input, create(input, value))
    const bytes = toBinary(InvokeRequestSchema, create(InvokeRequestSchema, { route, request }))
    const { result } = fromBinary(InvokeResponseSchema, await this.request(bytes))
    if (result.case === 'error') throw new RpcError(result.value)
    const response = result.case === 'response' && anyUnpack(result.value, output)
    if (!response) throw new Error('通信核心返回了未识别的响应')
    return response
  }
  login(account: string, password: string) {
    return this.call('runtime/Login', RuntimeCredentialsSchema, { account, password }, EmptySchema)
  }
  snapshot() {
    return this.call('runtime/Snapshot', EmptySchema, {}, RuntimeStateSchema)
  }
  run(route: 'runtime/RefreshContacts' | 'runtime/Sync' | 'runtime/Logout') {
    return this.call(route, EmptySchema, {}, EmptySchema)
  }
}
