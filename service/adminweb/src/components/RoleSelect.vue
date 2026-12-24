<template>
  <el-select
    id="edit-assignment"
    :model-value="modelValue"
    class="role-select"
    data-initial-focus
    :empty-values="[null, undefined]"
    filterable
    :placeholder="placeholder"
    no-match-text="没有匹配的角色"
    :disabled="disabled"
    :teleported="false"
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <el-option v-if="optional" value="" label="暂不分配角色" />
    <el-option v-for="role in roles" :key="role.id"
      :value="role.id" :label="role.label" :title="role.label" class="role-option">
      <span>{{ role.name }}</span>
      <code>{{ role.id }}</code>
    </el-option>
    <el-option v-if="canRevoke" value="" label="撤销角色授权" class="revoke-role" />
  </el-select>
</template>

<script lang="ts">
import type { RoleOption } from "../types";
import { type PropType, defineComponent } from "vue";
export default defineComponent({
  emits: ["update:modelValue"],
  props: {
    modelValue: { type: String, required: true },
    roles: { type: Array as PropType<RoleOption[]>, required: true },
    disabled: Boolean,
    optional: Boolean,
    canRevoke: Boolean,
    placeholder: { type: String, default: "选择角色，可搜索名称或 ID" },
  },
});
</script>

<style scoped>
.role-select { width: 100%; }

.role-option { display: flex; align-items: center; gap: 12px; height: 40px; }
.role-option span, .role-option code { overflow: hidden; text-overflow: ellipsis; }
.role-option code { margin-left: auto; max-width: 50%; font-size: 12px; color: var(--muted); }
.revoke-role { color: var(--danger); border-top: 1px solid var(--line); }
</style>
