// Build Grafana's classic dashboard JSON without a network connection or plugins.
import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const output = process.argv[2];
if (!output) throw new Error("Pass the dashboard output directory");
mkdirSync(output, { recursive: true });
const datasource = { type: "prometheus", uid: "airim-prometheus" };
const dashboards = new Set();
const rpc = 'job="airim-rpc"';
const service = name => rpc + ',service="' + name + '"';
const variable = (name, label, selector, field = name) => ({
  type: "query", label, name, datasource, refresh: 1, sort: 1,
  query: "label_values(" + selector + ", " + field + ")",
  includeAll: true, allValue: ".+", multi: true, current: {text: "全部", value: "$__all"},
});
const instance = match => variable("instance", "实例", "up{" + match + "}");
const selected = match => match + ',instance=~"$instance"';
const rate = series => "rate(" + series + "[$__rate_interval])";
const sum = (expr, by) => (by ? "sum by (" + by + ")" : "sum") + "(" + expr + ")";
const series = (name, match, filter = "") => name + "{" + match + (filter ? "," + filter : "") + "}";
const throughput = (name, match, by, filter) => sum(rate(series(name, match, filter)), by);
const gauge = (name, match) => sum(series("airim_" + name, match));
const countRate = (name, match) => throughput("airim_" + name + "_total", match);
const quantile = (name, match, q, by, filter) => "histogram_quantile(" + q + ", " +
  throughput("airim_" + name + "_request_duration_seconds_bucket", match, by ? "le," + by : "le", filter) + ")";
const calls = (match, by, filter) => throughput("airim_rpc_requests_total", match, by, filter);
const http = (match, by, filter) => throughput("airim_gateway_requests_total", match, by, filter);
const errors = 'result="error"';
const httpErrors = 'status=~"5.."';
const palette = ["blue", "green", "purple", "orange"];
const latency = (name, match, filter) => [50, 95, 99].map(p =>
  ["P" + p, quantile(name, match, p / 100, "", filter)]);
const counters = (prefix, match, labels) => Object.entries(labels).map(([suffix, label]) =>
  [label, countRate(prefix + suffix, match)]);
const idle = (expr, match) => expr + " or on() (0 * max(up{" + match + "} == 1))";

function board(id, name, variables, stats, graphs) {
  if (dashboards.has(id) || stats.length !== 4 || graphs.length % 2) throw Error("Invalid layout " + id);
  dashboards.add(id);
  const panels = [...stats, ...graphs].map(([title, unit, queries, description], i) => {
    const stat = i < 4;
    const gridPos = stat ? {x: 6 * i, y: 0, w: 6, h: 4} :
      {x: 12 * (i % 2), y: 4 + 8 * Math.floor((i - 4) / 2), w: 12, h: 8};
    const targets = (typeof queries === "string" ? [[title, queries]] : queries).map(([legendFormat, expr], index) =>
      ({ refId: String.fromCharCode(65 + index), datasource, expr, legendFormat, range: true, editorMode: "code" }));
    return {
      id: i + 1, title, description, type: stat ? "stat" : "timeseries", gridPos, datasource, targets,
      fieldConfig: { defaults: {
        unit, noValue: "—", min: 0,
        mappings: stat ? [{type: "special", options: {match: "nan", result: {text: "无请求"}}}] : [],
        color: stat ? {mode: "fixed", fixedColor: palette[i]} : {mode: "palette-classic"},
        custom: stat ? undefined : { lineWidth: 2, fillOpacity: 9, showPoints: "never", spanNulls: false, axisSoftMin: 0 },
      }, overrides: [] },
      options: stat ? {
        reduceOptions: {calcs: ["last"], fields: "", values: false}, graphMode: "area", colorMode: "value", textMode: "value",
      } : {
        tooltip: {mode: "multi", sort: "desc"}, legend: {displayMode: "table", placement: "bottom", calcs: ["lastNotNull", "max"]},
      },
    };
  });
  const body = {
    title: "AirIM · " + name, uid: "airim-" + id, tags: ["airim"], schemaVersion: 39,
    timezone: "browser", time: {from: "now-1h", to: "now"}, refresh: "30s", editable: false,
    links: [{title: "切换看板", type: "dashboards", tags: ["airim"], asDropdown: true, keepTime: true, includeVars: false}],
    templating: {list: variables}, panels,
  };
  writeFileSync(join(output, id + ".json"), JSON.stringify(body, null, 2) + "\n");
}

const gw = service("gateway");
const mq = service("mq");
const mqtt = service("mqtt");
board("overview", "集群总览", [], [
  ["RPC 采集成功实例", "short", sum("up{" + rpc + "}")],
  ["网关请求速率", "reqps", http(gw)],
  ["MQTT 在线设备", "short", gauge("mqtt_online_devices", mqtt)],
  ["MQ 游标积压", "short", gauge("mq_subscription_cursor_lag_messages", mq)],
], [
  ["采集成功率 · 按任务", "percentunit", [["{{job}}", "avg by (job) (up)"]], "只统计当前发现的目标，节点消失后需核对实例数。"],
  ["RPC 采集成功实例 · 按服务", "short", [["{{service}}", sum("up{" + rpc + "}", "service")]]],
  ["HTTP 入口与服务端调用", "reqps", [["网关请求", http(gw)], ["RPC 调用", calls(rpc)]]],
  ["网关耗时", "s", latency("gateway", gw)],
  ["异常与限流", "reqps", [["HTTP 5xx", idle(http(gw, "", httpErrors), gw)], ["HTTP 429", idle(http(gw, "", 'status="429"'), gw)], ["RPC 错误", idle(calls(rpc, "", errors), rpc)]]],
  ["推送提示与合并通知", "ops", counters("message_push_", service("message"), {published:"MQ 接受", consumed:"消费（含重试）", notifications:"合并后通知", lost:"丢失"})],
  ["容器资源 · CPU 使用量", "cores", sum(rate('container_cpu_usage_seconds_total{job="containers",name!=""}'))],
  ["PostgreSQL · 客户端连接", "short", [["已用",sum('pg_stat_database_numbackends{job="postgres"}')],["上限",'pg_settings_max_connections{job="postgres"}']]],
]);

const c = 'job="containers",instance=~"$instance",name=~"$name"';
const ct = metric => series("container_" + metric, c);
const cpu = rate(ct("cpu_usage_seconds_total"));
const mem = ct("memory_working_set_bytes");
const containers = (metric, label) => [label + " · {{name}}", sum(rate(ct(metric + "_bytes_total")), "name")];
board("containers", "容器资源", [
  variable("instance", "采集节点", 'up{job="containers"}'),
  variable("name", "容器", 'container_start_time_seconds{job="containers",instance=~"$instance"}'),
], [
  ["运行容器", "short", "count(" + ct("start_time_seconds") + ")"],
  ["CPU 使用核数", "cores", sum(cpu)],
  ["内存工作集", "bytes", sum(mem)],
  ["最短运行时间", "s", "time() - max(" + ct("start_time_seconds") + ")"],
], [
  ["CPU 使用量 · 前 10", "cores", [["{{name}}", "topk(10," + sum(cpu, "name") + ")"]]],
  ["内存工作集 · 前 10", "bytes", [["{{name}}", "topk(10," + sum(mem, "name") + ")"]]],
  ["网络接收", "Bps", [containers("network_receive","接收")]],
  ["网络发送", "Bps", [containers("network_transmit","发送")]],
  ["块设备读取", "Bps", [containers("fs_reads","读取")]],
  ["块设备写入", "Bps", [containers("fs_writes","写入")]],
]);

const rs = rpc + ',service=~"$service"';
const ri = selected(rs);
const rm = ri + ',method=~"$method"';
board("rpc", "RPC 服务", [
  variable("service", "服务", "up{" + rpc + "}"), instance(rs),
  variable("method", "方法", series("airim_rpc_requests_total", ri)),
], [
  ["调用速率", "reqps", calls(rm)],
  ["错误速率", "reqps", idle(calls(rm, "", errors), ri)],
  ["P99 处理耗时", "s", quantile("rpc", rm, .99)],
  ["实例全部在途调用", "short", gauge("rpc_in_flight", ri)],
], [
  ["调用量 · 前 10 个方法", "reqps", [["{{method}}", "topk(10," + calls(rm, "method") + ")"]]],
  ["服务端处理耗时", "s", latency("rpc", rm), "不含调用端排队、网络和响应解码。"],
  ["错误率 · 按服务", "percentunit", [["{{service}}", "(" + calls(rm, "service", errors) + " or 0*" + calls(rm, "service") + ")/" + calls(rm, "service")]]],
  ["错误调用 · 按方法", "reqps", [["{{method}}", calls(rm, "method", errors)]]],
  ["实例采集状态", "short", [["{{service}} · {{instance}}", "up{" + ri + "}"]]],
  ["实例在途调用", "short", [["{{service}} · {{instance}}", series("airim_rpc_in_flight", ri)]]],
  ["Go 协程", "short", [["{{service}} · {{instance}}", series("go_goroutines", ri)]]],
  ["进程常驻内存", "bytes", [["{{service}} · {{instance}}", series("process_resident_memory_bytes", ri)]]],
]);

const g = selected(gw) + ',route=~"$route"';
board("gateway", "Gateway 网关", [
  instance(gw), variable("route", "路由", series("airim_gateway_requests_total", selected(gw))),
], [
  ["入口请求", "reqps", http(g)],
  ["限流 · 429", "reqps", idle(http(g, "", 'status="429"'), selected(gw))],
  ["服务端错误 · 5xx", "reqps", idle(http(g, "", httpErrors), selected(gw))],
  ["P95 请求耗时", "s", quantile("gateway", g, .95)],
], [
  ["请求状态分布", "reqps", [["HTTP {{status}}", http(g, "status")]]],
  ["请求耗时", "s", latency("gateway", g)],
  ["流量最高的路由", "reqps", [["{{route}}", "topk(10," + http(g,"route") + ")"]]],
  ["P99 最慢路由", "s", [["{{route}}", "topk(10," + quantile("gateway", g, .99, "route") + ")"]]],
  ["限流路由", "reqps", [["{{route}}", http(g, "route", 'status="429"')]]],
  ["异常路由", "reqps", [["{{route}} · {{status}}", http(g, "route,status", 'status=~"4..|5.."')]]],
]);

const pg = 'job="postgres",datname=~"$database",datname!~"template[01]"';
const db = metric => series("pg_stat_database_" + metric, pg);
const transactions = ["xact_commit", "xact_rollback"].map(db);
const hits = rate(db("blks_hit"));
const reads = rate(db("blks_read"));
board("postgres", "PostgreSQL", [
  variable("database", "数据库", 'pg_database_size_bytes{job="postgres",datname!~"template[01]"}', "datname"),
], [
  ["数据库可连接 · 1 正常", "short", 'min(pg_up{job="postgres"})'],
  ["实例连接占用率", "percentunit", 'sum(pg_stat_database_numbackends{job="postgres"}) / max(pg_settings_max_connections{job="postgres"})', "全实例口径，包含当前筛选以外的数据库。"],
  ["每秒事务数", "ops", transactions.map(t => sum(rate(t))).join(" + ")],
  ["数据库大小", "bytes", sum(series("pg_database_size_bytes", pg))],
], [
  ["连接状态", "short", [["{{datname}} · {{state}}", sum(series("pg_stat_activity_count", pg), "datname,state")]]],
  ["事务提交与回滚", "ops", transactions.map((t, i) => [(i ? "回滚" : "提交") + " · {{datname}}", rate(t)])],
  ["共享缓冲命中率", "percentunit", [["{{datname}}", hits + " / (" + hits + " + " + reads + ")"]], "没有块访问时不计算比例。"],
  ["临时文件写入", "Bps", [["{{datname}}", rate(db("temp_bytes"))]]],
  ["死锁 · 最近 5 分钟", "short", [["{{datname}}", "increase(" + db("deadlocks") + "[5m])"]]],
  ["持有与等待的锁", "short", [["{{datname}} · {{mode}}",sum(series("pg_locks_count",pg),"datname,mode")]]],
  ["行变更", "ops", ["inserted","updated","deleted"].map(op => [op + " · {{datname}}", rate(db("tup_" + op))])],
  ["数据库大小", "bytes", [["{{datname}}", series("pg_database_size_bytes",pg)]]],
]);

const storage = selected(service("storage"));
const storeRate = (name, by, filter) => throughput("airim_storage_" + name + "_total", storage, by, filter);
const originErrors = 'status=~"transport|[45]..",status!="404"';
const storeIdle = expr => idle(expr, storage);
const backlog = queue => "max(" + series("airim_storage_backlog", storage, 'queue="' + queue + '"') + ")";
board("storage", "文件存储", [instance(service("storage"))], [
  ["正在上传的分段", "short", gauge("storage_uploads_in_flight", storage)],
  ["上传吞吐", "Bps", countRate("storage_upload_bytes", storage), "按已入库的分段回执计数，包含后来超时的上传。"],
  ["下载吞吐", "Bps", countRate("storage_download_bytes", storage), "实际写出的文件数据，包含 Range 续传。"],
  ["S3 异常请求", "reqps", storeIdle(storeRate("origin_requests", "", originErrors)), "包括传输错误、4xx 和 5xx。合并前可能正常返回 404，在下方按状态查看。"],
], [
  ["文件入口 · 请求和状态", "reqps", [["{{operation}} · {{status}}", storeRate("http_requests", "operation,status")]]],
  ["文件入口 · P95 耗时", "s", [["{{operation}}", quantile("storage_http", storage, .95, "operation")]], "包含请求和响应数据传输。"],
  ["上传结果与清理 · 按业务", "ops", [["{{scope}} · {{event}}", storeRate("tasks", "scope,event")]], "确认、超时、删除和清理分别计数。一次任务可以先超时再清理。"],
  ["文件访问异常", "reqps", [
    ["鉴权拒绝", storeIdle(storeRate("http_requests", "", 'status="403"'))],
    ["上传冲突", storeIdle(storeRate("http_requests", "", 'status="409"'))],
    ["入口 5xx", storeIdle(storeRate("http_requests", "", httpErrors))],
    ["下载流中断", countRate("storage_download_interruptions", storage)],
  ]],
  ["S3 请求 · 按后端和状态", "reqps", [["{{provider}} · {{operation}} · {{status}}", storeRate("origin_requests", "provider,operation,status")]], "按实际 HTTP 请求计数，包含 SDK 重试和配置探测。"],
  ["S3 响应头 · P95 耗时", "s", [["{{provider}} · {{operation}}", quantile("storage_origin", storage, .95, "provider,operation")]]],
  ["待处理任务与事件", "short", [["到期未收齐", backlog("expired")], ["到期复查与清理", backlog("due")], ["待发 MQ 通知", backlog("outbox")]], "共享库每分钟采样，跨实例取最大值。任务可能同时满足两项条件。过期扫描每 6 小时执行。"],
  ["后台任务失败", "ops", [["{{job}}", storeRate("job_errors", "job")]], "expire 和 repair 为扫描失败，advance 为单条推进失败，outbox 为投递失败，sample 为积压采样失败。"],
  ["距上次成功运行", "s", [["{{instance}} · {{job}}", "time() - " + series("airim_storage_last_success_timestamp_seconds", storage)]], "扫描每 6 小时一次，复查每 10 秒一次，通知每秒检查，采样每分钟更新。"],
  ["实例配置版本", "short", [["{{instance}}", series("airim_storage_config_version", storage)]], "与管理后台存储配置的发布版本核对。"],
  ["并发传输", "short", [["上传",gauge("storage_uploads_in_flight", storage)],["下载与 HEAD",gauge("storage_downloads_in_flight", storage)]]],
  ["文件与媒体 RPC", "reqps", [["{{method}}", calls(storage, "method")], ["{{method}}", calls(service("media"), "method", 'method=~"media[.](PreUpload|CompleteUpload|Get|HandleStorage)"')]], "media 请求为全服务汇总，storage 请求跟随实例筛选。"],
]);

const m = selected(mq);
board("mq", "MQ 队列", [instance(mq)], [
  ["就绪实例", "short", gauge("mq_ready",m)],
  ["游标积压", "short", gauge("mq_subscription_cursor_lag_messages",m)],
  ["投递中", "short", gauge("mq_deliveries_in_flight",m)],
  ["头部阻塞分区", "short", gauge("mq_blocked_subscription_partitions",m)],
], [
  ["订阅积压与阻塞", "short", [["积压消息",gauge("mq_subscription_cursor_lag_messages",m)],["阻塞分区", gauge("mq_blocked_subscription_partitions",m)]], "按所有订阅汇总，单个主题的游标可在管理台查询。"],
  ["投递状态", "short", [["在途投递",gauge("mq_deliveries_in_flight",m)], ["投递记录",gauge("mq_delivery_records",m)]]],
  ["发布请求 · 单条与批量", "reqps", [["{{method}}", calls(m,"method",'method=~"mq[.]Publish(Batch)?"')]],"每批算一次请求。"],
  ["发布处理耗时", "s", latency("rpc", m, 'method=~"mq[.]Publish(Batch)?"')],
  ["保留消息数", "short", gauge("mq_retained_messages",m)],
  ["消息载荷与检查点后日志", "bytes", [["保留载荷", gauge("mq_retained_payload_bytes",m)],["运行日志",gauge("mq_journal_bytes",m)]], "内存中统计的载荷字节，不代表磁盘剩余容量。"],
]);

const mt = selected(mqtt);
board("mqtt", "MQTT 连接", [instance(mqtt)], [
  ["就绪节点", "short", gauge("mqtt_ready",mt)],
  ["在线设备", "short", gauge("mqtt_online_devices",mt)],
  ["认证拒绝", "ops", countRate("mqtt_auth_rejections",mt)],
  ["通知丢弃", "ops", countRate("mqtt_notifications_dropped",mt)],
], [
  ["在线设备 · 按节点", "short", [["{{instance}}", series("airim_mqtt_online_devices",mt)]]],
  ["认证拒绝与通知丢弃", "ops", counters("mqtt_",mt,{auth_rejections:"认证拒绝",notifications_dropped:"通知丢弃"})],
  ["发布与设备查询", "reqps", [["{{method}}",calls(mt,"method",'method=~"mqtt[.](Batch)?(ListDevices|Publish|PublishSubscription)"')]]],
  ["发布耗时", "s", latency("rpc",mt,'method=~"mqtt[.](Batch)?Publish(Subscription)?"')],
]);

// Method panels describe requests. Domain counters below refer to actual
// committed changes, routing results or push events, not HTTP status codes.
function business(id, title, stats, graphs) {
  const match = selected(service(id));
  const methods = names => 'method=~"' + id + '[.](' + names + ')"';
  const op = names => idle(calls(match, "", methods(names)), match);
  const split = names => [["{{method}}", calls(match, "method", methods(names))]];
  const duration = names => latency("rpc", match, methods(names));
  const metric = key => countRate(id + "_" + key, match);
  const named = labels => counters(id + "_", match, labels);
  board(id, title, [instance(service(id))], stats(op, metric), [
    ...graphs(split, duration, named, metric),
    ["错误调用 · 按方法", "reqps", [["{{method}}", calls(match, "method", errors)]]],
    ["P95 处理耗时 · 按方法", "s", [["{{method}}", quantile("rpc", match, .95, "method")]]],
  ]);
}

business("message", "消息投递", (op, metric) => [
  ["发送请求", "reqps", op("Send|SendAsBot")],
  ["同步请求", "reqps", op("Sync|BatchSync")],
  ["MQ 接受提示", "ops", metric("push_published")],
  ["提示丢失", "ops", metric("push_lost")],
], (split, duration, named) => [
  ["发送、撤回与已读", "reqps", split("Send|SendAsBot|Revoke|MarkRead")],
  ["发送处理耗时", "s", duration("Send|SendAsBot")],
  ["同步、确认与历史拉取", "reqps", split("Sync|BatchSync|ConfirmSync|History")],
  ["私聊与群聊消费批次", "reqps", split("HandlePrivatePush|HandleGroupPush")],
  ["提示发布与消费", "ops", named({push_published:"MQ 接受",push_consumed:"消费（含重试）",push_notifications:"合并后通知"}), "三条曲线的计数单位不同，通知数不代表客户端收到消息的数量。"],
  ["延迟、重试与丢失", "ops", named({push_deferred:"已保存待重投",push_retry:"退回重试",push_lost:"未发布且未保存"})],
]);

business("group", "群组", (op, metric) => [
  ["建群请求", "reqps", op("Create")],
  ["成员变更请求", "reqps", op("AddMember|RemoveMember|SetMember")],
  ["解析直投群", "ops", metric("direct_targets")],
  ["解析订阅群", "ops", metric("subscription_targets")],
], (split, duration, named, metric) => [
  ["成员加入、移除与设置", "reqps", split("AddMember|RemoveMember|SetMember")],
  ["群资料与成员列表", "reqps", split("Create|Get|Update|ListMyGroups|ListMembers")],
  ["投递方式 · 按解析结果", "ops", named({direct_targets:"直投",subscription_targets:"订阅",paged_targets:"分页"}), "每次成功解析返回的群目标数，同一个群可多次被解析。"],
  ["直投群平均扇出人数", "short", metric("direct_members") + " / " + metric("direct_targets"), "返回成员数除以直投目标数，未发生直投时留空。"],
  ["访问检查与订阅绑定", "reqps", split("CheckAccess|BindSubscriptions|ResolvePushTargets|ListDeliveryMembers")],
  ["解析投递目标耗时", "s", duration("ResolvePushTargets")],
]);

business("user", "用户与会话", (op, metric) => [
  ["注册请求", "reqps", op("Register")],
  ["登录请求", "reqps", op("Login")],
  ["凭据拒绝", "ops", metric("login_rejected")],
  ["会话签发", "ops", metric("sessions_issued")],
], (split, duration, named) => [
  ["注册、登录与登出", "reqps", split("Register|Login|Logout")],
  ["登录耗时", "s", duration("Login")],
  ["凭据校验与会话签发", "ops", named({login_rejected:"凭据拒绝",sessions_issued:"注册或登录签发"})],
  ["会话与设备", "reqps", split("RefreshSession|InspectSession|ListActiveSessionDevices")],
  ["资料访问与检索", "reqps", split("GetProfile|GetMyProfile|SearchProfiles|UpdateProfile")],
  ["聊天策略与偏好", "reqps", split("GetChatPolicy|AllowedPeers|GetConversationPreferences|SetConversationPreferences|ListBlockedUsers")],
]);

business("contact", "联系人", (_, metric) => [
  ["新申请", "ops", metric("applications")],
  ["已接受", "ops", metric("approvals")],
  ["已拒绝", "ops", metric("declines")],
  ["关系移除", "ops", metric("removals")],
], (split, duration, named) => [
  ["申请与处理结果", "ops", named({applications:"申请",approvals:"接受",declines:"拒绝",removals:"移除"}), "按事务提交后的关系变更计数，幂等重放不会重复增加。"],
  ["申请与响应耗时", "s", duration("Apply|Respond")],
  ["申请、响应与维护请求", "reqps", split("Apply|Respond|Update|Remove|InstallBot")],
  ["关系校验与联系人查询", "reqps", split("CheckRelationship|Get|List|ListFriends")],
]);
