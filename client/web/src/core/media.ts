import type { Core } from './core'
import { readBody } from './client'
import { upload, download, metadata, maxSize, publicThumbnail, cacheInfo, cachedAsset } from './transfer'
import type { Asset } from '../generated/media/api_pb'
import type { mediaCache, CacheKind } from './vault'
import { releaseThumbnail, type Attachment, type Chat, type Message } from '../chat'

export { maxSize } from './transfer'
const autoImageLimit = 5 * 1024 * 1024
const safeImage = /^image\/(png|jpeg|gif|webp|bmp|avif)$/i

export function draft(file: File): Attachment {
  if (!file.size) throw new Error('无法发送空文件')
  if (file.size > maxSize) throw new Error('每个附件不能超过 100 MiB')
  if (!file.name || /[\0\r\n\\/]/.test(file.name) || new TextEncoder().encode(file.name).length > 255)
    throw new Error('请缩短文件名并移除特殊字符')
  const image = safeImage.test(file.type)
  return {
    name: file.name,
    size: file.size,
    mediaType: file.type || 'application/octet-stream',
    file,
    image,
    requestId: crypto.randomUUID(),
    url: image ? URL.createObjectURL(file) : '',
  }
}

function safeName(name: string) {
  return name.replace(/[\x00-\x1f/\\\u202a-\u202e\u2066-\u2069]/g, '_').trim() || '附件'
}

function describe(item: Attachment, asset: Asset) {
  item.name = safeName(asset.filename)
  item.size = Number(asset.size)
  item.mediaType = asset.mediaType
  item.image = item.image && safeImage.test(asset.mediaType)
}

function cacheKind(item: Attachment): CacheKind {
  if (item.image) return 'image'
  if (item.mediaKind) return item.mediaKind
  // Web senders can also send audio and video as ordinary file messages.
  const type = item.mediaType?.toLowerCase()
  if (type?.startsWith('audio/')) return 'audio'
  if (type?.startsWith('video/')) return 'video'
  return 'file'
}

export class MediaTransfer {
  private closed = false
  constructor(
    private readonly core: Core,
    private readonly error: (e: unknown) => string,
    private readonly cache: ReturnType<typeof mediaCache>,
  ) {}
  close() {
    this.closed = true
  }
  draft = draft

  private revision = 0
  private readonly cleared = new Map<CacheKind, number>()
  usage() {
    return this.cache.usage()
  }
  async clear(selection: ReadonlySet<CacheKind>, chats: Chat[]) {
    if (this.closed) throw new Error('登录状态已变化')
    const revision = ++this.revision
    for (const kind of selection) this.cleared.set(kind, revision)
    const previous = await this.cache.clear(selection)
    if (!selection.has('image') && !selection.has('thumbnail')) return previous
    for (const chat of chats) {
      for (const { attachment: item } of chat.messages) {
        if (!item) continue
        if (selection.has('thumbnail')) releaseThumbnail(item)
        if (selection.has('image') && item.downloaded && item.url) {
          URL.revokeObjectURL(item.url)
          item.url = ''
          item.downloaded = false
        }
      }
    }
    return previous
  }

  // The public preview can finish after the original, a recall, or a clear.
  private async preview(item: Attachment, stale: () => boolean, asset?: Asset) {
    const key = 'thumbnail:' + item.resourceId
    const record = await this.cache.read(key).catch(() => undefined)
    if (stale()) return
    let blob = record?.blob
    if (record?.info && !item.size) {
      try {
        describe(item, cachedAsset(record.info, item.resourceId!))
      } catch {
        blob = undefined
      }
    }
    if (!blob) {
      const url = asset && publicThumbnail(asset.thumbnailUrl)
      if (!url || !asset) return
      try {
        const response = await fetch(url, {
          credentials: 'omit', cache: 'no-store', redirect: 'error',
          signal: AbortSignal.any([this.core.signal, AbortSignal.timeout(12000)]),
        })
        if (!response.ok || Number(response.headers.get('Content-Length')) > 1024 * 1024)
          throw new Error('缩略图不可用')
        const type = response.headers.get('Content-Type')?.split(';')[0] ?? ''
        const data = await readBody(response, 1024 * 1024, () => !stale())
        if (!data.length || !safeImage.test(type)) throw new Error('缩略图无效')
        blob = new Blob([data], { type })
        if (typeof createImageBitmap === 'function') (await createImageBitmap(blob)).close()
        if (!stale()) void this.cache.write(key, blob, 'thumbnail', cacheInfo(asset, true)).catch(() => {})
      } catch {
        // Some object hosts allow <img> but not a cross-origin fetch.
        if (!stale() && !item.url) item.thumbnailUrl = url
        return
      }
    }
    if (!stale() && !item.url) {
      releaseThumbnail(item)
      item.thumbnailUrl = URL.createObjectURL(blob)
    }
  }

  async upload(item: Attachment) {
    const file = item.file
    if (!file || !item.requestId) throw new Error('请重新选择文件')
    item.progress = 0
    item.error = undefined
    try {
      const resourceId = await upload(
        this.core,
        file,
        item.requestId,
        item.mediaType ?? file.type,
        (done) => {
          item.progress = Math.min(99, Math.floor((done * 100) / item.size))
          return !this.closed && !item.removed
        },
      )
      if (!resourceId || this.closed || item.removed) return
      item.resourceId = resourceId
      item.file = undefined
    } catch (e) {
      item.error = this.error(e)
    } finally {
      item.progress = undefined
    }
  }

  // Only visible items request metadata. Ordinary files transfer no bytes until clicked.
  async load(chat: Chat, row: Message, manual = false) {
    const item = row.attachment
    if (
      this.closed ||
      !item?.resourceId ||
      !row.remoteId ||
      row.recalled ||
      item.removed ||
      item.progress !== undefined
    )
      return
    if (item.url || (!manual && item.error)) return
    const started = this.revision
    const cleared = (kind: CacheKind) => (this.cleared.get(kind) ?? 0) > started
    const cancelled = () => this.closed || !!item.removed || !!row.recalled
    const previewStale = () => cancelled() || cleared('thumbnail')
    if (!manual && item.size) {
      // After clearing just the original, reuse a remaining local preview on
      // visible, already authorized rows without starting a network request.
      if (item.downloaded === false && !item.thumbnailUrl) await this.preview(item, previewStale)
      return
    }
    const resource = {
      resourceId: item.resourceId,
      msgId: row.remoteId,
      ...(chat.groupId ? { groupId: chat.groupId } : { peerId: BigInt(chat.id) }),
    }
    item.progress = 0
    item.error = undefined
    try {
      const id = resource.resourceId
      const cached = await this.cache.read(id).catch(() => undefined)
      if (cancelled()) return
      let bytes: Uint8Array<ArrayBuffer> | undefined
      let asset: Asset | undefined
      if (cached?.info && cached.key) {
        try {
          asset = cachedAsset(cached.info, id)
          describe(item, asset)
          const kind = cacheKind(item)
          if (cleared(kind) || (!manual && !item.image)) return
          bytes = await download(this.core, resource, asset, () => !cancelled() && !cleared(kind), {
            cached: cached.blob, key: cached.key,
          })
          if (!bytes || cancelled() || cleared(kind)) return
        } catch {
          if (cancelled()) return
          await this.cache.write(id, undefined).catch(() => {})
          asset = undefined
        }
      }
      if (!asset) {
        if (item.image && !manual && !cached && !previewStale()) {
          await this.preview(item, previewStale)
          if (item.thumbnailUrl) return
        }
        if (cancelled() || cleared(cacheKind(item))) return
        asset = await metadata(this.core, resource)
        if (cancelled()) return
        describe(item, asset)
        const kind = cacheKind(item)
        if (cleared(kind) || (!manual && !item.image)) return
        const info = cacheInfo(asset)
        const save = async (ciphertext: Blob, key: CryptoKey) => {
          if (!cancelled() && !cleared(kind))
            await this.cache.write(id, ciphertext, kind, info, key).catch(() => {})
        }
        // Older entries contain only encrypted frames. Upgrade in place on
        // the first successful authorization, without fetching the object.
        if (cached && !cached.key) {
          try {
            bytes = await download(this.core, resource, asset, () => !cancelled() && !cleared(kind), {
              cached: cached.blob, save,
            })
          } catch {
            if (!cancelled() && !cleared(kind)) await this.cache.write(id, undefined).catch(() => {})
          }
          if (cancelled() || cleared(kind)) return
        }
        if (!bytes && item.image) {
          if (!item.thumbnailUrl && !previewStale()) void this.preview(item, previewStale, asset)
          if (!manual && item.size >= autoImageLimit) return
        }
        if (!bytes) {
          const progress = (done: number) => {
            if (cancelled()) return false
            item.progress = Math.min(99, Math.floor((done * 100) / item.size))
            return true
          }
          bytes = await download(this.core, resource, asset, progress, { save })
        }
      }
      if (!bytes || cancelled() || (item.image && cleared(cacheKind(item)))) return
      const url = URL.createObjectURL(
        new Blob([bytes], { type: item.image ? asset.mediaType : 'application/octet-stream' }),
      )
      if (item.image) {
        releaseThumbnail(item)
        item.url = url
        item.downloaded = true
      } else {
        const link = document.createElement('a')
        link.href = url
        link.download = item.name
        link.click()
        setTimeout(() => URL.revokeObjectURL(url), 30000)
      }
    } catch (e) {
      if (!cancelled()) item.error = this.error(e)
    } finally {
      item.progress = undefined
    }
  }
}
