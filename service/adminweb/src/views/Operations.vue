<template>
  <div class="operations" :class="{ 'service-browser': page === 'services' }">
    <template v-if="page === 'services'">
      <data-table title="服务登记" :load="loadServices" :paginated="false">
        <template #records="{ rows }">
          <table class="record-table registry">
            <thead>
              <tr><th>服务名称</th><th>端口</th><th>操作</th></tr>
            </thead>
            <tbody>
              <tr v-for="row in rows" :key="row.name" :class="{ selected: row.name === selected }">
                <td class="record-name"><strong>{{ row.name }}</strong></td>
                <td class="record-meta">
                  <span v-for="port in row.ports" :key="port.kind" class="port">
                    {{ port.kind }} <code>{{ port.port }}</code>
                  </span>
                </td>
                <td class="record-actions">
                  <el-button link type="primary" @click="discover(row.name)">发现节点 <el-icon aria-hidden="true"><Right /></el-icon></el-button>
                </td>
              </tr>
            </tbody>
          </table>
        </template>
      </data-table>
      <section ref="nodes" class="node-panel">
        <div class="card-heading">
          <h3>节点详情 <span v-if="selected" class="subtle">{{ selected }}</span></h3>
        </div>
        <div v-loading="busy" class="table-card" :aria-busy="busy">
          <el-alert v-if="error" :title="error" type="error" :closable="false" />
          <table v-else-if="nodes.length" class="record-table node-table">
            <thead>
              <tr><th>节点 ID</th><th>地址</th><th>操作</th></tr>
            </thead>
            <tbody>
              <tr v-for="node in nodes" :key="node.node_id">
                <td class="record-name"><strong>{{ node.node_id }}</strong></td>
                <td class="record-meta"><code>{{ node.address }}</code></td>
                <td class="record-actions">
                  <el-button link type="primary" @click="metrics(node)">运行指标</el-button>
                  <monitor-link v-if="monitoring" board="rpc" :service="selected" :instance="node.node_id">历史监控</monitor-link>
                </td>
              </tr>
            </tbody>
          </table>
          <p v-else class="list-empty" role="status">
            {{ busy ? "正在查找节点…" : selected ? "该服务没有注册节点" : "选择服务以查看节点" }}
          </p>
        </div>
      </section>
    </template>

    <template v-else-if="page === 'queues'">
      <data-table title="MQ 主题" :load="loadTopics" first="">
        <template #records="{ rows }">
          <table class="record-table topics">
            <thead>
              <tr><th>主题</th><th>分区数</th><th>投递模式</th><th>发布状态</th><th>操作</th></tr>
            </thead>
            <tbody>
              <tr v-for="row in rows" :key="row.name" :class="{ selected: row.name === selected }">
                <td class="record-name"><strong>{{ row.name }}</strong></td>
                <td class="record-meta">{{ row.partitions }}<span class="narrow-only"> 个分区</span></td>
                <td class="mode">{{ { 1: "有序", 2: "并发" }[Number(row.mode)] || "—" }}</td>
                <td class="record-status">
                  <el-tag :type="row.publish_paused ? 'warning' : 'success'" size="small">
                    {{ row.publish_paused ? "已暂停" : "正常" }}
                  </el-tag>
                </td>
                <td class="record-actions">
                  <el-button link type="primary" @click="stats(row.name)">分区统计</el-button>
                </td>
              </tr>
            </tbody>
          </table>
        </template>
      </data-table>

      <el-card ref="stats" shadow="never" class="partition-card" :aria-busy="busy">
        <template #header>
          <div class="card-heading">
            <h3>分区统计 <span class="subtle">{{ selected }}</span></h3>
            <span v-if="selected && !busy && !error" class="subtle">存储 {{ storedBytes }} 字节</span>
          </div>
        </template>
        <el-alert v-if="error" :title="error" type="error" :closable="false" />
        <table v-else-if="partitions.length" class="partitions">
          <thead>
            <tr><th v-for="[key, label] in partitionColumns" :key="key">{{ label }}</th></tr>
          </thead>
          <tbody>
            <tr v-for="row in partitions" :key="row.partition">
              <td v-for="[key] in partitionColumns" :key="key">{{ row[key] || 0 }}</td>
            </tr>
          </tbody>
        </table>
        <p v-else class="list-empty" role="status">
          {{ busy ? "正在读取分区统计…" : selected ? "暂无分区数据" : "选择主题以查看分区统计" }}
        </p>
      </el-card>

      <data-table ref="devices" title="MQTT 设备" :load="loadDevices" first="" :filtered="!!deviceUser">
        <template #tools>
          <form class="device-search" @submit.prevent="searchDevices">
            <el-input v-model="userID" placeholder="输入用户 ID" aria-label="IM 用户 ID" inputmode="numeric" clearable />
            <el-button type="primary" native-type="submit" :icon="Search" aria-label="查询设备">查询设备</el-button>
          </form>
        </template>
        <template #records="{ rows }">
          <table class="record-table detail-table">
            <thead>
              <tr><th>设备 ID</th><th>连接状态</th><th>设备状态</th><th>节点</th></tr>
            </thead>
            <tbody>
              <tr v-for="row in rows" :key="row.device_id">
                <td class="record-name"><code>{{ row.device_id }}</code></td>
                <td class="record-status">
                  <el-tag :type="row.online ? 'success' : 'info'">{{ row.online ? "在线" : "离线" }}</el-tag>
                </td>
                <td data-label="设备状态">{{ { 1: "有效", 2: "已吊销", 3: "已注销" }[Number(row.status)] || "—" }}</td>
                <td data-label="节点">{{ row.node_id || "—" }}</td>
              </tr>
            </tbody>
          </table>
        </template>
      </data-table>
    </template>

    <template v-else-if="page === 'config'">
      <el-card shadow="never" class="filter-card">
        <el-form inline @submit.prevent="readConfig">
          <el-form-item label="服务名" for="config-service">
            <el-input id="config-service" v-model.trim="service" placeholder="例如 user" required />
          </el-form-item>
          <el-form-item label="配置名" for="config-name">
            <el-input id="config-name" v-model.trim="name" placeholder="输入配置名" required />
          </el-form-item>
          <el-form-item>
            <el-button type="primary" :icon="Download" aria-label="读取配置" native-type="submit" :loading="busy" :disabled="saving">
              读取配置
            </el-button>
          </el-form-item>
        </el-form>
      </el-card>
      <el-alert v-if="error" :title="error" type="error" :closable="false" show-icon />
      <el-card v-if="config" shadow="never">
        <template #header>
          <div class="card-heading">
            <h3>{{ config.service }} / {{ config.name }}</h3>
            <el-tag type="info">版本 {{ config.version }}</el-tag>
          </div>
        </template>
        <el-alert v-if="!config.exists" title="该配置尚未创建，保存后将创建新配置。" type="info" :closable="false" />
        <el-form label-position="top" @submit.prevent="saveConfig">
          <el-form-item label="JSON 配置" for="config-json">
            <el-input id="config-json" v-model="config.json" type="textarea" :rows="14"
              class="json-editor" spellcheck="false" required />
          </el-form-item>
          <el-form-item label="变更原因" for="config-reason" required>
            <el-input id="config-reason" v-model="reason" placeholder="说明配置调整的原因" required />
          </el-form-item>
          <el-button type="primary" native-type="submit" :loading="saving">保存配置</el-button>
          <span class="hint inline-hint">使用已读取的版本进行冲突检查</span>
        </el-form>
      </el-card>
      <el-card v-else-if="!error" v-loading="busy" shadow="never">
        <el-empty description="选择服务与配置名，读取当前配置" />
      </el-card>
      <p>对象存储的桶、凭据和上传目标请在 <router-link to="/storage">对象存储</router-link> 中维护。</p>
    </template>

    <el-dialog title="Prometheus 指标" v-model="showMetrics" width="80%">
      <pre class="code-block">{{ metricsText }}</pre>
    </el-dialog>
  </div>
</template>
<script lang="ts">
import type { ServiceConfig, ServiceNode } from "../types";
import { Download, Right, Search } from "@element-plus/icons-vue";
import { ElMessage } from "element-plus";
import { useTemplateRef, defineComponent } from "vue";
import { api, asError } from "../api";
import DataTable from "../components/DataTable.vue";
import MonitorLink from "../components/MonitorLink.vue";
import { monitoring } from "../monitor";
export default defineComponent({
  setup: () => ({
    Download, Search,
    nodesRef: useTemplateRef<HTMLElement>("nodes"),
    statsRef: useTemplateRef<{ $el: HTMLElement }>("stats"),
    devicesRef: useTemplateRef<InstanceType<typeof DataTable>>("devices"),
  }),
  components: { Right, DataTable, MonitorLink },
  props: { page: String },
  data: () => ({
    monitoring,
    nodes: [] as ServiceNode[],
    partitions: [] as Record<string, number>[],
    storedBytes: 0,
    selected: "",
    busy: false,
    error: "",
    sequence: 0,
    userID: "",
    deviceUser: 0,
    service: "",
    name: "",
    config: null as ServiceConfig | null,
    reason: "",
    saving: false,
    showMetrics: false,
    metricsText: "",
    partitionColumns: [
      ["partition", "分区"],
      ["pending", "待处理"],
      ["inflight", "投递中"],
      ["retry", "重试"],
      ["blocked", "阻塞"],
    ],
  }),
  mounted() {
    if (this.page === "services" && typeof this.$route.query.service === "string" && this.$route.query.service)
      this.discover(this.$route.query.service);
  },
  beforeUnmount() {
    this.sequence++;
  },
  methods: {
    async loadServices() {
      const r = await api("ListServices");
      return { rows: r.services };
    },
    async discover(service: string) {
      const seq = ++this.sequence;
      this.selected = service;
      this.busy = true;
      this.error = "";
      this.nodes = [];
      this.nodesRef?.scrollIntoView({ block: "nearest" });
      try {
        const r = await api("DiscoverService", { service });
        if (seq === this.sequence) this.nodes = r.nodes || [];
      } catch (cause) {
        const e = asError(cause);
        if (seq === this.sequence) this.error = e.message;
      } finally {
        if (seq === this.sequence) this.busy = false;
      }
    },
    async metrics(node: ServiceNode) {
      try {
        const r = await api("GetNodeMetrics", {
          service: this.selected,
          node_id: node.node_id,
        });
        this.metricsText = r.prometheus_text || "";
        this.showMetrics = true;
      } catch (cause) {
        const e = asError(cause);
        ElMessage.error(e.message);
      }
    },
    async loadTopics(cursor: string | number) {
      const r = await api("ListMQTopics", { cursor, limit: 25 });
      return { rows: r.result?.topics, next: r.result?.next_page_token };
    },
    async stats(topic: string) {
      const seq = ++this.sequence;
      this.selected = topic;
      this.busy = true;
      this.error = "";
      this.partitions = [];
      this.statsRef?.$el.scrollIntoView({ block: "nearest" });
      try {
        const r = await api("GetMQTopicStats", { topic });
        if (seq === this.sequence) {
          this.partitions = r.result?.partitions || [];
          this.storedBytes = r.result?.stored_bytes || 0;
        }
      } catch (cause) {
        const e = asError(cause);
        if (seq === this.sequence) this.error = e.message;
      } finally {
        if (seq === this.sequence) this.busy = false;
      }
    },
    searchDevices() {
      const id = Number(this.userID);
      if (!Number.isSafeInteger(id) || id <= 0) {
        ElMessage.error("请输入有效的正整数用户 ID");
        return;
      }
      this.deviceUser = id;
      this.devicesRef?.refresh(true);
    },
    async loadDevices(cursor: string | number) {
      if (!this.deviceUser) return { rows: [] };
      const r = await api("ListMQTTDevices", {
        options: {
          user_id: this.deviceUser,
          after_device_id: cursor,
          limit: 25,
        },
      });
      return { rows: r.devices, next: r.next_after_device_id };
    },
    async readConfig() {
      if (this.busy || this.saving) return;
      this.busy = true;
      this.error = "";
      this.config = null;
      const target = { service: this.service, name: this.name };
      try {
        const r = await api("GetServiceConfig", target);
        this.config = {
          ...target,
          version: r.version || 0,
          json: r.json || "{}",
          exists: !!r.exists,
        };
        this.reason = "";
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
    async saveConfig() {
      if (this.saving || !this.config) return;
      this.error = "";
      try {
        JSON.parse(this.config.json);
      } catch {
        this.error = "请输入有效的 JSON";
        return;
      }
      if (!this.reason.trim()) {
        this.error = "请填写变更原因";
        return;
      }
      this.saving = true;
      try {
        const r = await api("PutServiceConfig", {
          service: this.config.service,
          name: this.config.name,
          json: this.config.json,
          expected_version: this.config.version,
          reason: this.reason,
        });
        this.config.version = r.version;
        this.config.exists = true;
        ElMessage.success("配置已保存");
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.saving = false;
      }
    },
  },
});
</script>
<style scoped>
.partition-card :deep(.el-card__body) { padding: 0; }
.partition-card .el-alert { margin: 12px; width: auto; }
.partition-card .list-empty { min-height: 100px; }
.partitions { border-spacing: 0; width: 100%; table-layout: fixed; text-align: center; font-size: 13px; }
.partitions th { font-weight: 600; color: var(--secondary); background: var(--surface); }
.partitions :is(th, td) { height: 42px; overflow-wrap: anywhere; }
.partitions td { border-top: 1px solid var(--fine); }
.node-panel .card-heading { min-height: var(--control); margin-bottom: 18px; }
.record-table .selected { background: var(--accent-soft); }
.port { white-space: nowrap; margin-right: 9px; font-size: 12px; color: var(--secondary); }
.port code { font-size: 13px; color: var(--ink); margin-left: 4px; }
.device-search { display: flex; gap: 10px; min-width: 0; }
.device-search .el-input { min-width: 0; }
.node-panel { scroll-margin-block: 16px; }
@media (max-width: 1229px) {
  .service-browser :deep(.data-table .table-card) { max-height: 45vh; overflow: auto; }
  .registry th { position: sticky; top: 0; }
}
@media (min-width: 1230px) {
  .service-browser { grid-template-columns: minmax(0, 1fr) minmax(0, 1.15fr); align-items: start; }
  .node-panel { position: sticky; top: 16px; }
  .service-browser td, .service-browser th { padding-inline: 13px; }
}
@media (max-width: 700px) {
  .operations :deep(.list-toolbar:has(.device-search)) { flex-wrap: wrap; }
  .operations :deep(.toolbar:has(.device-search)) { width: 100%; }
  .device-search { flex: 1; }
  .registry .record-actions { grid-area: 1 / 2 / 3 / 3; }
  .node-table .record-name, .node-table .record-meta { grid-column: 1 / -1; }
  .node-table .record-actions { grid-area: 3 / 1 / 4 / -1; text-align: left; }
  .topics tr { grid-template-columns: auto minmax(0, 1fr) auto; }
  .topics .record-name { grid-column: 1 / 3; }
  .topics .record-actions, .topics .record-status { grid-column: 3; }
  .topics .mode { grid-area: 2 / 2; color: var(--secondary); font-size: 12px; }
}
</style>
