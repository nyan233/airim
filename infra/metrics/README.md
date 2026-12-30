# 服务指标与 Prometheus

每个通过公共 `rpc.Serve` 或 `rpc.ServeWithLifecycle` 启动的服务会在原有 littlerpc 监听器注册 `prometheus.Metrics`。它以 `google.protobuf.Empty` 为输入，返回 `google.protobuf.BytesValue`，其中包含 Prometheus 文本快照。内部 Go 调用方使用 `rpc.FetchMetrics(ctx, nodeAddr)`，`nodeAddr` 为 `rpc.Discover` 发现的具体节点地址。接口拒绝 gateway 转发，采集响应不进入 RPC 请求及响应日志。

`rpc-metrics` 从 `services.json` 取得 RPC 服务列表，再通过 `rpc.Discover` 的 DNS 和身份快照找到实例。Prometheus 通过 HTTP 发现实例，每次采集都由 `rpc-metrics` 直连指定节点的 littlerpc 方法，以 `service` 和 `instance` 区分时序。某个实例采集失败时，只有该实例的 `up` 变为 0。节点列表一次刷新失败时沿用上次发现结果。部署时让每个副本公布实例自身可达的地址。

gateway 通过 `airim-rpc` 任务逐实例采集。HTTP 与 RPC 共享同一个 Registry，标准部署关闭额外的 HTTP 采集以避免重复计数。临时排查可设置 `AIRIM_GATEWAY_METRICS=1`，仅允许可信网络调用 `GET /metrics`。

所有 RPC 服务都有 Go 运行时和进程指标，以及带方法标签的 RPC 请求量、延迟分布和处理中请求数。请求结果标签为 `ok` 或 `error`。权限拒绝、版本冲突等以成功响应返回的业务结果由对应服务单独计数。服务指标使用低基数标签。

| 服务 | 首版专属指标 |
| --- | --- |
| call | 活跃通话与路径、TURN 分配数、收发带宽、节点状态、策略版本与上报时间 |
| metakv | 活跃订阅数（流式订阅和等待中的一元 Watch）、版本写冲突、一元 Watch 忙碌拒绝次数 |
| MQ | 就绪状态、投递在途数、阻塞头分片数、订阅游标积压量、保留的消息字节数 |
| MQTT | 就绪状态、在线设备数、CONNECT 认证拒绝、通知丢弃 |
| message | 提示发布、延迟重投、丢失、消费、合并后通知和重试 |
| bot | 按商户与机器人统计 Webhook HTTP 状态、业务码、回执结果及响应时间。详见[回执与监控](../../service/bot/README.md#回执与监控) |
| group | 成功解析的直投、订阅、分页目标和直投成员数 |
| contact | 事务提交后的新申请、接受、拒绝和移除，排除幂等重放 |
| storage | 文件入口和源站请求与延迟、传输字节数和并发、任务状态变化、到期和通知积压、后台任务失败与配置版本 |
| permission | 权限检查允许和拒绝次数 |
| user | 会话签发数、凭据不合法导致的登录拒绝次数 |
| gateway | 按已配置路由统计请求量、HTTP 状态和耗时，未匹配请求统一归类 |

业务可以通过 `metrics.Register(ctx, collectors...)` 注册新指标，使用 `rpc.Main` 传入的服务 context。采集回调读取内存状态，避免在抓取时访问 PostgreSQL 或其他远程服务。累计计数随进程重启重置，历史样本保留在 Prometheus。

## 文件存储指标

`storage` 经现有 `airim-rpc` 采集。计数器按进程累计。标签只用固定操作、业务范围、供应商和状态，避免把 URL、对象名、文件或用户 ID、鉴权信息写入时序。

| 指标 | 口径 |
| --- | --- |
| `airim_storage_origin_requests_total`、`airim_storage_origin_request_duration_seconds` | 记录 S3 HTTP 尝试与收到响应头的耗时，包含 SDK 重试和配置探测。网络错误使用 `transport`。合并前的 HEAD 可能正常返回 404 |
| `airim_storage_tasks_total` | 保存成功后按 `scope` 和 `event` 统计确认、超时、删除与清理。重复确认不增加计数 |
| `airim_storage_backlog` | 每分钟异步采样已到期未收齐的任务、到期复查项和待发通知，跨副本用 `max by (queue)`。统计使用任务表的部分索引和通知表，不访问对象存储。采样失败保留上次值 |
| `airim_storage_job_errors_total`、`airim_storage_last_success_timestamp_seconds` | 按后台任务观察扫描、通知投递、积压采样错误及成功时间。单条任务推进失败以 `advance` 计数，失败会重试 |
| `airim_storage_config_version` | 实例当前生效的 metakv 对象存储配置版本 |

## 通话中继指标

沿用 `airim-rpc` 采集任务，无需增加公网端口。每个 call 副本每 5 秒从共用的 Valkey 读取一次快照，包含最近上报的最多 64 个中继节点。Prometheus 抓取仅访问进程内存。通话按通话 ID 去重，时序标签不含通话 ID、账号、设备、候选地址或凭据。部署方式见[中继管理说明](../../docs/CALL_RELAY.md)。

| 指标 | 口径 |
| --- | --- |
| `airim_call_active_calls`、`airim_call_active_calls_by_path` | 已接通且未结束的通话，含重连中。任一端报告中继计入 `relay`，两端确认直连计入 `direct`，其他计入 `unknown` |
| `airim_call_relay_allocations`、`airim_call_relay_bytes_per_second` | 每个中继节点的分配数和会话速率之和，方向为 `receive` 和 `send`。单位 B/s。超过 coturn 本地控制台会话输出上限时速率可能低估 |
| `airim_call_relay_config_version`、`airim_call_relay_node_config_version` | 当前 call 实例加载的版本及各中继节点最后确认的版本。与 Admin 保存的版本对比 |
| `airim_call_relay_node_state`、`airim_call_relay_last_report_timestamp_seconds` | 每个节点当前状态的值为 1。状态可能为 `starting`、`unmanaged`、`applying`、`applied`、`failed` 或 `offline`。超过 20 秒未上报视为离线，约 120 秒后移除。启动中、失败和离线的节点不再暴露用量 |
| `airim_call_metrics_last_success_timestamp_seconds`、`airim_call_metrics_sample_errors_total`、`airim_call_relay_report_errors_total` | 每个 call 实例的最近采样成功时间、采样失败次数、已认证上报写入失败次数。快照超过 20 秒后停止暴露旧的通话和节点数据 |

各 call 副本读取相同的集群数据。先按路径或中继节点对副本取最大值去重，再按需汇总。下面的查询依次给出按路径分组的通话数、分配总数和按方向汇总的 Mbps。应用版本与采样错误按 call 实例查看。

```promql
max by (path) (airim_call_active_calls_by_path{job="airim-rpc",service="call"})
sum(max by (node) (airim_call_relay_allocations{job="airim-rpc",service="call"}))
sum by (direction) (max by (node,direction) (airim_call_relay_bytes_per_second{job="airim-rpc",service="call"})) * 8 / 1e6
```

## 部署和查询

正式部署随 [Swarm stack](../deploy/stack.yaml) 启动。先按 [监控部署](../deploy/MONITORING.md) 准备 PostgreSQL 和密钥，再从仓库根目录启动本地 Compose。Prometheus 使用独立数据卷，默认保留 15 天，磁盘块保留目标为 2 GB。

```sh
docker compose -f infra/deploy/compose.yaml -f infra/deploy/compose.metrics.yaml up -d --build
```

本地 Compose 可通过 `127.0.0.1:9090` 查看 Prometheus UI。Swarm 中综合管理平台后端通过内部地址 `http://prometheus:9090` 查询，当前值使用 `/api/v1/query`，趋势使用 `/api/v1/query_range`。例如查询 `up{job="airim-rpc"}` 检查 RPC 实例，查询 `airim_mq_subscription_cursor_lag_messages` 看 MQ 积压。 [Prometheus 查询 API](https://prometheus.io/docs/prometheus/latest/querying/api/)
