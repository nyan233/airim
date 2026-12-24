<template>
  <div class="dashboard">
    <page-header>
      <span class="overview-update">{{ updated ? '更新于 ' + updated : '正在获取运行状态' }}</span>
      <el-button :icon="Refresh" :loading="busy" aria-label="刷新状态" @click="refresh">刷新</el-button>
    </page-header>
    <div class="metric-grid" :aria-busy="busy">
      <article v-for="card in cards" :key="card.title" class="metric-card">
        <span>{{ card.title }}</span>
        <strong class="metric-number">{{ busy || card.error ? "—" : card.value }}</strong>
        <div class="metric-note" :class="{ 'danger-text': card.error }">
          <i v-if="!busy && !card.error && card.ready" class="small-dot" />
          {{ busy ? "正在获取状态" : card.error || card.note }}
        </div>
        <metric-art v-if="!card.error" :kind="card.kind" />
      </article>
    </div>
    <div class="dashboard-columns">
      <section class="table-card">
        <div class="card-heading">
          <h3>服务登记</h3>
          <router-link to="/services">全部服务 <el-icon aria-hidden="true"><ArrowRight /></el-icon></router-link>
        </div>
        <el-alert v-if="errors.services" :title="errors.services" type="error" :closable="false" />
        <table v-else v-loading="busy" class="record-table service-summary">
          <thead><tr><th>服务名称</th><th>端口</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-for="service in services.slice(0, 7)" :key="service.name">
              <td class="record-name"><strong>{{ service.name }}</strong></td>
              <td class="record-meta">
                <span v-for="p in service.ports" :key="p.kind" class="port">
                  <span class="subtle">{{ p.kind }}</span><code>{{ p.port }}</code>
                </span>
              </td>
              <td class="record-actions">
                <router-link :to="{ path: '/services', query: { service: service.name } }">查看节点</router-link>
              </td>
            </tr>
          </tbody>
        </table>
        <p v-if="!busy && !errors.services && !services.length" class="list-empty">暂无已登记服务</p>
      </section>
      <section class="table-card quick-links">
        <div class="card-heading"><h3>快捷入口</h3></div>
        <router-link v-for="link in shortcuts" :key="link.id" :to="'/' + link.id">
          <span><console-icon :name="link.id" /></span>{{ link.title }}
          <el-icon aria-hidden="true"><ArrowRight /></el-icon>
        </router-link>
      </section>
    </div>
    <div class="overview-meta"><span>{{ date }}</span><span v-if="updated">更新于 {{ updated }}</span></div>
  </div>
</template>
<script lang="ts">
import type { Responses, ServiceInfo } from "../types";
import { ArrowRight, Refresh } from "@element-plus/icons-vue";
import { defineComponent } from "vue";
import { api } from "../api";
import MetricArt from "../components/MetricArt.vue";
export default defineComponent({
  setup: () => ({ Refresh }),
  components: { ArrowRight, MetricArt },
  data: () => ({
    services: [] as ServiceInfo[],
    node: null as Responses["GetMQTTStatus"]["node"] | null,
    permission: null as Responses["GetPermissionStatus"] | null,
    errors: {} as Record<string, string>,
    busy: false,
    updated: "",
    shortcuts: [
      { id: "users", title: "管理用户" },
      { id: "invitations", title: "生成邀请码" },
      { id: "roles", title: "角色权限" },
      { id: "queues", title: "队列设备" },
      { id: "traces", title: "链路追踪" },
      { id: "logs", title: "查看日志" },
    ],
  }),
  computed: {
    date() {
      return new Date().toLocaleDateString("zh-CN", { dateStyle: "full" });
    },
    cards() {
      return [
        {
          title: "已登记服务",
          value: this.services.length,
          kind: "services",
          note: "服务类型",
          ready: false,
          error: this.errors.services,
        },
        {
          title: "MQTT 在线设备",
          value: this.node?.online_devices || 0,
          kind: "devices",
          note: this.node?.ready ? "节点已就绪" : "节点未就绪",
          ready: this.node?.ready,
          error: this.errors.mqtt,
        },
        {
          title: "权限服务",
          value: this.permission?.ready ? "已就绪" : "未就绪",
          kind: "permissions",
          note: "管理操作权限校验",
          ready: this.permission?.ready,
          error: this.errors.permission,
        },
      ];
    },
  },
  mounted() {
    this.refresh();
  },
  methods: {
    async refresh() {
      if (this.busy) return;
      this.busy = true;
      const [services, mqtt, permission] = await Promise.allSettled([
        api("ListServices"),
        api("GetMQTTStatus"),
        api("GetPermissionStatus"),
      ]);
      const errors: Record<string, string> = {};
      if (services.status === "fulfilled") this.services = services.value.services || [];
      else errors.services = services.reason.message;
      if (mqtt.status === "fulfilled") this.node = mqtt.value.node;
      else errors.mqtt = mqtt.reason.message;
      if (permission.status === "fulfilled") this.permission = permission.value;
      else errors.permission = permission.reason.message;
      this.errors = errors;
      this.updated = new Date().toLocaleTimeString("zh-CN");
      this.busy = false;
    },
  },
});
</script>

<style scoped>
.overview-update, .overview-meta { color: var(--muted); font-size: 12px; }
.overview-meta { display: flex; justify-content: space-between; margin-top: 16px; }
.overview-meta span + span { display: none; }
.metric-grid, .dashboard-columns { display: grid; gap: 18px; }
.metric-grid { grid-template-columns: repeat(3, minmax(0, 1fr)); margin-bottom: 24px; }
.metric-card {
  position: relative;
  border: 1px solid var(--line);
  border-radius: var(--radius);
  padding: 20px;
  color: var(--secondary);
  font-size: 13px;
  overflow-wrap: anywhere;
}
.metric-number { display: block; max-width: 64%; font-size: 32px; color: var(--ink); line-height: 40px; margin: 10px 0 4px; }
.metric-card:last-child .metric-number { font-size: 25px; }
.metric-note { font-size: 12px; color: var(--muted); }
.metric-note i { background: var(--success); margin-right: 4px; vertical-align: 2px; }
.dashboard-columns { grid-template-columns: minmax(0, 1.8fr) minmax(230px, 1fr); align-items: start; }
.card-heading { min-height: 54px; padding: 0 18px; }
.card-heading a, .record-actions a { color: var(--accent-text); font-size: 13px; }
.card-heading a:hover, .record-actions a:hover { text-decoration: underline; }
.service-summary td { height: 49px; }
.port { white-space: nowrap; margin-right: 10px; }
.port code { margin-left: 8px; font-size: 14px; }
.quick-links { padding-bottom: 6px; }
.quick-links a {
  display: flex;
  align-items: center;
  gap: 12px;
  margin: 0 16px;
  padding: 0 4px;
  font-size: 13px;
  height: 58px;
  border-top: 1px solid var(--fine);
}
.quick-links a:hover { color: var(--accent-text); background: var(--canvas); }
.quick-links a span { padding: 8px; border-radius: 9px; color: var(--accent-text); background: var(--accent-soft); }
.quick-links a i { margin-left: auto; color: var(--muted); }
@media (max-width: 1100px) {
  .metric-grid { gap: 10px; }
  .metric-card { padding: 15px; }
}
@media (max-width: 700px) {
  .overview-update { display: none; }
  .overview-meta span + span { display: inline; }
  .metric-grid, .dashboard-columns { grid-template-columns: minmax(0, 1fr); }
  .metric-grid { margin-bottom: 14px; }
  .metric-card { display: grid; padding: 13px 15px; grid-template-columns: 1fr auto; align-items: center; gap: 4px; }
  .metric-card .metric-number, .metric-card:last-child .metric-number {
    grid-area: 1 / 2 / 3 / 3;
    max-width: 36vw;
    margin: 0 70px 0 0;
    font-size: 22px;
  }
  .metric-note { grid-column: 1 / -1; }
  .metric-card:not(:has(svg)) .metric-number { display: none; }
  .metric-card:has(svg) .metric-note { grid-column: 1; }
  .service-summary tr { grid-template-columns: 1fr auto; }
  .service-summary td { height: auto; }
  .service-summary .record-actions { grid-area: 1 / 2 / 3 / 3; }
  .service-summary .record-actions a { display: inline-block; padding: 10px 0; }
  .quick-links { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .quick-links .card-heading { grid-column: 1 / -1; }
  .quick-links a { margin: 0 10px; gap: 7px; }
  .quick-links a i { display: none; }
}
@media (max-width: 375px) {
  .metric-card .metric-number, .metric-card:last-child .metric-number { margin-right: 54px; }
}
</style>
