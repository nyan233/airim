<script setup lang="ts">
import { ref } from 'vue'

defineProps<{ name: string; url?: string }>()
const failed = ref<string>()
</script>

<template>
  <span class="voice-face" aria-hidden="true">
    <img v-if="url && url !== failed" :src="url" alt="" loading="lazy" @error="failed = url" />
    <template v-else>{{ Array.from(name.trim())[0] || '?' }}</template>
  </span>
</template>

<style scoped>
.voice-face {
  display: inline-grid;
  place-items: center;
  flex: none;
  width: var(--face, 42px);
  height: var(--face, 42px);
  background: #138465;
  color: white;
  font-size: calc(var(--face, 42px) * 0.43);
  border-radius: 50%;
  overflow: hidden;
}
img {
  width: 100%;
  height: 100%;
}
</style>
