<template>
  <el-card shadow="never" class="table-card"
    ><div slot="header" class="card-heading">
      <div>
        <h3>{{ title }}</h3>
        <span v-if="subtitle" class="subtle">{{ subtitle }}</span>
      </div>
      <div class="toolbar">
        <slot name="tools" /><el-button
          icon="el-icon-refresh"
          circle
          aria-label="刷新列表"
          :loading="busy"
          @click="refresh()"
        />
      </div>
    </div>
    <el-alert
      v-if="error"
      :title="error"
      type="error"
      show-icon
      :closable="false" />
    <div v-if="$scopedSlots.results" v-loading="busy" :aria-busy="busy">
      <slot name="results" :rows="rows" :busy="busy" :error="error" :warning="warning" />
    </div>
    <template v-else>
      <el-table
        v-loading="busy"
        :data="rows"
        :empty-text="error ? '数据加载失败，请重试' : '暂无数据'"
        style="width: 100%">
        <slot />
      </el-table>
      <p class="table-scroll-hint"><i class="el-icon-sort" /> 左右滑动查看完整表格</p>
    </template>
    <div class="table-footer">
      <span
        >本页 {{ rows.length }} 条<span v-if="paginated">
          · 第 {{ history.length + 1 }} 页</span
        ></span
      >
      <div v-if="paginated">
        <el-button
          :disabled="!history.length || busy"
          icon="el-icon-arrow-left"
          @click="previous"
          >上一页</el-button
        ><el-button :disabled="!next || busy" @click="forward"
          >下一页 <i class="el-icon-arrow-right"
        /></el-button>
      </div></div
  ></el-card>
</template>
<script>
export default {
  props: {
    title: String,
    subtitle: String,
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
