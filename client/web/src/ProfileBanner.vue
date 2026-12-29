<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import type { ProfileCover } from './chat'
const props = defineProps<{ cover?: ProfileCover }>()
const failed = ref(false)
const image = computed(() => props.cover?.previewUrl)
watch(image, () => failed.value = false)
</script>

<template>
  <div class="profile-banner" :data-palette="cover?.palette" :data-pattern="cover?.pattern">
    <img v-if="image && !failed" :src="image" alt="" @error="failed = true" />
    <slot />
  </div>
</template>

<style scoped>
.profile-banner { isolation: isolate; position: relative; width: 100%; aspect-ratio: 5/2; overflow: hidden; background: linear-gradient(125deg,var(--strong-mint),var(--selected)) }
img, .profile-banner::before { position: absolute; inset: 0; width: 100%; height: 100%; z-index: -1 }
[data-palette=mint] { background: linear-gradient(128deg,#06997b,#63d9b3) }
[data-palette=blue] { background: linear-gradient(128deg,#2665a7,#6dc7e6) }
[data-palette=sunset] { background: linear-gradient(128deg,#c16072,#ffc597) }
[data-palette=violet] { background: linear-gradient(128deg,#705bb9,#c5a4f2) }
[data-pattern=bubbles]::before { content: ''; background: radial-gradient(circle at 25% 25%, transparent 7px,#fff4 7.5px 8.5px,transparent 9px),radial-gradient(circle at 68% 68%,#fff3 0 6px,transparent 6.5px); background-size: 52px 52px }
[data-pattern=stars]::before { content: ''; background: radial-gradient(circle at 8px 8px,#fff6 1.5px,transparent 2px),radial-gradient(circle at 24px 24px,#fff4 1.5px,transparent 2px); background-size: 32px 32px }
</style>
