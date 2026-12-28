<script setup lang="ts">
defineProps<{ label: string; value?: number }>()
</script>

<template>
  <svg
    class="media-ring"
    :class="{ waiting: value === undefined }"
    role="progressbar"
    :aria-label="label"
    :aria-valuenow="value"
    width="20"
    height="20"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="2.8"
  >
    <circle cx="12" cy="12" r="10" opacity=".18" />
    <circle
      :key="value === undefined ? 'waiting' : 'measured'"
      class="arc"
      cx="12"
      cy="12"
      r="10"
      pathLength="100"
      transform="rotate(-90 12 12)"
      :stroke-linecap="value === 0 ? 'butt' : 'round'"
      stroke-dasharray="100"
      :stroke-dashoffset="value === undefined ? 75 : 100 - value"
    />
  </svg>
</template>

<style scoped>
.media-ring { color: var(--brand) }
@media (prefers-reduced-motion: no-preference) {
  .waiting { animation: turn 1s linear infinite }
  .media-ring:not(.waiting) .arc { transition: stroke-dashoffset 160ms ease-out }
  @starting-style {
    .media-ring:not(.waiting) .arc { stroke-dashoffset: 100 }
  }
}
@keyframes turn {
  to { transform: rotate(360deg) }
}
</style>
