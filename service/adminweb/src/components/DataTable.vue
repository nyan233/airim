<template>
  <section class="data-table" :aria-label="title || $attrs['aria-label']">
    <div class="list-toolbar">
      <slot name="filters">
        <div class="list-heading">
          <h3 v-if="title">{{ title }}</h3>
          <span v-if="subtitle" class="subtle">{{ subtitle }}</span>
        </div>
      </slot>
      <div class="toolbar">
        <slot name="tools" />
        <el-button
          class="refresh-button"
          icon="el-icon-refresh"
          aria-label="刷新列表"
          title="刷新列表"
          :loading="busy"
          @click="refresh()"
        />
      </div>
    </div>
    <div class="table-card">
      <el-alert v-if="error" :title="error" type="error" show-icon :closable="false" />
      <div v-loading="busy" :aria-busy="busy">
        <slot
          v-if="$scopedSlots.results"
          name="results"
          :rows="rows"
          :busy="busy"
          :error="error"
          :warning="warning"
        />
        <el-table v-else-if="!$scopedSlots.records" :data="rows" :empty-text="empty"><slot /></el-table>
        <slot v-else-if="rows.length" name="records" :rows="rows" />
        <p v-else class="list-empty" role="status">{{ empty }}</p>
      </div>
    </div>
    <div class="table-footer">
      <span role="status">本页 {{ rows.length }} 条</span>
      <div v-if="paginated" class="toolbar">
        <el-button
          :disabled="!history.length || busy"
          icon="el-icon-arrow-left"
          aria-label="上一页"
          title="上一页"
          @click="previous"
        />
        <span>第 {{ history.length + 1 }} 页</span>
        <el-button
          :disabled="!next || busy"
          icon="el-icon-arrow-right"
          aria-label="下一页"
          title="下一页"
          @click="forward"
        />
      </div>
    </div>
  </section>
</template>
<script>
export default {
  props: {
    title: String,
    subtitle: String,
    filtered: Boolean,
    load: Function,
    paginated: { default: true },
    first: { default: 0 },
  },
  data() {
    return {
      rows: [],
      cursor: this.first,
      next: null,
      history: [],
      busy: false,
      error: "",
      warning: "",
      generation: 0,
    };
  },
  computed: {
    empty() {
      if (this.busy) return "正在加载…";
      if (this.error) return "数据加载失败，请重试";
      return this.filtered ? "当前筛选条件下暂无数据，请调整筛选条件" : "暂无数据";
    },
  },
  mounted() {
    this.refresh();
  },
  beforeDestroy() {
    this.generation++;
  },
  methods: {
    async refresh(reset = false, paging = false) {
      const seq = ++this.generation;
      if (reset) {
        this.cursor = this.first;
        this.history = [];
      }
      this.busy = true;
      this.error = "";
      this.warning = "";
      try {
        const result = await this.load(this.cursor, paging);
        if (seq !== this.generation) return;
        this.rows = result.rows || [];
        this.next = result.next;
        this.warning = result.warning || "";
      } catch (e) {
        if (seq === this.generation) {
          this.error = e.message;
          this.rows = [];
          this.next = null;
        }
      } finally {
        if (seq === this.generation) this.busy = false;
      }
    },
    forward() {
      this.history.push(this.cursor);
      this.cursor = this.next;
      this.refresh(false, true);
    },
    previous() {
      this.cursor = this.history.pop();
      this.refresh(false, true);
    },
  },
};
</script>
