<template>
  <div class="operations">
    <template v-if="page === 'services'"
      ><data-table title="服务登记" :load="loadServices" :paginated="false"
        ><el-table-column
          prop="name"
          label="服务名称"
          min-width="160" /><el-table-column label="端口" min-width="230"
          ><template slot-scope="s"
            ><el-tag
              v-for="port in s.row.ports"
              :key="port.kind"
              type="info"
              size="mini"
              >{{ port.kind }} : {{ port.port }}</el-tag
            ></template
          ></el-table-column
        ><el-table-column label="操作" width="130"
          ><template slot-scope="s"
            ><el-button type="text" @click="discover(s.row.name)"
              >发现节点
              <i
                class="el-icon-right" /></el-button></template></el-table-column></data-table
      ><el-card shadow="never"
        ><div slot="header" class="card-heading">
          <h3>
            节点详情 <span class="subtle">{{ selected }}</span>
          </h3>
        </div>
        <el-alert
          v-if="error"
          :title="error"
          type="error"
          :closable="false"
        /><el-table
          v-loading="busy"
          :data="nodes"
          :empty-text="selected ? '该服务没有注册节点' : '选择服务以查看节点'"
          ><el-table-column
            prop="node_id"
            label="节点 ID"
            min-width="220"
          /><el-table-column
            prop="address"
            label="地址"
            min-width="200"
          /><el-table-column label="操作" :width="monitoring ? 205 : 100"
            ><template slot-scope="s"
              ><el-button type="text" @click="metrics(s.row)"
                >运行指标</el-button>
              <monitor-link v-if="monitoring" board="rpc" :service="selected" :instance="s.row.node_id">历史监控</monitor-link>
            </template
            ></el-table-column
          ></el-table
        ></el-card
      ></template
    >
    <template v-if="page === 'queues'"
      ><data-table title="MQ 主题" :load="loadTopics" first=""
        ><el-table-column
          prop="name"
          label="主题"
          min-width="180"
        /><el-table-column
          prop="partitions"
          label="分区数"
          width="100"
        /><el-table-column label="投递模式" width="120"
          ><template slot-scope="s">{{
            { 1: "有序", 2: "并发" }[s.row.mode] || "—"
          }}</template></el-table-column
        ><el-table-column label="发布状态" width="120"
          ><template slot-scope="s"
            ><el-tag
              :type="s.row.publish_paused ? 'warning' : 'success'"
              size="mini"
              >{{ s.row.publish_paused ? "已暂停" : "正常" }}</el-tag
            ></template
          ></el-table-column
        ><el-table-column label="操作" width="100"
          ><template slot-scope="s"
            ><el-button type="text" @click="stats(s.row.name)"
              >分区统计</el-button
            ></template
          ></el-table-column
        ></data-table
      ><el-card shadow="never"
        ><div slot="header" class="card-heading">
          <h3>
            分区统计 <span class="subtle">{{ selected }}</span>
          </h3>
          <span class="subtle" v-if="selected"
            >存储 {{ storedBytes }} 字节</span
          >
        </div>
        <el-alert
          v-if="error"
          :title="error"
          type="error"
          :closable="false"
        /><el-table
          v-loading="busy"
          :data="partitions"
          empty-text="选择主题以查看分区统计"
          ><el-table-column
            v-for="c in partitionColumns"
            :key="c[0]"
            :prop="c[0]"
            :label="c[1]"
            min-width="110"
            ><template slot-scope="s">{{
              s.row[c[0]] || 0
            }}</template></el-table-column
          ></el-table
        ></el-card
      ><el-card shadow="never" class="filter-card"
        ><el-form inline @submit.native.prevent="searchDevices"
          ><el-form-item label="IM 用户 ID"
            ><el-input
              v-model="userID"
              placeholder="输入用户 ID"
              clearable /></el-form-item
          ><el-form-item
            ><el-button
              type="primary"
              native-type="submit"
              icon="el-icon-search"
              >查询设备</el-button
            ></el-form-item
          ></el-form
        ></el-card
      ><data-table ref="devices" title="MQTT 设备" :load="loadDevices" first=""
        ><el-table-column
          prop="device_id"
          label="设备 ID"
          min-width="200" /><el-table-column label="连接状态" width="110"
          ><template slot-scope="s"
            ><el-tag :type="s.row.online ? 'success' : 'info'" size="mini">{{
              s.row.online ? "在线" : "离线"
            }}</el-tag></template
          ></el-table-column
        ><el-table-column label="设备状态" width="120"
          ><template slot-scope="s">{{
            { 1: "有效", 2: "已吊销", 3: "已注销" }[s.row.status] || "—"
          }}</template></el-table-column
        ><el-table-column
          prop="node_id"
          label="节点"
          min-width="160" /></data-table
    ></template>
    <template v-if="page === 'logs'"
      ><el-card shadow="never" class="filter-card"
        ><el-form inline @submit.native.prevent="logs"
          ><el-form-item label="请求 ID"
            ><el-input
              v-model.trim="requestID"
              placeholder="输入 request_id"
              required
              clearable /></el-form-item
          ><el-form-item label="返回条数"
            ><el-input-number
              v-model="limit"
              :min="1"
              :max="100" /></el-form-item
          ><el-form-item
            ><el-button
              type="primary"
              native-type="submit"
              :loading="busy"
              icon="el-icon-search"
              >查询日志</el-button
            ></el-form-item
          ></el-form
        ></el-card
      ><el-alert
        v-if="error"
        :title="error"
        type="error"
        :closable="false"
      /><el-alert
        v-if="truncated"
        title="达到返回上限，结果已截断。"
        type="warning"
        :closable="false"
      /><el-card shadow="never"
        ><h3 slot="header">调用链</h3>
        <el-table
          v-loading="busy"
          :data="calls"
          :empty-text="
            queried ? '没有匹配的调用' : '输入请求 ID，追踪服务调用链'
          "
          ><el-table-column
            prop="call_id"
            label="调用 ID"
            min-width="200" /><el-table-column
            prop="call_from_id"
            label="父调用"
            min-width="200" /><el-table-column
            prop="service"
            label="服务"
            min-width="130" /></el-table></el-card
      ><el-card shadow="never"
        ><h3 slot="header">日志详情</h3>
        <el-empty
          v-if="!entries.length"
          :description="queried ? '没有匹配的日志' : '查询后在这里查看日志详情'"
          :image-size="70"
        />
        <pre v-for="(entry, i) in entries" :key="i" class="code-block">{{
          JSON.stringify(entry.fields || {}, null, 2)
        }}</pre>
      </el-card></template
    >
    <template v-if="page === 'config'">
      <p>对象存储的桶、凭据和上传目标请在 <router-link to="/storage">对象存储</router-link> 中维护。</p>
      <el-card shadow="never" class="filter-card"
        ><el-form inline @submit.native.prevent="readConfig"
          ><el-form-item label="服务名"
            ><el-input
              v-model.trim="service"
              placeholder="例如 user"
              required /></el-form-item
          ><el-form-item label="配置名"
            ><el-input
              v-model.trim="name"
              placeholder="输入配置名"
              required /></el-form-item
          ><el-form-item
            ><el-button
              type="primary"
              icon="el-icon-download"
              native-type="submit"
              :loading="busy"
              >读取配置</el-button
            ></el-form-item
          ></el-form
        ></el-card
      ><el-alert
        v-if="error"
        :title="error"
        type="error"
        :closable="false" /><el-card v-if="config" shadow="never"
        ><div slot="header" class="card-heading">
          <h3>{{ config.service }} / {{ config.name }}</h3>
          <el-tag type="info">版本 {{ config.version }}</el-tag>
        </div>
        <el-alert
          v-if="!config.exists"
          title="该配置尚未创建，保存后将创建新配置。"
          type="info"
          :closable="false"
        /><el-form label-position="top" @submit.native.prevent="saveConfig"
          ><el-form-item label="JSON 配置"
            ><el-input
              v-model="config.json"
              type="textarea"
              :rows="14"
              class="json-editor"
              required /></el-form-item
          ><el-form-item label="变更原因" required
            ><el-input
              v-model="reason"
              placeholder="说明配置调整的原因"
              required /></el-form-item
          ><el-button type="primary" native-type="submit" :loading="saving"
            >保存配置</el-button
          ><span class="hint inline-hint"
            >使用已读取的版本进行冲突检查</span
          ></el-form
        ></el-card
      ><el-card v-else shadow="never"
        ><el-empty description="选择服务与配置名，读取当前配置" /></el-card
    ></template>
    <el-dialog title="Prometheus 指标" :visible.sync="showMetrics" width="80%">
      <pre class="code-block">{{ metricsText }}</pre>
    </el-dialog>
  </div>
</template>
<script>
import { api } from "../api";
import DataTable from "../components/DataTable.vue";
import MonitorLink from "../components/MonitorLink.vue";
import { monitoring } from "../monitor";
export default {
  components: { DataTable, MonitorLink },
  props: { page: String },
  data: () => ({
    monitoring,
    nodes: [],
    partitions: [],
    storedBytes: 0,
    selected: "",
    busy: false,
    error: "",
    sequence: 0,
    userID: "",
    deviceUser: 0,
    requestID: "",
    limit: 50,
    calls: [],
    entries: [],
    truncated: false,
    queried: false,
    service: "",
    name: "",
    config: null,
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
    if (this.page === "services" && this.$route.query.service)
      this.discover(this.$route.query.service);
  },
  beforeDestroy() {
    this.sequence++;
  },
  methods: {
    async loadServices() {
      const r = await api("ListServices");
      return { rows: r.services };
    },
    async discover(service) {
      const seq = ++this.sequence;
      this.selected = service;
      this.busy = true;
      this.error = "";
      this.nodes = [];
      try {
        const r = await api("DiscoverService", { service });
        if (seq === this.sequence) this.nodes = r.nodes || [];
      } catch (e) {
        if (seq === this.sequence) this.error = e.message;
      } finally {
        if (seq === this.sequence) this.busy = false;
      }
    },
    async metrics(node) {
      try {
        const r = await api("GetNodeMetrics", {
          service: this.selected,
          node_id: node.node_id,
        });
        this.metricsText = r.prometheus_text || "";
        this.showMetrics = true;
      } catch (e) {
        this.$message.error(e.message);
      }
    },
    async loadTopics(cursor) {
      const r = await api("ListMQTopics", { cursor, limit: 25 });
      return { rows: r.result?.topics, next: r.result?.next_page_token };
    },
    async stats(topic) {
      const seq = ++this.sequence;
      this.selected = topic;
      this.busy = true;
      this.error = "";
      this.partitions = [];
      try {
        const r = await api("GetMQTopicStats", { topic });
        if (seq === this.sequence) {
          this.partitions = r.result?.partitions || [];
          this.storedBytes = r.result?.stored_bytes || 0;
        }
      } catch (e) {
        if (seq === this.sequence) this.error = e.message;
      } finally {
        if (seq === this.sequence) this.busy = false;
      }
    },
    searchDevices() {
      const id = Number(this.userID);
      if (!Number.isSafeInteger(id) || id <= 0) {
        this.$message.error("请输入有效的正整数用户 ID");
        return;
      }
      this.deviceUser = id;
      this.$refs.devices.refresh(true);
    },
    async loadDevices(cursor) {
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
    async logs() {
      if (this.busy) return;
      this.error = "";
      if (!/^[A-Za-z0-9._-]{1,128}$/.test(this.requestID)) {
        this.error = "请求 ID 格式不正确";
        return;
      }
      this.busy = true;
      this.calls = [];
      this.entries = [];
      this.truncated = false;
      try {
        const r = await api("QueryRequestLogs", {
          request_id: this.requestID,
          limit: this.limit,
        });
        this.calls = r.calls || [];
        this.entries = r.entries || [];
        this.truncated = !!r.truncated;
        this.queried = true;
      } catch (e) {
        this.error = e.message;
      } finally {
        this.busy = false;
      }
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
      } catch (e) {
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
    async saveConfig() {
      if (this.saving) return;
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
        this.$message.success("配置已保存");
      } catch (e) {
        this.error = e.message;
      } finally {
        this.saving = false;
      }
    },
  },
};
</script>
