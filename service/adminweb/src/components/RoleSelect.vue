<template>
  <el-select
    id="edit-assignment"
    :value="value"
    class="role-select"
    data-initial-focus
    tabindex="-1"
    filterable
    :placeholder="placeholder"
    no-match-text="没有匹配的角色"
    :disabled="disabled"
    :popper-append-to-body="false"
    @input="$emit('input', $event)"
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

<script>
export default {
  props: {
    value: { type: String, required: true },
    roles: { type: Array, required: true },
    disabled: Boolean,
    optional: Boolean,
    canRevoke: Boolean,
    placeholder: { type: String, default: "选择角色，可搜索名称或 ID" },
  },
};
</script>

<style scoped>
.role-select { width: 100%; }
/* Element sets the input width as min-width on this fixed-position popper. */
.role-select ::v-deep .el-select-dropdown { width: 0; }
.role-option { display: flex; align-items: center; gap: 12px; height: 40px; }
.role-option span, .role-option code { overflow: hidden; text-overflow: ellipsis; }
.role-option code { margin-left: auto; max-width: 50%; font-size: 12px; color: var(--muted); }
.revoke-role { color: var(--danger); border-top: 1px solid var(--line); }
</style>
