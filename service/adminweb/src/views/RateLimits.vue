<template>
  <div>
    <el-card shadow="never" class="filter-card">
      <el-form inline @submit.native.prevent="search">
        <el-form-item label="服务" for="gateway-service">
          <el-input
            id="gateway-service"
            v-model.trim="service"
            placeholder="输入完整服务名"
            clearable
          />
        </el-form-item>
        <el-form-item label="方法" for="gateway-method">
          <el-input
            id="gateway-method"
            v-model.trim="method"
            placeholder="输入完整方法名"
            clearable
          />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" native-type="submit" icon="el-icon-search" aria-label="查询">查询</el-button>
          <el-button @click="resetSearch">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <data-table ref="list" title="网关接口" :filtered="!!(filters.service || filters.method)" :load="load" first="">
      <template #records="{ rows }">
        <table class="record-table detail-table">
          <thead>
            <tr>
              <th>服务 / 方法</th><th>类型</th><th>可见性</th><th>默认速率 / 突发</th>
              <th>生效速率 / 突发</th><th>限流配置</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in rows" :key="row.route">
              <td class="record-name"><code>{{ row.route }}</code></td>
              <td data-label="类型">{{ serviceKinds[row.kind] || "—" }}</td>
              <td data-label="可见性">{{ visibilities[row.visibility] || "—" }}</td>
              <td data-label="默认速率 / 突发">{{ formatLimit(row.default_limit) }}</td>
              <td data-label="生效速率 / 突发" :class="{ overridden: row.overridden }">
                {{ formatLimit(row.effective_limit) }}
              </td>
              <td class="record-status">
                <el-tag :type="row.overridden ? 'warning' : 'info'">{{ row.overridden ? "已覆盖" : "默认" }}</el-tag>
              </td>
              <td class="record-actions">
                <template v-if="canEdit(row)">
                  <el-button type="text" @click="edit(row)">编辑</el-button>
                  <el-button v-if="row.overridden" type="text" @click="resetLimit(row)">恢复默认</el-button>
                </template>
                <span v-else class="wide-only subtle">—</span>
              </td>
            </tr>
          </tbody>
        </table>
      </template>
    </data-table>

    <edit-dialog ref="editor" />
  </div>
</template>

<script>
import { api } from "../api";
import DataTable from "../components/DataTable.vue";
import EditDialog from "../components/EditDialog.vue";

const BIZ = 2;
const EXTERNAL = 2;
const gatewayConflict = 10003;
const maximum = 1000000;
const saved = { success: "限流配置已保存，各网关将陆续同步" };
const reason = {
  key: "reason",
  label: "变更原因",
  required: true,
  type: "textarea",
  rows: 2,
  placeholder: "说明本次操作的原因，记录到审计日志",
};
const count = {
  required: true,
  type: "number",
  hint: "填写 1–1,000,000 的整数",
};

export default {
  components: { DataTable, EditDialog },
  data: () => ({
    service: "",
    method: "",
    filters: { service: "", method: "" },
    serviceKinds: { 1: "基础设施", [BIZ]: "业务" },
    visibilities: { 1: "内部", [EXTERNAL]: "外部" },
  }),
  methods: {
    async load(after) {
      const result = await api("ListGatewayRoutes", {
        after_route: after,
        limit: 25,
        ...this.filters,
      });
      return { rows: result.routes, next: result.next_route };
    },
    search() {
      this.filters = { service: this.service, method: this.method };
      this.$refs.list.refresh(true);
    },
    resetSearch() {
      this.service = "";
      this.method = "";
      this.search();
    },
    formatLimit(limit) {
      return limit ? `${limit.rate_per_second} 次/秒 / ${limit.burst} 次` : "—";
    },
    canEdit(row) {
      return row.kind === BIZ && row.visibility === EXTERNAL;
    },
    async save(method, data) {
      try {
        await api(method, data);
      } catch (e) {
        if (e.source === "gateway" && e.code === gatewayConflict) {
          this.$refs.list?.refresh();
          throw Error("限流配置已变更。请关闭此弹窗，从列表重新打开后再提交。");
        }
        throw e;
      }
      this.$refs.list?.refresh();
    },
    edit(row) {
      this.$refs.editor.open(
        `编辑限流 · ${row.route}`,
        [
          {
            ...count,
            key: "rate",
            label: "速率（次/秒）",
            value: row.effective_limit.rate_per_second,
          },
          {
            ...count,
            key: "burst",
            label: "突发容量（次）",
            value: row.effective_limit.burst,
          },
          reason,
        ],
        async (values) => {
          const rate = Number(values.rate);
          const burst = Number(values.burst);
          if (
            ![rate, burst].every(
              (n) => Number.isInteger(n) && n >= 1 && n <= maximum,
            )
          ) {
            throw Error("速率和突发容量须为 1–1,000,000 的整数");
          }
          await this.save("UpdateGatewayRateLimit", {
            route: row.route,
            limit: { rate_per_second: rate, burst },
            version: row.version || 0,
            reason: values.reason.trim(),
          });
        },
        "保存",
        saved,
      );
    },
    resetLimit(row) {
      this.$refs.editor.open(
        `恢复默认 · ${row.route}`,
        [
          {
            ...reason,
            hint: `恢复为 ${this.formatLimit(row.default_limit)}。`,
          },
        ],
        (values) =>
          this.save("ResetGatewayRateLimit", {
            route: row.route,
            version: row.version || 0,
            reason: values.reason.trim(),
          }),
        "确认恢复",
        saved,
      );
    },
  },
};
</script>

<style scoped>
.overridden { color: var(--accent-text); font-weight: 600; }
</style>
