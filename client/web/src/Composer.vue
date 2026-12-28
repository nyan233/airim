<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import { AtSign, FileText, FolderClosed, Image, Maximize2, Minimize2, SendHorizontal, Smile, X } from '@lucide/vue'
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
const others = computed(() => props.chat.members.filter((id) => id !== 'me'))
const replied = computed(() => props.chat.messages.find((m) => m.id === props.chat.reply))
const ready = computed(() => !props.chat.sending && Boolean(props.chat.draft.trim() || props.chat.files.length))

function insert(value: string) {
  const el = editor.value!
  el.setRangeText(value, el.selectionStart, el.selectionEnd, 'end')
  props.chat.draft = el.value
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
  if (popover.value) popover.value = undefined
  else if (expanded.value) expanded.value = false
  else props.chat.reply = undefined
}
defineExpose({ focus: () => editor.value?.focus() })
</script>

<template>
  <div class="compose-wrap">
    <div class="composer" :class="{ expanded }" @keydown.esc.stop="closeTools">
      <button v-if="popover" class="dismiss" aria-label="关闭选择器" @click="popover = undefined" />
      <div v-if="popover === 'emoji'" class="tool-popover emojis">
        <button v-for="emoji in emojis" :key="emoji" @click="insert(emoji)">{{ emoji }}</button>
      </div>
      <div v-if="popover === 'members'" class="tool-popover mentions">
        <button v-for="id in others" :key="id" @click="insert('@' + people[id].name + ' ')">
          <img class="avatar" :src="portrait(id)" alt="" />
          {{ people[id].name }}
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
        <button
          v-if="!live && chat.kind === 'group'"
          class="icon-btn"
          title="提及成员"
          aria-label="提及成员"
          @click="popover = 'members'"
        >
          <AtSign />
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
          <MediaProgressRing
            v-if="f.progress !== undefined"
            :label="'上传 ' + f.name"
            :value="f.progress"
          />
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
        v-model="chat.draft"
        rows="2"
        aria-label="输入消息"
        placeholder="输入消息…"
        @paste="onPaste"
        @keydown.enter="onEnter"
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
