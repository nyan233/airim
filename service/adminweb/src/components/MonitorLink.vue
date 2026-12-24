<template>
  <el-button link type="primary" @click="open">
    <slot /> <el-icon aria-hidden="true"><TopRight /></el-icon>
  </el-button>
</template>
<script lang="ts">
import { TopRight } from "@element-plus/icons-vue";
import { defineComponent } from "vue";
export default defineComponent({
  components: { TopRight },
  props: { board: { type: String, required: true }, service: String, instance: String },
  methods: {
    open() {
      const params = new URLSearchParams({ from: "now-1h", to: "now" });
      if (this.service) params.set("var-service", this.service);
      if (this.instance) params.set("var-instance", this.instance);
      window.open("/grafana/d/airim-" + encodeURIComponent(this.board) + "/airim?" + params, "_blank", "noopener,noreferrer");
    },
  },
});
</script>
