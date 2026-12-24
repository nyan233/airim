<template>
  <div>
    <page-header v-if="['overview', 'invitations', 'cronjobs', 'storage', 'users', 'admins', 'roles'].includes(meta.id)" />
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
          {{ $store.state.account.account }}
        </div>
        <password-form @done="$router.push('/overview')" />
      </el-card>
      <rate-limits v-else-if="meta.id === 'rate-limits'" />
      <sql-console v-else-if="meta.id === 'sql'" />
      <monitoring v-else-if="meta.id === 'metrics'" />
      <traces v-else-if="meta.id === 'traces'" />
      <logs v-else-if="meta.id === 'logs'" />
      <operations v-else :page="meta.id" />
    </template>
  </div>
</template>
<script>
import Dashboard from "./Dashboard.vue";
import Invitations from "./Invitations.vue";
import Management from "./Management.vue";
import Operations from "./Operations.vue";
import RateLimits from "./RateLimits.vue";
import PasswordForm from "../components/PasswordForm.vue";
export default {
  components: {
    Dashboard,
    Invitations,
    Management,
    Operations,
    PasswordForm,
    RateLimits,
    CronJobs: () => import("./CronJobs.vue"),
    Storage: () => import("./Storage.vue"),
    SqlConsole: () => import("./SqlConsole.vue"),
    Monitoring: () => import("./Monitoring.vue"),
    Traces: () => import("./Traces.vue"),
    Logs: () => import("./Logs.vue"),
  },
  computed: {
    meta() {
      return this.$route.meta;
    },
  },
};
</script>
