<script setup lang="ts">
import { computed, ref, shallowRef, watch } from 'vue'
import { ArrowLeft, Ban, Bell, Camera, Check, ChevronRight, Eye, HardDrive, Image, LockKeyhole, Moon, Palette, Pencil, RefreshCw, Settings, ShieldCheck, UserRound, X } from '@lucide/vue'
import { workspace } from './context'
import { QrCode } from '@lucide/vue'
import ContactCode from './ContactCode.vue'
import { type ProfileCover } from './chat'
import { State, type Contact } from './generated/contact/api_pb'
import { profileTitles, type ProfileRoute, type ProfilePage, type TextDraft } from './profileNavigation'
import AvatarEditor from './AvatarEditor.vue'
import ChatPrivacy from './ChatPrivacy.vue'
import MediaCache from './MediaCache.vue'
import NotificationSettings from './notifications/Settings.vue'
import ProfileBanner from './ProfileBanner.vue'
import MediaProgressRing from './MediaProgressRing.vue'

const props = defineProps<{ route: ProfileRoute; narrow: boolean; active?: string }>()
const appVersion = __APP_VERSION__
const emit = defineEmits<{
  visit: [page: ProfilePage, id: string, area: ProfileRoute['area'], replace: boolean]
  back: []
  direct: [id: string]
}>()
const dark = defineModel<boolean>('dark', { required: true })
const enterSends = defineModel<boolean>('enterSends', { required: true })
const draft = defineModel<TextDraft>('draft', { required: true })
const { people, portrait, live } = workspace()
const page = computed(() => props.route.page)
const id = computed(() => props.route.id)
const me = computed(() => id.value === 'me')
const person = computed(() => people[id.value])
const self = computed(() => props.route.area === 'self')
const title = computed(() => page.value === 'profile' && me.value ? '我的资料' : profileTitles[page.value])
const entries = computed(() => self.value ? [
  { page: 'profile', label: '个人资料', icon: UserRound },
  { page: 'background', label: '个人背景', icon: Image },
  ...(live ? [{ page: 'qr', label: '我的二维码', icon: QrCode }] as const : []),
  { page: 'public', label: '对外预览', icon: Eye },
] as const : [
  { page: 'profile', label: '个人资料', icon: UserRound },
  ...(live ? [
    { page: 'defaults', label: '私聊默认设置', icon: LockKeyhole },
    { page: 'blocked', label: '黑名单管理', icon: Ban },
    { page: 'notifications', label: '系统通知', icon: Bell },
    { page: 'mediaCache', label: '媒体缓存', icon: HardDrive },
  ] as const : []),
  { page: 'appearance', label: '外观与输入', icon: Palette },
] as const)
const palettes = { mint:'薄荷', blue:'海蓝', sunset:'晚霞', violet:'雾紫' }
const wall = ref<ProfileCover>()
const file = shallowRef<File>()
const picker = ref<HTMLInputElement>()
const busy = ref(false)
const fetching = ref(false)
const error = ref('')
const relation = ref<Contact>()
const blocked = ref<string[]>([])
const blockedHere = ref(false)
const remark = ref('')
const fields = ['name','signature','mood','gender'] as const
const form = ref({ name:'', signature:'', mood:'', gender:'' })
const original = ref({ ...form.value })
const hasDraft = computed(() => Object.keys(draft.value).length > 0)
function updateDraft() {
  const changes: TextDraft = {}
  for (const field of fields) {
    if (form.value[field] !== original.value[field]) changes[field] = form.value[field]
  }
  draft.value = changes
}
let revision = 0
function go(next: ProfilePage, replace = false) {
  emit('visit', next, id.value, props.route.area, replace)
}
function choose() {
  const input = picker.value!
  if (!input.files?.length) return
  file.value = input.files[0]
  input.value = ''
  if (page.value !== 'background') go('avatar')
}
function explain(e: unknown) {
  return live?.actionError(e) || (e instanceof Error ? e.message : '操作失败，请重试')
}
async function refresh() {
  const turn = ++revision
  error.value = ''
  fetching.value = false
  if (!live) return
  fetching.value = true
  try {
    if (page.value === 'profile') {
      const peer = id.value
      const row = await live.viewProfile(peer)
      if (turn !== revision) return
      relation.value = row ?? undefined
      if (!me.value && !person.value.isBot && row?.state === State.ACCEPTED) {
        const prefs = await live.chatPrivacy(peer)
        if (turn === revision) blockedHere.value = 'blocked' in prefs && !!prefs.blocked
      }
    } else if (page.value === 'blocked') {
      const result = await live.blocked()
      if (turn === revision) blocked.value = result
    }
  } catch (e) {
    if (turn === revision) error.value = explain(e)
  } finally {
    if (turn === revision) fetching.value = false
  }
}
watch(() => props.route, (r, old) => {
  if (old && r.page !== old.page && (old.page === 'avatar' || old.page === 'background')) file.value = undefined
  if (r.id !== old?.id) {
    relation.value = undefined
    blockedHere.value = false
  }
  if (r.page === 'background' && !wall.value) wall.value = { ...people.me.background }
  if (r.page === 'edit') {
    for (const key of fields) {
      original.value[key] = people.me[key] || ''
      form.value[key] = draft.value[key] ?? original.value[key]
    }
  }
  if (r.page === 'remark') remark.value = person.value?.remark ?? ''
  void refresh()
}, { immediate:true })
async function run(action: () => Promise<void>, pop = false) {
  if (busy.value) return
  const start = props.route
  busy.value = true
  error.value = ''
  try {
    await action()
    if (start !== props.route) return
    if (pop) emit('back')
    else await refresh()
  } catch (e) {
    if (start === props.route) error.value = explain(e)
  } finally { busy.value = false }
}
function saveText() {
  void run(async () => {
    if (!form.value.name.trim()) throw new Error('请填写昵称')
    const patch: Partial<typeof form.value> = {}
    for (const field of fields) {
      if (form.value[field] !== original.value[field]) patch[field] = form.value[field].trim()
    }
    if (Object.keys(patch).length) {
      if (live) await live.editProfile(patch)
      else Object.assign(people.me, patch)
    }
    draft.value = {}
  }, true)
}
function preset(palette: string, pattern = '') {
  file.value = undefined
  wall.value = { palette, pattern }
}
function saveWall() {
  void run(async () => {
    const bg = wall.value!
    if (!bg.palette) throw new Error('请选择配色或照片')
    if (live) await live.saveBackground({ palette: bg.palette, pattern: bg.pattern })
    else {
      const old = people.me.background?.previewUrl
      if (old?.startsWith('blob:')) URL.revokeObjectURL(old)
      people.me.background = { ...bg }
    }
    wall.value = undefined
  }, true)
}
function saveRemark() {
  void run(async () => {
    if (live) await live.remark(id.value, remark.value.trim())
    else {
      person.value.remark = remark.value.trim()
    }
  }, true)
}
function block(peer: string, value: boolean) {
  if (value && !confirm('加入黑名单后将无法与对方私聊。确定加入？')) return
  void run(async () => { await live!.block(peer, value) })
}
function logout() {
  if (confirm('退出 ' + people.me.name + ' 的登录？')) void live!.logout()
}
const pending = computed(() => relation.value?.state === State.PENDING && Number(relation.value.expiresAtMs) > Date.now())
const friend = computed(() => !live || relation.value?.state === State.ACCEPTED)
function respond(accept: boolean) {
  const request = relation.value!
  void run(() => live!.respond(request, accept))
}
</script>

<template>
  <section class="account-pages" :class="{ 'peer-panel': route.area === 'peer' }" :aria-label="title">
    <nav v-if="route.area !== 'peer' && (!narrow || page === 'settings')" class="account-directory">
      <header class="account-head">
        <button v-if="narrow" class="icon-btn" aria-label="返回" @click="emit('back')"><ArrowLeft /></button>
        <h2>{{ self ? '我' : '设置' }}</h2>
      </header>
      <div class="account-scroll">
        <template v-for="entry in entries" :key="entry.page">
          <h3 v-if="entry.page === 'defaults'" class="directory-group">聊天与隐私</h3>
          <h3 v-if="entry.page === 'notifications'" class="directory-group">通知与通用</h3>
          <button class="setting" :class="{ selected: page === entry.page }"
            @click="go(entry.page, !narrow)">
            <component :is="entry.icon" />{{ entry.label }}<ChevronRight v-if="narrow" class="end" />
          </button>
        </template>
        <template v-if="!self && live">
          <h3 class="directory-group">连接与账号</h3>
          <button class="setting" @click="live.sync"><RefreshCw />{{ live.state.syncing ? '正在同步…' : '同步消息和通讯录' }}</button>
          <button class="setting signout" @click="logout">退出登录</button>
        </template>
      </div>
    </nav>
    <article v-if="page !== 'settings' || !narrow" class="account-page" :key="page + id">
      <header class="account-head">
        <button class="icon-btn" :aria-label="narrow || route.depth > 1 ? '返回' : '关闭'" @click="emit('back')">
          <ArrowLeft v-if="narrow || route.depth > 1" /><X v-else />
        </button>
        <h2 class="truncate">{{ title }}</h2>
        <button v-if="page === 'profile' && me" class="link-btn" @click="go('edit')"><Pencil :size="16" />编辑</button>
      </header>
      <div class="account-scroll">
        <div class="account-body">
          <input v-if="me" ref="picker" hidden type="file" accept="image/png,image/jpeg,image/webp,image/avif" @change="choose" />
          <template v-if="person && (page === 'profile' || page === 'public')">
            <div class="identity-card">
              <ProfileBanner :cover="person.background">
                <button v-if="person.background?.previewUrl" class="expand-cover" aria-label="查看背景" @click="go('banner')" />
                <button v-if="me && page !== 'public'" class="cover-edit" @click="go('background')"><Camera :size="16" />更换背景</button>
              </ProfileBanner>
              <div class="identity-line">
                <button class="edit-avatar" aria-label="查看头像" @click="go('portrait')"><img class="avatar" :src="portrait(id)" alt="" /></button>
                <div>
                  <h2>{{ person.remark || person.name }}</h2>
                  <p v-if="person.remark">昵称　{{ person.name }}</p>
                  <small v-if="person.mood">{{ person.mood }}</small>
                  <p v-else-if="!me && !fetching && !error && friend && !person.isBot">已是好友</p>
                </div>
              </div>
              <p v-if="person.signature" class="profile-signature">{{ person.signature }}</p>
              <p v-if="person.gender" class="profile-signature">性别　{{ person.gender === 'male' ? '男' : person.gender === 'female' ? '女' : '其他' }}</p>
            </div>
            <div class="account-block draft-prompt" v-if="me && page === 'profile' && hasDraft">
              有未保存的修改
              <button class="link-btn" @click="go('edit')">继续编辑</button>
              <button class="link-btn" @click="draft = {}">放弃修改</button>
            </div>
            <div v-if="me && page === 'profile'" class="account-block">
              <button v-if="live" class="setting" @click="go('qr')"><QrCode />我的二维码<ChevronRight class="end" /></button>
              <button class="setting" @click="picker?.click()"><Camera />更换头像<ChevronRight class="end" /></button>
              <button class="setting" @click="go('background')"><Image />个人背景<ChevronRight class="end" /></button>
              <button class="setting" @click="go('public')"><Eye />对外预览<ChevronRight class="end" /></button>
              <button v-if="narrow && self" class="setting" @click="emit('visit','settings','me','settings',false)"><Settings />设置<ChevronRight class="end" /></button>
            </div>
            <div v-if="!me && !person.isBot && !fetching && !error" class="account-block">
              <template v-if="friend">
                <button v-if="id !== active && !blockedHere" class="primary full" @click="emit('direct',id)">发消息</button>
                <button class="setting" @click="go('remark')"><Pencil />设置备注<ChevronRight class="end" /></button>
                <button v-if="live" class="setting" @click="go('privacy')"><ShieldCheck />会话与隐私<ChevronRight class="end" /></button>
                <button v-if="live" class="setting signout" :disabled="busy" @click="block(id,!blockedHere)"><Ban />{{ blockedHere ? '移出黑名单' : '加入黑名单' }}</button>
              </template>
              <template v-else-if="pending">
                <p v-if="relation?.requestedBy === live?.state.owner">等待对方通过</p>
                <template v-else>
                  <button class="setting" :disabled="busy" @click="respond(true)">接受</button>
                  <button class="setting" :disabled="busy" @click="respond(false)">拒绝</button>
                </template>
              </template>
              <button v-else class="primary full" :disabled="busy" @click="run(() => live!.add(id))">发送好友申请</button>
            </div>
          </template>
          <img v-else-if="page === 'portrait' || page === 'banner'" class="large-photo" :src="page === 'portrait' ? portrait(id) : person?.background?.previewUrl" alt="" />
          <form v-else-if="page === 'edit'" class="account-block profile-form" @input="updateDraft" @change="updateDraft" @submit.prevent="saveText">
            <label>昵称<input v-model="form.name" maxlength="32" required /></label>
            <label>性别<select v-model="form.gender"><option value="">不设置</option><option value="male">男</option><option value="female">女</option><option value="other">其他</option></select></label>
            <label>个性签名<textarea v-model="form.signature" /></label>
            <label>心情<input v-model="form.mood" /></label>
            <button class="primary full" :disabled="busy">保存资料</button>
          </form>
          <form v-else-if="page === 'remark'" class="account-block profile-form" @submit.prevent="saveRemark">
            <label>备注名<input v-model="remark" maxlength="80" /></label>
            <p>仅自己可见，清空后显示对方昵称。</p>
            <button class="primary full" :disabled="busy">保存</button>
          </form>
          <div v-else-if="page === 'background' || page === 'avatar'" class="account-block">
            <template v-if="page === 'background'">
              <ProfileBanner v-if="!file" :cover="wall" />
              <div class="palette-grid">
                <button v-for="(label,key) in palettes" :key="key" :disabled="busy" :aria-label="label" :aria-pressed="!file && wall?.palette === key" @click="preset(key)">
                  <ProfileBanner :cover="{palette:key}"><Check v-if="!file && wall?.palette === key" /></ProfileBanner>
                </button>
              </div>
              <div v-if="!file && wall?.palette && wall.palette !== 'default'" class="patterns">
                <button v-for="(label,key) in {'':'无图案',bubbles:'气泡',stars:'星点'}" :key="key" :aria-pressed="(wall.pattern || '') === key" :disabled="busy" @click="preset(wall.palette, key)">{{ label }}</button>
              </div>
              <button class="setting" :disabled="busy" @click="picker?.click()"><Image />选择照片</button>
              <p>能查看你资料的人都能看到此背景，包括非好友。</p>
              <button v-if="!file" class="primary full" :disabled="busy || !wall?.palette" @click="saveWall">保存并展示</button>
              <button class="link-btn reset-wall" :disabled="busy" @click="preset('default')">恢复默认</button>
            </template>
            <AvatarEditor v-if="file" :file="file" :background="page === 'background'" @replace="picker?.click()" @saving="busy = $event" @close="file = undefined; wall = undefined; emit('back')" />
            <button v-else-if="page === 'avatar'" class="setting" @click="picker?.click()">选择头像</button>
          </div>
          <ContactCode v-else-if="page === 'qr' && live" :live="live" />
          <div v-else-if="page === 'blocked'" class="account-block">
            <p v-if="!blocked.length && !fetching && !error">暂无黑名单联系人</p>
            <button v-for="peer in blocked" :key="peer" class="setting" :disabled="busy" @click="block(peer,false)">
              {{ people[peer]?.remark || people[peer]?.name || '用户 ' + peer }}<span class="end">移出</span>
            </button>
          </div>
          <div v-else-if="page === 'appearance' || (!live && page === 'settings')" class="account-block">
            <button class="setting" role="switch" :aria-checked="dark" @click="dark = !dark"><Moon />深色模式<i class="switch" /></button>
            <button v-if="!narrow" class="setting" role="switch" :aria-checked="enterSends" @click="enterSends = !enterSends">电脑端按 Enter 发送<i class="switch" /></button>
          </div>
          <div v-else-if="live" class="account-block">
            <NotificationSettings v-if="page === 'notifications'" :live="live" />
            <MediaCache v-else-if="page === 'mediaCache'" :media="live.media" :chats="live.state.chats" />
            <ChatPrivacy v-else-if="page === 'privacy' || page === 'defaults' || page === 'settings'" :live="live" :peer="page === 'privacy' ? id : undefined" />
          </div>
          <MediaProgressRing v-if="fetching || busy" label="处理中" />
          <p v-if="error" role="alert" class="form-error">{{ error }} <button v-if="!busy" class="link-btn" @click="refresh">刷新</button></p>
          <p class="account-version">AirIM v{{ appVersion }}</p>
        </div>
      </div>
    </article>
  </section>
</template>
