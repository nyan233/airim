<template>
  <section class="sql-editor">
    <header class="card-heading">
      <h3>SQL 编辑器</h3>
      <div class="toolbar">
        <el-button link type="primary" @click="complete" title="Ctrl + 空格">补全</el-button>
        <el-button link type="primary" :disabled="!hasText" @click="replace('')">清空</el-button>
        <el-button type="primary" :icon="CaretRight" :loading="busy"
          :aria-label="selected ? '运行选中' : '运行'"
          :disabled="!statement" @click="run">
          {{ selected ? "运行选中" : "运行" }}
          <kbd>{{ shortcut }} ↵</kbd>
        </el-button>
      </div>
    </header>
    <div ref="editor" />
    <footer>
      <span>每次执行一条语句，支持选中运行</span>
      <span>行 {{ line }}，列 {{ column }}</span>
    </footer>
  </section>
</template>

<script lang="ts">
import { CaretRight } from "@element-plus/icons-vue";
import { type PropType, markRaw, shallowRef, useTemplateRef, defineComponent } from "vue";
import { autocompletion, acceptCompletion, startCompletion } from "@codemirror/autocomplete";
import { history, historyKeymap, defaultKeymap } from "@codemirror/commands";
import { sql, SQLDialect, type SQLNamespace } from "@codemirror/lang-sql";
import { bracketMatching, defaultHighlightStyle, syntaxHighlighting } from "@codemirror/language";
import { Compartment, type EditorState, type Extension } from "@codemirror/state";
import { EditorView, keymap, lineNumbers, highlightActiveLine, placeholder } from "@codemirror/view";

const dialect = SQLDialect.define({
  keywords:
    "select from as where and or not is in like between group by order asc desc limit offset " +
    "join inner left on insert ignore into values duplicate key update set delete create table " +
    "if exists unique index primary auto_increment default drop alter add column rename to modify " +
    "show tables columns describe explain",
  builtin: "count min max sum avg",
  types: "integer text real boolean blob timestamp datetime date",
  identifierQuotes: '"`',
  hashComments: true,
  spaceAfterDashes: true,
});

export default defineComponent({
  emits: ["run"],
  setup: () => ({
    CaretRight,
    view: shallowRef<EditorView>(),
    dialect: markRaw(new Compartment()),
    editorRef: useTemplateRef<HTMLDivElement>("editor"),
  }),
  props: {
    initial: String,
    schema: Object as PropType<SQLNamespace>,
    table: String,
    busy: Boolean,
  },
  data: () => ({
    shortcut: /Mac/.test(navigator.platform) ? "⌘" : "Ctrl",
    statement: "",
    selected: false,
    hasText: false,
    line: 1,
    column: 1,
  }),
  computed: {
    language() {
      return sql({ dialect, schema: this.schema, defaultTable: this.table, upperCaseKeywords: true });
    },
  },
  watch: {
    language(value: Extension) {
      this.view?.dispatch({ effects: this.dialect.reconfigure(value) });
    },
  },
  mounted() {
    this.view = new EditorView({
      parent: this.editorRef!,
      doc: this.initial,
      extensions: [
        this.dialect.of(this.language),
        EditorView.lineWrapping,
        EditorView.contentAttributes.of({ "aria-label": "SQL 语句", spellcheck: "false" }),
        lineNumbers(), highlightActiveLine(), history(), bracketMatching(),
        syntaxHighlighting(defaultHighlightStyle),
        placeholder("输入 SQL，按 Ctrl + 空格补全"),
        autocompletion(),
        keymap.of([
          { key: "Mod-Enter", run: () => { this.run(); return true; } },
          { key: "Tab", run: acceptCompletion },
          ...defaultKeymap, ...historyKeymap,
        ]),
        EditorView.updateListener.of(({ state, docChanged, selectionSet }) => {
          if (docChanged || selectionSet) this.sync(state);
        }),
      ],
    });
    this.sync(this.view.state);
  },
  beforeUnmount() {
    this.view?.destroy();
  },
  methods: {
    sync({ selection, doc }: EditorState) {
      const { from, to, head, empty } = selection.main;
      const line = doc.lineAt(head);
      this.line = line.number;
      this.column = head - line.from + 1;
      this.hasText = !!doc.length;
      this.selected = !empty;
      this.statement = (empty ? doc.toString() : doc.sliceString(from, to)).trim();
    },
    run() {
      if (this.statement && !this.busy) this.$emit("run", this.statement);
    },
    complete() {
      if (!this.view) return;
      this.view.focus();
      startCompletion(this.view);
    },
    insert(text: string) {
      if (!this.view) return;
      this.view.dispatch(this.view.state.replaceSelection(text));
      this.view.focus();
    },
    replace(text: string) {
      if (!this.view) return;
      this.view.dispatch({
        changes: { from: 0, to: this.view.state.doc.length, insert: text },
        selection: { anchor: text.length },
      });
      this.view.focus();
    },
  },
});
</script>

<style>
.sql-editor header { padding: 13px 18px; border-bottom: 1px solid var(--line); }
.sql-editor .el-button + .el-button { margin: 0; }
.sql-editor kbd { font-family: inherit; font-size: 12px; margin-left: 8px; opacity: .9; }
.sql-editor .cm-editor { height: clamp(170px, 22vh, 320px); font-size: 14px; }
.sql-editor .cm-editor.cm-focused { outline: 2px solid var(--accent); outline-offset: -2px; }
.sql-editor .cm-scroller { font-family: var(--mono); line-height: 1.8; }
.sql-editor .cm-content { padding: 12px 0; }
.sql-editor .cm-line { padding: 0 14px; }
.sql-editor .cm-gutters { background: var(--canvas); border-color: var(--line); color: var(--muted); }
.sql-editor .cm-lineNumbers .cm-gutterElement { min-width: 44px; padding-right: 12px; }
.sql-editor .cm-activeLine { background: var(--accent-soft); }
.sql-editor .cm-tooltip-autocomplete ul li[aria-selected] { background: var(--accent); color: var(--surface); }
.sql-editor footer {
  display: flex;
  justify-content: space-between;
  padding: 10px 18px;
  border-top: 1px solid var(--line);
  font-size: 12px;
  color: var(--muted);
}
@media (max-width: 600px) {
  .sql-editor header { padding: 10px 12px; }
  .sql-editor .cm-editor { height: 148px; }
  .sql-editor kbd { display: none; }
  .sql-editor footer { padding: 9px 12px; font-size: 11px; }
}
</style>
