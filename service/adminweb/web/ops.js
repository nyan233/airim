import {asID, badge, button, code, createForm, el, field, heading, pager, panel, pre, reasonField, table} from "./ui.js";

export function overviewView(ctx) {
  const metrics = el("div", {class: "cards", "aria-live": "polite"});
  function card(label, value, note) {
    return el("section", {class: "panel card"}, el("h3", {}, label),
      el("div", {class: "value"}, value), note && el("p", {class: "muted note"}, note));
  }
  async function refresh() {
    metrics.replaceChildren(["已登记服务", "MQTT 在线设备", "权限服务"].map(label => card(label, "…")));
    const [services, mqtt, permission] = await Promise.allSettled([
      ctx.api("ListServices"), ctx.api("GetMQTTStatus"), ctx.api("GetPermissionStatus"),
    ]);
    function stat(label, result, value, note) {
      return result.status === "fulfilled" ? card(label, value(result.value), note?.(result.value)) :
        card(label, "—", result.reason.message);
    }
    metrics.replaceChildren(
      stat("已登记服务", services, x => (x.services || []).length, () => "端口登记表"),
      stat("MQTT 在线设备", mqtt, x => x.node?.online_devices || 0,
        x => x.node?.ready ? x.node.node_id : "节点未就绪"),
      stat("权限服务", permission, x => x.ready ? "就绪" : "未就绪"));
  }
  refresh();
  return el("div", {}, heading("服务概览", "查看服务登记、设备连接和权限服务状态。",
    button("刷新", refresh, "ghost")), metrics);
}

export function servicesView(ctx) {
  const result = el("div", {class: "empty"}, "选择服务查看节点。");
  let lookup = 0;
  async function discover(service) {
    const current = ++lookup;
    result.replaceChildren(el("p", {}, `正在查询 ${service}…`));
    try {
      const res = await ctx.api("DiscoverService", {service});
      if (current !== lookup) return;
      result.replaceChildren(table(["节点 ID", "地址", "操作"], (res.nodes || []).map(node => [
        code(node.node_id), code(node.address), button("指标", async () => {
          try {
            const snapshot = await ctx.api("GetNodeMetrics", {service, node_id: node.node_id});
            const dialog = el("dialog", {"aria-label": "Prometheus 指标"});
            dialog.append(el("div", {class: "dialog-head"}, el("h2", {}, "Prometheus 指标"),
              button("关闭", () => dialog.close())), el("div", {class: "panel-body"}, pre(snapshot.prometheus_text)));
            dialog.addEventListener("close", () => dialog.remove(), {once: true});
            document.body.append(dialog);
            dialog.showModal();
          } catch (error) {
            ctx.toast(error.message, true);
          }
        }),
      ]), "该服务没有注册节点"));
    } catch (error) {
      if (current === lookup) result.replaceChildren(el("p", {class: "notice error", role: "alert"}, error.message));
    }
  }
  const listing = pager({
    title: "服务登记",
    columns: ["服务", "端口", "节点"],
    load: async () => {
      const res = await ctx.api("ListServices");
      return {rows: (res.services || []).map(item => [code(item.name),
        (item.ports || []).map(port => `${port.kind} ${port.port}`).join(" · "),
        button("发现节点", () => discover(item.name))])};
    },
    paginated: false,
  });
  return el("div", {}, heading("服务节点", "查看端口、当前注册节点及指标快照。"),
    el("div", {class: "stack"}, listing.node, panel("节点详情", result)));
}

export function queuesView(ctx) {
  const partitions = el("div", {class: "empty"}, "选择主题查看分区统计。");
  let selected = 0;
  async function loadStats(topic) {
    const current = ++selected;
    partitions.replaceChildren(el("p", {}, `正在查询 ${topic}…`));
    try {
      const res = await ctx.api("GetMQTopicStats", {topic});
      if (current !== selected) return;
      const stats = res.result || {};
      partitions.replaceChildren(el("p", {class: "muted"}, `${topic} · 存储 ${stats.stored_bytes || 0} 字节`),
        table(["分区", "待处理", "投递中", "重试", "阻塞"], (stats.partitions || []).map(part => [
          part.partition || 0, part.pending || 0, part.inflight || 0, part.retry || 0, part.blocked || 0,
        ])));
    } catch (error) {
      if (current === selected) partitions.replaceChildren(el("p", {class: "notice error", role: "alert"}, error.message));
    }
  }
  const topics = pager({
    title: "MQ 主题",
    columns: ["主题", "分区数", "投递模式", "发布状态", "操作"],
    first: "",
    load: async cursor => {
      const res = await ctx.api("ListMQTopics", {cursor, limit: 25});
      return {next: res.result?.next_page_token, rows: (res.result?.topics || []).map(topic => [
        code(topic.name), topic.partitions, {1: "有序", 2: "并发"}[topic.mode] || "—",
        topic.publish_paused ? badge("已暂停", "bad") : badge("正常"), button("统计", () => loadStats(topic.name)),
      ])};
    },
  });
  let user = 0;
  const devices = pager({
    title: "MQTT 设备",
    columns: ["设备 ID", "连接", "设备状态", "节点"],
    first: "",
    load: async cursor => {
      if (!user) return {rows: []};
      const res = await ctx.api("ListMQTTDevices", {options: {user_id: user, after_device_id: cursor, limit: 25}});
      return {next: res.next_after_device_id, rows: (res.devices || []).map(device => [
        code(device.device_id), device.online ? badge("在线") : badge("离线", "off"),
        {1: "有效", 2: "已吊销", 3: "已注销"}[device.status] || "—", device.node_id || "—",
      ])};
    },
  });
  const deviceSearch = createForm([field("IM 用户 ID", "user_id", {type: "number", required: true, min: 1})],
    "查询设备", data => {
      user = asID(data, "user_id");
      return devices.refresh(true);
    }, {inline: true});
  return el("div", {}, heading("队列与设备", "查看 MQ 主题、分区积压和指定用户的 MQTT 设备。"),
    el("div", {class: "stack"}, topics.node, panel("分区统计", partitions), panel("设备查询", deviceSearch), devices.node));
}

export function logsView(ctx) {
  const output = el("div", {class: "stack"});
  const request = createForm([
    field("请求 ID", "request_id", {required: true, pattern: "[A-Za-z0-9._\\-]{1,128}"}),
    field("最多返回条数", "limit", {type: "number", min: 1, max: 100, value: 50, required: true}),
  ], "查询", async data => {
    output.replaceChildren();
    const res = await ctx.api("QueryRequestLogs", {request_id: data.get("request_id"), limit: Number(data.get("limit"))});
    output.append(panel("调用链", table(["调用 ID", "父调用", "服务"], (res.calls || []).map(item => [
      code(item.call_id), code(item.call_from_id || "—"), item.service,
    ]), "没有匹配的调用")));
    output.append(panel("日志", (res.entries || []).length ?
      el("div", {class: "stack"}, res.entries.map(entry => pre(entry.fields || {}))) :
      el("p", {class: "muted"}, "没有匹配的日志。")));
    return res.truncated ? "达到返回上限，结果已截断。" : "";
  }, {inline: true});
  return el("div", {}, heading("请求日志", "按请求 ID 查找最近 24 小时内的日志和调用链。"),
    el("div", {class: "stack"}, panel("查询条件", request), output));
}

export function configView(ctx) {
  const editor = el("div");
  const query = createForm([
    field("服务名", "service", {required: true, placeholder: "例如 user"}),
    field("配置名", "name", {required: true}),
  ], "读取配置", async data => {
    editor.replaceChildren();
    const target = {service: String(data.get("service")).trim(), name: String(data.get("name")).trim()};
    const config = await ctx.api("GetServiceConfig", target);
    let version = config.version || 0;
    const label = badge(`版本 ${version}`, "off");
    const update = createForm([
      field("JSON 配置", "json", {type: "textarea", required: true, value: config.json || "{}"}),
      reasonField(),
    ], "保存配置", async form => {
      const json = String(form.get("json"));
      try { JSON.parse(json); } catch { throw new Error("请输入有效的 JSON。"); }
      const out = await ctx.api("PutServiceConfig", {...target, json, expected_version: version, reason: form.get("reason")});
      version = out.version;
      label.textContent = `版本 ${version}`;
      return "配置已保存。";
    });
    editor.replaceChildren(panel(`${target.service} / ${target.name}`, update, label));
    return config.exists ? "" : "配置尚未创建。";
  }, {inline: true});
  return el("div", {}, heading("服务配置", "读取、创建或更新服务 JSON 配置。保存时检查已读取的版本。"),
    el("div", {class: "stack"}, panel("定位配置", query), editor));
}
