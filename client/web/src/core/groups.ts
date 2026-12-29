import type { Chat } from '../chat'
import { group, Role, type Group, type Member } from '../generated/group/api_pb'
import { user } from '../generated/user/api_pb'
import type { Core } from './core'
import { download, metadata, upload } from './transfer'

export function applyGroup(chat: Chat, info: Group) {
  if (chat.group && info.revision < chat.group.revision) return
  if (chat.group?.avatarFileId !== info.avatarFileId) releaseAvatar(chat)
  Object.assign(chat, {
    group: info,
    name: info.name,
    groupId: info.groupId,
    memberCount: Number(info.memberCount),
  })
}
export function releaseAvatar(chat: Chat) {
  if (chat.groupAvatar) URL.revokeObjectURL(chat.groupAvatar)
  chat.groupAvatar = undefined
}
export function speakingRestriction(chat: Chat) {
  if (!chat.group?.self || chat.group.canSend) return ''
  return chat.group.self.muted ? '你已被禁言，草稿已保留' : '全员禁言中，仅群主和管理员可发言'
}
export const roleName = (role: Role) => (role === Role.OWNER ? '群主' : role === Role.ADMIN ? '管理员' : '成员')
export const memberName = (m: Member) => m.card || m.name || '成员' + m.userId
export const historyRule = (n = 100) =>
  n === 0 ? '新成员只能查看入群后的消息。' : '新成员最多可查看入群前最近 ' + n + ' 条消息。'

type ProfilePatch = {
  name?: string
  description?: string
  muted?: boolean
  avatarFileId?: string
  newMemberHistoryLimit?: number
}
export class GroupActions {
  constructor(
    private core: Core,
    private refresh: () => Promise<void>,
  ) {}

  async load(chat: Chat) {
    const { group: info } = await this.core.rpc(group.method.get, { groupId: chat.groupId })
    if (!info?.self) throw new Error('暂时无法获取群成员权限')
    applyGroup(chat, info)
    return info
  }
  async preferences(chat: Chat, patch?: { muted?: boolean; pinned?: boolean }) {
    const { preferences } = patch
      ? await this.core.rpc(user.method.setConversationPreferences, { groupId: chat.groupId, ...patch })
      : await this.core.rpc(user.method.getConversationPreferences, { groupId: chat.groupId })
    if (preferences) Object.assign(chat, { muted: preferences.muted, pinned: preferences.pinned })
  }
  async avatar(chat: Chat) {
    const resourceId = chat.group?.avatarFileId
    if (!resourceId || chat.groupAvatar || chat.loadingAvatar) return
    chat.loadingAvatar = true
    try {
      const resource = { resourceId, avatarGroupId: chat.groupId, msgId: 0n }
      const asset = await metadata(this.core, resource)
      if (asset.purpose !== 'group_avatar' || asset.size > 5n * 1024n * 1024n) return
      const bytes = await download(this.core, resource, asset, () => !this.core.signal.aborted)
      if (bytes && !this.core.signal.aborted && chat.group?.avatarFileId === resourceId)
        chat.groupAvatar = URL.createObjectURL(new Blob([bytes], { type: 'image/png' }))
    } finally {
      chat.loadingAvatar = false
      if (chat.group?.avatarFileId !== resourceId) void this.avatar(chat).catch(() => {})
    }
  }
  async uploadAvatar(chat: Chat, data: Blob, requestId: string, progress: (n: number) => void) {
    const id = await upload(
      this.core,
      new File([data], 'group.png', { type: 'image/png' }),
      requestId,
      'image/png',
      (n) => {
        progress(n / data.size)
        return !this.core.signal.aborted
      },
      undefined,
      chat.groupId,
    )
    if (!id) throw new Error('头像上传已中断')
    return id
  }
  search(chat: Chat, query = '', afterUserId = 0n, role?: Role, muted?: boolean) {
    return this.core.rpc(group.method.searchMembers, {
      groupId: chat.groupId,
      query,
      afterUserId,
      role,
      muted,
      limit: 20,
    })
  }
  lookup(chat: Chat, userIds: bigint[]) {
    return this.core.rpc(group.method.lookupMembers, { groupId: chat.groupId, userIds })
  }
  async update(chat: Chat, patch: ProfilePatch, expectedVersion: bigint, requestId: string) {
    const { group: info } = await this.core.rpc(group.method.update, {
      groupId: chat.groupId,
      ...patch,
      expectedVersion,
      requestId,
    })
    if (!info) throw new Error('群资料保存结果未知')
    applyGroup(chat, info)
    void this.avatar(chat).catch(() => {})
  }
  async card(chat: Chat, card: string, expectedVersion: bigint, requestId: string) {
    await this.core.rpc(group.method.setMyCard, { groupId: chat.groupId, card, expectedVersion, requestId })
    await this.load(chat)
  }
  async change(chat: Chat, m: Member, patch: { role?: Role; muted?: boolean } | null, requestId: string) {
    const common = { groupId: chat.groupId, userId: m.userId, expectedVersion: m.version, requestId }
    if (patch) await this.core.rpc(group.method.setMember, { ...common, ...patch })
    else await this.core.rpc(group.method.removeMember, common)
    if (chat.group?.self?.userId === m.userId && !patch) await this.refresh()
    else await this.load(chat)
  }
  add(chat: Chat, userId: bigint, expectedHistoryLimit: number, requestId: string) {
    return this.core.rpc(group.method.addMember, {
      groupId: chat.groupId,
      userId,
      expectedHistoryLimit,
      requestId,
    })
  }
}
