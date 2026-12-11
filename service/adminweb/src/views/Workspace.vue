<template>
  <div>
    <div class="page-heading">
      <div>
        <div class="page-eyebrow">{{ meta.group }}</div>
        <h1>{{ meta.title }}</h1>
        <p>{{ meta.description }}</p>
      </div>
      <el-tag v-if="meta.id === 'overview'" type="info" effect="plain"
        ><i class="el-icon-date" /> {{ date }}</el-tag
      >
    </div>
    <dashboard v-if="meta.id === 'overview'" /><management
      v-else-if="['users', 'admins', 'roles'].includes(meta.id)"
      :page="meta.id"
    /><el-card
      v-else-if="meta.id === 'password'"
      class="password-card"
      shadow="never"
      ><password-form @done="$router.push('/overview')" /></el-card
    ><operations v-else :page="meta.id" />
  </div>
</template>
<script>
import Dashboard from "./Dashboard.vue";
import Management from "./Management.vue";
import Operations from "./Operations.vue";
import PasswordForm from "../components/PasswordForm.vue";
export default {
  components: { Dashboard, Management, Operations, PasswordForm },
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
