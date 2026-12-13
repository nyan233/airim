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
          <el-button type="primary" native-type="submit" icon="el-icon-search"
            >查询</el-button
          >
          <el-button @click="resetSearch">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <data-table ref="list" title="网关接口" :load="load" first="">
      <el-table-column label="服务 / 方法" min-width="220">
        <template slot-scope="{ row }">
          <span class="route-name">{{ row.route }}</span>
        </template>
      </el-table-column>
      <el-table-column label="类型" width="96">
        <template slot-scope="{ row }">{{
          serviceKinds[row.kind] || "—"
        }}</template>
      </el-table-column>
      <el-table-column label="可见性" width="96">
        <template slot-scope="{ row }">{{
          visibilities[row.visibility] || "—"
        }}</template>
      </el-table-column>
      <el-table-column label="默认速率 / 突发" min-width="150">
        <template slot-scope="{ row }">{{
          formatLimit(row.default_limit)
        }}</template>
      </el-table-column>
      <el-table-column label="生效速率 / 突发" min-width="150">
        <template slot-scope="{ row }">{{
          formatLimit(row.effective_limit)
        }}</template>
      </el-table-column>
      <el-table-column label="限流配置" min-width="115">
        <template slot-scope="{ row }">
          <el-tag
            size="mini"
            effect="plain"
            :type="row.overridden ? 'warning' : 'info'"
            >{{ row.overridden ? "已覆盖" : "默认" }}</el-tag
          >
        </template>
      </el-table-column>
      <el-table-column label="操作" min-width="145">
        <template slot-scope="{ row }">
          <template v-if="canEdit(row)">
            <el-button type="text" @click="edit(row)">编辑</el-button>
            <el-button
              v-if="row.overridden"
              type="text"
              @click="resetLimit(row)"
              >恢复默认</el-button
            >
          </template>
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

const BIZ = 2;
const EXTERNAL = 2;
const gatewayConflict = 10003;
const maximum = 1000000;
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
      );
    },
  },
};
</script>

<style scoped>
.route-name {
  overflow-wrap: anywhere;
}
</style>
