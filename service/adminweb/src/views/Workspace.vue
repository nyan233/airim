<template>
  <div>
    <div class="page-heading">
      <div class="workspace-title">
        <h1>{{ meta.title }}</h1>
        <span v-if="meta.group === '可观测性'" class="subtle">{{ meta.description }}</span>
      </div>
      <el-tag v-if="meta.id === 'overview'" type="info" effect="plain"
        ><i class="el-icon-date" /> {{ date }}</el-tag
      >
    </div>
    <dashboard v-if="meta.id === 'overview'" /><management
      v-else-if="['users', 'admins', 'roles'].includes(meta.id)"
      :page="meta.id"
    /><invitations v-else-if="meta.id === 'invitations'" /><el-card
      v-else-if="meta.id === 'password'"
      class="password-card"
      shadow="never"
      ><password-form @done="$router.push('/overview')" /></el-card
    ><rate-limits v-else-if="meta.id === 'rate-limits'" />
    <cron-jobs v-else-if="meta.id === 'cronjobs'" />
    <sql-console v-else-if="meta.id === 'sql'" />
    <monitoring v-else-if="meta.id === 'metrics'" />
    <traces v-else-if="meta.id === 'traces'" />
    <logs v-else-if="meta.id === 'logs'" />
    <storage v-else-if="meta.id === 'storage'" />
    <operations v-else :page="meta.id" />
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
    Dashboard, Invitations, Management, Operations, PasswordForm, RateLimits,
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
    date() {
      return new Date().toLocaleDateString("zh-CN", {
        year: "numeric",
        month: "long",
        day: "numeric",
        weekday: "long",
      });
    },
  },
};
</script>
<style scoped>
.workspace-title { display: flex; gap: 12px; align-items: baseline; }
</style>
