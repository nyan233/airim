<template>
  <svg class="console-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor"
    stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
    <path :d="paths[name]" />
  </svg>
</template>

<script lang="ts">
import { defineComponent } from "vue";
// Page icons use route IDs so navigation, recent pages and shortcuts stay in sync.
const paths: Record<string, string> = {
  "call-relay": "M12 12v9M8 21h8M9 7a4.5 4.5 0 0 0 0 7m6-7a4.5 4.5 0 0 1 0 7M6 4a9 9 0 0 0 0 13M18 4a9 9 0 0 1 0 13M11 10h2v2h-2z",
  overview: "M3 4h7v8H3zM14 4h7v5h-7zM3 16h7v5H3zM14 13h7v8h-7z",
  users: "M15 21v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2M13 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M17 4a3.4 3.4 0 0 1 0 6.5M18 15a4 4 0 0 1 3 4v2",
  invitations: "M4 5h16a1 1 0 0 1 1 1v3a3 3 0 0 0 0 6v3a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1v-3a3 3 0 0 0 0-6V6a1 1 0 0 1 1-1ZM14 5v2m0 4v2m0 4v2",
  admins: "M12 2 4 5v6q0 7 8 11 8-4 8-11V5zM8.6 11.7l2.5 2.6 4.5-4.8",
  roles: "M14.5 14.5a6 6 0 1 0-5-5L3 16v5h5v-3h3v-2l2-2M16.5 7.5h.01",
  metrics: "M3 4v16h18M6 14l4-5 4 3 6-7",
  traces: "M3 3h7v6H3zM14 15h7v6h-7zM6.5 9v6q0 3 3 3H14M14 6h7m-4-3 4 3-4 3",
  logs: "M5 3h10l4 4v14H5zM14 3v5h5M9 12h6m-6 4h6",
  services: "M5 3h14q2 0 2 2v3q0 2-2 2H5q-2 0-2-2V5q0-2 2-2ZM5 14h14q2 0 2 2v3q0 2-2 2H5q-2 0-2-2v-3q0-2 2-2ZM7 6.5h.3M7 17.5h.3",
  queues: "M8 3h8v6H8zM2 16h7v5H2zM15 16h7v5h-7zM12 9v3m-6.5 4v-4h13v4",
  syspush: "M4 17q2-3 2-7a6 6 0 0 1 12 0q0 4 2 7H4ZM10 20a2.5 2.5 0 0 0 4 0M12 2v2",
  cronjobs: "M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 7v5l4 2",
  "rate-limits": "M3.4 18a10 10 0 1 1 17.2 0H3.4ZM12 14l4-5M7 10l1 1M12 6v1",
  sql: "M20 6a8 3 0 1 1-16 0 8 3 0 1 1 16 0Zm0 0v12a8 3 0 0 1-16 0V6m0 6a8 3 0 0 0 16 0",
  storage: "M3 6q0-2 2-2h5l2 3h7q2 0 2 2v9q0 2-2 2H5q-2 0-2-2zM3 10h18",
  config: "M3 7h4m5 0h9M3 17h9m5 0h4M12 7a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0ZM17 17a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0Z",
  bots: "M12 4v3M10 4h4M6 7h12q2 0 2 2v9q0 2-2 2H6q-2 0-2-2V9q0-2 2-2zM4 12H2m20 0h-2M9 12v1m6-1v1m-5 3h4",
  password: "M5 10h14v11H5zM8 10V7a4 4 0 0 1 8 0v3M12 14v3",
  sidebar: "M4 3.5h16q1.5 0 1.5 1.5v14q0 1.5-1.5 1.5H4q-1.5 0-1.5-1.5V5q0-1.5 1.5-1.5ZM9 4v16",
  history: "M3 4v6h6M3.5 10a9 9 0 1 1 .7 6M12 7v5l3 2",
  copy: "M10 9h9q2 0 2 2v8q0 2-2 2h-9q-2 0-2-2v-8q0-2 2-2ZM4 15q-1 0-1-2V5q0-2 2-2h8q2 0 2 2",
  enter: "M20 5v7a3 3 0 0 1-3 3H4M9 10l-5 5 5 5",
};
export default defineComponent({
  props: { name: { type: String, required: true } },
  computed: {
    paths: () => paths,
  },
});
</script>
