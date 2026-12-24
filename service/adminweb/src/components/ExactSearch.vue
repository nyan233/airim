<template>
  <form role="search" class="exact-search" @submit.prevent="$emit('search')">
    <el-icon aria-hidden="true"><Search /></el-icon>
    <input
      :value="modelValue"
      :placeholder="placeholder"
      :aria-label="placeholder"
      autocomplete="off"
      spellcheck="false"
      @input="$emit('update:modelValue', ($event.target as HTMLInputElement).value)"
    />
    <button v-if="modelValue" type="button" aria-label="清空输入" title="清空输入" @click="$emit('clear')">
      <el-icon aria-hidden="true"><Close /></el-icon>
    </button>
    <button type="submit" aria-label="查询" title="查询" :class="{ filled: modelValue }">
      <console-icon name="enter" />
    </button>
  </form>
</template>
<script lang="ts">
import { Close, Search } from "@element-plus/icons-vue";
import { defineComponent } from "vue";
export default defineComponent({
  emits: ["clear", "search", "update:modelValue"],
  components: { Close, Search },
  props: { modelValue: String, placeholder: String },
});
</script>
