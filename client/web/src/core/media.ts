import * as media from '../generated/media/api_pb'
import type { Client } from './client'
import type { Attachment, Chat, Message } from '../chat'

export const maxSize = 100 * 1024 * 1024
const autoImageLimit = 8 * 1024 * 1024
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
function chunkSize(asset: media.Asset | undefined) {
  if (
    !asset ||
    asset.mode !== media.Mode.SERVER_ENCRYPTED ||
    !asset.resourceId ||
    asset.size <= 0n ||
    asset.size > BigInt(maxSize) ||
    asset.chunkSize <= 0n ||
    asset.chunkSize > BigInt(maxSize)
  )
    throw new Error('附件信息无效或格式不受支持')
  return Number(asset.chunkSize)
}

export class MediaTransfer {
  private closed = false
  constructor(
    private readonly core: Client,
    private readonly error: (e: unknown) => string,
  ) {}
  close() {
    this.closed = true
  }
  draft = draft

  async upload(item: Attachment) {
    const file = item.file
    if (!file || !item.requestId) throw new Error('请重新选择文件')
    item.progress = 0
    item.error = undefined
    try {
      const { asset, nextChunk } = await this.core.call(
        'media/BeginUpload',
        media.BeginUploadRequestSchema,
        {
          requestId: item.requestId,
          filename: item.name,
          size: BigInt(item.size),
          mediaType: item.mediaType,
          mode: media.Mode.SERVER_ENCRYPTED,
        },
        media.UploadResponseSchema,
      )
      const size = chunkSize(asset)
      if (
        !asset ||
        asset.size !== BigInt(item.size) ||
        nextChunk < 0n ||
        nextChunk > BigInt(Math.ceil(item.size / size))
      )
        throw new Error('上传信息无效')
      const resourceId = asset.resourceId
      if (!asset.ready) {
        for (let i = Number(nextChunk); i * size < item.size; i++) {
          if (this.closed || item.removed) return
          const data = new Uint8Array(await file.slice(i * size, (i + 1) * size).arrayBuffer())
          const sent = await this.core.call(
            'media/UploadChunk',
            media.UploadChunkRequestSchema,
            { resourceId, index: BigInt(i), data },
            media.UploadResponseSchema,
          )
          if (sent.nextChunk !== BigInt(i + 1)) throw new Error('上传进度异常，请重试')
          item.progress = Math.min(99, Math.floor((((i + 1) * size) / item.size) * 100))
        }
        if (this.closed || item.removed) return
        const result = await this.core.call(
          'media/CompleteUpload',
          media.CompleteUploadRequestSchema,
          { resourceId },
          media.UploadResponseSchema,
        )
        if (!result.asset?.ready || result.asset.resourceId !== resourceId) throw new Error('上传未完成，请重试')
      }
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
    if (!manual && (item.error || item.url || (!item.image && item.size))) return
    const resource = {
      resourceId: item.resourceId,
      msgId: row.remoteId,
      ...(chat.groupId ? { groupId: chat.groupId } : { peerId: BigInt(chat.id) }),
    }
    item.progress = 0
    item.error = undefined
    const cancelled = () => this.closed || item.removed || row.recalled
    try {
      const { asset } = await this.core.call(
        'media/Get',
        media.DownloadRequestSchema,
        resource,
        media.AssetResponseSchema,
      )
      if (cancelled()) return
      const size = chunkSize(asset)
      if (!asset?.ready || asset.resourceId !== item.resourceId) throw new Error('附件不可用')
      item.name = safeName(asset.filename)
      item.size = Number(asset.size)
      item.mediaType = asset.mediaType
      item.image = item.image && safeImage.test(asset.mediaType)
      if (!manual && (!item.image || item.size > autoImageLimit)) return
      const chunks: BlobPart[] = []
      for (let i = 0; i * size < item.size; i++) {
        const { data } = await this.core.call(
          'media/DownloadChunk',
          media.DownloadChunkRequestSchema,
          { resource, index: BigInt(i) },
          media.ChunkResponseSchema,
        )
        if (cancelled()) return
        if (data.length !== Math.min(size, item.size - i * size)) throw new Error('附件分块不完整，请重试')
        chunks.push(new Uint8Array(data))
        item.progress = Math.min(100, Math.floor((((i + 1) * size) / item.size) * 100))
      }
      const url = URL.createObjectURL(
        new Blob(chunks, { type: item.image ? asset.mediaType : 'application/octet-stream' }),
      )
      if (item.image) item.url = url
      else {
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
