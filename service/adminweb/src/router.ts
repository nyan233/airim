import { createRouter, createWebHashHistory } from "vue-router";
import Workspace from "./views/Workspace.vue";
import { monitoring } from "./monitor";

export const menuGroups = [
  { name: "总览", icon: null },
  { name: "账号与权限", icon: "users" },
  { name: "服务管理", icon: "services" },
  { name: "可观测性", icon: "metrics" },
  { name: "系统运维", icon: "config" },
] as const;

declare module "vue-router" {
  interface RouteMeta {
    id: string;
    title: string;
    group: (typeof menuGroups)[number]["name"] | "账号";
    root?: boolean;
    hidden?: boolean;
    description?: string;
  }
}

export const pages: import("vue-router").RouteMeta[] = [
  {
    id: "overview",
    title: "工作台",
    group: "总览",
    description: "服务运行状态与常用管理入口",
  },
  {
    id: "users",
    title: "IM 用户",
    group: "账号与权限",
    description: "管理用户资料、账号状态和设备会话",
  },
  {
    id: "invitations",
    title: "邀请码",
    group: "账号与权限",
  },
  {
    id: "admins",
    title: "管理员",
    group: "账号与权限",
    root: true,
    description: "维护管理账号与角色授权",
  },
  {
    id: "roles",
    title: "角色权限",
    group: "账号与权限",
    description: "查看和维护角色的精确权限集合",
  },
  {
    id: "services",
    title: "服务节点",
    group: "服务管理",
    description: "发现服务节点，查看端口与运行指标",
  },
  {
    id: "rate-limits",
    title: "接口限流",
    group: "服务管理",
  },
  {
    id: "call-relay",
    title: "通话中继",
    group: "服务管理",
    description: "查看通话路径和 TURN 节点，管理中继配额与带宽",
  },
  {
    id: "config",
    title: "服务配置",
    group: "服务管理",
    root: true,
    description: "读取和维护服务配置，记录每一次变更",
  },
  ...(monitoring ? [{
    id: "metrics",
    title: "Metrics",
    group: "可观测性" as const,
    description: "指标监控",
  }] : []),
  {
    id: "traces",
    title: "Traces",
    group: "可观测性",
    description: "链路追踪",
  },
  {
    id: "logs",
    title: "Logs",
    group: "可观测性",
    description: "日志检索",
  },
  {
    id: "queues",
    title: "队列与设备",
    group: "系统运维",
    description: "查看消息队列积压与 MQTT 设备连接",
  },
  {
    id: "syspush",
    title: "系统推送测试",
    group: "系统运维",
    description: "向指定用户的一台设备发送测试通知，查询投递进度",
  },
  {
    id: "cronjobs",
    title: "定时任务",
    group: "系统运维",
    description: "维护分钟级计划、手动运行并查看执行记录",
  },
  {
    id: "sql",
    title: "SQL 控制台",
    group: "系统运维",
    root: true,
  },
  {
    id: "storage",
    title: "对象存储",
    group: "系统运维",
    description: "配置上传目标和公开资源",
  },
  {
    id: "password",
    title: "修改密码",
    group: "账号",
    hidden: true,
    description: "更新当前管理员密码",
  },
];
export default createRouter({
  history: createWebHashHistory(),
  routes: [
    ...pages.map((p) => ({ path: `/${p.id}`, component: Workspace, meta: p })),
    { path: "/monitor", redirect: monitoring ? "/metrics" : "/overview" },
    { path: "/:pathMatch(.*)*", redirect: "/overview" },
  ],
});
