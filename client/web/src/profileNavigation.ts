import { computed, nextTick, ref, type Ref } from 'vue'

export const profileTitles = {
  qr: '我的二维码',
  profile: '个人资料', edit: '编辑个人资料', avatar: '更换头像', background: '个人背景',
  remark: '设置备注', privacy: '会话与隐私', settings: '设置', defaults: '私聊默认设置',
  notifications: '系统通知', appearance: '外观与输入', mediaCache: '媒体缓存', blocked: '黑名单管理',
  public: '对外预览', portrait: '查看头像', banner: '查看背景', details: '聊天详情', search: '查找聊天记录',
}
export type ProfilePage = keyof typeof profileTitles
export type TextDraft = Partial<Record<'name' | 'gender' | 'mood' | 'signature', string>>
export interface ProfileRoute {
  page: ProfilePage
  id: string
  area: 'self' | 'settings' | 'peer'
  depth: number
}

// Keep sensitive page data and drafts out of browser history. Only restore
// entries created by this instance of the signed-in app.
export function useProfileNavigation(narrow: Ref<boolean>) {
  const owner = crypto.getRandomValues(new Uint32Array(3)).join('.')
  const route = ref<ProfileRoute>()
  const detail = computed(() => route.value?.page === 'details' || route.value?.page === 'search' ? route.value.page : undefined)
  const account = computed(() => detail.value ? undefined : route.value)
  const frames = new Map<number, {route: ProfileRoute; focus?: WeakRef<HTMLElement>; scroll: number}>()
  const scrollArea = () => document.querySelector('.account-page .account-scroll, .detail-body') ||
    document.querySelector('.account-directory .account-scroll')
  let key = 0
  let serial = 0
  const rememberScroll = () => {
    const frame = frames.get(key)
    if (frame) frame.scroll = scrollArea()?.scrollTop ?? 0
  }
  function visit(page: ProfilePage, id = 'me', area: ProfileRoute['area'] = route.value?.area ?? (id === 'me' ? 'self' : 'peer'), replace = false) {
    const old = route.value
    if (old?.page === page && old.id === id && old.area === area) return
    rememberScroll()
    const focus = replace && old ? frames.get(key)?.focus :
      document.activeElement instanceof HTMLElement ? new WeakRef(document.activeElement) : undefined
    if (old && replace) frames.delete(key)
    if (area === 'settings' && page === 'settings' && !narrow.value) page = 'defaults'
    route.value = { page, id, area, depth: (old?.depth ?? 0) + (replace && old ? 0 : 1) }
    key = ++serial
    frames.set(key, { route: route.value, focus, scroll: 0 })
    const state = { ...history.state, workspace: owner, key }
    if (replace && old) history.replaceState(state, '')
    else history.pushState(state, '')
    nextTick(() => {
      const el = scrollArea()
      if (el) el.scrollTop = 0
      document.querySelector<HTMLElement>('.account-head button')?.focus({ preventScroll: true })
    })
  }
  function back() {
    if (route.value && history.state?.workspace === owner) history.back()
    else route.value = undefined
  }
  function restore() {
    const previous = frames.get(key)
    rememberScroll()
    key = history.state?.workspace === owner ? history.state.key : 0
    const frame = frames.get(key)
    route.value = frame?.route
    nextTick(() => {
      const el = scrollArea()
      if (el) el.scrollTop = frame?.scroll ?? 0
      const focus = previous?.focus?.deref()
      if (focus?.isConnected) focus.focus({ preventScroll: true })
    })
  }
  function clear() {
    if (!route.value) return
    frames.clear()
    route.value = undefined
    key = 0
    history.replaceState(history.state?.airim ? { airim: history.state.airim } : null, '')
  }
  return { route, detail, account, visit, back, restore, clear }
}
