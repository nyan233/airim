import { shallowRef, watch } from 'vue'
import { workspace } from './context'
import type { VoiceMember, GroupVoice } from './generated/call/api_pb'

// Level events and SyncGroupVoice replace room objects often. Only look up
// public group profiles when the set of displayed participants changes.
export function useVoicePhotos(room: () => GroupVoice | undefined, visible: () => VoiceMember[]) {
  const live = workspace().live!
  const urls = shallowRef(new Map<bigint, string>())
  watch(
    () =>
      [
        room()?.callId,
        ...visible()
          .map((m) => m.userId)
          .sort(),
      ].join('/'),
    async (_, __, invalidate) => {
      const current = room()
      const ids = visible().map((m) => m.userId)
      const chat = current && live.state.chats.find((c) => c.groupId === current.groupId)
      if (!chat || !ids.length) {
        urls.value = new Map()
        return
      }
      let stale = false
      invalidate(() => {
        stale = true
      })
      try {
        const result = await live.groupActions.lookup(chat, ids)
        if (!stale) urls.value = new Map(result.members.map((m) => [m.userId, m.avatarUrl]))
      } catch {
        // A directory failure never prevents joining or talking.
        if (!stale) urls.value = new Map()
      }
    },
    { immediate: true },
  )
  return urls
}
