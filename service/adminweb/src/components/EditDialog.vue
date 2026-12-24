<template>
  <el-dialog
    :title="title"
    v-model="visible"
    :width="options.width || '480px'"
    :class="options.dialogClass"
    @opened="focusField"
    @closed="restoreFocus"
    :close-on-click-modal="false"
    :before-close="close"
  >
    <div v-if="options.target" class="dialog-summary">
      <code>{{ options.target }}</code>
      <p>{{ options.note }}</p>
    </div>
    <el-form ref="form" v-if="visible" label-position="top" @submit.prevent="submit">
      <el-form-item
        v-for="field in fields"
        :key="field.key"
        :label="field.label"
        :for="'edit-' + field.key"
        :required="field.required"
      >
        <slot v-if="$slots[field.key]" :name="field.key" :field="field"
          :values="values" :disabled="busy || field.disabled" />
        <el-switch
          v-else-if="field.type === 'switch'"
          :disabled="field.disabled || busy"
          :model-value="!!values[field.key]"
          @update:model-value="values[field.key] = $event"
          :id="'edit-' + field.key"
        />
        <el-input
          v-else
          :model-value="String(values[field.key] ?? '')"
          @update:model-value="values[field.key] = $event"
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
<script lang="ts">
import type { RoleOption } from "../types";
import { asError } from "../api";
import { ElMessage } from "element-plus";
import { useTemplateRef, defineComponent } from "vue";
interface Options {
  trigger?: HTMLElement;
  width?: string;
  dialogClass?: string;
  target?: string;
  note?: string;
  danger?: boolean;
  success?: string;
}
interface Field {
  key: string;
  type?: string;
  label?: string;
  value?: string | number | boolean | string[];
  rows?: number;
  placeholder?: string;
  disabled?: boolean;
  required?: boolean;
  hint?: string;
  roles?: RoleOption[];
  current?: string;
  unavailable?: boolean;
}
type Values = Record<string, NonNullable<Field["value"]>>;
// Only the fields supplied to open() are present on submission.
type Submitted<F extends Field> = {
  [K in F as K["key"]]: K extends { type: "switch" } ? boolean
    : K extends { value: string[] } ? string[]
    : K extends { value: number } ? number | string
    : string;
};

export default defineComponent({
  setup: () => ({
    formRef: useTemplateRef<{ $el: HTMLElement }>("form"),
  }),
  data: () => ({
    visible: false,
    title: "",
    options: {} as Options,
    trigger: null as HTMLElement | null,
    fields: [] as Field[],
    values: {} as Values,
    action: null as ((values: Values) => Promise<void>) | null,
    busy: false,
    error: "",
    submitText: "保存",
  }),
  methods: {
    focusField() {
      if (!this.visible || this.formRef?.$el.contains(document.activeElement)) return;
      this.formRef?.$el.querySelector<HTMLElement>("[data-initial-focus], input:not(:disabled), textarea:not(:disabled)")?.focus();
    },
    restoreFocus() {
      if (this.trigger?.isConnected) this.trigger.focus({ preventScroll: true });
    },
    open<const F extends Field>(
      title: string,
      fields: F[],
      action: (values: Submitted<F>) => Promise<void>,
      submitText = "保存",
      options: Options = {},
    ) {
      this.trigger = options.trigger || document.activeElement as HTMLElement | null;
      this.options = options;
      this.title = title;
      this.fields = fields;
      this.values = Object.fromEntries(
        fields.map((f) => [f.key, f.value ?? (f.type === "switch" ? false : "")]),
      );
      this.action = values => action(values as Submitted<F>);
      this.submitText = submitText;
      this.error = "";
      this.visible = true;
    },
    close(done: () => void) {
      if (!this.busy) done();
    },
    async submit() {
      if (this.busy || !this.action) return;
      this.error = "";
      for (const f of this.fields)
        if (f.required && !String(this.values[f.key]).trim()) {
          this.error = `请填写${f.label}`;
          this.formRef?.$el.querySelector<HTMLElement>("#edit-" + f.key)?.focus();
          return;
        }
      this.busy = true;
      try {
        await this.action({ ...this.values });
        this.visible = false;
        ElMessage.success(this.options.success || "操作已完成");
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
  },
});
</script>
