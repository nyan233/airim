<template>
  <div>
    <el-card shadow="never" class="filter-card">
      <el-form inline @submit.native.prevent="search">
        <el-form-item label="邀请码" for="invitation-code">
          <el-input
            id="invitation-code"
            v-model.trim="code"
            placeholder="输入完整邀请码"
            clearable
          />
        </el-form-item>
        <el-form-item label="状态" for="invitation-state">
          <el-select
            id="invitation-state"
            v-model="state"
            aria-label="状态"
            placeholder="全部状态"
          >
            <el-option label="全部状态" value="" />
            <el-option
              v-for="(status, key) in statuses"
              :key="key"
              :label="status.label"
              :value="key"
            />
          </el-select>
        </el-form-item>
        <el-form-item>
          <el-button type="primary" native-type="submit" icon="el-icon-search"
            >查询</el-button
          >
          <el-button @click="reset">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <el-card v-if="generated.length" shadow="never" class="generated-card">
      <div slot="header" class="card-heading">
        <h3>已生成 {{ generated.length }} 个邀请码</h3>
        <div class="toolbar">
          <el-button
            icon="el-icon-document-copy"
            @click="copy(generated.join('\n'))"
            >全部复制</el-button
          >
          <el-button
            circle
            icon="el-icon-close"
            aria-label="关闭生成结果"
            @click="generated = []"
          />
        </div>
      </div>
      <ul class="generated-codes">
        <li v-for="item in generated" :key="item">
          <code>{{ item }}</code>
          <el-button
            type="text"
            icon="el-icon-document-copy"
            :aria-label="'复制邀请码 ' + item"
            @click="copy(item)"
            >复制</el-button
          >
        </li>
      </ul>
    </el-card>

    <data-table ref="list" title="邀请码列表" :load="load" first="">
      <template slot="tools">
        <el-button type="primary" icon="el-icon-plus" @click="generate"
          >生成邀请码</el-button
        >
      </template>
      <el-table-column label="邀请码" min-width="222">
        <template slot-scope="{ row }">
          <code>{{ row.code }}</code>
          <el-button
            class="copy-code"
            type="text"
            icon="el-icon-document-copy"
            :aria-label="'复制邀请码 ' + row.code"
            @click="copy(row.code)"
            >复制</el-button
          >
        </template>
      </el-table-column>
      <el-table-column label="状态" min-width="100">
        <template slot-scope="{ row }">
          <el-tag
            :type="statuses[status(row)].type"
            size="mini"
            effect="plain"
            >{{ statuses[status(row)].label }}</el-tag
          >
        </template>
      </el-table-column>
      <el-table-column label="生成时间" min-width="160">
        <template slot-scope="{ row }">{{ time(row.created_at) }}</template>
      </el-table-column>
      <el-table-column label="使用时间" min-width="160">
        <template slot-scope="{ row }">{{ time(row.used_at) }}</template>
      </el-table-column>
      <el-table-column label="使用者 ID" min-width="130">
        <template slot-scope="{ row }">{{
          row.used_by_user_id || "—"
        }}</template>
      </el-table-column>
      <el-table-column label="操作" width="90">
        <template slot-scope="{ row }">
          <el-button
            v-if="status(row) === 'available'"
            type="text"
            class="danger-text"
            @click="disable(row)"
            >禁用</el-button
          >
          <span v-else class="subtle">—</span>
        </template>
      </el-table-column>
    </data-table>
    <edit-dialog ref="editor" />
  </div>
</template>
<script>
import { api } from "../api";
import DataTable from "../components/DataTable.vue";
import EditDialog from "../components/EditDialog.vue";

const statuses = {
  available: { label: "未使用", type: "success" },
  used: { label: "已使用", type: "info" },
  disabled: { label: "已禁用", type: "danger" },
};
const reason = {
  key: "reason",
  label: "变更原因",
  required: true,
  type: "textarea",
  rows: 2,
  placeholder: "说明本次操作的原因，记录到审计日志",
};
const dateTime = new Intl.DateTimeFormat("zh-CN", {
  dateStyle: "short",
  timeStyle: "medium",
  hour12: false,
});

export default {
  components: { DataTable, EditDialog },
  data: () => ({
    code: "",
    state: "",
    filters: { code: "", state: "" },
    generated: [],
    statuses,
  }),
  methods: {
    async load(after) {
      // The admin service checks admin.invitations.read and admin.invitations.write.
      const r = await api("ListInvitationCodes", {
        after_code: after,
        limit: 25,
        ...this.filters,
      });
      return { rows: r.invitations, next: r.next_after_code };
    },
    status(row) {
      if (row.disabled) return "disabled";
      return row.used_by_user_id ? "used" : "available";
    },
    time(seconds) {
      return seconds ? dateTime.format(Number(seconds) * 1000) : "—";
    },
    search() {
      const code = this.code.toLowerCase();
      if (code && !/^[0-9a-f]{16}$/.test(code)) {
        this.$message.warning("请输入 16 位十六进制邀请码");
        return;
      }
      this.filters = { code, state: this.state };
      this.$refs.list.refresh(true);
    },
    reset() {
      this.code = "";
      this.state = "";
      this.search();
    },
    generate() {
      this.$refs.editor.open(
        "生成邀请码",
        [
          {
            key: "count",
            label: "生成数量",
            value: 1,
            type: "number",
            required: true,
            hint: "每次可生成 1–100 个，每个邀请码仅可注册一次。",
          },
          reason,
        ],
        async (v) => {
          const count = Number(v.count);
          if (!Number.isInteger(count) || count < 1 || count > 100) {
            throw Error("生成数量须为 1–100 的整数");
          }
          const { invitations } = await api("GenerateInvitationCodes", {
            count,
            reason: v.reason.trim(),
          });
          this.generated = invitations.map((item) => item.code);
          this.$refs.list?.refresh(true);
        },
        "生成"
      );
    },
    disable(row) {
      this.$refs.editor.open(
        `禁用邀请码 · ${row.code}`,
        [{ ...reason, hint: "禁用后将无法使用此邀请码注册。" }],
        async (v) => {
          await api("DisableInvitationCode", {
            code: row.code,
            reason: v.reason.trim(),
          });
          this.generated = this.generated.filter((code) => code !== row.code);
          this.$refs.list?.refresh();
        },
        "确认禁用"
      );
    },
    async copy(value) {
      try {
        if (navigator.clipboard) {
          await navigator.clipboard.writeText(value);
        } else {
          // The management gateway can also be served over plain HTTP.
          const field = document.createElement("textarea");
          field.value = value;
          field.readOnly = true;
          field.style.position = "fixed";
          field.style.opacity = "0";
          const active = document.activeElement;
          document.body.append(field);
          field.select();
          try {
            if (!document.execCommand("copy")) throw Error("copy failed");
          } finally {
            field.remove();
            active?.focus();
          }
        }
        this.$message.success("已复制邀请码");
      } catch {
        this.$message.error("复制失败，请选中邀请码手动复制");
      }
    },
  },
};
</script>
<style scoped>
.generated-card {
  margin-bottom: 20px;
}
.generated-codes {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  gap: 0 24px;
  margin: 0;
  padding: 0;
  max-height: 185px;
  overflow: auto;
  list-style: none;
}
.generated-codes li {
  display: flex;
  align-items: center;
  gap: 12px;
}
.copy-code {
  margin-left: 8px;
}
@media (max-width: 600px) {
  .filter-card .el-select {
    width: 100%;
  }
}
</style>
