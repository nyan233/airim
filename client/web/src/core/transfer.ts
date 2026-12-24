import { equals } from '@bufbuild/protobuf'
import { media, Mode, EncryptionSchema, type Asset, type Encryption } from '../generated/media/api_pb'
import type { Core } from './core'
import { hex } from './network'
import { readBody } from './client'

export const maxSize = 100 * 1024 * 1024
const cipherChunk = 192 * 1024
const plainChunk = cipherChunk - 16
const partSize = 6 * 1024 * 1024
const now = () => BigInt(Math.floor(Date.now() / 1000))
const encryptedSize = (n: number) => n + 16 * Math.ceil(n / plainChunk)
type Progress = (done: number) => boolean

function checkAsset(asset: Asset | undefined): asserts asset is Asset {
  if (
    !asset?.resourceId ||
    (asset.fileId && asset.fileId !== asset.resourceId) ||
    asset.mode !== Mode.SERVER_ENCRYPTED ||
    asset.size <= 0n ||
    asset.size > BigInt(maxSize) ||
    asset.chunkSize !== BigInt(plainChunk)
  )
    throw new Error('附件信息无效或格式不受支持')
}

// The AES-GCM framing is defined in infra/filetransfer/crypto.go.
async function frames(
  key: Uint8Array,
  encryption: Encryption | undefined,
  size: number,
  action: 'encrypt' | 'decrypt',
) {
  if (
    key.length !== 32 ||
    encryption?.version !== 1 ||
    encryption.plaintextChunkSize !== BigInt(plainChunk) ||
    encryption.noncePrefix.length !== 8 ||
    encryption.contextId.length !== 16
  )
    throw new Error('文件授权无效')
  const aes = await crypto.subtle.importKey('raw', new Uint8Array(key), 'AES-GCM', false, [action])
  const iv = new Uint8Array(12)
  iv.set(encryption.noncePrefix)
  const domain = new TextEncoder().encode('airim-media-aesgcm-v1\0')
  const aad = new Uint8Array(domain.length + 28)
  aad.set(domain)
  aad.set(encryption.contextId, domain.length)
  const fields = new DataView(aad.buffer)
  fields.setBigUint64(domain.length + 16, BigInt(size))
  return async (index: number, data: Uint8Array<ArrayBuffer>) => {
    new DataView(iv.buffer).setUint32(8, index)
    fields.setUint32(domain.length + 24, index)
    return new Uint8Array(
      await crypto.subtle[action]({ name: 'AES-GCM', iv, additionalData: aad }, aes, data),
    )
  }
}

function objectURL(link: string, upload: boolean) {
  const url = new URL(link)
  const local = (host: string) => ['127.0.0.1', 'localhost', '[::1]'].includes(host)
  const dev =
    local(location.hostname) &&
    local(url.hostname) &&
    location.protocol === 'http:' &&
    url.protocol === 'http:'
  const configured = document.querySelector<HTMLMetaElement>('meta[name="airim-objects"]')?.content
  const origin =
    configured?.replace(/\/$/, '') ||
    (location.host.startsWith('im.') ? 'https://objects.' + location.host.slice(3) : '')
  if (
    url.username ||
    url.password ||
    url.hash ||
    link.length > 8192 ||
    (!dev && (url.protocol !== 'https:' || !origin)) ||
    (origin && origin !== url.origin)
  )
    throw new Error('文件服务域名不匹配')
  const q = url.searchParams
  if (
    !q.get('X-Amz-Signature') ||
    q.get('X-Amz-Algorithm') !== 'AWS4-HMAC-SHA256' ||
    (upload && (!q.get('uploadId') || !q.get('partNumber')))
  )
    throw new Error('文件授权无效')
  return url
}

function options(core: Core): RequestInit {
  return {
    credentials: 'omit',
    redirect: 'error',
    cache: 'no-store',
    signal: AbortSignal.any([core.signal, AbortSignal.timeout(90000)]),
  }
}

export async function upload(
  core: Core,
  file: File,
  requestId: string,
  mediaType: string,
  progress: Progress,
) {
  const begin = () =>
    core.rpc(media.method.preUpload, {
      requestId,
      filename: file.name,
      size: BigInt(file.size),
      mediaType,
      mode: Mode.SERVER_ENCRYPTED,
    })
  let grant = await begin()
  const { asset, uploadId, aesKey, encryption, uploadDeadline } = grant
  checkAsset(asset)
  if (asset.size !== BigInt(file.size) || !uploadId) throw new Error('上传信息无效')
  const resourceId = asset.resourceId
  if (asset.ready) return resourceId
  const encrypt = await frames(aesKey, encryption, file.size, 'encrypt')
  const total = encryptedSize(file.size)
  const count = Math.ceil(total / partSize)
  const etags: string[] = []
  for (let i = 0; i < count; i++) {
    if (grant.expiresAt <= now()) {
      grant = await begin()
      checkAsset(grant.asset)
      if (
        grant.uploadId !== uploadId ||
        grant.asset.resourceId !== resourceId ||
        grant.uploadDeadline !== uploadDeadline ||
        grant.asset.size !== asset.size ||
        hex(grant.aesKey) !== hex(aesKey) ||
        !encryption ||
        !grant.encryption ||
        !equals(EncryptionSchema, encryption, grant.encryption)
      )
        throw new Error('上传任务已变化')
    }
    const part = grant.parts[i]
    const size = Math.min(partSize, total - i * partSize)
    if (
      grant.parts.length !== count ||
      part?.number !== i + 1 ||
      part.size !== BigInt(size) ||
      grant.expiresAt <= now() ||
      grant.expiresAt > uploadDeadline
    )
      throw new Error('上传分片授权无效')
    let etag = part.etag
    if (!part.uploaded) {
      const url = objectURL(part.uploadUrl, true)
      const data = new Uint8Array(size)
      for (let offset = 0; offset < size; offset += cipherChunk) {
        const index = (i * partSize + offset) / cipherChunk
        const bytes = await file.slice(index * plainChunk, (index + 1) * plainChunk).arrayBuffer()
        if (!progress(index * plainChunk)) return
        data.set(await encrypt(index, new Uint8Array(bytes)), offset)
      }
      const response = await fetch(url, {
        ...options(core),
        method: 'PUT',
        headers: { 'Content-Type': 'application/octet-stream' },
        body: data,
      })
      etag = response.headers.get('ETag') ?? ''
      if (response.status !== 200 || !etag) throw new Error('上传中断，请重试')
    }
    etags.push(etag)
    if (!progress(Math.min(file.size, (((i + 1) * partSize) / cipherChunk) * plainChunk))) return
  }
  const result = await core.rpc(media.method.completeUpload, { resourceId, uploadId, etags })
  if (!result.asset?.ready || result.asset.resourceId !== resourceId) throw new Error('上传未完成，请重试')
  return resourceId
}

type Resource = { resourceId: string; msgId: bigint; peerId?: bigint; groupId?: string }

export async function metadata(core: Core, resource: Resource) {
  const { asset } = await core.rpc(media.method.get, resource)
  checkAsset(asset)
  if (!asset.ready || asset.resourceId !== resource.resourceId) throw new Error('附件不可用')
  return asset
}

export async function download(core: Core, resource: Resource, asset: Asset, progress: Progress) {
  const size = Number(asset.size)
  const total = encryptedSize(size)
  const decrypt = await frames(asset.decryptKey, asset.encryption, size, 'decrypt')
  const data = new Uint8Array(size)
  let grant = asset
  for (let start = 0; start < total; start += partSize) {
    const end = Math.min(start + partSize, total)
    const get = () =>
      fetch(objectURL(grant.fileUrl, false), {
        ...options(core),
        headers: { Range: 'bytes=' + start + '-' + (end - 1) },
      })
    let response = grant.expiresAt > now() ? await get() : undefined
    if (!response || response.status === 403 || response.status === 401) {
      grant = await metadata(core, resource)
      if (
        grant.fileId !== asset.fileId ||
        grant.size !== asset.size ||
        grant.fileSha256 !== asset.fileSha256 ||
        grant.expiresAt <= now() ||
        hex(grant.decryptKey) !== hex(asset.decryptKey) ||
        !asset.encryption ||
        !grant.encryption ||
        !equals(EncryptionSchema, asset.encryption, grant.encryption)
      )
        throw new Error('文件授权已变更')
      response = await get()
    }
    if (
      response.status !== 206 ||
      response.headers.get('Content-Range') !== 'bytes ' + start + '-' + (end - 1) + '/' + total
    )
      throw new Error('文件分段无效')
    const bytes = await readBody(response, end - start)
    if (bytes.length !== end - start) throw new Error('附件分块不完整，请重试')
    for (let offset = 0; offset < bytes.length; offset += cipherChunk) {
      const index = (start + offset) / cipherChunk
      const frame = await decrypt(index, bytes.subarray(offset, offset + cipherChunk))
      data.set(frame, index * plainChunk)
      if (!progress(index * plainChunk + frame.length)) return
    }
  }
  if (hex(new Uint8Array(await crypto.subtle.digest('SHA-256', data))) !== asset.fileSha256)
    throw new Error('文件摘要不匹配')
  return data
}
