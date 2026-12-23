import Vue from "vue";
import Router from "vue-router";
import Workspace from "./views/Workspace.vue";
import { monitoring } from "./monitor";
Vue.use(Router);
export const pages = [
  {
    id: "overview",
    title: "工作台",
    icon: "el-icon-odometer",
    group: "总览",
    description: "服务运行状态与常用管理入口",
  },
  {
    id: "users",
    title: "IM 用户",
    icon: "el-icon-user",
    group: "账号与权限",
    description: "管理用户资料、账号状态和设备会话",
  },
  {
    id: "invitations",
    title: "邀请码",
    icon: "el-icon-postcard",
    group: "账号与权限",
  },
  {
    id: "admins",
    title: "管理员",
    icon: "el-icon-user-solid",
    group: "账号与权限",
    root: true,
    description: "维护管理账号与角色授权",
  },
  {
    id: "roles",
    title: "角色权限",
    icon: "el-icon-key",
    group: "账号与权限",
    description: "查看和维护角色的精确权限集合",
  },
  ...(monitoring ? [{
    id: "metrics",
    title: "Metrics",
    icon: "el-icon-data-line",
    group: "可观测性",
    description: "指标监控",
  }] : []),
  {
    id: "traces",
    title: "Traces",
    icon: "el-icon-share",
    group: "可观测性",
    description: "链路追踪",
  },
  {
    id: "logs",
    title: "Logs",
    icon: "el-icon-document",
    group: "可观测性",
    description: "日志检索",
  },
  {
    id: "services",
    title: "服务节点",
    icon: "el-icon-set-up",
    group: "系统运维",
    description: "发现服务节点，查看端口与运行指标",
  },
  {
    id: "queues",
    title: "队列与设备",
    icon: "el-icon-connection",
    group: "系统运维",
    description: "查看消息队列积压与 MQTT 设备连接",
  },
  {
    id: "cronjobs",
    title: "定时任务",
    icon: "el-icon-alarm-clock",
    group: "系统运维",
    description: "维护分钟级计划、手动运行并查看执行记录",
  },
  {
    id: "rate-limits",
    title: "接口限流",
    icon: "el-icon-stopwatch",
    group: "系统运维",
  },
  {
    id: "sql",
    title: "SQL 控制台",
    icon: "el-icon-coin",
    group: "系统运维",
    root: true,
  },
  {
    id: "storage",
    title: "对象存储",
    icon: "el-icon-folder-opened",
    group: "系统运维",
    description: "配置上传目标和公开资源",
  },
  {
    id: "config",
    title: "服务配置",
    icon: "el-icon-setting",
    group: "系统运维",
    root: true,
    description: "读取和维护服务配置，记录每一次变更",
  },
  {
    id: "password",
    title: "修改密码",
    icon: "el-icon-lock",
    group: "账号",
    hidden: true,
    description: "更新当前管理员密码",
  },
];
export default new Router({
  routes: [
    ...pages.map((p) => ({ path: `/${p.id}`, component: Workspace, meta: p })),
    { path: "/monitor", redirect: monitoring ? "/metrics" : "/overview" },
    { path: "*", redirect: "/overview" },
  ],
});
