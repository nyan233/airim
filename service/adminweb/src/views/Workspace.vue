<template>
  <div>
    <dashboard v-if="meta.id === 'overview'" />
    <management v-else-if="['users', 'admins', 'roles'].includes(meta.id)" :page="meta.id" />
    <invitations v-else-if="meta.id === 'invitations'" />
    <cron-jobs v-else-if="meta.id === 'cronjobs'" />
    <storage v-else-if="meta.id === 'storage'" />
    <template v-else>
      <page-header />
      <el-card v-if="meta.id === 'password'" class="password-card" shadow="never">
        <div class="password-account">
          <console-icon name="password" />
          {{ state.account?.account }}
        </div>
        <password-form @done="$router.push('/overview')" />
      </el-card>
      <rate-limits v-else-if="meta.id === 'rate-limits'" />
      <call-relay v-else-if="meta.id === 'call-relay'" />
      <sys-push v-else-if="meta.id === 'syspush'" />
      <sql-console v-else-if="meta.id === 'sql'" />
      <monitoring v-else-if="meta.id === 'metrics'" />
      <traces v-else-if="meta.id === 'traces'" />
      <logs v-else-if="meta.id === 'logs'" />
      <operations v-else :page="meta.id" />
    </template>
  </div>
</template>
<script lang="ts">
import { defineAsyncComponent, defineComponent } from "vue";
import { state } from "../store";
import Dashboard from "./Dashboard.vue";
import PasswordForm from "../components/PasswordForm.vue";
export default defineComponent({
  setup: () => ({ state }),
  components: {
    Dashboard,
    Invitations: defineAsyncComponent(() => import("./Invitations.vue")),
    Management: defineAsyncComponent(() => import("./Management.vue")),
    Operations: defineAsyncComponent(() => import("./Operations.vue")),
    PasswordForm,
    RateLimits: defineAsyncComponent(() => import("./RateLimits.vue")),
    CallRelay: defineAsyncComponent(() => import("./CallRelay.vue")),
    SysPush: defineAsyncComponent(() => import("./SysPush.vue")),
    CronJobs: defineAsyncComponent(() => import("./CronJobs.vue")),
    Storage: defineAsyncComponent(() => import("./Storage.vue")),
    SqlConsole: defineAsyncComponent(() => import("./SqlConsole.vue")),
    Monitoring: defineAsyncComponent(() => import("./Monitoring.vue")),
    Traces: defineAsyncComponent(() => import("./Traces.vue")),
    Logs: defineAsyncComponent(() => import("./Logs.vue")),
  },
  computed: {
    meta() {
      return this.$route.meta;
    },
  },
});
</script>
