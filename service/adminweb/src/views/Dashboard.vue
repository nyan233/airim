<template>
  <div class="dashboard">
    <section class="overview-actions" aria-label="工作台操作">
      <span class="overview-update"><i class="el-icon-time" /> {{ updated ? '更新于 ' + updated : '正在获取运行状态' }}</span>
      <div class="toolbar">
        <el-button icon="el-icon-refresh" :loading="busy" @click="refresh">刷新状态</el-button>
        <el-button type="primary" icon="el-icon-user" @click="$router.push('/users')">管理用户</el-button>
      </div>
    </section>
    <div class="metric-grid">
      <article v-for="card in cards" :key="card.title" class="metric-card"
        ><div class="metric-top">
          <span>{{ card.title }}</span
          ><i :class="[card.icon, 'metric-icon', card.color]" />
        </div>
        <div class="metric-number">{{ busy || card.error ? "—" : card.value }}</div>
        <div class="metric-note" :class="{ 'danger-text': card.error }">
          <span v-if="!card.error && card.ready" class="small-dot"></span
          >{{ card.error || card.note }}
        </div></article
      >
    </div>
    <div class="dashboard-columns">
      <el-card shadow="never" class="service-summary"
        ><div slot="header" class="card-heading">
          <div>
            <h3>服务登记</h3>
            <span class="subtle">服务名称与公开的端口分配</span>
          </div>
          <el-button type="text" @click="$router.push('/services')"
            >全部服务 <i class="el-icon-right"
          /></el-button>
        </div>
        <el-alert
          v-if="errors.services"
          :title="errors.services"
          type="error"
          :closable="false"
        /><el-table
          v-loading="busy"
          :data="services.slice(0, 7)"
          empty-text="暂无已登记服务"
          ><el-table-column label="服务名称" min-width="130"
            ><template slot-scope="s"
              ><i class="el-icon-cpu service-icon"></i
              ><strong>{{ s.row.name }}</strong></template
            ></el-table-column
          ><el-table-column label="端口" min-width="110"
            ><template slot-scope="s"
              ><el-tag
                v-for="p in s.row.ports"
                :key="p.kind"
                type="info"
                size="mini"
                >{{ p.kind }} : {{ p.port }}</el-tag
              ></template
            ></el-table-column
          ><el-table-column label="操作" width="90"
            ><template slot-scope="s"
              ><el-button
                type="text"
                @click="
                  $router.push({
                    path: '/services',
                    query: { service: s.row.name },
                  })
                "
                >查看节点</el-button
              ></template
            ></el-table-column
          ></el-table
        ></el-card
      >
      <div class="dashboard-side">
        <el-card shadow="never"
          ><h3 slot="header">快捷入口</h3>
          <div class="quick-grid">
            <router-link
              v-for="link in shortcuts"
              :key="link.path"
              :to="link.path"
              ><i :class="link.icon" /><span>{{ link.title }}</span
              ><i class="el-icon-arrow-right"
            /></router-link></div></el-card
        ><el-card shadow="never" class="note-card"
          ><i class="el-icon-info" />
          <h3>操作审计</h3>
          <p>
            按请求 ID 查询调用链和日志，定位管理操作与服务异常。
          </p>
          <el-button type="text" @click="$router.push('/logs')"
            >查看请求日志 <i class="el-icon-right" /></el-button
        ></el-card>
      </div>
    </div>

  </div>
</template>
<script>
import { api } from "../api";
export default {
  data: () => ({
    services: [],
    node: null,
    permission: null,
    errors: {},
    busy: false,
    updated: "",
    shortcuts: [
      { title: "用户管理", path: "/users", icon: "el-icon-user" },
      { title: "角色权限", path: "/roles", icon: "el-icon-key" },
      { title: "队列设备", path: "/queues", icon: "el-icon-connection" },
      { title: "请求日志", path: "/logs", icon: "el-icon-document" },
    ],
  }),
  computed: {
    account() {
      return this.$store.state.account;
    },
    cards() {
      return [
        {
          title: "已登记服务",
          value: this.services.length,
          icon: "el-icon-set-up",
          color: "blue",
          note: "已登记的服务类型",
          ready: false,
          error: this.errors.services,
        },
        {
          title: "MQTT 在线设备",
          value: this.node?.online_devices || 0,
          icon: "el-icon-connection",
          color: "teal",
          note: this.node?.ready ? "节点已就绪" : "节点未就绪",
          ready: this.node?.ready,
          error: this.errors.mqtt,
        },
        {
          title: "权限服务",
          value: this.permission?.ready ? "已就绪" : "未就绪",
          icon: "el-icon-key",
          color: "purple",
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
      const result = await Promise.allSettled([
        api("ListServices"),
        api("GetMQTTStatus"),
        api("GetPermissionStatus"),
      ]);
      const keys = ["services", "mqtt", "permission"];
      const errors = {};
      result.forEach((r, i) => {
        if (r.status === "rejected") errors[keys[i]] = r.reason.message;
        else if (i === 0) this.services = r.value.services || [];
        else if (i === 1) this.node = r.value.node;
        else this.permission = r.value;
      });
      this.errors = errors;
      this.updated = new Date().toLocaleTimeString("zh-CN");
      this.busy = false;
    },
  },
};
</script>
