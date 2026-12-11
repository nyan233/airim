<template>
  <div>
    <el-card v-if="page === 'users'" shadow="never" class="filter-card"
      ><el-form inline @submit.native.prevent="$refs.list.refresh(true)"
        ><el-form-item label="账号"
          ><el-input
            v-model.trim="account"
            placeholder="输入完整账号"
            clearable /></el-form-item
        ><el-form-item
          ><el-button type="primary" native-type="submit" icon="el-icon-search"
            >查询</el-button
          ><el-button
            @click="
              account = '';
              $refs.list.refresh(true);
            "
            >重置</el-button
          ></el-form-item
        ></el-form
      ></el-card
    >
    <data-table
      ref="list"
      :title="titles[page]"
      :load="load"
      :first="page === 'roles' ? '' : 0"
      subtitle="所有变更均由服务端校验权限"
    >
      <template slot="tools"
        ><el-switch
          v-if="page === 'roles'"
          v-model="deleted"
          active-text="含已删除"
          @change="$refs.list.refresh(true)"
        /><el-button
          v-if="root && page !== 'users'"
          type="primary"
          icon="el-icon-plus"
          @click="page === 'admins' ? createAdmin() : editRole()"
          >{{ page === "admins" ? "新建管理员" : "新建角色" }}</el-button
        ></template
      >
      <template v-if="page === 'users'"
        ><el-table-column label="用户" min-width="210"
          ><template slot-scope="s"
            ><div class="person-cell">
              <span class="table-avatar">{{
                (s.row.profile.name || s.row.account).slice(0, 1)
              }}</span>
              <div>
                <strong>{{ s.row.profile.name || "未设置昵称" }}</strong
                ><small>{{ s.row.account }}</small>
              </div>
            </div></template
          ></el-table-column
        ><el-table-column
          prop="profile.id"
          label="用户 ID"
          min-width="140"
        /><el-table-column label="账号状态" min-width="120"
          ><template slot-scope="s"
            ><el-tag
              :type="s.row.disabled ? 'danger' : 'success'"
              size="mini"
              effect="plain"
              >{{ s.row.disabled ? "已禁用" : "正常" }}</el-tag
            ></template
          ></el-table-column
        ><el-table-column label="操作" width="110"
          ><template slot-scope="s"
            ><el-button type="text" icon="el-icon-edit" @click="editUser(s.row)"
              >编辑</el-button
            ></template
          ></el-table-column
        ></template
      >
      <template v-if="page === 'admins'"
        ><el-table-column
          prop="account"
          label="管理员账号"
          min-width="170"
        /><el-table-column
          prop="id"
          label="ID"
          min-width="130"
        /><el-table-column label="状态" min-width="130"
          ><template slot-scope="s"
            ><el-tag
              :type="
                s.row.disabled
                  ? 'danger'
                  : s.row.must_change_password
                    ? 'warning'
                    : 'success'
              "
              size="mini"
              >{{
                s.row.disabled
                  ? "已禁用"
                  : s.row.must_change_password
                    ? "需改密"
                    : "正常"
              }}</el-tag
            ><el-tag v-if="s.row.root" size="mini">根管理员</el-tag></template
          ></el-table-column
        ><el-table-column label="操作" min-width="160"
          ><template slot-scope="s"
            ><template v-if="!s.row.root"
              ><el-button type="text" @click="bindRole(s.row)"
                >设置角色</el-button
              ><el-button
                type="text"
                :class="{ 'danger-text': !s.row.disabled }"
                @click="toggleAdmin(s.row)"
                >{{ s.row.disabled ? "恢复" : "禁用" }}</el-button
              ></template
            ><span v-else class="subtle">受保护账号</span></template
          ></el-table-column
        ></template
      >
      <template v-if="page === 'roles'"
        ><el-table-column
          prop="name"
          label="角色名称"
          min-width="150"
        /><el-table-column
          prop="role_id"
          label="角色 ID"
          min-width="140"
        /><el-table-column label="权限" min-width="260"
          ><template slot-scope="s"
            ><el-tag
              v-for="p in s.row.permissions"
              :key="p"
              size="mini"
              type="info"
              class="permission-tag"
              >{{ p }}</el-tag
            ><span v-if="!(s.row.permissions || []).length" class="subtle"
              >暂无权限</span
            ></template
          ></el-table-column
        ><el-table-column
          prop="version"
          label="版本"
          width="80"
        /><el-table-column label="状态" width="100"
          ><template slot-scope="s"
            ><el-tag :type="s.row.deleted ? 'info' : 'success'" size="mini">{{
              s.row.deleted ? "已删除" : "有效"
            }}</el-tag></template
          ></el-table-column
        ><el-table-column v-if="root" label="操作" width="130"
          ><template slot-scope="s"
            ><template v-if="s.row.role_id !== 'superadmin'"
              ><el-button type="text" @click="editRole(s.row)">{{
                s.row.deleted ? "恢复" : "编辑"
              }}</el-button
              ><el-button
                v-if="!s.row.builtin && !s.row.deleted"
                type="text"
                class="danger-text"
                @click="removeRole(s.row)"
                >删除</el-button
              ></template
            ></template
          ></el-table-column
        ></template
      > </data-table
    ><edit-dialog ref="editor" />
  </div>
</template>
<script>
import { api } from "../api";
import DataTable from "../components/DataTable.vue";
import EditDialog from "../components/EditDialog.vue";
const reason = {
  key: "reason",
  label: "变更原因",
  required: true,
  type: "textarea",
  rows: 2,
  placeholder: "说明本次操作的原因，记录到审计日志",
};
export default {
  components: { DataTable, EditDialog },
  props: { page: String },
  data: () => ({
    account: "",
    deleted: false,
    titles: { users: "用户列表", admins: "管理员账号", roles: "角色列表" },
  }),
  computed: {
    root() {
      return this.$store.state.account.root;
    },
  },
  methods: {
    async load(after) {
      if (this.page === "users") {
        const r = await api("ListUsers", {
          after_id: after,
          limit: 25,
          account: this.account,
        });
        return { rows: r.users, next: r.next_after_id };
      }
      if (this.page === "admins") {
        const r = await api("ListAccounts", { after_id: after, limit: 25 });
        return { rows: r.accounts, next: r.next_after_id };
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
      this.$refs.list.refresh();
    },
    async editUser(item) {
      try {
        const { user } = await api("GetUser", { user_id: item.profile.id });
        this.$refs.editor.open(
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
            const change = { user_id: user.profile.id, reason: v.reason };
            if (v.name !== user.profile.name) change.name = v.name;
            if (v.disabled !== !!user.disabled) change.disabled = v.disabled;
            if (v.revoke_sessions) change.revoke_sessions = true;
            if (Object.keys(change).length === 2)
              throw Error("请先修改资料或选择撤销会话");
            await api("UpdateUser", change);
            this.refresh();
          },
        );
      } catch (e) {
        this.$message.error(e.message);
      }
    },
    createAdmin() {
      this.$refs.editor.open(
        "新建管理员",
        [
          {
            key: "account",
            label: "账号",
            required: true,
            hint: "3–32 位字母、数字或下划线",
          },
          {
            key: "password",
            label: "临时密码",
            type: "password",
            required: true,
            hint: "12–72 字节，首次登录必须改密",
          },
        ],
        async (v) => {
          if (!/^[A-Za-z0-9_]{3,32}$/.test(v.account))
            throw Error("账号格式不正确");
          const n = new TextEncoder().encode(v.password).length;
          if (n < 12 || n > 72) throw Error("密码须为 12–72 字节");
          await api("CreateAccount", v);
          this.refresh();
        },
        "创建",
      );
    },
    toggleAdmin(a) {
      this.$refs.editor.open(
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
        "确认",
      );
    },
    async bindRole(a) {
      try {
        const r = await api("GetAccountRole", { account_id: a.id });
        this.$refs.editor.open(
          `设置角色 · ${a.account}`,
          [
            {
              key: "role_id",
              label: "角色 ID",
              value: r.role_id || "",
              hint: "留空可撤销角色授权",
            },
            reason,
          ],
          (v) =>
            api("SetAccountRole", {
              account_id: a.id,
              role_id: v.role_id.trim(),
              expected_version: r.version || 0,
              reason: v.reason,
            }),
        );
      } catch (e) {
        this.$message.error(e.message);
      }
    },
    editRole(role) {
      this.$refs.editor.open(
        role ? `编辑角色 · ${role.role_id}` : "新建角色",
        [
          {
            key: "role_id",
            label: "角色 ID",
            value: role?.role_id,
            required: true,
            disabled: !!role,
          },
          { key: "name", label: "显示名称", value: role?.name, required: true },
          {
            key: "permissions",
            label: "权限，每行一项",
            type: "textarea",
            value: (role?.permissions || []).join("\n"),
            placeholder: "admin.users.read\nadmin.infra.read",
          },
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
              permissions: v.permissions.split(/\s+/).filter(Boolean),
            },
          });
          this.refresh();
        },
      );
    },
    removeRole(role) {
      this.$refs.editor.open(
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
      );
    },
  },
};
</script>
