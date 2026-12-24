import type { Core } from './core'
import { upload, download, metadata, maxSize } from './transfer'
import type { Attachment, Chat, Message } from '../chat'

export { maxSize } from './transfer'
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
export class MediaTransfer {
  private closed = false
  constructor(private readonly core: Core, private readonly error: (e: unknown) => string) {}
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
      const asset = await metadata(this.core, resource)
      if (cancelled()) return
      item.name = safeName(asset.filename)
      item.size = Number(asset.size)
      item.mediaType = asset.mediaType
      item.image = item.image && safeImage.test(asset.mediaType)
      if (!manual && (!item.image || item.size > autoImageLimit)) return
      const bytes = await download(this.core, resource, asset, (done) => {
        item.progress = Math.floor((done * 100) / item.size)
        return !cancelled()
      })
      if (!bytes || cancelled()) return
      const url = URL.createObjectURL(
        new Blob([bytes], { type: item.image ? asset.mediaType : 'application/octet-stream' }),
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
