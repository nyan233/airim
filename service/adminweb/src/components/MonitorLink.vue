<template>
  <el-button type="text" :loading="busy" @click="open">
    <slot /> <i class="el-icon-top-right" aria-hidden="true" />
  </el-button>
</template>
<script>
import { sessionKey } from "../store";

export default {
  props: { board: { type: String, required: true }, service: String, instance: String },
  data: () => ({ busy: false }),
  methods: {
    async open() {
      if (this.busy) return;
      const tab = window.open("about:blank", "_blank");
      if (!tab) return this.$message.error("请允许管理台打开新标签页后重试");
      tab.opener = null;
      const token = this.$store.state.token;
      this.busy = true;
      try {
        // A new browsing context may inherit a copy of the opener's storage.
        tab.sessionStorage.removeItem(sessionKey);
        const response = await fetch("/grafana/session", {
          method: "POST", headers: { ADMIN_SESSION_ID: token },
          signal: AbortSignal.timeout(12000), redirect: "error",
        });
        if (token !== this.$store.state.token) throw Error("管理会话已变更，请重新打开");
        if (response.status === 401) this.$store.commit("session");
        if (response.status !== 204) throw Error({
          401: "管理会话已过期，请重新登录",
          403: "没有监控访问权限，请联系管理员",
          429: "请求过于频繁，请稍后重试",
        }[response.status] || "监控服务暂时不可用，请稍后重试");
        const params = new URLSearchParams({ from: "now-1h", to: "now" });
        if (this.service) params.set("var-service", this.service);
        if (this.instance) params.set("var-instance", this.instance);
        tab.location.replace("/grafana/d/airim-" + this.board + "/airim?" + params);
      } catch (e) {
        tab.close();
        this.$message.error(e.name === "Error" ? e.message : "无法连接监控服务，请稍后重试");
      } finally {
        this.busy = false;
      }
    },
  },
};
</script>
