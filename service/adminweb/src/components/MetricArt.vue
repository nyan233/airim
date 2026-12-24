<template>
  <svg viewBox="0 0 108 94" aria-hidden="true" fill="none" stroke="currentColor"
    stroke-width="1.4" stroke-linejoin="round" :class="kind">
    <path opacity=".5" stroke-dasharray="2 3" d="M3 62 56 88l48-23M6 31 54 6l47 24" />
    <g v-if="kind === 'services'">
      <g v-for="y in [34, 20, 6]" :key="y" :transform="'translate(0 ' + y + ')'">
        <path d="M15 26v7l39 18 39-18v-7" fill="currentColor" fill-opacity=".13" />
        <path d="M15 26 54 8l39 18-39 18z" fill="var(--surface)" />
        <path d="M15 26 54 8l39 18-39 18z" fill="currentColor" :fill-opacity="y === 6 ? .22 : .08" />
        <path d="M54 44v7M23 32l5 2" />
      </g>
    </g>
    <g v-else-if="kind === 'devices'">
      <path d="m9 66 46 20 43-21-43-17z" fill="currentColor" fill-opacity=".08" stroke-dasharray="2 3" />
      <path d="M17 56V25l48-17v42L17 70Z" fill="currentColor" fill-opacity=".13" />
      <path d="m17 60 48-19m-31 31 15-6M41 60v9" />
      <path d="M56 78V33l31-12 5 3v45L61 82z" fill="var(--surface)" />
      <path d="M61 82V36l31-12v45z" fill="currentColor" fill-opacity=".2" />
      <path d="m56 33 5 3m13 35 5-2M26 40q8-12 16-6m-13 9q5-7 10-4m-6 7 1-1" />
    </g>
    <g v-else>
      <path d="m22 24 28-14 29 13-2 20q-2 23-26 35C29 66 23 49 22 24Z" fill="currentColor" fill-opacity=".1" />
      <path d="m30 25 28-14 29 13-2 20q-2 23-26 35C37 67 31 50 30 25Z" fill="var(--surface)" />
      <path d="m30 25 28-14 29 13-2 20q-2 23-26 35C37 67 31 50 30 25Z" fill="currentColor" fill-opacity=".2" />
      <path d="m47 44 8 8 16-20" stroke-width="3.5" stroke-linecap="round" />
    </g>
  </svg>
</template>
<script lang="ts">
import { defineComponent } from "vue";
export default defineComponent({ props: { kind: String } });
</script>
<style scoped>
svg { width: min(39%, 128px); position: absolute; bottom: 6px; right: 4px; opacity: .9; }
.services { color: var(--accent-text); }
.devices { color: var(--success); }
.permissions { color: #8061df; }
@media (max-width: 1100px) { svg { width: 34%; bottom: 13px; } }
@media (max-width: 700px) { svg { width: 68px; bottom: 5px; right: 10px; } }
@media (max-width: 375px) { svg { width: 51px; bottom: 11px; } }
</style>
