<template>
  <section class="picker" aria-label="角色权限">
    <div class="picker-header">
      <h3>权限设置</h3>
      <span class="selected-count" role="status">已选 {{ modelValue.length }} 项</span>
      <el-input
        v-model="query"
        class="permission-search"
        aria-label="搜索权限"
        placeholder="搜索权限名称或标识"
        :prefix-icon="Search"
        clearable
        :disabled="disabled"
        @keydown.enter.prevent
        @keydown.esc.stop="query = ''"
      />
    </div>
    <div class="picker-body">
      <div v-if="!keyword" class="group-menu" role="group" aria-label="权限分组">
        <button
          v-for="group in groups"
          :key="group.name"
          type="button"
          :aria-pressed="active === group"
          :disabled="disabled"
          @click="active = group"
        >
          <console-icon :name="group.icon" />
          {{ group.name }}
          <span :class="{ granted: count(group.items) }">{{ count(group.items) }}/{{ group.items.length }}</span>
        </button>
      </div>
      <div :key="keyword || active.name" class="choices" :class="{ searching: keyword }">
        <div v-if="keyword" class="search-summary">找到 {{ items.length }} 项权限</div>
        <label v-else class="select-group">
          <input type="checkbox" :disabled="disabled" :checked="selectedCount === items.length"
            :indeterminate.prop="selectedCount > 0 && selectedCount < items.length"
            @change="toggleGroup(($event.target as HTMLInputElement).checked)" />
          全选本组
        </label>
        <label v-for="[key, label] in items" :key="key" class="choice">
          <input type="checkbox" :checked="modelValue.includes(key)" :disabled="disabled"
            :aria-label="label" :value="key" @change="toggle([key], ($event.target as HTMLInputElement).checked)" />
          <span>{{ label }}</span>
          <code v-if="key !== label">{{ key }}</code>
        </label>
        <p v-if="!items.length" class="no-match" role="status">没有匹配的权限，请换个关键词</p>
        <p v-if="note" class="picker-note">{{ note }}</p>
      </div>
    </div>
  </section>
</template>

<script lang="ts">
import { Search } from "@element-plus/icons-vue";
import { type PropType, defineComponent } from "vue";
import { type PermissionItem, groupsForRole, permissionNote } from "../rolePermissions";

export default defineComponent({
  emits: ["update:modelValue"],
  setup: () => ({ Search }),
  props: {
    modelValue: { type: Array as PropType<string[]>, required: true },
    disabled: Boolean,
  },
  data() {
    const groups = groupsForRole(this.modelValue);
    const active = groups.find(group => group.items.some(([key]) => this.modelValue.includes(key))) || groups[0];
    return { query: "", groups, active };
  },
  computed: {
    keyword() {
      return this.query.trim().toLowerCase();
    },
    items() {
      if (!this.keyword) return this.active.items;
      return this.groups.flatMap(group =>
        group.items.filter(([key, label]) =>
          [group.name, key, label].some(text => text.toLowerCase().includes(this.keyword))
        )
      );
    },
    selectedCount() {
      return this.count(this.items);
    },
    note() {
      return permissionNote(this.items);
    },
  },
  methods: {
    count(items: PermissionItem[]) {
      return items.filter(([key]) => this.modelValue.includes(key)).length;
    },
    toggleGroup(checked: boolean) {
      this.toggle(this.active.items.map(([key]) => key), checked);
    },
    toggle(keys: string[], checked: boolean) {
      const selected = new Set(this.modelValue);
      for (const key of keys) {
        if (checked) selected.add(key);
        else selected.delete(key);
      }
      this.$emit("update:modelValue", [...selected]);
    },
  },
});
</script>

<style scoped>
.picker { width: 100%; min-width: 0; line-height: 1.5; font-size: 13px; }
.picker-header, .group-menu button, .select-group, .search-summary, .choice {
  display: flex;
  align-items: center;
  gap: 10px;
}
.picker-header { margin-bottom: 10px; }
.picker-header h3 { font-size: 14px; }
.selected-count { color: var(--accent-text); font-size: 12px; white-space: nowrap; }
.permission-search { margin-left: auto; width: 220px; }
.picker-body {
  display: grid;
  grid-template-columns: 194px minmax(0, 1fr);
  border: 1px solid var(--line);
  border-radius: 10px;
  overflow: hidden;
}
.group-menu {
  display: grid;
  padding: 8px;
  gap: 3px;
  align-content: start;
  background: var(--canvas);
  border-right: 1px solid var(--line);
}
.group-menu button {
  background: none;
  border: 0;
  padding: 0 10px;
  min-height: 42px;
  border-radius: 7px;
  color: var(--secondary);
  font-size: 13px;
}
.group-menu button:hover { background: var(--soft); }
.group-menu button[aria-pressed="true"] {
  color: var(--accent-text);
  background: var(--accent-soft);
  font-weight: 600;
}
.group-menu button span { margin-left: auto; color: var(--muted); font-size: 12px; }
.group-menu button .granted { color: var(--accent-text); }
.choices { min-width: 0; }
.searching { grid-column: 1 / -1; height: 283px; overflow: auto; }
.search-summary, .select-group {
  padding: 0 16px;
  color: var(--secondary);
  min-height: 42px;
  border-bottom: 1px solid var(--line);
}
.choice, .select-group { cursor: pointer; }
.choice {
  padding: 9px 16px;
  min-height: 48px;
  overflow-wrap: anywhere;
}
.choice + .choice { border-top: 1px solid var(--fine); }
.choice:hover, .select-group:hover { background: var(--canvas); }
.choice code { margin-left: auto; color: var(--muted); font-size: 12px; }
input[type="checkbox"] {
  flex-shrink: 0;
  width: 16px;
  height: 16px;
  margin: 0;
  accent-color: var(--accent);
  cursor: pointer;
}
input[type="checkbox"]:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
input[type="checkbox"]:disabled { cursor: not-allowed; }
.picker-note, .no-match { padding: 10px 16px; font-size: 12px; color: var(--secondary); }
.picker-note { background: var(--canvas); }
.no-match { text-align: center; margin: 54px 0; }
@media (max-width: 745px) {
  .picker-body { grid-template-columns: minmax(0, 1fr); }
  .group-menu {
    grid-template-columns: repeat(3, minmax(0, 1fr));
    border-right: 0;
    border-bottom: 1px solid var(--line);
    padding: 5px;
  }
  .group-menu button { padding-inline: 7px; min-height: 38px; gap: 2px; font-size: 12px; }
  .group-menu svg { display: none; }
  .choice, .select-group, .search-summary { padding-inline: 12px; }
}
@media (max-width: 530px) {
  .picker-header { flex-wrap: wrap; gap: 7px; }
  .permission-search { width: 100%; }
  .permission-search :deep(input) { font-size: 14px; }
  .group-menu { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .choice { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 1px 10px; padding-block: 7px; }
  .choice input { grid-row: 1 / 3; }
  .choice code { grid-column: 2; margin: 0; font-size: 11.5px; }
}
</style>
