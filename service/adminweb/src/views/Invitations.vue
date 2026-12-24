<template>
  <div class="invitations">
    <page-header>
      <el-button type="primary" :icon="Plus" aria-label="生成邀请码" @click="generate">生成邀请码</el-button>
    </page-header>
    <el-card v-if="generated.length" shadow="never" class="generated-card">
      <template #header>
        <div class="card-heading">
          <h3>已生成 {{ generated.length }} 个邀请码</h3>
          <div class="toolbar">
            <el-button
              :icon="DocumentCopy"
              aria-label="全部复制"
              @click="copy(generated.join('\n'))"
              >全部复制</el-button
            >
            <el-button
              circle
              :icon="Close"
              aria-label="关闭生成结果"
              @click="generated = []"
            />
          </div>
        </div>
      </template>
      <ul class="generated-codes">
        <li v-for="item in generated" :key="item">
          <code>{{ item }}</code>
          <el-button
            link type="primary"
            :icon="DocumentCopy"
            :aria-label="'复制邀请码 ' + item"
            @click="copy(item)"
            >复制</el-button
          >
        </li>
      </ul>
    </el-card>

    <data-table ref="list" title="邀请码列表" :load="load" first="" :filtered="!!(filters.code || filters.state)">
      <template #filters>
        <div class="state-picker" role="group" aria-label="按状态筛选">
          <button v-for="option in options" :key="option.value" type="button"
            :aria-pressed="filters.state === option.value" @click="search(option.value)">
            {{ option.label }}
          </button>
        </div>
        <exact-search v-model="code" placeholder="输入完整邀请码" @search="search()" @clear="clearCode" />
      </template>
      <template #tools>
        <el-button v-if="filters.state || filters.code || code" link type="primary" @click="reset">重置</el-button>
      </template>
      <template #records="{ rows }">
        <table class="record-table code-table">
          <thead><tr>
            <th>邀请码</th><th>状态</th><th>生成时间</th><th>使用时间</th><th>使用者 ID</th><th>操作</th>
          </tr></thead>
          <tbody>
            <tr v-for="row in rows" :key="row.code" :class="{ expanded: expanded === row.code }">
              <td class="record-name">
                <div class="code-cell">
                  <code>{{ row.code }}</code>
                  <button class="copy-code" :aria-label="'复制邀请码 ' + row.code" title="复制邀请码" @click="copy(row.code)">
                    <console-icon name="copy" />
                  </button>
                </div>
              </td>
              <td class="record-status">
                <el-tag :type="statuses[status(row)].type" size="small" effect="plain">
                  <el-icon v-if="status(row) === 'used'"><CircleCheck /></el-icon>
                  <el-icon v-else-if="status(row) === 'disabled'"><Remove /></el-icon>
                  <i v-else class="small-dot" />{{ statuses[status(row)].label }}
                </el-tag>
              </td>
              <td class="record-meta"><span class="narrow-only">生成于 </span>{{ time(row.created_at) }}</td>
              <td class="usage"><span class="narrow-only">使用时间</span><span>{{ time(row.used_at) }}</span></td>
              <td class="usage"><span class="narrow-only">使用者 ID</span><span>{{ row.used_by_user_id || "—" }}</span></td>
              <td class="record-actions">
                <el-button v-if="status(row) === 'available'" link type="primary" class="danger-text" @click="disable(row)">禁用</el-button>
                <template v-else>
                  <span class="wide-only subtle">—</span>
                  <el-button v-if="row.used_by_user_id || row.used_at" link type="primary" class="narrow-only"
                    :aria-expanded="expanded === row.code"
                    @click="expanded = expanded === row.code ? '' : row.code">
                    {{ expanded === row.code ? "收起" : "使用详情" }}
                  </el-button>
                </template>
              </td>
            </tr>
          </tbody>
        </table>
      </template>
    </data-table>
    <edit-dialog ref="editor" />
  </div>
</template>
<script lang="ts">
import type { Invitation } from "../types";
import { CircleCheck, Close, DocumentCopy, Plus, Remove } from "@element-plus/icons-vue";
import { ElMessage } from "element-plus";
import { useTemplateRef, defineComponent } from "vue";
import { api } from "../api";
import ExactSearch from "../components/ExactSearch.vue";
import DataTable from "../components/DataTable.vue";
import EditDialog from "../components/EditDialog.vue";

const statuses = {
  available: { label: "未使用", type: "success" },
  used: { label: "已使用", type: "info" },
  disabled: { label: "已禁用", type: "danger" },
} as const;
const reason = {
  key: "reason" as const,
  label: "变更原因",
  required: true,
  type: "textarea",
  rows: 2,
  placeholder: "说明本次操作的原因，记录到审计日志",
};
const dateTime = new Intl.DateTimeFormat("sv-SE", {
  dateStyle: "short",
  timeStyle: "medium",
  hour12: false,
});

export default defineComponent({
  setup: () => ({
    Close, DocumentCopy, Plus,
    listRef: useTemplateRef<InstanceType<typeof DataTable>>("list"),
    editorRef: useTemplateRef<InstanceType<typeof EditDialog>>("editor"),
  }),
  components: { CircleCheck, Remove, DataTable, EditDialog, ExactSearch },
  data: () => ({
    code: "",
    expanded: "",
    options: [{ label: "全部", value: "" }, ...Object.entries(statuses).map(([value, item]) => ({ value, label: item.label }))],
    filters: { code: "", state: "" },
    generated: [] as string[],
    statuses,
  }),
  methods: {
    async load(after: string | number) {
      // The admin service checks admin.invitations.read and admin.invitations.write.
      const r = await api("ListInvitationCodes", {
        after_code: after,
        limit: 25,
        ...this.filters,
      });
      return { rows: r.invitations, next: r.next_after_code };
    },
    status(row: Invitation): keyof typeof statuses {
      if (row.disabled) return "disabled";
      return row.used_by_user_id ? "used" : "available";
    },
    time(seconds?: number) {
      return seconds ? dateTime.format(Number(seconds) * 1000) : "—";
    },
    search(state?: string) {
      state ??= this.filters.state;
      const code = this.code.trim().toLowerCase();
      if (code && !/^[0-9a-f]{16}$/.test(code)) {
        ElMessage.warning("请输入 16 位十六进制邀请码");
        return;
      }
      this.expanded = "";
      this.filters = { code, state };
      this.listRef?.refresh(true);
    },
    clearCode() {
      this.code = "";
      this.search();
    },
    reset() {
      this.code = "";
      this.search("");
    },
    generate() {
      this.editorRef?.open(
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
          }).catch((error) => {
            if (!error.httpStatus || error.httpStatus >= 500) {
              const detail = error.httpStatus ? error.message : "连接中断或请求超时";
              error.message = detail + "。生成结果未确认，请先刷新列表核对，避免重复生成。";
            }
            throw error;
          });
          this.generated = invitations.map((item) => item.code);
          this.listRef?.refresh(true);
        },
        "生成"
      );
    },
    disable(row: Invitation) {
      this.editorRef?.open(
        "禁用邀请码",
        [reason],
        async (v) => {
          await api("DisableInvitationCode", {
            code: row.code,
            reason: v.reason.trim(),
          });
          this.generated = this.generated.filter((code) => code !== row.code);
          this.listRef?.refresh();
        },
        "确认禁用",
        { danger: true, target: row.code, note: "未使用 · 禁用后将无法使用此邀请码注册。" }
      );
    },
    async copy(value: string) {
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
          const active = document.activeElement as HTMLElement | null;
          document.body.append(field);
          field.select();
          try {
            if (!document.execCommand("copy")) throw Error("copy failed");
          } finally {
            field.remove();
            active?.focus();
          }
        }
        ElMessage.success("已复制邀请码");
      } catch {
        ElMessage.error("复制失败，请选中邀请码手动复制");
      }
    },
  },
});
</script>
<style scoped>
.generated-card {
  margin-bottom: 20px;
}
.generated-codes {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(220px, 100%), 1fr));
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
.code-cell, .copy-code {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
.code-cell code { font-size: 14px; user-select: all; }
.copy-code {
  color: var(--muted);
  background: transparent;
  border: 0;
  border-radius: 6px;
  padding: 6px;
}
.copy-code:hover { background: var(--accent-soft); color: var(--accent); }
.copy-code svg { width: 15px; height: 15px; }
.state-picker {
  display: flex;
  padding: 3px;
  background: var(--soft);
  border-radius: 9px;
  margin-right: auto;
}
.state-picker button {
  white-space: nowrap;
  flex: 1;
  min-height: 30px;
  border: 0;
  padding: 0 clamp(8px, 1vw, 16px);
  border-radius: 6px;
  font-size: 13px;
  background: transparent;
  color: var(--secondary);
}
.state-picker button:hover { color: var(--ink); }
.state-picker [aria-pressed="true"] {
  font-weight: 600;
  color: var(--accent-text);
  background: var(--surface);
  box-shadow: 0 1px 4px #102d2320;
}
.code-table .record-meta, .code-table .usage { color: var(--secondary); }
@media (max-width: 700px) {
  .invitations :deep(.list-toolbar) { flex-wrap: wrap; }
  .state-picker { order: 1; width: 100%; }
  .code-table .usage { display: none; }
  .record-meta .narrow-only { margin-right: 4px; }
  .code-table .expanded .usage {
    display: flex;
    grid-column: 1 / -1;
    justify-content: space-between;
    font-size: 12px;
    padding: 6px 0;
  }
  .copy-code { padding: 10px; }
  .code-cell { gap: 0; }
  .state-picker button { min-height: 38px; }
}
@media (max-width: 360px) {
  .code-cell code { font-size: 13px; }
  .copy-code { padding-inline: 6px; }
}
</style>
