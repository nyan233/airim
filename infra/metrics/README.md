# 服务指标与 Prometheus

每个通过公共 `rpc.Serve` 或 `rpc.ServeWithLifecycle` 启动的服务会在原有 littlerpc 监听器注册 `prometheus.Metrics`。它以 `google.protobuf.Empty` 为输入，返回 `google.protobuf.BytesValue`，其中包含 Prometheus 文本快照。内部 Go 调用方使用 `rpc.FetchMetrics(ctx, nodeAddr)`，`nodeAddr` 为 `rpc.Discover` 发现的具体节点地址。接口拒绝 gateway 转发，采集响应不进入 RPC 请求及响应日志。

`rpc-metrics` 从 `services.json` 取得 RPC 服务列表，再通过 `rpc.Discover` 的 DNS 和身份快照找到实例。Prometheus 通过 HTTP 发现实例，每次采集都由 `rpc-metrics` 直连指定节点的 littlerpc 方法，以 `service` 和 `instance` 区分时序。某个实例采集失败时，只有该实例的 `up` 变为 0。节点列表一次刷新失败时沿用上次发现结果。部署时让每个副本公布实例自身可达的地址。

gateway 通过 `airim-rpc` 任务逐实例采集。HTTP 与 RPC 共享同一个 Registry，标准部署关闭额外的 HTTP 采集以避免重复计数。临时排查可设置 `AIRIM_GATEWAY_METRICS=1`，仅允许可信网络调用 `GET /metrics`。

所有 RPC 服务都有 Go 运行时和进程指标，以及带方法标签的 RPC 请求量、延迟分布和处理中请求数。请求结果标签为 `ok` 或 `error`。权限拒绝、版本冲突等以成功响应返回的业务结果由对应服务单独计数。服务指标使用低基数标签。

| 服务 | 首版专属指标 |
| --- | --- |
| metakv | 长轮询占用数、版本写冲突、Watch 忙碌拒绝次数 |
| MQ | 就绪状态、投递在途数、阻塞头分片数、订阅游标积压量、保留的消息字节数 |
| MQTT | 就绪状态、在线设备数、CONNECT 认证拒绝、通知丢弃 |
| message | 提示发布、延迟重投、丢失、消费、合并后通知和重试 |
| group | 成功解析的直投、订阅、分页目标和直投成员数 |
| contact | 事务提交后的新申请、接受、拒绝和移除，排除幂等重放 |
| storage | 上传在途数、已提交的新文件字节数 |
| permission | 权限检查允许和拒绝次数 |
| user | 会话签发数、凭据不合法导致的登录拒绝次数 |
| gateway | 按已配置路由统计请求量、HTTP 状态和耗时，未匹配请求统一归类 |

业务可以通过 `metrics.Register(ctx, collectors...)` 注册新指标，使用 `rpc.Main` 传入的服务 context。采集回调读取内存状态，避免在抓取时访问 PostgreSQL 或其他远程服务。累计计数随进程重启重置，历史样本保留在 Prometheus。

## 部署和查询

正式部署随 [Swarm stack](../deploy/stack.yaml) 启动。先按 [监控部署](../deploy/MONITORING.md) 准备 PostgreSQL 和密钥，再从仓库根目录启动本地 Compose。Prometheus 使用独立数据卷，默认保留 15 天，磁盘块保留目标为 2 GB。

```sh
docker compose -f infra/deploy/compose.yaml -f infra/deploy/compose.metrics.yaml up -d --build
```

本地 Compose 可通过 `127.0.0.1:9090` 查看 Prometheus UI。Swarm 中综合管理平台后端通过内部地址 `http://prometheus:9090` 查询，当前值使用 `/api/v1/query`，趋势使用 `/api/v1/query_range`。例如查询 `up{job="airim-rpc"}` 检查 RPC 实例，查询 `airim_mq_subscription_cursor_lag_messages` 看 MQ 积压。 [Prometheus 查询 API](https://prometheus.io/docs/prometheus/latest/querying/api/)
