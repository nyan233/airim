import { create, equals, fromBinary, toBinary } from '@bufbuild/protobuf'
import { media, Mode, AssetSchema, EncryptionSchema, type Asset, type Encryption } from '../generated/media/api_pb'
import { user } from '../generated/user/api_pb'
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
function importFrameKey(key: Uint8Array, action: 'encrypt' | 'decrypt') {
  if (key.length !== 32) throw new Error('文件授权无效')
  return crypto.subtle.importKey('raw', new Uint8Array(key), 'AES-GCM', false, [action])
}

async function frames(
  key: Uint8Array | CryptoKey,
  encryption: Encryption | undefined,
  size: number,
  action: 'encrypt' | 'decrypt',
) {
  if (
    encryption?.version !== 1 ||
    encryption.plaintextChunkSize !== BigInt(plainChunk) ||
    encryption.noncePrefix.length !== 8 ||
    encryption.contextId.length !== 16
  )
    throw new Error('文件授权无效')
  const aes = key instanceof CryptoKey ? key : await importFrameKey(key, action)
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

// A shared HTML entry point can carry the LAN origin even on the public site.
// Choose one trusted origin before inspecting the grant, including the port.
export function objectOrigin(
  site: Pick<Location, 'origin' | 'host'>,
  configured?: string,
  publicIM?: string,
  publicObjects?: string,
) {
  const source = site.origin === publicIM && publicObjects ? publicObjects : configured
  return source?.replace(/\/$/, '') || (site.host.startsWith('im.') ? 'https://objects.' + site.host.slice(3) : '')
}

function storageURL(link: string) {
  const url = new URL(link)
  const local = (host: string) => ['127.0.0.1', 'localhost', '[::1]'].includes(host)
  const dev =
    local(location.hostname) &&
    local(url.hostname) &&
    location.protocol === 'http:' &&
    url.protocol === 'http:'
  const origin = objectOrigin(
    location,
    document.querySelector<HTMLMetaElement>('meta[name="airim-objects"]')?.content,
    import.meta.env.VITE_AIRIM_PUBLIC_IM_ORIGIN,
    import.meta.env.VITE_AIRIM_PUBLIC_OBJECTS_ORIGIN,
  )
  if (
    url.username ||
    url.password ||
    url.hash ||
    link.length > 8192 ||
    (!dev && (url.protocol !== 'https:' || !origin)) ||
    (origin && origin !== url.origin)
  )
    throw new Error('文件服务域名不匹配')
  return url
}

export function publicThumbnail(link: string) {
  if (!link) return
  try {
    const url = storageURL(link)
    if (!url.search) return url.href
  } catch {
    // A missing or invalid public preview must not block the original.
  }
}

function objectURL(link: string, upload: boolean) {
  const url = storageURL(link)
  const q = url.searchParams
  if (
    !q.get('X-Amz-Signature') ||
    q.get('X-Amz-Algorithm') !== 'AWS4-HMAC-SHA256' ||
    (upload && (!q.get('uploadId') || !q.get('partNumber')))
  )
    throw new Error('文件授权无效')
  return url
}

function options(core: Core, transfer?: AbortSignal): RequestInit {
  return {
    credentials: 'omit',
    redirect: 'error',
    cache: 'no-store',
    signal: AbortSignal.any([core.signal, AbortSignal.timeout(90000), ...(transfer ? [transfer] : [])]),
  }
}

async function putPart(
  core: Core,
  file: Blob,
  link: string,
  encrypt: Awaited<ReturnType<typeof frames>>,
  part: number,
  size: number,
  signal?: AbortSignal,
) {
  const url = objectURL(link, true)
  const data = new Uint8Array(size)
  for (let offset = 0; offset < size; offset += cipherChunk) {
    const index = (part * partSize + offset) / cipherChunk
    const bytes = await file.slice(index * plainChunk, (index + 1) * plainChunk).arrayBuffer()
    signal?.throwIfAborted()
    data.set(await encrypt(index, new Uint8Array(bytes)), offset)
  }
  const response = await fetch(url, {
    ...options(core, signal),
    method: 'PUT',
    headers: { 'Content-Type': 'application/octet-stream' },
    body: data,
  })
  const etag = response.headers.get('ETag')
  if (response.status !== 200 || !etag) throw new Error('上传中断，请重试')
  return etag
}

async function completeUpload(core: Core, resourceId: string, uploadId: string, etags: string[], signal?: AbortSignal) {
  const result = await core.rpc(media.method.completeUpload, { resourceId, uploadId, etags }, signal)
  if (!result.asset?.ready || result.asset.resourceId !== resourceId) throw new Error('上传未完成，请重试')
  return resourceId
}

// Profile photos use the user service's single-part grant, with the same framing
// and object-origin checks as message attachments.
export async function uploadAvatar(core: Core, png: Blob, requestId: string) {
  if (png.type !== 'image/png' || !png.size || png.size > 5 * 1024 * 1024)
    throw new Error('头像须为 5 MiB 以内的 PNG 图片')
  const grant = await core.rpc(user.method.applyAvatarUpload, {
    requestId,
    size: BigInt(png.size),
    mediaType: png.type,
  })
  const { avatarFileId, uploadId, aesKey, noncePrefix, contextId, plaintextChunkSize } = grant
  if (!avatarFileId || !uploadId) throw new Error('头像上传信息无效')
  // On retry the part may already be present. Let media check its receipt.
  if (!grant.uploadUrl) return completeUpload(core, avatarFileId, uploadId, [])
  if (grant.expiresAt <= now() || grant.expiresAt > grant.uploadDeadline)
    throw new Error('头像上传授权已过期，请重试')
  const encryption = create(EncryptionSchema, { version: 1, noncePrefix, contextId, plaintextChunkSize })
  const encrypt = await frames(aesKey, encryption, png.size, 'encrypt')
  const etag = await putPart(core, png, grant.uploadUrl, encrypt, 0, encryptedSize(png.size))
  if (!etag) throw new Error('头像上传已取消')
  return completeUpload(core, avatarFileId, uploadId, [etag])
}

export async function upload(
  core: Core,
  file: File,
  requestId: string,
  mediaType: string,
  signal: AbortSignal,
  progress: (fraction: number) => void,
  purpose?: 'profile_background',
  avatarGroupId?: string,
) {
  const begin = () =>
    core.rpc(media.method.preUpload, {
      requestId,
      filename: file.name,
      purpose:avatarGroupId?'group_avatar':purpose,
      avatarGroupId,
      size: BigInt(file.size),
      mediaType,
      mode: Mode.SERVER_ENCRYPTED,
    }, signal)
  let grant = await begin()
  signal.throwIfAborted()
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
    signal.throwIfAborted()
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
    const etag = part.uploaded ? part.etag : await putPart(core, file, part.uploadUrl, encrypt, i, size, signal)
    signal.throwIfAborted()
    if (!etag) throw new Error('上传分片缺少回执')
    etags.push(etag)
    // Encryption and buffering alone are not transfer progress.
    progress((i * partSize + size) / total)
  }
  return completeUpload(core, resourceId, uploadId, etags, signal)
}

type Resource = { avatarGroupId?:string; resourceId: string; msgId: bigint; peerId?: bigint; groupId?: string }

// Allowlist only the fields needed to render and verify an offline copy.
// Neither signed URLs nor raw key bytes are part of the saved descriptor.
export function cacheInfo(asset: Asset, preview = false) {
  const { resourceId, filename, mediaType, size, mode, ready, chunkSize, fileSha256 } = asset
  return toBinary(AssetSchema, create(AssetSchema, {
    resourceId, filename, mediaType, size, mode, ready, chunkSize, fileSha256,
    encryption: preview ? undefined : asset.encryption,
  }))
}

export function cachedAsset(info: Uint8Array, id: string) {
  const asset = fromBinary(AssetSchema, info)
  checkAsset(asset)
  if (!asset.ready || asset.resourceId !== id) throw new Error('附件缓存不匹配')
  return asset
}

export async function metadata(core: Core, resource: Resource) {
  const { asset } = await core.rpc(media.method.get, resource)
  checkAsset(asset)
  if (!asset.ready || asset.resourceId !== resource.resourceId) throw new Error('附件不可用')
  return asset
}

export async function download(
  core: Core,
  resource: Resource,
  asset: Asset,
  progress: Progress,
  cache?: { cached?: Blob; key?: CryptoKey; save?: (ciphertext: Blob, key: CryptoKey) => Promise<void> },
) {
  const size = Number(asset.size)
  const total = encryptedSize(size)
  if (cache?.cached && cache.cached.size !== total) throw new Error('附件缓存不完整')
  const key = cache?.key ?? await importFrameKey(asset.decryptKey, 'decrypt')
  const decrypt = await frames(key, asset.encryption, size, 'decrypt')
  const data = new Uint8Array(size)
  const parts: Blob[] = []
  let grant = asset
  async function part(start: number, end: number) {
    if (cache?.cached) return new Uint8Array(await cache.cached.slice(start, end).arrayBuffer())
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
    // Most automatic downloads fit in a single Range. Report the incoming
    // stream instead of waiting for all of it before updating the ring.
    return readBody(response, end - start, (received) =>
      progress(((start + received) * size) / total),
    )
  }
  for (let start = 0; start < total; start += partSize) {
    const end = Math.min(start + partSize, total)
    const bytes = await part(start, end)
    if (bytes.length !== end - start) throw new Error('附件分块不完整，请重试')
    if (cache?.save && !cache.cached) parts.push(new Blob([bytes]))
    for (let offset = 0; offset < bytes.length; offset += cipherChunk) {
      const index = (start + offset) / cipherChunk
      const frame = await decrypt(index, bytes.subarray(offset, offset + cipherChunk))
      data.set(frame, index * plainChunk)
      if (core.signal.aborted) return
    }
    if (!progress((end * size) / total)) return
  }
  if (hex(new Uint8Array(await crypto.subtle.digest('SHA-256', data))) !== asset.fileSha256)
    throw new Error('文件摘要不匹配')
  await cache?.save?.(cache.cached ?? new Blob(parts), key)
  return data
}
