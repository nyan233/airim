<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { X } from '@lucide/vue'
defineProps<{ title: string; lightbox?: boolean; locked?: boolean }>()
const emit = defineEmits<{ close: [] }>()
const modal = ref<HTMLDialogElement>()
onMounted(() => modal.value?.showModal())
</script>

<template>
  <dialog
    ref="modal"
    :aria-label="title"
    :class="{ lightbox }"
    @cancel.prevent="!locked && emit('close')"
    @click.self="!locked && emit('close')"
  >
    <div class="modal-inner">
      <slot name="header">
        <header>
          <h2 class="truncate">{{ title }}</h2>
          <button class="icon-btn" aria-label="关闭" :disabled="locked" @click="emit('close')"><X :size="20" /></button>
        </header>
      </slot>
      <slot />
    </div>
  </dialog>
</template>
