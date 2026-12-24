<template>
  <form role="search" class="exact-search" @submit.prevent="$emit('search')">
    <i class="el-icon-search" aria-hidden="true" />
    <input
      :value="value"
      :placeholder="placeholder"
      :aria-label="placeholder"
      autocomplete="off"
      spellcheck="false"
      @input="$emit('input', $event.target.value)"
    />
    <button v-if="value" type="button" aria-label="清空输入" title="清空输入" @click="$emit('clear')">
      <i class="el-icon-close" />
    </button>
    <button type="submit" aria-label="查询" title="查询" :class="{ filled: value }">
      <console-icon name="enter" />
    </button>
  </form>
</template>
<script>
export default {
  props: { value: String, placeholder: String },
};
</script>
