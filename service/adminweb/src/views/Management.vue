<template>
  <div class="management">
    <page-header>
      <el-button v-if="root && page !== 'users'" type="primary" :icon="Plus"
        @click="page === 'admins' ? creatorRef?.open() : editRole()">
        {{ page === "admins" ? "新建管理员" : "新建角色" }}
      </el-button>
    </page-header>
    <data-table ref="list" :title="titles[page]" :load="load" :first="page === 'roles' ? '' : 0"
      :filtered="page === 'users' && !!account">
      <template #filters>
        <exact-search v-if="page === 'users'" v-model="account" placeholder="输入完整账号"
          @search="listRef?.refresh(true)" @clear="reset" />
        <el-switch v-else-if="page === 'roles'" v-model="deleted" active-text="含已删除"
          @change="listRef?.refresh(true)" />
        <span class="subtle permission-note">所有变更均由服务端校验权限</span>
      </template>
      <template #tools>
        <el-button v-if="page === 'users' && account" link type="primary" @click="reset">重置</el-button>
      </template>
      <template #records="{ rows }">
        <table v-if="page === 'users'" class="record-table">
          <thead><tr><th>用户</th><th>用户 ID</th><th>账号状态</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-for="user in rows" :key="user.profile.id">
              <td class="record-name">
                <div class="person-cell">
                  <span class="table-avatar" aria-hidden="true">{{ Array.from(user.profile.name || user.account)[0] }}</span>
                  <div>
                    <strong>{{ user.profile.name || "未设置昵称" }}</strong>
                    <small>{{ user.account }}</small>
                  </div>
                </div>
              </td>
              <td class="record-meta"><span class="narrow-only">用户 ID　</span>{{ user.profile.id }}</td>
              <td class="record-status">
                <el-tag :type="user.disabled ? 'danger' : 'success'" size="small">
                  <i class="small-dot" />{{ user.disabled ? "已禁用" : "正常" }}
                </el-tag>
              </td>
              <td class="record-actions"><el-button link type="primary" @click="editUser(user)">编辑</el-button></td>
            </tr>
          </tbody>
        </table>
        <table v-else-if="page === 'admins'" class="record-table admin-table">
          <thead><tr><th>管理员账号</th><th>ID</th><th>当前角色</th><th>状态</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-for="admin in rows" :key="admin.id">
              <td class="record-name"><strong>{{ admin.account }}</strong></td>
              <td class="record-meta"><span class="narrow-only">ID　</span>{{ admin.id }}</td>
              <td class="current-role">
                <span class="narrow-only subtle">当前角色</span>
                <span v-if="!admin.role" class="subtle">读取中…</span>
                <span v-else-if="admin.role.error" :title="admin.role.error">
                  <span class="danger-text">读取失败</span>
                  <el-button link type="primary" @click="retryRole(admin)">重试</el-button>
                </span>
                <span v-else-if="!admin.role.id" class="subtle">未分配角色</span>
                <span v-else class="role-label">
                  <console-icon :name="admin.root ? 'admins' : 'roles'" />
                  <span v-if="admin.role.name">{{ admin.role.name }}</span>
                  <code>{{ admin.role.id }}</code>
                </span>
              </td>
              <td class="record-status">
                <el-tag :type="admin.disabled ? 'danger' : admin.must_change_password ? 'warning' : 'success'" size="small">
                  <i class="small-dot" />{{ admin.disabled ? "已禁用" : admin.must_change_password ? "需改密" : "正常" }}
                </el-tag>
                <el-tag v-if="admin.root" size="small">根管理员</el-tag>
              </td>
              <td class="record-actions">
                <template v-if="!admin.root">
                  <el-button link type="primary" :loading="loadingRoleFor === admin.id" :disabled="loadingRoleFor !== null"
                    @click="bindRole(admin, $event.currentTarget as HTMLElement)">设置角色</el-button>
                  <el-button link type="primary" :class="{ 'danger-text': !admin.disabled }" @click="toggleAdmin(admin)">
                    {{ admin.disabled ? "恢复" : "禁用" }}
                  </el-button>
                </template>
                <span v-else class="subtle">受保护账号</span>
              </td>
            </tr>
          </tbody>
        </table>
        <table v-else class="record-table role-table">
          <thead><tr>
            <th>角色名称 / 角色 ID</th><th>权限</th><th>版本</th><th>状态</th><th v-if="root">操作</th>
          </tr></thead>
          <tbody>
            <tr v-for="role in rows" :key="role.role_id">
              <td class="record-name"><strong>{{ role.name }}</strong><small>{{ role.role_id }}</small></td>
              <td class="permissions">
                <el-tag v-for="p in role.permissions" :key="p" :title="p" size="small" type="info">
                  {{ permissionName(p) }}
                </el-tag>
                <span v-if="!role.permissions?.length" class="subtle">暂无权限</span>
              </td>
              <td class="record-meta"><span class="narrow-only">版本　</span>{{ role.version }}</td>
              <td class="record-status">
                <el-tag :type="role.deleted ? 'info' : 'success'" size="small">
                  <i class="small-dot" />{{ role.deleted ? "已删除" : "有效" }}
                </el-tag>
              </td>
              <td v-if="root" class="record-actions">
                <template v-if="role.role_id !== 'superadmin'">
                  <el-button link type="primary" @click="editRole(role)">{{ role.deleted ? "恢复" : "编辑" }}</el-button>
                  <el-button v-if="!role.builtin && !role.deleted" link type="primary" class="danger-text"
                    @click="removeRole(role)">删除</el-button>
                </template>
                <span v-else class="subtle">—</span>
              </td>
            </tr>
          </tbody>
        </table>
      </template>
    </data-table>
    <create-admin-dialog v-if="page === 'admins'" ref="creator" @created="refresh" />
    <edit-dialog ref="editor">
      <template #assignment="{ values, field, disabled }">
        <role-select v-model="values.assignment" :roles="field.roles" :disabled="disabled"
          :can-revoke="!!field.value" />
        <span v-if="field.value && !values.assignment" class="hint danger-text">
          保存后将撤销该账号的「{{ field.current }}」角色授权。
        </span>
        <span v-else-if="field.value && values.assignment !== field.value" class="hint">
          保存后将替换当前角色「{{ field.current }}」。
        </span>
        <span v-else-if="field.unavailable" class="hint">当前角色已不可用，请重新选择或撤销授权。</span>
        <span v-else class="hint">可按角色名称或 ID 搜索，每个管理员只能分配一个角色。</span>
      </template>
      <template #permissions="{ values, disabled }">
        <permission-picker v-model="values.permissions" :disabled="disabled" />
      </template>
    </edit-dialog>
  </div>
</template>
<script lang="ts">
import type { Account, AdminRow, Role, User } from "../types";
import { ElMessage } from "element-plus";
import { Plus } from "@element-plus/icons-vue";
import { useTemplateRef, defineComponent, reactive } from "vue";
import { state } from "../store";
import { api, asError } from "../api";
import ExactSearch from "../components/ExactSearch.vue";
import DataTable from "../components/DataTable.vue";
import EditDialog from "../components/EditDialog.vue";
import CreateAdminDialog from "../components/CreateAdminDialog.vue";
import RoleSelect from "../components/RoleSelect.vue";
import PermissionPicker from "../components/PermissionPicker.vue";
import { permissionName } from "../rolePermissions";
import { accountRole, listAssignableRoles, loadAccountRoles } from "../adminRoles";

const reason = {
  key: "reason" as const,
  label: "变更原因",
  required: true,
  type: "textarea",
  rows: 2,
  placeholder: "说明本次操作的原因，记录到审计日志",
};
export default defineComponent({
  setup: () => ({
    Plus,
    listRef: useTemplateRef<InstanceType<typeof DataTable>>("list"),
    creatorRef: useTemplateRef<InstanceType<typeof CreateAdminDialog>>("creator"),
    editorRef: useTemplateRef<InstanceType<typeof EditDialog>>("editor"),
  }),
  components: { DataTable, EditDialog, ExactSearch, PermissionPicker, RoleSelect, CreateAdminDialog },
  props: { page: { type: String, required: true } },
  data: () => ({
    account: "",
    deleted: false,
    adminPage: 0,
    loadingRoleFor: null as number | null,
    titles: { users: "用户列表", admins: "管理员账号", roles: "角色列表" } as Record<string, string>,
  }),
  beforeUnmount() {
    this.adminPage++;
  },
  computed: {
    root() {
      return !!state.account?.root;
    },
  },
  methods: {
    permissionName,
    reset() {
      this.account = "";
      this.listRef?.refresh(true);
    },
    async load(after: number | string) {
      if (this.page === "users") {
        const r = await api("ListUsers", {
          after_id: after,
          limit: 25,
          account: this.account.trim(),
        });
        return { rows: r.users, next: r.next_after_id };
      }
      if (this.page === "admins") {
        const page = ++this.adminPage;
        const r = await api("ListAccounts", { after_id: after, limit: 25 });
        const rows = reactive<AdminRow[]>((r.accounts || []).map(admin => ({
          ...admin,
          role: admin.root ? { id: "superadmin", name: "超级管理员" } : null,
        })));
        loadAccountRoles(rows, () => page === this.adminPage);
        return { rows, next: r.next_after_id };
      }
      const r = await api("ListRoles", {
        options: {
          after_role_id: after,
          limit: 25,
          include_deleted: this.deleted,
        },
      });
      return { rows: r.roles, next: r.next_after_role_id };
    },
    refresh() {
      this.listRef?.refresh();
    },
    async editUser(item: User) {
      try {
        const { user } = await api("GetUser", { user_id: item.profile.id });
        this.editorRef?.open(
          `编辑用户 · ${user.account}`,
          [
            {
              key: "name",
              label: "昵称",
              value: user.profile.name,
              required: true,
            },
            {
              key: "disabled",
              label: "禁用账号",
              type: "switch",
              value: !!user.disabled,
            },
            { key: "revoke_sessions", label: "撤销现有会话", type: "switch" },
            reason,
          ],
          async (v) => {
            const change = {
              ...(v.name !== user.profile.name && { name: v.name }),
              ...(v.disabled !== !!user.disabled && { disabled: v.disabled }),
              ...(v.revoke_sessions && { revoke_sessions: true }),
            };
            if (!Object.keys(change).length)
              throw Error("请先修改资料或选择撤销会话");
            await api("UpdateUser", { user_id: user.profile.id, reason: v.reason, ...change });
            this.refresh();
          },
        );
      } catch (cause) {
        const e = asError(cause);
        ElMessage.error(e.message);
      }
    },
    toggleAdmin(a: Account) {
      this.editorRef?.open(
        `${a.disabled ? "恢复" : "禁用"}管理员 · ${a.account}`,
        [reason],
        async (v) => {
          await api("SetAccountDisabled", {
            account_id: a.id,
            disabled: !a.disabled,
            reason: v.reason,
          });
          this.refresh();
        },
        a.disabled ? "确认恢复" : "确认禁用",
        { danger: !a.disabled },
      );
    },
    retryRole(admin: AdminRow) {
      const page = this.adminPage;
      admin.role = null;
      loadAccountRoles([admin], () => page === this.adminPage);
    },
    async bindRole(a: AdminRow, trigger: HTMLElement) {
      if (this.loadingRoleFor !== null) return;
      this.loadingRoleFor = a.id;
      try {
        const [binding, roles] = await Promise.all([
          api("GetAccountRole", { account_id: a.id }),
          listAssignableRoles(),
        ]);
        if (!trigger.isConnected || this.editorRef?.visible || this.creatorRef?.visible) return;
        const current = binding.role_id || "";
        a.role = accountRole(current, roles);
        if (!roles.length && !current) {
          ElMessage.info("暂无可分配角色，请先在「角色权限」中创建角色");
          return;
        }
        this.editorRef?.open(
          `设置角色 · ${a.account}`,
          [
            {
              key: "assignment",
              label: "分配角色",
              value: current,
              roles,
              current: a.role.label || current,
              unavailable: !!current && !a.role.label,
            },
            reason,
          ],
          async (v) => {
            if (v.assignment === current)
              throw Error(current ? "请选择其他角色或撤销角色授权" : "请选择要分配的角色");
            try {
              const saved = await api("SetAccountRole", {
                account_id: a.id,
                role_id: v.assignment,
                expected_version: binding.version || 0,
                reason: v.reason,
              });
              a.role = accountRole(saved.role_id ?? v.assignment, roles);
            } catch (cause) {
              const e = asError(cause);
              if (e.source === "permission" && (e.code === 10003 || e.code === 10002)) {
                this.retryRole(a);
                throw Error("角色或授权已变更，请重新打开「设置角色」核对后再保存");
              }
              throw e;
            }
          },
          "保存",
          { trigger },
        );
      } catch (cause) {
        const e = asError(cause);
        if (trigger.isConnected) ElMessage.error(e.message);
      } finally {
        this.loadingRoleFor = null;
      }
    },
    editRole(role?: Role) {
      this.editorRef?.open(
        role ? `${role.deleted ? "恢复" : "编辑"}角色 · ${role.role_id}` : "新建角色",
        [
          {
            key: "role_id",
            label: "角色 ID",
            value: role?.role_id,
            required: true,
            disabled: !!role,
          },
          { key: "name", label: "显示名称", value: role?.name, required: true },
          { key: "permissions", value: [...(role?.permissions || [])] },
          reason,
        ],
        async (v) => {
          if (!/^[a-z][a-z0-9_-]{0,63}$/.test(v.role_id))
            throw Error("角色 ID 格式不正确");
          await api("PutRole", {
            reason: v.reason,
            role: {
              role_id: v.role_id,
              name: v.name,
              expected_version: role?.version || 0,
              permissions: v.permissions,
            },
          });
          this.refresh();
        },
        role?.deleted ? "确认恢复" : "保存",
        { width: "760px", dialogClass: "role-editor" },
      );
    },
    removeRole(role: Role) {
      this.editorRef?.open(
        `删除角色 · ${role.name}`,
        [reason],
        async (v) => {
          await api("DeleteRole", {
            reason: v.reason,
            role: { role_id: role.role_id, expected_version: role.version },
          });
          this.refresh();
        },
        "确认删除",
        { danger: true },
      );
    },
  },
});
</script>
<style scoped>
.current-role { width: 30%; }
.role-label { display: flex; flex-wrap: wrap; align-items: center; gap: 4px 8px; }
.role-label .console-icon { width: 15px; height: 15px; color: var(--accent-text); }
.role-label code { color: var(--muted); font-size: 12px; }
.current-role .el-button { margin-left: 8px; }
.role-select + .hint { margin-top: 10px; }
.management :deep(.role-editor) {
  margin: clamp(4vh, (100vh - 720px) / 2, 12vh) auto 4vh !important;
  max-height: 92vh;
  max-height: 92dvh;
  display: flex;
  flex-direction: column;
}
.management :deep(.role-editor .el-dialog__body) {
  overflow-y: auto;
  scroll-padding-bottom: 70px;
  padding-bottom: 0;
}
.management :deep(.role-editor .el-form) {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  column-gap: 16px;
}
.management :deep(.role-editor .el-form-item) { margin-bottom: 14px; }
.management :deep(.role-editor .el-form > :nth-child(n+3)) { grid-column: 1 / -1; }
.management :deep(.role-editor .dialog-actions) {
  position: sticky;
  bottom: 0;
  background: var(--surface);
  border-top: 1px solid var(--line);
  padding-block: 14px;
  margin: 0;
  z-index: 2;
}
.permission-note { margin-right: auto; }
.permission-note:not(:first-child) { margin-left: auto; margin-right: 0; }
.person-cell { display: flex; gap: 12px; align-items: center; }
.table-avatar {
  display: grid;
  place-items: center;
  flex: 0 0 34px;
  height: 34px;
  border-radius: 10px;
  color: #34539d;
  background: #dfe8ff;
}
tr:nth-child(4n+2) .table-avatar { background: #def5ed; color: #22755c; }
tr:nth-child(4n+3) .table-avatar { background: #f3e5fd; color: #8152ae; }
tr:nth-child(4n) .table-avatar { background: #fcebd8; color: #976132; }
.record-name strong { font-weight: 500; font-size: 14px; }
.record-name small { color: var(--secondary); display: block; margin-top: 3px; font-size: 12px; }
.permissions { width: 43%; }
.permissions .el-tag {
  white-space: normal;
  height: auto;
  max-width: 100%;
  margin: 2px 5px 2px 0;
  padding-block: 3px;
  line-height: 1.45;
  border-radius: 6px;
}
@media (max-width: 700px) {
  .admin-table .current-role {
    grid-area: 2 / 1 / 3 / -1;
    width: auto;
    display: flex;
    gap: 10px;
    align-items: baseline;
    margin-block: 5px;
  }
  .current-role .narrow-only { flex-shrink: 0; }
  .admin-table .record-meta, .admin-table .record-actions { grid-row: 3; }
  .exact-search + .permission-note { display: none; }
  .permissions { grid-column: 1 / -1; width: auto; }
  .record-name { min-width: 0; }
}
</style>
