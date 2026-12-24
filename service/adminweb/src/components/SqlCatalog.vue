<template>
  <section class="sql-catalog" aria-label="数据库目录">
    <header class="card-heading">
      <h3>数据库</h3>
      <el-button :icon="Refresh" link type="primary" :loading="loading" aria-label="刷新表列表"
        @click="$emit('refresh')" />
    </header>
    <div v-if="error" class="catalog-note" role="alert">
      {{ error }}
      <el-button link type="primary" @click="$emit('refresh')">重新加载</el-button>
    </div>
    <div v-else-if="!catalog" class="catalog-note">正在获取表列表…</div>
    <template v-else>
      <div class="db-name">
        <el-icon aria-hidden="true"><Coin /></el-icon>
        <strong>{{ catalog.database }}</strong>
        <span class="subtle">{{ tables.length }} 张表</span>
      </div>
      <div class="catalog-filter">
        <el-input v-model.trim="filter" placeholder="筛选表名" :prefix-icon="Search" clearable />
      </div>
      <div class="table-list">
        <p v-if="!filtered.length" class="catalog-note">{{ tables.length ? "没有匹配的表" : "库中暂无表" }}</p>
        <div v-for="name in filtered" :key="name">
          <div class="table-name" :class="{ expanded: name === table }">
            <button :aria-label="name" :aria-expanded="name === table" @click="toggle(name)" :title="name">
              <el-icon aria-hidden="true"><component :is="name === table ? ArrowDown : ArrowRight" /></el-icon>
              <el-icon aria-hidden="true"><Grid /></el-icon>
              <span>{{ name }}</span>
            </button>
            <button class="preview" :aria-label="'预览 ' + name" title="预览前 100 行"
              :disabled="busy" @click="$emit('preview', 'SELECT * FROM ' + quote(name) + ' LIMIT 100;')">
              <el-icon aria-hidden="true"><View /></el-icon>
            </button>
          </div>
          <div v-if="name === table" class="field-list">
            <span v-if="pending" class="catalog-note">正在读取字段…</span>
            <div v-else-if="fieldError" role="alert" class="catalog-note">
              {{ fieldError }}
              <el-button link type="primary" @click="load(name)">重试</el-button>
            </div>
            <button v-for="field in fields" :key="field.name" :title="'插入字段 ' + field.name"
              :aria-label="'插入字段 ' + field.name"
              @click="$emit('insert', quote(field.name))">
              <el-icon aria-hidden="true"><component :is="field.primary ? Key : Tickets" /></el-icon>
              <span>{{ field.name }}</span>
              <small>{{ field.type }}</small>
            </button>
            <p v-if="partial" class="catalog-note">仅显示部分字段</p>
          </div>
        </div>
        <p v-if="catalog.truncated" class="catalog-note">仅显示部分表</p>
      </div>
    </template>
  </section>
</template>

<script lang="ts">
import type { SQLResult } from "../types";
import { asError } from "../api";
import { ArrowDown, ArrowRight, Coin, Grid, Key, Refresh, Search, Tickets, View } from "@element-plus/icons-vue";
import { type PropType, defineComponent } from "vue";
import { executeSQL, quoteIdentifier } from "../sql";

export default defineComponent({
  emits: ["columns", "insert", "preview", "refresh"],
  components: { Coin, Grid, View },
  setup: () => ({ ArrowDown, ArrowRight, Key, Refresh, Search, Tickets }),
  props: { catalog: Object as PropType<SQLResult | null>, loading: Boolean, error: String, busy: Boolean },
  data: () => ({
    filter: "",
    table: "",
    fields: [] as { name: string; type: string; primary: boolean }[],
    partial: false,
    pending: false,
    fieldError: "",
    generation: 0,
  }),
  computed: {
    tables() {
      return (this.catalog?.rows || []).map(row => row.cells[0].value);
    },
    filtered() {
      const term = this.filter.toLowerCase();
      return this.tables.filter(t => t.toLowerCase().includes(term));
    },
  },
  watch: {
    catalog() {
      this.load(this.tables.includes(this.table) ? this.table : "");
    },
  },
  beforeUnmount() {
    this.generation++;
  },
  methods: {
    quote: quoteIdentifier,
    toggle(name: string) {
      this.load(name === this.table ? "" : name);
    },
    async load(name: string) {
      const id = ++this.generation;
      this.table = name;
      this.fields = [];
      this.partial = false;
      this.fieldError = "";
      this.pending = !!name;
      this.$emit("columns", "", []);
      if (!name) return;
      try {
        const result = await executeSQL("SHOW COLUMNS FROM " + this.quote(name));
        if (id !== this.generation) return;
        this.fields = (result.rows || []).map(({ cells }) => ({
          name: cells[0].value,
          type: cells[1].value,
          primary: cells[3].value === "true",
        }));
        this.partial = !!result.truncated;
        this.$emit("columns", name, this.fields.map(f => f.name));
      } catch (cause) {
        const e = asError(cause);
        if (id === this.generation) this.fieldError = e.message;
      } finally {
        if (id === this.generation) this.pending = false;
      }
    },
  },
});
</script>

<style scoped>
.sql-catalog { align-self: start; font-size: 13px; }
header { height: 59px; padding: 0 18px; border-bottom: 1px solid var(--line); }
header .el-button { font-size: 17px; color: var(--muted); }
.db-name, .table-name, button { display: flex; align-items: center; }
.db-name { padding: 18px 16px 0; gap: 8px; }
.db-name { overflow-wrap: anywhere; }
.db-name i { font-size: 18px; color: var(--accent); }
.db-name .subtle, small { margin-left: auto; color: var(--muted); }
.catalog-filter { padding: 14px; }
.table-list { max-height: max(320px, calc(100vh - 296px)); overflow-y: auto; padding: 0 8px 10px; }
.table-name, button { border-radius: 7px; }
button {
  background: transparent;
  border: 0;
  padding: 0 8px;
  color: inherit;
  font-size: 13px;
  min-width: 0;
  min-height: 36px;
  gap: 7px;
  text-align: left;
}
button span { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
button:focus-visible { outline-offset: -2px; }
.table-name > button:first-child { flex: 1; }
.table-name i:first-child { font-size: 11px; }
.table-name .el-icon { color: var(--muted); font-size: 15px; }
.preview { color: var(--muted); padding: 0 10px; }
.preview .el-icon { font-size: 16px; }
.preview:disabled { opacity: .5; cursor: wait; }
.table-name:hover, .field-list button:hover { background: var(--canvas); }
.expanded, .expanded:hover, .preview:hover { background: var(--accent-soft); color: var(--accent); }
.field-list { border-left: 1px solid var(--line); margin: 4px 0 4px 22px; padding-left: 4px; }
.field-list button { width: 100%; font-size: 12px; min-height: 32px; }
.primary-key { color: #ac7200; }
.catalog-note { display: block; padding: 12px; line-height: 1.6; color: var(--muted); overflow-wrap: anywhere; }
@media (max-width: 960px) {
  header { height: 44px; }
  .db-name { padding-top: 10px; }
  .catalog-filter { padding: 10px 14px; }
  .table-list { max-height: 148px; }
}
</style>
