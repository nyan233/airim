<template>
  <div class="storage" v-loading="loading">
    <page-header>
      <el-button :icon="Refresh" :disabled="!!busy" @click="load">重新加载</el-button>
    </page-header>
    <el-alert
      v-if="error"
      :title="error"
      type="error"
      :closable="false"
      show-icon
    />
    <el-card shadow="never">
      <template #header>
        <div class="card-heading storage-heading">
          <h3>新上传的存储位置</h3>
          <span class="subtle">版本 {{ version }}</span>
          <el-tooltip v-if="version" :content="syncDetail" placement="bottom">
            <el-tag :type="syncText === '全部生效' ? 'success' : 'info'">{{
              syncText
            }}</el-tag>
          </el-tooltip>
        </div>
      </template>
      <p class="subtle storage-tip">
        切换只影响新申请的上传。已有文件、续传和下载仍使用原来的存储目标。请保留原目标的云端凭据，停用后会影响旧文件访问。
      </p>
      <div class="routes">
        <section v-for="(label, scope) in scopes" :key="scope">
          <h4>{{ label }}</h4>
          <el-select
            v-model="routes[scope]"
            :aria-label="label"
            placeholder="请选择存储目标"
            :disabled="!!busy"
          >
            <el-option
              v-for="row in all.filter((t) => t.scope === scope)"
              :key="row.id"
              :value="row.id"
              :label="row.id"
            />
          </el-select>
          <div class="subtle selection">{{ summary(routes[scope]) }}</div>
        </section>
      </div>
      <div class="card-heading targets-heading">
        <h3>存储目标</h3>
        <el-button
          type="primary"
          plain
          :icon="Plus"
          :disabled="!!busy"
          @click="edit()"
          >新增目标</el-button
        >
      </div>
      <div class="table-card">
        <table v-if="all.length" class="record-table detail-table targets">
          <thead>
            <tr>
              <th>目标 ID</th><th>业务</th><th>服务商 / 区域</th><th>Bucket</th>
              <th>凭据</th><th>用途</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in all" :key="row.id">
              <td class="record-name"><strong>{{ row.id }}</strong></td>
              <td data-label="业务">{{ scopes[row.scope] }}</td>
              <td data-label="服务商 / 区域">
                <div>{{ providers[row.provider] }} <span class="subtle">{{ row.region }}</span></div>
              </td>
              <td data-label="Bucket"><code>{{ row.bucket }}</code></td>
              <td data-label="凭据">{{ draft[row.id] ? "待保存" : "已配置" }}</td>
              <td class="record-status">
                <el-tag :type="routes[row.scope] === row.id ? 'success' : 'info'">
                  {{ routes[row.scope] === row.id ? "用于新上传" : "保留目标" }}
                </el-tag>
              </td>
              <td class="record-actions">
                <el-button v-if="draft[row.id]" link type="primary" class="danger-text" :disabled="!!busy"
                  @click="discard(row)">移除草稿</el-button>
                <el-button v-else link type="primary" :disabled="!!busy" @click="edit(row)">新建版本</el-button>
              </td>
            </tr>
          </tbody>
        </table>
        <p v-else class="list-empty">请先为 IM 和后台公开资源各添加一个独立的桶</p>
      </div>
      <el-form label-position="top" @submit.prevent="send('save')">
        <el-form-item label="变更原因" for="storage-reason">
          <el-input
            id="storage-reason"
            v-model.trim="reason"
            :disabled="!!busy"
            maxlength="200"
            placeholder="请说明切换原因或关联工单"
          />
        </el-form-item>
        <div class="actions">
          <el-button
            :loading="busy === 'test'"
            :disabled="!!busy || !configured"
            @click="send('test')"
            >测试连接</el-button
          >
          <el-button
            type="primary"
            native-type="submit"
            :loading="busy === 'save'"
            :disabled="!!busy || !configured || !reason"
            >保存配置</el-button
          >
        </div>
      </el-form>
    </el-card>
    <el-card shadow="never">
      <template #header>
        <div><h3><el-icon aria-hidden="true"><UploadFilled /></el-icon> 后台公开文件</h3></div>
      </template>
      <p class="subtle">
        直接上传到后台专用桶。任何获得链接的人都能读取，请勿上传私密文件。
      </p>
      <input
        ref="picker"
        type="file"
        aria-label="选择公开文件"
        :disabled="!!busy"
        @change="upload"
      />
      <el-progress v-if="busy === 'upload'" :percentage="progress" />
      <el-input
        v-if="publicUrl"
        readonly
        aria-label="公开链接"
        :model-value="publicUrl"
        @focus="($event.target as HTMLInputElement).select()"
      />
    </el-card>
    <el-card shadow="never">
      <template #header>
        <div><h3><el-icon aria-hidden="true"><DocumentChecked /></el-icon> IM 文件审计</h3></div>
      </template>
      <p class="subtle">
        每次读取都会登记操作者、文件 ID
        和访问原因。端到端加密文件仅可查看密文属性。
      </p>
      <el-form label-position="top" @submit.prevent="inspect">
        <el-form-item label="文件 ID" for="audit-id"
          ><el-input
            id="audit-id"
            v-model.trim="fileId"
            :disabled="!!busy"
            @input="inspected = null"
        /></el-form-item>
        <el-form-item label="访问原因" for="audit-reason"
          ><el-input
            id="audit-reason"
            v-model.trim="accessReason"
            maxlength="200"
            :disabled="!!busy"
        /></el-form-item>
        <el-button
          native-type="submit"
          :loading="busy === 'inspect'"
          :disabled="!!busy || !fileId || !accessReason"
          >授权查看</el-button
        >
      </el-form>
      <div v-if="inspected" class="selection">
        <p>
          {{ inspected.filename || inspected.file_id }} ·
          {{ inspected.file_content_type }} · {{ inspected.file_size }} 字节
        </p>
        <p>SHA-256　{{ inspected.file_sha256 }}</p>
        <el-button
          v-if="inspected.decrypt_key"
          :loading="busy === 'download'"
          :disabled="!!busy"
          @click="download"
          >下载并校验</el-button
        >
      </div>
    </el-card>
    <el-dialog
      v-model="open"
      title="新增存储目标"
      width="560px"
      :close-on-click-modal="false"
      @closed="form = {} as TargetForm"
    >
      <el-form label-position="top" @submit.prevent="add">
        <el-form-item label="业务">
          <el-radio-group v-model="form.scope"
            ><el-radio
              v-for="(label, scope) in scopes"
              :key="scope"
              :value="scope"
              >{{ label }}</el-radio
            ></el-radio-group
          >
        </el-form-item>
        <el-form-item label="服务商">
          <el-select v-model="form.provider" @change="changeProvider">
            <el-option
              v-for="(name, id) in providers"
              :key="id"
              :label="name"
              :value="id"
            />
          </el-select>
        </el-form-item>
        <el-form-item
          v-for="field in fields"
          :key="field.key"
          :label="field.label"
          :for="'target-' + field.key"
        >
          <el-input
            :id="'target-' + field.key"
            v-model.trim="form[field.key]"
            :type="field.secret ? 'password' : 'text'"
            autocomplete="new-password"
          />
        </el-form-item>
        <el-alert v-if="issue" :title="issue" type="error" :closable="false" />
        <div class="actions">
          <el-button @click="open = false">取消</el-button>
          <el-button native-type="submit" type="primary">加入草稿</el-button>
        </div>
      </el-form>
    </el-dialog>
  </div>
</template>

<script lang="ts">
import type { StorageResponse } from "../types";
import { DocumentChecked, Plus, Refresh, UploadFilled } from "@element-plus/icons-vue";
import { ElMessage } from "element-plus";
import { ElMessageBox } from "element-plus";
import { useTemplateRef, defineComponent } from "vue";
import { api, asError } from "../api";
type Scope = "im" | "admin";
type Provider = "seaweedfs" | "cos" | "oss" | "s3";
interface Target {
  scope: Scope;
  provider: Provider;
  bucket: string;
  region: string;
  endpoint?: string;
  access_key?: string;
  secret_key?: string;
}
interface TargetForm extends Target { id: string }
interface TargetField { key: keyof TargetForm; label: string; secret?: boolean }
interface Asset {
  file_id: string;
  filename: string;
  file_content_type: string;
  file_size: number;
  file_url: string;
  file_sha256: string;
  expires_at: number;
  decrypt_key: string;
  encryption: { version: number; plaintext_chunk_size: number; context_id: string; nonce_prefix: string };
}
interface UploadGrant {
  upload_id: string;
  parts: { number: number; size: number; uploaded: boolean; etag: string; upload_url: string }[];
}

function objectUrl(raw: string) {
  const url = new URL(raw);
  const origin = document.querySelector<HTMLMetaElement>('meta[name="airim-objects"]')?.content ||
    location.origin.replace("https://admin.", "https://objects.");
  const local = (host: string) => ["localhost", "127.0.0.1", "[::1]"].includes(host);
  const dev = location.protocol === "http:" && url.protocol === "http:" &&
    local(location.hostname) && local(url.hostname);
  if (url.origin !== origin || url.username || url.password || url.hash ||
      (!dev && url.protocol !== "https:") || !url.searchParams.get("X-Amz-Signature"))
    throw new Error("对象服务地址无效");
  return raw;
}

async function uploadPublicFile(file: File, progress: (value: number) => void): Promise<string> {
  const request = {
    action: "apply",
    request_id: Array.from(
      crypto.getRandomValues(new Uint8Array(16)),
      (b) => b.toString(16).padStart(2, "0")
    ).join(""),
    size: file.size,
    media_type: file.type || "application/octet-stream",
  };
  // Reapplying the same request asks storage which PUTs reached S3, even
  // when a browser lost the response. Only retry a failed transfer once.
  for (let attempt = 0; attempt < 2; attempt++) {
    const grant: UploadGrant = JSON.parse((await api("ManageStorage", request)).json);
    const etags = [];
    let start = 0;
    for (const part of grant.parts || []) {
      if (part.number !== etags.length + 1 || !(part.size > 0) || start + part.size > file.size)
        throw new Error("上传分片信息无效");
      let etag: string | null = part.etag;
      if (!part.uploaded) {
        const response = await fetch(objectUrl(part.upload_url), {
          method: "PUT",
          body: file.slice(start, start + part.size),
          credentials: "omit",
          redirect: "error",
        }).catch(() => null);
        if (!response || response.status === 403 || response.status >= 500) break;
        if (!response.ok) throw new Error("对象服务拒绝上传");
        etag = response.headers.get("ETag");
      }
      if (!etag) throw new Error("对象服务未返回分片 ETag");
      etags.push(etag);
      start += part.size;
      progress(Math.floor((100 * start) / file.size));
    }
    if (start !== file.size) continue;
    const result = await api("ManageStorage", {
      action: "confirm",
      upload_id: grant.upload_id,
      etags,
    });
    const out = JSON.parse(result.json);
    if (!out.file_url) throw new Error("文件仍在确认中");
    return out.file_url;
  }
  throw new Error("上传中断，请重新选择文件");
}

export default defineComponent({
  components: { DocumentChecked, UploadFilled },
  setup: () => ({
    Plus, Refresh,
    pickerRef: useTemplateRef<HTMLInputElement>("picker"),
  }),
  data: () => ({
    scopes: { im: "IM 文件", admin: "后台公开资源" },
    providers: {
      seaweedfs: "SeaweedFS",
      cos: "腾讯云 COS",
      oss: "阿里云 OSS",
      s3: "Amazon S3",
    },
    version: 0,
    versions: {} as Record<string, number>,
    syncTimer: undefined as number | undefined,
    syncEpoch: 0,
    loaded: false,
    targets: {} as Record<string, Target>,
    draft: {} as Record<string, Target>,
    routes: { im: "", admin: "" },
    error: "",
    issue: "",
    loading: false,
    busy: "",
    open: false,
    form: {} as TargetForm,
    fileId: "",
    accessReason: "",
    inspected: null as Asset | null,
    reason: "",
    progress: 0,
    publicUrl: "",
  }),
  computed: {
    syncText() {
      const versions = Object.values(this.versions);
      if (!versions.length || versions.some((n) => n < 0))
        return "副本状态未知";
      if (versions.some((n) => n > this.version))
        return "已有新版本，请重新加载";
      return versions.every((n) => n === this.version) ? "全部生效" : "同步中";
    },
    syncDetail() {
      return (
        Object.entries(this.versions)
          .map(
            ([node, version]) =>
              node + " · " + (version < 0 ? "不可达" : "v" + version)
          )
          .join("，") || "未取得副本状态"
      );
    },
    all() {
      const targets = { ...this.targets, ...this.draft };
      return Object.keys(targets).map((id) => {
        const { scope, bucket, region, provider, endpoint } = targets[id];
        return { id, scope, bucket, region, provider, endpoint };
      });
    },
    fields(): TargetField[] {
      const cos = this.form.provider === "cos";
      const list: TargetField[] = [
        { key: "id", label: "目标 ID" },
        { key: "region", label: "区域" },
        { key: "bucket", label: "Bucket" },
      ];
      if (this.form.provider === "seaweedfs")
        list.push({ key: "endpoint", label: "S3 端点" });
      return [
        ...list,
        {
          key: "access_key",
          label: cos ? "SecretId" : "Access Key ID",
          secret: true,
        },
        {
          key: "secret_key",
          label: cos ? "SecretKey" : "Secret Access Key",
          secret: true,
        },
      ];
    },
    configured() {
      return this.loaded && Boolean(this.routes.im && this.routes.admin);
    },
  },
  created() {
    this.load();
  },
  beforeUnmount() {
    this.syncEpoch++;
    clearTimeout(this.syncTimer);
  },
  methods: {
    async checkVersions(epoch: number, remaining = 6) {
      if (!this.version || epoch !== this.syncEpoch) return;
      try {
        const r = await api("ManageStorage", { action: "versions" });
        if (epoch !== this.syncEpoch) return;
        const versions = JSON.parse(r.json);
        if (versions && Object.values(versions).every(Number.isInteger))
          this.versions = versions;
      } catch {
        if (epoch === this.syncEpoch) this.versions = {};
      }
      if (
        epoch === this.syncEpoch &&
        remaining > 0 &&
        this.syncText === "同步中"
      )
        this.syncTimer = window.setTimeout(
          () => this.checkVersions(epoch, remaining - 1),
          2000
        );
    },
    summary(id: string) {
      const t = this.targets[id] || this.draft[id];
      return t
        ? [this.providers[t.provider], t.region, t.bucket].join(" · ")
        : "尚未选择";
    },
    apply(result: StorageResponse) {
      const config = JSON.parse(result.json);
      this.version = result.version || 0;
      this.loaded = true;
      this.versions = {};
      clearTimeout(this.syncTimer);
      this.checkVersions(++this.syncEpoch);
      this.routes = config.routes || { im: "", admin: "" };
      this.targets = config.targets || {};
      this.draft = {};
      this.reason = "";
    },
    async load() {
      if (this.busy) return;
      if (Object.keys(this.draft).length || this.reason) {
        try {
          await ElMessageBox.confirm(
            "重新加载将丢弃本页未保存的修改。",
            "重新加载配置"
          );
        } catch {
          return;
        }
      }
      this.loading = true;
      this.loaded = false;
      this.error = "";
      try {
        this.apply(await api("ManageStorage", { action: "get" }));
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.loading = false;
      }
    },
    edit(t?: Target) {
      this.form = {
        scope: t?.scope || (this.routes.im ? "admin" : "im"),
        provider: t?.provider || "seaweedfs",
        id: "",
        bucket: t?.bucket || "",
        region: t?.region || "us-east-1",
        endpoint: t?.endpoint || "http://seaweedfs:8333",
        access_key: "",
        secret_key: "",
      };
      this.issue = "";
      this.open = true;
    },
    changeProvider(provider: Provider) {
      this.form.endpoint =
        provider === "seaweedfs" ? "http://seaweedfs:8333" : "";
      this.form.region =
        { cos: "ap-guangzhou", oss: "cn-hangzhou", seaweedfs: "us-east-1", s3: "us-east-1" }[provider];
      this.form.access_key = this.form.secret_key = "";
    },
    add() {
      const { id, ...target } = this.form;
      if (this.fields.some((f) => !this.form[f.key])) {
        this.issue = "请填写所有字段";
        return;
      }
      if (
        !/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/.test(id) ||
        this.targets[id] ||
        this.draft[id]
      ) {
        this.issue =
          "请输入未使用的目标 ID，使用 3 至 63 位小写字母、数字或中划线";
        return;
      }
      if (
        this.all.some(
          (t) =>
            t.bucket === target.bucket &&
            t.provider === target.provider &&
            t.scope !== target.scope
        )
      ) {
        this.issue = "IM 和后台公开资源必须使用不同的桶";
        return;
      }
      if (target.provider !== "seaweedfs") delete target.endpoint;
      this.draft[id] = target;
      this.routes[target.scope] = id;
      this.open = false;
    },
    discard(row: TargetForm) {
      if (this.routes[row.scope] === row.id) this.routes[row.scope] = "";
      delete this.draft[row.id];
    },
    async send(action: "save" | "test") {
      if (this.busy || !this.configured || (action === "save" && !this.reason))
        return;
      this.busy = action;
      this.error = "";
      try {
        const result = await api("ManageStorage", {
          action,
          version: this.version,
          reason: this.reason,
          json: JSON.stringify({ routes: this.routes, targets: this.draft }),
        });
        if (action === "save") {
          this.apply(result);
          ElMessage.success("配置已保存，请查看副本同步状态");
        } else ElMessage.success("连接测试通过");
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = "";
      }
    },
    async inspect() {
      if (this.busy || !this.fileId || !this.accessReason) return;
      this.busy = "inspect";
      this.error = "";
      this.inspected = null;
      try {
        const response = await api("ManageStorage", {
          action: "inspect",
          file_id: this.fileId,
          reason: this.accessReason,
        });
        this.inspected = JSON.parse(response.json).asset;
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = "";
      }
    },
    async download() {
      let file = this.inspected;
      if (this.busy || !file?.decrypt_key) return;
      this.busy = "download";
      this.error = "";
      try {
        if (!crypto.subtle) throw new Error("请使用 HTTPS 打开管理后台");
        if (Number(file.expires_at) <= Date.now() / 1000) {
          const response = await api("ManageStorage", {
            action: "inspect",
            file_id: file.file_id,
            reason: this.accessReason,
          });
          file = JSON.parse(response.json).asset as Asset;
        }
        const raw = (value: string) =>
          Uint8Array.from(atob(value), (c) => c.charCodeAt(0));
        const enc = file.encryption;
        const size = Number(file.file_size);
        const block = Number(enc.plaintext_chunk_size);
        if (
          enc.version !== 1 ||
          block !== 196592 ||
          size <= 0 ||
          size > 100 * 1024 * 1024
        )
          throw new Error("不支持的文件格式");
        const response = await fetch(objectUrl(file.file_url), {
          credentials: "omit",
          redirect: "error",
          cache: "no-store",
        });
        if (!response.ok) throw new Error("文件下载失败");
        const bytes = new Uint8Array(await response.arrayBuffer());
        if (bytes.length !== size + Math.ceil(size / block) * 16)
          throw new Error("文件长度不符");
        const key = await crypto.subtle.importKey(
          "raw",
          raw(file.decrypt_key),
          "AES-GCM",
          false,
          ["decrypt"]
        );
        const domain = new TextEncoder().encode("airim-media-aesgcm-v1\0");
        const aad = new Uint8Array(domain.length + 28);
        aad.set(domain);
        aad.set(raw(enc.context_id), domain.length);
        const fields = new DataView(aad.buffer);
        fields.setBigUint64(domain.length + 16, BigInt(size));
        const nonce = new Uint8Array(12);
        nonce.set(raw(enc.nonce_prefix));
        const plain = new Uint8Array(size);
        for (
          let i = 0, start = 0;
          start < bytes.length;
          i++, start += block + 16
        ) {
          new DataView(nonce.buffer).setUint32(8, i);
          fields.setUint32(domain.length + 24, i);
          const b = await crypto.subtle.decrypt(
            { name: "AES-GCM", iv: nonce, additionalData: aad },
            key,
            bytes.subarray(start, start + block + 16)
          );
          plain.set(new Uint8Array(b), i * block);
        }
        const digest = Array.from(
          new Uint8Array(await crypto.subtle.digest("SHA-256", plain)),
          (b) => b.toString(16).padStart(2, "0")
        ).join("");
        if (digest !== file.file_sha256) throw new Error("文件摘要不匹配");
        const link = document.createElement("a");
        link.href = URL.createObjectURL(
          new Blob([plain], { type: "application/octet-stream" })
        );
        link.download = file.filename || file.file_id;
        link.click();
        setTimeout(() => URL.revokeObjectURL(link.href), 1000);
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message || "文件校验失败";
      } finally {
        this.inspected = null;
        this.busy = "";
      }
    },
    async upload(event: Event) {
      const file = (event.target as HTMLInputElement).files?.[0];
      if (!file || this.busy) return;
      this.publicUrl = this.error = "";
      this.busy = "upload";
      this.progress = 0;
      try {
        if (!file.size || file.size > 100 * 1024 * 1024)
          throw new Error("文件大小须在 1 字节到 100 MiB 之间");
        this.publicUrl = await uploadPublicFile(file, (value) => {
          this.progress = value;
        });
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = "";
        if (this.pickerRef) this.pickerRef.value = "";
      }
    },
  },
});
</script>
<style scoped>
.storage {
  display: grid;
  gap: 16px;
  min-width: 0;
  grid-template-columns: minmax(0, 1fr);
}
.storage .page-heading { margin-bottom: -16px; }
.storage-heading { justify-content: flex-start; }
.storage-heading h3 { margin-right: auto; }
.storage h3 i { color: var(--accent); margin-right: 5px; }
.storage-tip { line-height: 1.8; }
.targets-heading { margin-bottom: 12px; }
.routes section {
  min-width: 0;
  background: var(--canvas);
  border: 1px solid var(--fine);
  border-radius: 10px;
  padding: 16px;
}
.storage input[type="file"] { display: block; margin-top: 16px; color: var(--secondary); }
.storage input::file-selector-button {
  border: 1px solid var(--line);
  color: var(--accent-text);
  background: var(--accent-soft);
  border-radius: 8px;
  padding: 9px 14px;
  margin-right: 12px;
  cursor: pointer;
}
.storage h3,
.storage h4 {
  margin: 0;
}
.storage .el-select {
  width: 100%;
}
.routes {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(min(270px, 100%), 1fr));
  gap: 20px;
  margin: 20px 0 28px;
}
.routes h4 {
  margin-bottom: 10px;
}
.selection {
  margin-top: 10px;
  overflow-wrap: anywhere;
}
.actions {
  display: flex;
  justify-content: flex-end;
  margin-top: 16px;
}
.storage .el-form {
  margin-top: 16px;
}
.storage input[type="file"] {
  display: block;
  color: var(--secondary);
  max-width: 100%;
  margin: 16px 0;
}
.storage :deep(.el-dialog) {
  max-width: calc(100vw - 36px);
}
</style>
