<script setup lang="ts">
import { computed, nextTick, ref, onUnmounted } from 'vue'
import { FileText, FolderClosed, Image, Maximize2, Minimize2, SendHorizontal, Smile, X } from '@lucide/vue'
import { content, type Chat } from './chat'
import { workspace } from './context'
import MediaProgressRing from './MediaProgressRing.vue'
const { live, people, portrait } = workspace()

const props = defineProps<{ chat: Chat; enterSends: boolean }>()
const emit = defineEmits<{ send: []; attach: [files: FileList]; remove: [index: number] }>()
const editor = ref<HTMLTextAreaElement>()
const filePicker = ref<HTMLInputElement>()
const imagePicker = ref<HTMLInputElement>()
const expanded = ref(false)
const popover = ref<'emoji' | 'members'>()
const emojis =
  '😄 😁 😂 😊 😆 😉 🥹 😍 🥰 😎 🥳 🤔 😅 😭 😮 😴 😜 🤩 🙌 👏 👍 👌 💪 🙏 ❤️ 🔥 🌟 🎉 🍃 🌸 🌞 🍉 ☕ 🍰 🐶 🐱 🎵 🚲 🏕️ 📸'.split(
    ' ',
  )
import { editDraft, targetAt } from './core/mentions'
import { memberName, roleName, speakingRestriction } from './core/groups'
type Candidate = { id: string; label: string; avatar: string; role: string }
const choices = ref<Candidate[]>([]),
  selected = ref(0),
  note = ref('')
const disabledReason = computed(() => speakingRestriction(props.chat))
let request = 0,
  timer: ReturnType<typeof setTimeout>
let token: ReturnType<typeof targetAt>
let before: { start: number; end: number } | undefined
function cancelPicker() {
  request++
  clearTimeout(timer)
  token = undefined
  if (popover.value === 'members') popover.value = undefined
}
function queryMembers() {
  cancelPicker()
  const el = editor.value
  if (!el || disabledReason.value || props.chat.kind !== 'group' || el.selectionStart !== el.selectionEnd) return
  token = targetAt(el.value, el.selectionStart)
  if (!token) return
  const version = request,
    q = token.query
  selected.value = 0
  choices.value = []
  popover.value = 'members'
  note.value = '正在查找成员…'
  timer = setTimeout(async () => {
    try {
      const chat = props.chat
      let rows: Candidate[]
      if (live) {
        const recent = q
          ? []
          : [
              ...new Set(
                chat.messages
                  .slice(-50)
                  .reverse()
                  .filter((m) => m.from !== 'me' && !m.recalled)
                  .map((m) => BigInt(m.from)),
              ),
            ].slice(0, 12)
        const [result, known] = await Promise.all([
          live.groupActions.search(chat, q),
          recent.length ? live.groupActions.lookup(chat, recent) : undefined,
        ])
        const members = new Map([...(known?.members ?? []), ...result.members].map((m) => [m.userId, m]))
        const ordered = [...new Set([...recent, ...members.keys()])].flatMap((id) => members.get(id) ?? [])
        rows = ordered
          .filter((m) => m.userId !== live.state.owner && !m.isBot)
          .map((m) => ({
            id: String(m.userId),
            label: memberName(m),
            role: roleName(m.role),
            avatar: m.avatarUrl || (people[String(m.userId)]?.avatar ? portrait(String(m.userId)) : ''),
          }))
      } else
        rows = chat.members
          .filter((id) => id !== 'me' && people[id].name.includes(q))
          .map((id) => ({ id, label: people[id].name, role: '', avatar: portrait(id) }))
      if (version !== request) return
      choices.value = rows
      note.value = rows.length ? '' : '没有找到群成员'
    } catch (e) {
      if (version === request) note.value = live?.actionError(e) ?? '搜索失败'
    }
  }, 120)
}
onUnmounted(cancelPicker)
function choose(row: Candidate) {
  const el = editor.value!
  if (!token || disabledReason.value) return
  const { start, end, query } = token
  if (el.value.slice(start, end) !== '@' + query) return cancelPicker()
  const chat = props.chat
  if (live && new Set([...(chat.mentions ?? []).map((t) => String(t.id)), row.id]).size > 16) {
    note.value = '一条消息最多提及 16 人'
    return
  }
  const label = '@' + row.label
  el.setRangeText(label + ' ', start, end, 'end')
  editDraft(chat, el.value, start, end)
  if (live) {
    chat.mentions ??= []
    chat.mentions.push({ start, end: start + label.length, id: BigInt(row.id), label })
    chat.mentions.sort((a, b) => a.start - b.start)
  }
  cancelPicker()
  el.focus()
}
function beforeInput() {
  const el = editor.value!
  before = { start: el.selectionStart, end: el.selectionEnd }
}
function changeText(e: Event) {
  const el = editor.value!,
    chat = props.chat
  const delta = el.value.length - chat.draft.length
  const start = Math.min(before?.start ?? el.selectionStart, el.selectionStart)
  const end = Math.max(before?.end ?? start, start - delta)
  editDraft(chat, el.value, start, end)
  before = undefined
  if (!(e as InputEvent).isComposing && (e as InputEvent).inputType !== 'insertFromPaste') queryMembers()
  else cancelPicker()
}
function key(e: KeyboardEvent) {
  if (e.isComposing || e.keyCode === 229) return
  const el = editor.value!,
    pos = el.selectionStart
  if (e.key === 'Backspace' && pos === el.selectionEnd) {
    const m = props.chat.mentions?.find((t) => t.end === pos)
    if (m) {
      e.preventDefault()
      el.setRangeText('', m.start, m.end, 'end')
      editDraft(props.chat, el.value, m.start, m.end)
      cancelPicker()
      return
    }
  }
  if (popover.value === 'members' && choices.value.length) {
    const len = choices.value.length
    if (e.key === 'ArrowUp' || e.key === 'ArrowDown') {
      e.preventDefault()
      selected.value = (selected.value + (e.key === 'ArrowUp' ? -1 : 1) + len) % len
      nextTick(() =>
        document.querySelector('.mentions [aria-selected=true]')?.scrollIntoView({ block: 'nearest' }),
      )
      return
    }
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault()
      choose(choices.value[selected.value])
      return
    }
  }
  if (['ArrowLeft', 'ArrowRight', 'Home', 'End'].includes(e.key)) cancelPicker()
  if (e.key === 'Enter') onEnter(e)
}
const replied = computed(() => props.chat.messages.find((m) => m.id === props.chat.reply))
const ready = computed(() => !props.chat.sending && Boolean(props.chat.draft.trim() || props.chat.files.length))

function insert(value: string) {
  const el = editor.value!
  const { selectionStart, selectionEnd } = el
  el.setRangeText(value, selectionStart, selectionEnd, 'end')
  editDraft(props.chat, el.value, selectionStart, selectionEnd)
  popover.value = undefined
  el.focus()
}
function pick(e: Event) {
  const target = e.target as HTMLInputElement
  if (target.files?.length) emit('attach', target.files)
  target.value = ''
  editor.value?.focus()
}
function onPaste(e: ClipboardEvent) {
  if (!e.clipboardData?.files.length) return
  e.preventDefault()
  emit('attach', e.clipboardData.files)
}
function submit() {
  if (ready.value) {
    popover.value = undefined
    expanded.value = false
    emit('send')
  }
  nextTick(() => editor.value?.focus())
}
function onEnter(e: KeyboardEvent) {
  if (e.isComposing || e.keyCode === 229 || e.shiftKey) return
  if ((props.enterSends && !matchMedia('(max-width: 720px)').matches) || e.ctrlKey || e.metaKey) {
    e.preventDefault()
    submit()
  }
}
function closeTools() {
  if (popover.value) {
    cancelPicker()
    popover.value = undefined
  } else if (expanded.value) expanded.value = false
  else props.chat.reply = undefined
}
defineExpose({ focus: () => editor.value?.focus() })
</script>

<template>
  <div v-if="disabledReason" class="notice" role="status">{{ disabledReason }}</div>
  <div v-else class="compose-wrap">
    <div class="composer" :class="{ expanded }" @keydown.esc.stop="closeTools">
      <button v-if="popover" class="dismiss" aria-label="关闭选择器" @click="closeTools" />
      <div v-if="popover === 'emoji'" class="tool-popover emojis">
        <button v-for="emoji in emojis" :key="emoji" @click="insert(emoji)">{{ emoji }}</button>
      </div>
      <div v-if="popover === 'members'" class="tool-popover mentions" role="listbox" aria-label="选择提及的群成员">
        <span v-if="note" role="status">{{ note }}</span>
        <button
          v-for="(m, i) in choices"
          :key="m.id"
          role="option"
          :aria-selected="selected === i"
          @mousedown.prevent
          @click="choose(m)"
        >
          <img v-if="m.avatar" class="avatar" :src="m.avatar" alt="" />
          <span v-else class="initial" aria-hidden="true">{{ Array.from(m.label)[0] }}</span>
          <span class="truncate">{{ m.label }}</span
          ><small>{{ m.id }} {{ m.role }}</small>
        </button>
      </div>
      <div class="toolbar">
        <button class="icon-btn" title="表情" aria-label="表情" @click="popover = 'emoji'"><Smile /></button>
        <button class="icon-btn" title="发送图片" aria-label="发送图片" @click="imagePicker?.click()">
          <Image />
        </button>
        <button class="icon-btn" title="发送文件" aria-label="发送文件" @click="filePicker?.click()">
          <FolderClosed />
        </button>
        <input
          ref="imagePicker"
          type="file"
          :accept="live ? 'image/png,image/jpeg,image/webp,image/gif,image/bmp,image/avif' : 'image/*'"
          hidden
          multiple
          @change="pick"
        />
        <input ref="filePicker" type="file" hidden multiple @change="pick" />
        <button
          class="icon-btn expand"
          :title="expanded ? '收起输入框' : '展开输入框'"
          :aria-label="expanded ? '收起输入框' : '展开输入框'"
          @click="expanded = !expanded"
        >
          <Minimize2 v-if="expanded" />
          <Maximize2 v-else />
        </button>
      </div>
      <div v-if="replied" class="compose-reply">
        <span class="truncate">{{ people[replied.from].name }}：{{ content(replied) }}</span>
        <button class="icon-btn" aria-label="取消回复" @click="chat.reply = undefined"><X :size="16" /></button>
      </div>
      <div v-if="chat.files.length" class="files">
        <div v-for="(f, i) in chat.files" :key="f.requestId ?? f.url" class="pending-file">
          <img v-if="f.image" :src="f.url" alt="" />
          <FileText v-else :size="21" />
          <span class="truncate">{{ f.name }}</span>
          <MediaProgressRing v-if="f.progress !== undefined" :label="'上传 ' + f.name" :value="f.progress" />
          <button
            class="icon-btn"
            :aria-label="'移除 ' + f.name"
            :disabled="chat.sending"
            @click="emit('remove', i)"
          >
            <X :size="16" />
          </button>
        </div>
      </div>
      <div v-if="chat.files[0]?.error" class="upload-error" role="alert">
        {{ chat.files[0].error }} · 重新发送可继续上传
      </div>
      <textarea
        ref="editor"
        :value="chat.draft"
        @beforeinput="beforeInput"
        @input="changeText"
        @compositionend="queryMembers"
        @click="cancelPicker"
        rows="2"
        aria-label="输入消息"
        :placeholder="chat.kind === 'group' ? '输入消息，输入 @ 选择成员' : '输入消息…'"
        @paste="onPaste"
        @keydown="key"
      />
      <div class="send-line">
        <span>{{ enterSends ? 'Enter 发送，Shift + Enter 换行' : 'Ctrl + Enter 发送' }}</span>
        <button class="primary send" :aria-disabled="!ready" @click="submit">
          {{ chat.sending ? '发送中' : chat.files[0]?.error ? '重试' : '发送' }}
          <SendHorizontal :size="16" />
        </button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.tool-popover.mentions {
  width: min(340px, 90vw);
  max-height: min(42dvh, 350px);
  overflow: auto;
  display: block;
}
.mentions button[aria-selected='true'] {
  background: var(--selected);
  color: var(--brand);
}
.mentions button {
  min-height: 44px;
}
.mentions .initial {
  width: 34px;
  height: 34px;
  flex: none;
  display: grid;
  place-items: center;
  background: var(--strong-mint);
  color: var(--brand);
  border-radius: 9px;
}
.mentions small {
  margin-left: auto;
  white-space: nowrap;
}
</style>
