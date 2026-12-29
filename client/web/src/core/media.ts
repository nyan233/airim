import type { Core } from './core'
import { readBody } from './client'
import { upload, download, metadata, maxSize, publicThumbnail } from './transfer'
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
  private async preview(item: Attachment, stale: () => boolean, url?: string) {
    const key = 'thumbnail:' + item.resourceId
    let blob = await this.cache.read(key).catch(() => undefined)
    if (stale()) return
    if (!blob) {
      if (!url) return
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
        if (!stale()) void this.cache.write(key, blob, 'thumbnail').catch(() => {})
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
      const asset = await metadata(this.core, resource)
      if (cancelled()) return
      item.name = safeName(asset.filename)
      item.size = Number(asset.size)
      item.mediaType = asset.mediaType
      item.image = item.image && safeImage.test(asset.mediaType)
      if (!manual && !item.image) return
      const kind = cacheKind(item)
      let bytes: Uint8Array<ArrayBuffer> | undefined
      const cached = await this.cache.read(resource.resourceId).catch(() => undefined)
      if (cancelled() || cleared(kind)) return
      if (cached) {
        try {
          bytes = await download(this.core, resource, asset, () => !cancelled(), { cached })
        } catch {
          // Corruption never authorizes an automatic full-size download.
          if (!cancelled() && !cleared(kind))
            await this.cache.write(resource.resourceId, undefined).catch(() => {})
        }
        if (cancelled() || cleared(kind)) return
      }
      if (!bytes && item.image) {
        const url = publicThumbnail(asset.thumbnailUrl)
        if (url && !item.thumbnailUrl && !cleared('thumbnail')) {
          void this.preview(item, previewStale, url)
        }
        if (!manual && item.size >= autoImageLimit) return
      }
      if (!bytes) {
        const progress = (done: number) => {
          if (cancelled()) return false
          item.progress = Math.min(99, Math.floor((done * 100) / item.size))
          return true
        }
        const save = (ciphertext: Blob) => {
          if (!cancelled() && !cleared(kind))
            void this.cache.write(resource.resourceId, ciphertext, kind).catch(() => {})
        }
        bytes = await download(this.core, resource, asset, progress, { save })
      }
      if (!bytes || cancelled() || (item.image && cleared(kind))) return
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
