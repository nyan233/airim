<template>
  <el-dialog
    :title="created ? '分配角色 · ' + form.account : '新建管理员'"
    v-model="visible"
    width="480px"
    :close-on-click-modal="false"
    :close-on-press-escape="!busy"
    :show-close="!busy"
    @opened="focusAccount"
    @closed="closed"
  >
    <el-form v-if="visible" label-position="top" @submit.prevent="submit">
      <template v-if="!created">
        <el-form-item label="账号" for="new-admin-account" required>
          <el-input id="new-admin-account" ref="account" v-model="form.account" :disabled="busy" required />
          <span class="hint">3–32 位字母、数字或下划线</span>
        </el-form-item>
        <el-form-item label="临时密码" for="new-admin-password" required>
          <el-input id="new-admin-password" ref="password" v-model="form.password" :disabled="busy"
            type="password" show-password autocomplete="new-password" required />
          <span class="hint">12–72 字节，首次登录必须改密</span>
        </el-form-item>
      </template>
      <el-alert v-else class="created-notice" type="info" :closable="false" show-icon
        :title="busy ? '账号已创建，正在确认角色授权…' : '账号已创建，重试前会先核对当前角色。'" />
      <el-form-item label="分配角色" for="edit-assignment" :required="!!created">
        <role-select v-model="form.role" :roles="roles" :optional="!created && !loading && !loadError"
          :placeholder="loading ? '正在加载角色…' : '选择角色，可搜索名称或 ID'"
          :disabled="busy || loading || !roles.length" />
        <span v-if="loadError" class="hint">
          {{ loadError }}
          <el-button link type="primary" :disabled="busy" @click="loadRoles">重新加载</el-button>
          <span v-if="!created">也可先创建账号。</span>
        </span>
        <span v-else-if="!loading && !roles.length" class="hint">暂无可分配角色</span>
        <span v-else-if="!created" class="hint">可按角色名称或 ID 搜索，也可以稍后分配。</span>
      </el-form-item>
      <el-form-item v-if="form.role || created" label="授权原因" for="new-admin-reason" required>
        <el-input id="new-admin-reason" ref="reason" v-model="form.reason" type="textarea" :rows="2"
          :disabled="busy" placeholder="说明分配该角色的原因，记录到审计日志" required />
      </el-form-item>
      <el-alert v-if="error" :title="error" type="error" :closable="false" />
      <div class="dialog-actions">
        <el-button :disabled="busy" @click="visible = false">{{ created ? "关闭" : "取消" }}</el-button>
        <el-button native-type="submit" type="primary" :loading="busy"
          :disabled="!!created && (!created.id || !form.role || loading || !!loadError)">
          {{ created ? "重试授权" : form.role ? "创建并授权" : "创建" }}
        </el-button>
      </div>
    </el-form>
  </el-dialog>
</template>

<script lang="ts">
import type { Account, RoleOption } from "../types";
import { ElMessage, type InputInstance } from "element-plus";
import { useTemplateRef, defineComponent } from "vue";
import { api, asError } from "../api";
import { listAssignableRoles } from "../adminRoles";
import RoleSelect from "./RoleSelect.vue";

const blankForm = () => ({ account: "", password: "", role: "", reason: "" });

export default defineComponent({
  emits: ["created"],
  setup: () => ({
    accountRef: useTemplateRef<InputInstance>("account"),
    passwordRef: useTemplateRef<InputInstance>("password"),
    reasonRef: useTemplateRef<InputInstance>("reason"),
  }),
  components: { RoleSelect },
  data: () => ({
    visible: false,
    busy: false,
    form: blankForm(),
    roles: [] as RoleOption[],
    loading: false,
    loadError: "",
    created: null as Partial<Account> | null,
    trigger: null as HTMLElement | null,
    error: "",
  }),
  methods: {
    open() {
      this.trigger = document.activeElement as HTMLElement | null;
      this.form = blankForm();
      this.created = null;
      this.error = "";
      this.roles = [];
      this.visible = true;
      this.loadRoles();
    },
    focusAccount() {
      this.accountRef?.focus();
    },
    closed() {
      this.form.password = "";
      if (this.trigger?.isConnected) this.trigger.focus({ preventScroll: true });
    },
    async loadRoles() {
      const draft = this.form;
      this.loading = true;
      this.loadError = "";
      try {
        const roles = await listAssignableRoles();
        if (draft !== this.form) return;
        this.roles = roles;
        if (!roles.some(role => role.id === draft.role)) draft.role = "";
      } catch (cause) {
        const e = asError(cause);
        if (draft === this.form) this.loadError = "角色列表加载失败，" + e.message;
      } finally {
        if (draft === this.form) this.loading = false;
      }
    },
    validate() {
      const { account, password, role, reason } = this.form;
      const bytes = (value: string) => new TextEncoder().encode(value).length;
      if (!this.created) {
        if (!/^[A-Za-z0-9_]{3,32}$/.test(account)) {
          this.accountRef?.focus();
          throw Error("账号格式不正确");
        }
        const size = bytes(password);
        if (!password.trim() || size < 12 || size > 72) {
          this.passwordRef?.focus();
          throw Error("密码须为 12–72 字节且不能全为空格");
        }
      }
      if (role || this.created) {
        if (!this.roles.some(item => item.id === role)) throw Error("请选择有效角色");
        if (!reason.trim() || bytes(reason.trim()) > 512) {
          this.reasonRef?.focus();
          throw Error("请填写授权原因，不能超过 512 字节");
        }
      }
    },
    async assign(retry: boolean) {
      const { role, reason } = this.form;
      const id = this.created?.id;
      if (!id) throw Error("未返回新账号 ID，请在管理员列表中核对授权");
      // A lost response may already have applied the grant. Never overwrite another change.
      if (retry) {
        const binding = await api("GetAccountRole", { account_id: id });
        if (binding.role_id === role) return;
        if (binding.role_id || Number(binding.version))
          throw Error("角色授权已变更，请关闭弹窗并在管理员列表中核对");
      }
      await api("SetAccountRole", {
        account_id: id, role_id: role, expected_version: 0, reason: reason.trim(),
      });
    },
    async submit() {
      if (this.busy) return;
      this.error = "";
      const retry = !!this.created;
      try {
        this.validate();
        this.busy = true;
        if (!retry) {
          const { account, password } = this.form;
          const result = await api("CreateAccount", { account, password });
          this.form.password = "";
          this.created = result.account || {};
        }
        if (this.form.role) await this.assign(retry);
        this.visible = false;
        ElMessage.success(this.form.role ? "管理员已创建并授权" : "管理员已创建");
      } catch (cause) {
        const e = asError(cause);
        this.error = this.created ? "未能确认角色授权。" + e.message : e.message;
        if (this.created && e.source === "permission" && e.code === 10002) {
          this.error = "所选角色已不可用，请重新选择";
          this.loadRoles();
        }
      } finally {
        if (this.created && this.busy) this.$emit("created");
        this.busy = false;
      }
    },
  },
});
</script>
<style scoped>
.created-notice { margin-bottom: 16px; }
.hint .el-button { margin-inline: 6px; padding-block: 2px; }
</style>
