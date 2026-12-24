<template>
  <div class="sql-console">
    <sql-catalog :catalog="catalog" :loading="loading" :error="catalogError" :busy="busy"
      @refresh="refresh()" @columns="setColumns" @insert="editorRef?.insert($event)"
      @preview="execute($event, { preview: true })" />
    <div class="sql-main">
      <sql-editor ref="editor" :initial="initial" :schema="schema" :table="table"
        :busy="busy" @run="run" />
      <sql-result :busy="busy" :result="result" :error="error" :statement="statement"
        :elapsed="elapsed" :preview="preview" @load="editorRef?.replace($event)" />
    </div>
    <edit-dialog ref="confirm" />
  </div>
</template>

<script lang="ts">
import type { SQLResult } from "../types";
import { asError } from "../api";
import { useTemplateRef, defineComponent } from "vue";
import { executeSQL, quoteIdentifier } from "../sql";
import SqlCatalog from "../components/SqlCatalog.vue";
import SqlEditor from "../components/SqlEditor.vue";
import SqlResult from "../components/SqlResult.vue";
import EditDialog from "../components/EditDialog.vue";

// This hint controls the confirmation dialog only. The database enforces
// query-only execution unless the root administrator explicitly confirms.
function isWrite(statement: string) {
  const text = statement.replace(/--[^\n]*|#[^\n]*|\/\*[\s\S]*?\*\//g, " ").trimStart();
  return /^(insert|update|delete|create|alter|drop|rename|truncate|replace)\b/i.test(text);
}

function completion(label: string, type: string) {
  const apply = /^[a-z_][a-z0-9_]*$/.test(label) ? label : quoteIdentifier(label);
  return { label, type, apply };
}

export default defineComponent({
  setup: () => ({
    editorRef: useTemplateRef<InstanceType<typeof SqlEditor>>("editor"),
    confirmRef: useTemplateRef<InstanceType<typeof EditDialog>>("confirm"),
  }),
  components: { SqlCatalog, SqlEditor, SqlResult, EditDialog },
  data: () => ({
    initial: "SHOW TABLES;",
    catalog: null as SQLResult | null,
    catalogError: "",
    loading: false,
    generation: 0,
    table: "",
    columns: [] as string[],
    busy: false,
    statement: "",
    preview: false,
    result: null as SQLResult | null,
    elapsed: 0,
    error: "",
  }),
  computed: {
    schema() {
      const entries = (this.catalog?.rows || []).map(({ cells }) => {
        const name = cells[0].value;
        const children = name === this.table ? this.columns.map(c => completion(c, "property")) : [];
        return [name.replaceAll(".", "\\."), { self: completion(name, "type"), children }];
      });
      return Object.fromEntries(entries);
    },
  },
  mounted() {
    this.refresh(true);
  },
  beforeUnmount() {
    this.generation++;
  },
  methods: {
    setColumns(table: string, columns: string[]) {
      this.table = table;
      this.columns = columns;
    },
    async refresh(initial = false) {
      const id = ++this.generation;
      this.loading = true;
      this.catalogError = "";
      const start = performance.now();
      try {
        const result = await executeSQL(this.initial);
        if (id !== this.generation) return;
        this.catalog = result;
        if (initial && !this.statement) {
          this.result = result;
          this.statement = this.initial;
          this.elapsed = Math.round(performance.now() - start);
        }
      } catch (cause) {
        const e = asError(cause);
        if (id === this.generation) {
          this.catalog = null;
          this.catalogError = e.message;
        }
      } finally {
        if (id === this.generation) this.loading = false;
      }
    },
    run(statement: string) {
      if (this.busy || this.confirmRef?.visible) return;
      if (!isWrite(statement)) return this.execute(statement);
      this.confirmRef?.open(
        "确认执行变更" + (this.catalog ? " · " + this.catalog.database : ""),
        [
          { key: "sql", label: "SQL 语句", type: "textarea", disabled: true, value: statement,
            hint: "执行后将直接修改数据库，请核对目标和影响范围。" },
          { key: "reason", label: "变更原因", required: true, type: "textarea", rows: 2,
            placeholder: "填写审计原因，请勿包含敏感数据" },
        ],
        ({ reason }) => {
          if (new TextEncoder().encode(reason.trim()).length > 512)
            throw Error("变更原因不能超过 512 字节");
          return this.execute(statement, { reason: reason.trim() });
        },
        "确认执行",
        { danger: true },
      );
    },
    async execute(statement: string, { reason = "", preview = false } = {}) {
      if (this.busy) return;
      this.busy = true;
      this.preview = preview;
      this.statement = statement;
      this.result = null;
      this.error = "";
      const start = performance.now();
      try {
        this.result = await executeSQL(statement, reason);
        this.elapsed = Math.round(performance.now() - start);
        if (!this.editorRef) return;
        if (reason) this.refresh();
        else if (/^show\s+tables\s*;?$/i.test(statement)) {
          this.generation++;
          this.loading = false;
          this.catalogError = "";
          this.catalog = this.result;
        }
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
        if (reason) {
          if (!e.httpStatus || e.httpStatus >= 500 || e.code === -1)
            this.error = "写入结果未确认，请先核对数据，避免重复执行。" + e.message;
          throw Error(this.error);
        }
      } finally {
        this.busy = false;
      }
    },
  },
});
</script>

<style>
.sql-console {
  display: grid;
  grid-template-columns: minmax(240px, 24%) minmax(0, 1fr);
  gap: 18px;
}
.sql-main { min-width: 0; display: grid; grid-template-columns: minmax(0, 1fr); align-content: start; gap: 18px; }
.sql-console section {
  min-width: 0;
  border: 1px solid var(--line);
  background: var(--surface);
  border-radius: var(--radius);
  overflow: hidden;
}
@media (max-width: 960px) {
  .sql-console { grid-template-columns: minmax(0, 1fr); }
  .sql-console, .sql-main { gap: 14px; }
}
</style>
