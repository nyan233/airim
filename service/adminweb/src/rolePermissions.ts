// These exact grants are checked by service/admin. Root-only operations have no grant.
export type PermissionItem = [string, string];
interface PermissionGroup { name: string; icon: string; items: PermissionItem[] }

const permissionGroups: PermissionGroup[] = [
  {
    name: "账号与权限",
    icon: "users",
    items: [
      ["admin.users.read", "查看 IM 用户"],
      ["admin.users.write", "修改用户资料、状态和会话"],
      ["admin.invitations.read", "查看邀请码"],
      ["admin.invitations.write", "生成和禁用邀请码"],
      ["admin.roles.read", "查看角色和授权关系"],
    ],
  },
  {
    name: "运维与监控",
    icon: "metrics",
    items: [
      ["admin.infra.read", "查看服务、队列、设备和监控"],
      ["admin.infra.traces.read", "查看链路追踪"],
      ["admin.infra.logs.read", "检索日志"],
      ["admin.monitor.edit", "编辑 Grafana 看板"],
      ["admin.monitor.admin", "管理 Grafana"],
    ],
  },
  {
    name: "系统推送测试",
    icon: "syspush",
    items: [
      ["admin.syspush.read", "查看测试设备和推送结果"],
      ["admin.syspush.test", "发送单设备测试通知"],
    ],
  },
  {
    name: "定时任务",
    icon: "cronjobs",
    items: [
      ["admin.cronjob.read", "查看任务、计划和执行记录"],
      ["admin.cronjob.write", "创建和修改任务"],
      ["admin.cronjob.run", "运行任务和核对结果"],
    ],
  },
  {
    name: "接口限流",
    icon: "rate-limits",
    items: [
      ["admin.gateway.read", "查看网关接口和限流配置"],
      ["admin.gateway.write", "修改和恢复限流配置"],
    ],
  },
  {
    name: "通话中继",
    icon: "call-relay",
    items: [
      ["admin.call.read", "查看通话路径、中继用量与配额"],
      ["admin.call.write", "调整中继配额和带宽"],
    ],
  },
  {
    name: "对象存储",
    icon: "storage",
    items: [
      ["admin.storage.read", "查看存储配置和生效状态"],
      ["admin.storage.write", "测试和修改存储配置"],
      ["admin.storage.upload", "上传后台公开文件"],
      ["admin.media.read", "审计 IM 文件"],
    ],
  },
  {
    name: "商户与机器人",
    icon: "bots",
    items: [
      ["admin.bots.read", "查看机器人投递记录"],
      ["admin.bots.write", "管理商户和封禁机器人"],
      ["admin.bots.retry", "重试机器人投递"],
    ],
  },
];

const names = new Map(permissionGroups.flatMap((group) => group.items));

export function permissionName(key: string) {
  if (key === "*") return "全部权限";
  return names.get(key) || key;
}

export function permissionNote(items: PermissionItem[]) {
  if (items.some(([key]) => key.startsWith("admin.syspush.")))
    return "查看设备和结果还需「查看 IM 用户」。发送需同时勾选以上两项。查看 FCM 请求记录还需「检索日志」。";
  if (items.some(([key]) => key.startsWith("admin.monitor.")))
    return "访问 Grafana 需要勾选「查看服务、队列、设备和监控」。";
  if (items.length && items.every(([key]) => !names.has(key)))
    return "这些权限来自当前角色。取消勾选并保存后，角色将失去对应权限。";
  return "";
}

export function groupsForRole(original: string[]): PermissionGroup[] {
  // PutRole replaces the whole set. Keep unlisted codes selectable even after unchecking them.
  const other = original.filter((key) => !names.has(key));
  if (!other.length) return permissionGroups;
  return [
    ...permissionGroups,
    {
      name: "其他权限",
      icon: "roles",
      items: other.map((key) => [key, key]),
    },
  ];
}
