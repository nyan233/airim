<template>
  <el-button type="text" @click="open">
    <slot /> <i class="el-icon-top-right" aria-hidden="true" />
  </el-button>
</template>
<script>
export default {
  props: { board: { type: String, required: true }, service: String, instance: String },
  methods: {
    open() {
      const params = new URLSearchParams({ from: "now-1h", to: "now" });
      if (this.service) params.set("var-service", this.service);
      if (this.instance) params.set("var-instance", this.instance);
      window.open("/grafana/d/airim-" + encodeURIComponent(this.board) + "/airim?" + params, "_blank", "noopener,noreferrer");
    },
  },
};
</script>
