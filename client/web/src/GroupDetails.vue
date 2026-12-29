<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, shallowRef, watch } from 'vue'
import { Camera, ChevronRight, Search } from '@lucide/vue'
import { workspace } from './context'
import type { Chat } from './chat'
import { Role, type Member } from './generated/group/api_pb'
import { historyRule, roleName, memberName } from './core/groups'
import Modal from './Modal.vue'
import AvatarEditor from './AvatarEditor.vue'
import MediaProgressRing from './MediaProgressRing.vue'

const props = defineProps<{ chat: Chat; target?: string; photo?: boolean }>()
const emit = defineEmits<{ close: []; search: [] }>()
const { live, people, portrait } = workspace()
const api = live!.groupActions
const chat = props.chat
const info = computed(() => chat.group)
const self = computed(() => info.value?.self)
const admin = computed(() => (self.value?.role ?? 0) >= Role.ADMIN)
const selected = shallowRef<Member>()
const members = shallowRef<Member[]>([])
const query = ref(''),
  filter = ref('all'),
  next = ref(0n),
  loading = ref(false)
const busy = ref(false),
  error = ref(''),
  searchError = ref(''),
  mode = ref('')
let serial = 0,
  timer: ReturnType<typeof setTimeout>,
  disposed = false
const name = ref(''),
  description = ref(''),
  card = ref(''),
  limit = ref('100')
const cardVersion = ref(0n)
const expected = ref(0n),
  newPhoto = ref<string>(),
  localPhoto = ref('')
const file = shallowRef<File>(),
  input = ref<HTMLInputElement>(),
  progress = ref<number>()
const picks = ref<string[]>([]),
  friends = ref<string[]>([]),
  friendQuery = ref('')
const ids = new Map<string, string>()
function request(key: string) {
  if (!ids.has(key)) ids.set(key, crypto.randomUUID())
  return ids.get(key)!
}
function close() {
  mode.value = ''
  file.value = undefined
  error.value = ''
  if (localPhoto.value) URL.revokeObjectURL(localPhoto.value)
  localPhoto.value = ''
  newPhoto.value = undefined
}
function open(view: string, m?: Member) {
  close()
  selected.value = m
  mode.value = view
  name.value = chat.name
  description.value = info.value?.description ?? ''
  limit.value = String(info.value?.newMemberHistoryLimit ?? 100)
  card.value = self.value?.card ?? ''
  cardVersion.value = self.value?.version ?? 0n
  expected.value = info.value?.profileVersion ?? 0n
  ids.clear()
}
async function search(more = false) {
  const current = ++serial
  loading.value = true
  searchError.value = ''
  const after = more ? next.value : 0n
  if (!more) {
    members.value = []
    next.value = 0n
  }
  try {
    const page = await api.search(
      chat,
      query.value.trim(),
      after,
      filter.value === 'admin' ? Role.ADMIN : filter.value === 'owner' ? Role.OWNER : undefined,
      filter.value === 'muted' ? true : undefined,
    )
    if (current !== serial || disposed) return
    members.value = more ? [...members.value, ...page.members] : page.members
    next.value = page.nextUserId
  } catch (e) {
    if (current === serial) searchError.value = live!.actionError(e)
  } finally {
    if (current === serial) loading.value = false
  }
}
watch([query, filter], () => {
  serial++
  clearTimeout(timer)
  timer = setTimeout(() => search(), 170)
})
async function run(action: () => Promise<void>, exit = true) {
  if (busy.value) return
  busy.value = true
  error.value = ''
  try {
    await action()
    if (disposed) return
    if (exit) {
      close()
      void search()
    }
  } catch (e) {
    error.value = live!.actionError(e)
    if (chat.groupId) void api.load(chat).catch(() => {})
  } finally {
    busy.value = false
  }
}
onMounted(() =>
  run(async () => {
    await api.load(chat)
    if (props.photo) open('群头像')
    if (props.target) {
      const result = await api.lookup(chat, [BigInt(props.target)])
      if (result.members.length) open('群成员资料', result.members[0])
      else error.value = '该成员已离群'
    }
    await search()
  }, false),
)
onUnmounted(() => {
  disposed = true
  serial++
  clearTimeout(timer)
  close()
})

function change(label: string, m: Member, patch: { role?: Role; muted?: boolean } | null) {
  if (
    !window.confirm(
      chat.name +
        ' · ' +
        label +
        ' ' +
        memberName(m) +
        '（' +
        m.userId +
        '）？' +
        (patch ? '' : '退出或移出后将不能访问群历史及附件。'),
    )
  )
    return
  void run(async () => {
    await api.change(chat, m, patch, request(label))
    if (m.userId === live!.state.owner && !patch) emit('close')
  })
}
function update(patch: Parameters<typeof api.update>[1]) {
  void run(() => api.update(chat, patch, expected.value, request(JSON.stringify(patch))))
}
const validLimit = computed(() => /^\d+$/.test(limit.value) && Number(limit.value) <= 0xffffffff)
function selectFile() {
  const f = input.value?.files?.[0]
  if (f) file.value = f
  if (input.value) input.value.value = ''
}
async function crop(data: Blob, id: string) {
  progress.value = 0
  try {
    const uploaded = await api.uploadAvatar(chat, data, id, (n) => (progress.value = Math.min(n * 100, 100)))
    if (disposed) return
    newPhoto.value = uploaded
    if (localPhoto.value) URL.revokeObjectURL(localPhoto.value)
    localPhoto.value = URL.createObjectURL(data)
  } finally {
    progress.value = undefined
  }
}
function add() {
  open('添加成员')
  picks.value = []
  friendQuery.value = ''
  friends.value = []
  void run(async () => {
    const candidates = Object.keys(people).filter((id) => people[id].friend && !people[id].isBot && id !== 'me')
    for (let i = 0; i < candidates.length; i += 100) {
      const batch = candidates.slice(i, i + 100)
      const page = await api.lookup(chat, batch.map(BigInt))
      const current = new Set(page.members.map((m) => String(m.userId)))
      friends.value.push(...batch.filter((id) => !current.has(id)))
    }
  }, false)
}
function submitMembers() {
  const n = Number(limit.value)
  if (!window.confirm('直接添加 ' + picks.value.length + ' 人？' + historyRule(n))) return
  void run(async () => {
    const errors: string[] = []
    for (const id of [...picks.value]) {
      if (disposed) return
      try {
        await api.add(chat, BigInt(id), n, request(id))
        picks.value = picks.value.filter((x) => x !== id)
        friends.value = friends.value.filter((x) => x !== id)
      } catch (e) {
        errors.push(people[id].name + ' · ' + live!.actionError(e))
      }
    }
    await api.load(chat)
    if (errors.length) throw new Error(errors.join('，'))
  })
}
</script>

<template>
  <div class="room">
    <section>
      <div class="row">
        <button class="picture" aria-label="查看群头像" @click="open('群头像')">
          <img class="avatar" :src="portrait(chat.id)" alt="" /><Camera v-if="admin" :size="19" />
        </button>
        <div class="grow">
          <strong class="truncate">{{ chat.name }}</strong
          ><small>{{ chat.memberCount }} 位成员 · {{ self ? roleName(self.role) : '读取中' }}</small>
        </div>
        <button v-if="admin" class="link-btn" @click="open('编辑群资料')">编辑</button>
      </div>
      <p>{{ info?.description || '暂无群简介' }}</p>
    </section>
    <p v-if="error && !mode" role="alert">{{ error }}</p>
    <section v-if="admin">
      <h3>群管理</h3>
      <button class="setting" @click="open('新成员可见历史消息')">
        新成员可见历史消息<small class="end">{{ info?.newMemberHistoryLimit ?? 100 }} 条</small
        ><ChevronRight :size="16" />
      </button>
      <button
        class="setting"
        role="switch"
        :aria-checked="!!info?.muted"
        :disabled="busy"
        @click="open('全员禁言')"
      >
        全员禁言<i class="switch" />
      </button>
    </section>
    <section>
      <div class="row">
        <h3 class="grow">群成员 · {{ chat.memberCount }}</h3>
        <button v-if="admin" class="link-btn" @click="add">＋ 添加成员</button>
      </div>
      <div class="row">
        <input v-model="query" class="grow" placeholder="搜群名片或用户 ID" aria-label="搜索群成员" />
        <select v-model="filter" aria-label="成员筛选">
          <option value="all">全部</option>
          <option value="owner">群主</option>
          <option value="admin">管理员</option>
          <option value="muted">已禁言</option>
        </select>
      </div>
      <button v-for="m in members" :key="String(m.userId)" class="row person" @click="open('群成员资料', m)">
        <img v-if="m.avatarUrl" class="avatar" :src="m.avatarUrl" alt="" /><span v-else class="initial">{{
          Array.from(memberName(m))[0]
        }}</span>
        <span class="grow truncate">{{ memberName(m) }}</span
        ><small>{{ m.userId }}</small
        ><small v-if="m.role > 1 || m.muted">{{ m.muted ? '禁言' : roleName(m.role) }}</small>
      </button>
      <MediaProgressRing v-if="loading" label="加载成员" />
      <button v-else-if="searchError" @click="search()">{{ searchError }} · 重试</button>
      <button v-else-if="next" class="link-btn" @click="search(true)">查看更多</button>
      <p v-else-if="!members.length">无匹配成员</p>
    </section>
    <section>
      <h3>我的设置</h3>
      <button class="setting" @click="open('我的群名片')">
        我的群名片<small class="end truncate">{{ self?.card }}</small
        ><ChevronRight :size="16" />
      </button>
      <button
        class="setting"
        role="switch"
        :aria-checked="!!chat.pinned"
        :disabled="busy"
        @click="run(() => api.preferences(chat, { pinned: !chat.pinned }), false)"
      >
        置顶聊天<i class="switch" />
      </button>
      <button
        class="setting"
        role="switch"
        :aria-checked="!!chat.muted"
        :disabled="busy"
        @click="run(() => api.preferences(chat, { muted: !chat.muted }), false)"
      >
        消息免打扰<i class="switch" />
      </button>
      <button
        v-if="chat.unread"
        class="setting"
        @click="
          live?.readGroup(
            chat,
            chat.messages.flatMap((m) => (m.remoteId ? [m.remoteId] : [])),
            true,
          )
        "
      >
        全部标为已读
      </button>
      <button class="setting" @click="emit('search')"><Search />查找聊天记录</button>
      <button
        class="setting danger"
        v-if="self && self.role !== Role.OWNER"
        @click="change('退出群聊', self, null)"
      >
        退出群聊
      </button>
      <small v-else-if="self">群主不能直接退出群聊</small>
    </section>
    <Modal
      v-if="mode"
      :title="file ? '裁剪群头像' : mode"
      :locked="busy || progress !== undefined"
      @close="file ? (file = undefined) : close()"
    >
      <div class="room form">
        <input
          ref="input"
          hidden
          type="file"
          accept="image/jpeg,image/png,image/webp,image/avif"
          @change="selectFile"
        />
        <AvatarEditor
          v-if="file"
          :file="file"
          :save-image="crop"
          @replace="input?.click()"
          @close="file = undefined"
        />
        <template v-else-if="mode === '群头像' || mode === '编辑群资料'">
          <img v-if="newPhoto !== ''" class="large" :src="localPhoto || portrait(chat.id)" alt="群头像" />
          <p v-else>使用默认群头像</p>
          <div v-if="admin" class="row">
            <button class="link-btn" @click="input?.click()">更换头像</button>
            <button v-if="info?.avatarFileId || localPhoto" @click="newPhoto = ''">恢复默认</button>
          </div>
          <template v-if="mode === '编辑群资料'">
            <label>群名<input v-model="name" maxlength="80" /></label>
            <label>群简介<textarea v-model="description" maxlength="500" rows="3" /></label>
          </template>
          <button
            v-if="admin && (mode === '编辑群资料' || newPhoto !== undefined)"
            class="primary"
            :disabled="busy || !name.trim()"
            @click="update({ ...(mode === '编辑群资料' ? { name, description } : {}), avatarFileId: newPhoto })"
          >
            保存
          </button>
        </template>
        <template v-else-if="mode === '全员禁言'">
          <p>
            {{ info?.muted ? '关闭全员禁言后，个人禁言仍然生效。' : '开启后仅群主和未被单独禁言的管理员可发言。' }}
          </p>
          <button class="primary" :disabled="busy" @click="update({ muted: !info?.muted })">
            {{ info?.muted ? '关闭' : '开启' }}全员禁言
          </button>
        </template>
        <template v-else-if="mode === '新成员可见历史消息'">
          <p>只影响之后入群的成员。入群后的消息不受限制。</p>
          <label>入群前最多可查看（条）<input v-model="limit" inputmode="numeric" /></label>
          <div class="row">
            <button v-for="n in [0, 10, 100, 500]" :key="n" class="link-btn" @click="limit = String(n)">
              {{ n }}{{ n === 100 ? '（默认）' : '' }}
            </button>
          </div>
          <p>{{ validLimit ? historyRule(Number(limit)) : '请输入非负整数' }}</p>
          <button
            class="primary"
            :disabled="busy || !validLimit"
            @click="update({ newMemberHistoryLimit: Number(limit) })"
          >
            保存
          </button>
        </template>
        <template v-else-if="mode === '我的群名片' && self">
          <input v-model="card" maxlength="32" aria-label="我的群名片" /><button @click="card = people.me.name">
            使用当前昵称
          </button>
          <button
            class="primary"
            :disabled="busy || !card.trim()"
            @click="run(() => api.card(chat, card, cardVersion, request(card)))"
          >
            保存
          </button>
        </template>
        <template v-else-if="mode === '群成员资料' && selected">
          <strong>{{ memberName(selected) }}（{{ selected.userId }}）</strong>
          <p>
            {{ selected.name || people[String(selected.userId)]?.name }} · {{ roleName(selected.role) }} ·
            {{
              selected.muted ? '已禁言' : info?.muted && selected.role === Role.MEMBER ? '全员禁言中' : '可发言'
            }}
          </p>
          <template v-if="self && self.role > selected.role && !selected.isBot">
            <button @click="change(selected.muted ? '解除禁言' : '禁言', selected, { muted: !selected.muted })">
              {{ selected.muted ? '解除禁言' : '禁言' }}
            </button>
            <button
              v-if="self.role === Role.OWNER"
              @click="
                change(selected.role === Role.ADMIN ? '撤销管理员' : '设为管理员', selected, {
                  role: selected.role === Role.ADMIN ? Role.MEMBER : Role.ADMIN,
                })
              "
            >
              {{ selected.role === Role.ADMIN ? '撤销管理员' : '设为管理员' }}
            </button>
            <button class="danger" @click="change('移出群聊', selected, null)">移出群聊</button>
          </template>
        </template>
        <template v-else-if="mode === '添加成员'">
          <p>{{ historyRule(Number(limit)) }}</p>
          <input v-model="friendQuery" placeholder="搜索好友" />
          <p v-if="!busy && !friends.length">没有可添加的好友</p>
          <label
            class="row"
            v-for="id in friends.filter((i) => (people[i].name + i).includes(friendQuery))"
            :key="id"
            ><input type="checkbox" v-model="picks" :value="id" />{{ people[id].name }} · {{ id }}</label
          >
          <button class="primary" :disabled="busy || !picks.length" @click="submitMembers">
            直接添加 {{ picks.length }} 人
          </button>
        </template>
        <MediaProgressRing v-if="busy || progress !== undefined" label="处理中" :value="progress" />
        <p role="alert" v-if="error">{{ error }}</p>
      </div>
    </Modal>
  </div>
</template>

<style scoped>
.room section {
  border-bottom: 1px solid var(--outline);
  padding: 12px 0;
}
.room h3 {
  font-weight: 600;
  font-size: 14px;
}
.room .row {
  display: flex;
  align-items: center;
  gap: 9px;
  min-height: 44px;
}
.room .grow {
  min-width: 0;
  flex: 1;
}
.room strong {
  display: block;
}
.room .person {
  width: 100%;
  text-align: left;
}
.room .person:hover {
  background: var(--hover);
}
.room .person .avatar,
.initial {
  width: 32px;
  height: 32px;
}
.initial {
  display: grid;
  place-items: center;
  background: var(--selected);
  color: var(--brand);
  border-radius: 10px;
}
.room .picture {
  position: relative;
  --avatar: 56px;
}
.picture svg {
  position: absolute;
  bottom: -1px;
  right: -1px;
  background: var(--brand);
  color: white;
  border-radius: 50%;
  padding: 2px;
}
.room p,
.room small {
  color: var(--secondary);
  font-size: 13px;
  overflow-wrap: anywhere;
  white-space: pre-wrap;
}
.room .danger,
.room [role='alert'] {
  color: var(--red);
}
.room p {
  margin: 9px 0;
  line-height: 1.6;
}
.room input:not([type='checkbox'], [type='range']),
.room textarea,
.room select {
  padding: 10px;
  border-radius: 9px;
  background: var(--soft);
  border: 1px solid var(--outline);
  font: inherit;
  color: inherit;
  min-width: 0;
}
.room .large {
  max-width: 100%;
  width: 230px;
  margin: auto;
  border-radius: 20%;
}
.room.form {
  display: grid;
  gap: 14px;
  max-height: 75dvh;
  overflow: auto;
  min-width: 0;
}
.room.form button {
  min-height: 42px;
}
.room.form label > input:not([type='checkbox']),
.room textarea {
  display: block;
  width: 100%;
  margin-top: 6px;
}
.room :focus-visible {
  outline: 2px solid var(--brand);
}
</style>
