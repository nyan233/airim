<template>
  <el-dialog
    :model-value="true"
    :title="title"
    width="640px"
    top="5vh"
    :close-on-click-modal="false"
    :show-close="!busy"
    :close-on-press-escape="!busy"
    @close="$emit('close')"
  >
    <el-form ref="form"
      label-position="top"
      class="cron-form"
      :disabled="busy"
      @submit.prevent
    >
      <template v-if="editing">
        <div class="cron-pair">
          <el-form-item label="任务标识" for="job-key" required>
            <el-input
              id="job-key"
              v-model.trim="draft.job_key"
              :disabled="!!job"
              maxlength="128"
              placeholder="例如 daily-check"
            />
          </el-form-item>
          <el-form-item label="任务类型" required>
            <el-select
              v-model="draft.job_type"
              aria-label="选择任务类型"
              @change="typeChanged"
            >
              <el-option
                v-for="t in types"
                :key="t.job_type"
                :value="t.job_type"
                :label="t.job_type"
              />
            </el-select>
          </el-form-item>
        </div>
        <div class="cron-pair">
          <el-form-item label="Cron 表达式" for="job-expr" required>
            <el-input
              id="job-expr"
              v-model.trim="draft.cron_expr"
              placeholder="分 时 日 月 星期"
            />
            <div class="subtle">分 · 时 · 日 · 月 · 星期</div>
          </el-form-item>
          <el-form-item label="时区" for="job-zone" required>
            <el-input
              id="job-zone"
              v-model.trim="draft.time_zone"
              placeholder="Asia/Shanghai"
            />
          </el-form-item>
        </div>
        <section class="cron-preview">
          <strong>接下来 5 次计划时间</strong>
          <span v-if="previewError" role="alert" class="problem">{{
            previewError
          }}</span>
          <span v-else-if="!times.length">正在计算…</span>
          <div v-else class="times">
            <time v-for="t in times" :key="t">{{
              localTime(t, draft.time_zone)
            }}</time>
          </div>
        </section>
        <div class="cron-pair">
          <el-form-item label="执行器数量">
            <el-input-number
              v-model="draft.executor_count"
              aria-label="执行器数量"
              :min="1"
              :max="type.max_executors || 1"
              :precision="0"
              controls-position="right"
            />
          </el-form-item>
          <el-form-item label="超时（秒）">
            <el-input-number
              v-model="draft.timeout_seconds"
              aria-label="执行超时"
              :min="1"
              :max="3600"
              :precision="0"
              controls-position="right"
            />
          </el-form-item>
        </div>
        <el-form-item>
          <el-switch
            v-model="draft.enabled"
            active-text="启用自动调度"
            inactive-text="暂停"
          />
        </el-form-item>
      </template>
      <template v-else>
        <strong>{{ draft.job_key }}</strong>
        <p class="subtle">
          {{ draft.job_type }} · {{ draft.executor_count }} 个执行器 · 超时
          {{ draft.timeout_seconds }} 秒
        </p>
        <p>
          <code>{{ draft.cron_expr }}</code> · {{ draft.time_zone }} · 版本
          {{ draft.version }}
        </p>
        <el-alert
          v-if="mode === 'archive'"
          type="warning"
          title="归档后将停止调度，无法再次启用，历史记录仍可查询。"
          :closable="false"
        />
        <el-alert
          v-if="mode === 'run'"
          type="info"
          :closable="false"
          :title="
            draft.enabled
              ? '仅运行一次，默认参数和下次计划时间保持不变。'
              : '任务已暂停。本次运行结束后仍保持暂停。'
          "
        />
      </template>

      <el-form-item
        v-if="mode !== 'archive'"
        :label="
          mode === 'run' ? '本次执行参数（JSON）' : '默认执行参数（JSON）'
        "
        for="job-params"
      >
        <el-input
          id="job-params"
          v-model.trim="draft.params"
          type="textarea"
          :readonly="mode === 'view' || uncertain"
          :rows="3"
          maxlength="4096"
        />
        <div class="subtle">
          {{
            type.description ? type.description + "。" : ""
          }}参数会保存在执行记录里，请勿填写凭据。
        </div>
      </el-form-item>
      <el-form-item
        v-if="mode !== 'view'"
        required
        label="操作原因"
        for="job-reason"
      >
        <el-input
          id="job-reason"
          v-model.trim="reason"
          :readonly="uncertain"
          placeholder="填写原因以便审计"
          maxlength="512"
        />
      </el-form-item>
      <el-alert
        v-if="error"
        type="error"
        :closable="false"
        show-icon
        :title="error"
      />
    </el-form>
    <template #footer>
      <el-button :disabled="busy" @click="$emit('close')">{{
        mode === "view" ? "关闭" : "取消"
      }}</el-button>
      <el-button
        v-if="mode !== 'view'"
        :loading="busy"
        :disabled="editing && !times.length"
        :type="mode === 'archive' ? 'danger' : 'primary'"
        @click="submit"
        >{{ button }}</el-button
      >
    </template>
  </el-dialog>
</template>

<script lang="ts">
import type { EditorMode } from "../cronjobs";
import type { Job, JobType } from "../types";
import { asError } from "../api";
import { ElMessage } from "element-plus";
import { type PropType, useTemplateRef, defineComponent } from "vue";
import { manage, localTime, operationID } from "../cronjobs";
export default defineComponent({
  emits: ["close", "saved"],
  setup: () => ({
    formRef: useTemplateRef<{ $el: HTMLElement }>("form"),
  }),
  props: {
    mode: { type: String as PropType<EditorMode>, required: true },
    job: Object as PropType<Job>,
    types: { type: Array as PropType<JobType[]>, required: true },
  },
  data() {
    const t = this.types[0];
    return {
      draft: this.job
        ? { ...this.job, enabled: !!this.job.enabled }
        : {
            job_key: "",
            job_type: t?.job_type || "",
            version: 0,
            cron_expr: "0 0 * * *",
            time_zone: "UTC",
            executor_count: 1,
            timeout_seconds: 60,
            params: t?.example_params || "{}",
            enabled: false,
          },
      reason: "",
      busy: false,
      error: "",
      times: [] as number[],
      timer: undefined as number | undefined,
      previewError: "",
      generation: 0,
      uncertain: false,
      op: operationID(),
    };
  },
  computed: {
    editing() {
      return this.mode === "create" || this.mode === "edit";
    },
    type(): Partial<JobType> {
      return this.types.find((t) => t.job_type === this.draft.job_type) || {};
    },
    title() {
      return {
        create: "新建任务",
        edit: "编辑任务",
        run: "运行一次",
        view: "任务详情",
        archive: "归档任务",
      }[this.mode];
    },
    button() {
      if (this.mode === "view") return "";
      if (this.uncertain) return "核对并重试";
      return {
        create: "创建任务",
        edit: "保存修改",
        run: "确认运行",
        archive: "确认归档",
      }[this.mode];
    },
  },
  watch: {
    "draft.cron_expr": "preview",
    "draft.time_zone": "preview",
  },
  mounted() {
    if (this.editing) this.preview();
  },
  beforeUnmount() {
    clearTimeout(this.timer);
    this.generation++;
  },
  methods: {
    localTime,
    typeChanged() {
      this.draft.params = this.type.example_params || "{}";
      this.draft.executor_count = 1;
    },
    preview() {
      const seq = ++this.generation;
      clearTimeout(this.timer);
      this.times = [];
      this.previewError = "";
      const { cron_expr, time_zone } = this.draft;
      this.timer = window.setTimeout(async () => {
        try {
          const data = await manage("preview", {
            job: { cron_expr, time_zone },
          });
          if (seq === this.generation) this.times = data.result.preview_ms;
        } catch (cause) {
          const e = asError(cause);
          if (seq === this.generation) this.previewError = e.message;
        }
      }, 250);
    },
    async submit() {
      if (this.busy) return;
      this.error = "";
      if (!this.reason) {
        this.error = "请填写操作原因";
        return;
      }
      if (!this.draft.job_key) {
        this.error = "请填写任务标识";
        return;
      }
      if (
        this.editing &&
        (!this.draft.executor_count || !this.draft.timeout_seconds)
      ) {
        this.error = "请填写执行器数量和超时时间";
        return;
      }
      if (this.mode !== "archive") {
        try {
          const params = JSON.parse(this.draft.params);
          if (!params || typeof params !== "object" || Array.isArray(params))
            throw new Error();
        } catch {
          this.error = "请输入有效的 JSON 对象";
          return;
        }
      }
      this.busy = true;
      const meta = {
        reason: this.reason,
        expected_version: this.job?.version || 0,
      };
      try {
        if (this.mode === "run") {
          const operation_id = this.op;
          let run;
          if (this.uncertain) {
            try {
              run = (await manage("detail", { operation_id })).result.run;
            } catch (cause) {
              const e = asError(cause);
              if (e.source !== "cronjob" || e.code !== 10001) throw e;
            }
          }
          if (!run)
            run = (
              await manage("run", {
                ...meta,
                operation_id,
                job_key: this.draft.job_key,
                params: this.draft.params,
              })
            ).result.run;
          ElMessage.success("已受理，可在执行记录中查看结果");
          this.$emit("saved", run);
        } else {
          const job = { ...this.draft, archived: this.mode === "archive" };
          await manage("save", { ...meta, job });
          ElMessage.success(job.archived ? "已归档" : "任务已保存");
          this.$emit("saved");
        }
      } catch (cause) {
        const e = asError(cause);
        this.uncertain =
          this.mode === "run" &&
          (!e.source || e.code === -1 || (e.httpStatus ?? 0) >= 500);
        this.error = this.uncertain
          ? "运行结果暂未确认。请核对原操作，重试将沿用相同操作号。"
          : e.message;
      } finally {
        this.busy = false;
        if (this.error)
          this.$nextTick(() =>
            this.formRef?.$el
              .querySelector(".el-alert--error")
              ?.scrollIntoView({ block: "nearest" }),
          );
      }
    },
  },
});
</script>
<style scoped>
.cron-form .el-form-item {
  margin-bottom: 15px;
}
.cron-form .el-select,
.cron-form .el-input-number {
  width: 100%;
}
.cron-pair,
.times {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0 16px;
}
.cron-form .subtle {
  margin: 6px 0;
  line-height: 1.6;
  font-size: 12px;
}
.cron-preview {
  padding: 14px 16px;
  background: var(--canvas);
  border-radius: 8px;
  font-size: 13px;
  margin-bottom: 16px;
}
.cron-preview strong {
  display: block;
  margin-bottom: 8px;
}
.cron-preview .problem {
  color: var(--danger);
}
.times {
  gap: 6px;
  font-variant-numeric: tabular-nums;
}
@media (max-width: 600px) {
  .cron-pair,
  .times {
    grid-template-columns: minmax(0, 1fr);
  }
}
</style>
