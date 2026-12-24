<template>
  <div class="time-range">
    <label>
      <span>时间范围</span>
      <el-select :model-value="modelValue.period" aria-label="时间范围" @update:model-value="change('period', $event)">
        <el-option label="最近 15 分钟" value="15m" />
        <el-option label="最近 1 小时" value="1h" />
        <el-option label="最近 24 小时" value="24h" />
        <el-option label="自定义" value="custom" />
      </el-select>
    </label>
    <template v-if="modelValue.period === 'custom'">
      <label><span>开始时间（本地）</span>
        <input type="datetime-local" step="0.001" :value="modelValue.start" @input="change('start', ($event.target as HTMLInputElement).value)" />
      </label>
      <label><span>结束时间（本地）</span>
        <input type="datetime-local" step="0.001" :value="modelValue.end" @input="change('end', ($event.target as HTMLInputElement).value)" />
      </label>
    </template>
  </div>
</template>
<script lang="ts">
import type { TimeRange } from "../observability";
import { type PropType, defineComponent } from "vue";
export default defineComponent({
  emits: ["update:modelValue"],
  props: { modelValue: { type: Object as PropType<TimeRange>, required: true } },
  methods: {
    change(key: keyof TimeRange, value: string) {
      this.$emit("update:modelValue", { ...this.modelValue, [key]: value });
    },
  },
});
</script>
<style scoped>
.time-range { display: flex; flex-wrap: wrap; gap: 14px; }
label { display: grid; gap: 7px; color: var(--secondary); font-size: 12px; min-width: 0; }
.el-select { width: 154px; }
input { padding: 0 9px; height: var(--control); border-radius: 8px; background: var(--surface); color: var(--ink); border: 1px solid var(--el-border-color); min-width: 0; }
input:focus-visible { outline: 2px solid var(--accent); }
@media (max-width: 600px) {
  .time-range, label, .el-select { width: 100%; }
  input { width: 100%; font-size: 15px; }
}
</style>
