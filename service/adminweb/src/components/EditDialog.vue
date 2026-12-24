<template>
  <el-dialog
    :title="title"
    :visible.sync="visible"
    :width="options.width || '480px'"
    :custom-class="options.dialogClass"
    @opened="focusField"
    @closed="restoreFocus"
    :close-on-click-modal="false"
    :before-close="close"
  >
    <div v-if="options.target" class="dialog-summary">
      <code>{{ options.target }}</code>
      <p>{{ options.note }}</p>
    </div>
    <el-form v-if="visible" label-position="top" @submit.native.prevent="submit">
      <el-form-item
        v-for="field in fields"
        :key="field.key"
        :label="field.label"
        :for="'edit-' + field.key"
        :required="field.required"
      >
        <slot v-if="$scopedSlots[field.key]" :name="field.key" :field="field"
          :values="values" :disabled="busy || field.disabled" />
        <el-switch
          v-else-if="field.type === 'switch'"
          :disabled="field.disabled || busy"
          v-model="values[field.key]"
          :id="'edit-' + field.key"
        />
        <el-input
          v-else
          v-model="values[field.key]"
          :id="'edit-' + field.key"
          :type="field.type || 'text'"
          :rows="field.rows || 4"
          :disabled="field.disabled || busy"
          :required="field.required"
          :placeholder="field.placeholder"
          :show-password="field.type === 'password'"
          :autocomplete="field.type === 'password' ? 'new-password' : 'off'"
        />
        <span v-if="field.hint" class="hint">{{ field.hint }}</span>
      </el-form-item>
      <el-alert v-if="error" :title="error" type="error" :closable="false" />
      <div class="dialog-actions">
        <el-button :disabled="busy" @click="visible = false">取消</el-button>
        <el-button native-type="submit" :type="options.danger ? 'danger' : 'primary'" :loading="busy">
          {{ submitText }}
        </el-button>
      </div>
    </el-form>
  </el-dialog>
</template>
<script>
export default {
  data: () => ({
    visible: false,
    title: "",
    options: {},
    fields: [],
    values: {},
    action: null,
    busy: false,
    error: "",
    submitText: "保存",
  }),
  methods: {
    focusField() {
      if (!this.visible || this.$el.contains(document.activeElement)) return;
      this.$el.querySelector("[data-initial-focus], input:not(:disabled), textarea:not(:disabled)")?.focus();
    },
    restoreFocus() {
      if (this.trigger?.isConnected) this.trigger.focus({ preventScroll: true });
    },
    open(title, fields, action, submitText = "保存", options = {}) {
      this.trigger = options.trigger || document.activeElement;
      this.options = options;
      this.title = title;
      this.fields = fields;
      this.values = Object.fromEntries(
        fields.map((f) => [f.key, f.value ?? (f.type === "switch" ? false : "")]),
      );
      this.action = action;
      this.submitText = submitText;
      this.error = "";
      this.visible = true;
    },
    close(done) {
      if (!this.busy) done();
    },
    async submit() {
      if (this.busy) return;
      this.error = "";
      for (const f of this.fields)
        if (f.required && !String(this.values[f.key]).trim()) {
          this.error = `请填写${f.label}`;
          this.$el.querySelector("#edit-" + f.key)?.focus();
          return;
        }
      this.busy = true;
      try {
        await this.action({ ...this.values });
        this.visible = false;
        this.$message.success(this.options.success || "操作已完成");
      } catch (e) {
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
  },
};
</script>
