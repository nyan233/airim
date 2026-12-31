<template>
  <section class="sql-result" aria-label="执行结果" :aria-busy="busy">
    <header class="card-heading">
      <h3>执行结果</h3>
      <span v-if="busy" role="status" class="subtle"><el-icon class="is-loading" aria-hidden="true"><Loading /></el-icon> 执行中…</span>
      <span v-else-if="result" role="status" class="summary">
        <el-icon aria-hidden="true"><SuccessFilled /></el-icon>
        {{ result.columns ? rows.length + " 行 · " + result.columns.length + " 列" : "执行成功" }}
        <span>{{ elapsed }} ms</span>
      </span>
    </header>
    <div v-if="statement" class="statement">
      <code :title="statement">{{ statement }}</code>
      <el-button v-if="preview" link type="primary" @click="$emit('load', statement)">载入编辑器</el-button>
    </div>
    <el-alert v-if="error" type="error" show-icon :closable="false" :title="error" />
    <template v-else-if="result">
      <el-alert v-if="result.truncated" type="warning" show-icon :closable="false"
        title="结果已截断（最多 500 行或 1 MiB）。可缩小查询范围或减少返回列。" />
      <div v-if="result.columns" class="grid-scroll" tabindex="0">
        <table aria-label="SQL 查询结果">
          <thead>
            <tr>
              <th scope="col">#</th>
              <th v-for="(name, index) in result.columns" :key="index" scope="col">{{ name }}</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(row, index) in rows" :key="index">
              <th scope="row">{{ index + 1 }}</th>
              <td v-for="(cell, column) in row.cells" :key="column">
                <em v-if="cell.is_null">NULL</em>
                <em v-else-if="!cell.value">空字符串</em>
                <div v-else>{{ cell.value }}</div>
              </td>
            </tr>
          </tbody>
        </table>
        <p v-if="!rows.length && !result.truncated" class="empty">查询成功，没有匹配的记录</p>
      </div>
      <p v-else class="mutation">
        影响 <strong>{{ result.rows_affected }}</strong> 行
        <span v-if="result.last_insert_id && result.last_insert_id !== '0'">
          · 插入 ID <strong>{{ result.last_insert_id }}</strong>
        </span>
      </p>
    </template>
    <p v-else-if="!busy" class="empty">运行 SQL 或点击表旁的预览按钮查看数据</p>
  </section>
</template>

<script lang="ts">
import type { SQLResult } from "../types";
import { Loading, SuccessFilled } from "@element-plus/icons-vue";
import { type PropType, defineComponent } from "vue";
export default defineComponent({
  emits: ["load"],
  components: { Loading, SuccessFilled },
  props: {
    busy: Boolean,
    result: Object as PropType<SQLResult | null>,
    statement: String,
    preview: Boolean,
    elapsed: Number,
    error: String,
  },
  computed: {
    rows() {
      return this.result?.rows || [];
    },
  },
});
</script>

<style scoped>
header { padding: 16px 18px; }
.summary { display: flex; align-items: center; gap: 7px; font-size: 12px; }
.summary i { font-size: 15px; color: var(--success); }
.summary span { padding-left: 8px; color: var(--muted); }
.statement {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 8px 18px;
  min-height: 36px;
  color: var(--muted);
  font-size: 12px;
  border-top: 1px solid var(--line);
}
.statement code { white-space: nowrap; text-overflow: ellipsis; overflow: hidden; }
.statement button { margin-left: auto; padding: 0; }
.el-alert { margin: 8px 16px 16px; width: auto; overflow-wrap: anywhere; }
.mutation { border-top: 1px solid var(--line); padding: 25px 18px; font-size: 14px; }
.grid-scroll { overflow: auto; max-height: max(280px, 40vh); }
.grid-scroll:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
table { border-spacing: 0; width: 100%; font-size: 13px; text-align: left; }
th, td {
  padding: 10px 15px;
  border-bottom: 1px solid var(--line);
  border-right: 1px solid var(--line);
}
th:last-child, td:last-child { border-right: 0; }
thead th { position: sticky; top: 0; background: var(--surface); white-space: nowrap; color: var(--secondary); font-weight: 600; }
tr > th:first-child { width: 44px; font-weight: 400; text-align: right; color: var(--muted); }
tbody tr:hover { background: var(--canvas); }
td div {
  width: max-content;
  max-width: min(340px, 64vw);
  max-height: 8em;
  overflow: auto;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  line-height: 1.55;
}
em { color: var(--muted); font-size: 12px; }
.empty { text-align: center; color: var(--muted); padding: 40px 16px; font-size: 13px; }
</style>
