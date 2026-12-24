<template>
  <el-form label-position="top" @submit.prevent="submit">
    <el-form-item label="当前密码" for="current_password">
      <el-input
        id="current_password"
        v-model="form.current_password"
        type="password"
        show-password
        autocomplete="current-password"
        required
      />
    </el-form-item>
    <el-form-item label="新密码" for="new_password">
      <el-input
        id="new_password"
        v-model="form.new_password"
        type="password"
        show-password
        autocomplete="new-password"
        required
      />
      <span class="hint">12–72 字节，改密后其他管理会话将失效</span>
    </el-form-item>
    <el-form-item label="确认新密码" for="confirm">
      <el-input
        id="confirm"
        v-model="confirm"
        type="password"
        show-password
        autocomplete="new-password"
        required
      />
    </el-form-item>
    <el-alert v-if="error" :title="error" type="error" :closable="false" />
    <el-button type="primary" native-type="submit" :loading="busy">保存新密码</el-button>
  </el-form>
</template>
<script lang="ts">
import { ElMessage } from "element-plus";
import { defineComponent } from "vue";
import { setSession } from "../store";
import { api, asError } from "../api";
export default defineComponent({
  emits: ["done"],
  data: () => ({
    form: { current_password: "", new_password: "" },
    confirm: "",
    busy: false,
    error: "",
  }),
  methods: {
    async submit() {
      if (this.busy) return;
      this.error = "";
      const size = new TextEncoder().encode(this.form.new_password).length;
      if (size < 12 || size > 72) {
        this.error = "新密码须包含 12–72 字节";
        return;
      }
      if (this.confirm !== this.form.new_password) {
        this.error = "两次输入的新密码不一致";
        return;
      }
      this.busy = true;
      try {
        const session = await api("ChangePassword", this.form);
        if (!session.session_token || !session.account) throw Error("管理服务未返回新会话");
        setSession({
          token: session.session_token,
          account: session.account,
        });
        ElMessage.success("密码已更新");
        this.$emit("done");
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
  },
});
</script>
