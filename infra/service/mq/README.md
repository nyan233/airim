# MQ 服务

MQ 基于 NSQ v1.3.0 的 nsqd 服务端代码裁剪改造 Topic、Channel、Message，并扩展 go-diskqueue v1.1.0 磁盘后端，形成嵌入式队列核心，对外统一提供 littlerpc RPC。核心位于 `infra/internal/nsqd`，服务入口为本目录 `main.go`，共用 `infra/go.mod`。不启动 NSQ TCP/HTTP listener、nsqlookupd 或其他内部通信服务。

当前版本提供单节点持久化发布、event_id 去重、独立订阅、有序及并发投递、管理 RPC、Go 客户端、mqctl、服务发现和 Compose 部署。完整接口见[服务 PB](../../../../pb/infra/mq/api.proto)，设计背景见 [MQ 设计](../../mq.md)。综合管理平台可以直接使用客户端或 RPC；本次没有新增平台页面。

## 启动

先启动 metakv 和 nameserver，再启动 MQ。服务恢复日志、去重索引和消费状态后，使用 `mq` 服务名注册到 nameserver；注册成功后才接受新发布和调度投递。正常退出摘除注册并排空在途工作。

```powershell
go -C infra install ./cmd/mqctl
docker compose -f infra/deploy/compose.yaml up -d --build metakv nameserver mq
```

本机运行时设置 `AIRIM_METAKV_HOST=127.0.0.1`、`AIRIM_NAMESERVER_HOST=127.0.0.1` 和可被其他服务访问的 `AIRIM_ADVERTISE_HOST`，然后执行 `go -C infra run ./service/mq`。默认本地数据目录为 `data/mq`，可通过 `AIRIM_DATA_DIR` 修改。RPC 端口从根目录 services.json 读取。

| 配置 | 行为 |
| --- | --- |
| `AIRIM_RPC_DENY_FROM_SERVICE` | 公共 RPC perm 插件的额外拒绝调用方列表；MQ 始终拒绝 gateway |
| `AIRIM_NODE_ID` | 默认 mq-single；重启保持稳定，Compose 已设置 |
| `AIRIM_DATA_DIR` | MQ 身份文件、`engine/topics/` 分片日志和 `engine/runtime/` 状态日志；Compose 使用 mq-data 卷 |

MQ 复用 infra 公共 RPC perm 插件，按 `from_service` 校验调用方。所有 RPC 都拒绝 `gateway`，包括发布、管理查询、写操作和 GetNodeStatus；这项规则在服务入口默认启用，环境拒绝列表为空时仍生效。其他内部服务、mqctl 和综合管理平台后端使用普通 RPC 客户端直接调用。Compose 不向主机公开 MQ 端口，并默认关闭 MQ RPC 的 req/rsp 正文日志。

## 配置和命令行

mqctl 默认通过 nameserver 发现 MQ；`-addr HOST:PORT` 可用于显式连接。所有 flag 放在命令前，RPC 客户端自动附带 `from_service=mqctl`。配置及运维写请求必须带唯一 operation_id 和 reason；同操作重试沿用同一 ID 和完全相同的请求。资源更新的 expected_version 是 GetTopic/GetSubscription 返回的版本，创建时为 0。

```powershell
mqctl -data '{"topic_config":{"name":"device.events","partitions":16,"mode":1,"max_inflight_per_partition":1,"max_bytes":268435456},"operation_id":"create-device-events","reason":"initial setup"}' topic create
mqctl -data '{"subscription_config":{"id":"device-handler","topic":"device.events","target_service":"device","target_method":"HandleDeviceEvent","timeout_ms":5000,"retry_interval_ms":1000},"operation_id":"create-device-handler","reason":"initial setup"}' subscription create
mqctl topic list
mqctl -data '{"subscription_id":"device-handler"}' stats subscription
mqctl -data '{"subscription_id":"device-handler","expected_version":1,"operation_id":"pause-device-handler","reason":"maintenance"}' pause delivery
mqctl -data '{"operation_id":"pause-device-handler"}' operation get
```

JSON 使用 jjs-go，enum 数值 `mode=1` 表示 ordered，`mode=2` 表示 concurrent。较大的请求通过 `-file request.json` 或 `-file -` 输入。`mqctl -h` 列出命令别名，也可以直接使用 PB 中的方法名。列表返回不透明 next_page_token，下次原样作为 page_token 传入；单次最多 200 项，消息列表另有 4 MiB 响应预算。

配置、配置审计和配置操作幂等记录统一保存在 metakv 的单个 `/airim/mq/catalog` key，通过版本 CAS 原子提交，客户端使用长轮询追踪变化并在历史截断时重新读取。这样避免依赖 metakv 尚未提供的跨 key 事务及前缀 watch。目录归属保存在 `/airim/mq/owner`；独立数据目录无法加入同一部署，以免不同本地队列被随机负载均衡。

每个业务 topic 的每个分片对应一个裁剪后的 nsqd Topic；每个订阅在每个分片上对应独立 Channel。业务消息保留在共享分片日志中，各 Channel 独立消费和确认，读取不删除历史。消费进度是下一条待处理 offset，从 0 开始，按 `(subscription_id, partition)` 保存。

投递尝试、重试时间、单条完成状态、Channel 连续进度和运行控制操作记录，编码为 PB 批次写入 `engine/runtime/`。成功投递的完成记录和连续进度在同一条日志记录内原子提交，落盘后才释放 Channel 的在途归属。B 先完成时只记录 B 完成，不能让连续进度越过未完成的 A。启动重放状态日志形成内存投影，并校验进度没有越过缺失的完成记录。

## 发布与消费

```go
c := mqclient.NewClient("") // 通过 nameserver 发现 mq
_, err := c.Publish(ctx, &pb.PublishRequest{Message: &pb.Message{
    EventId: eventID, Topic: "device.events", PartitionKey: deviceID,
    EventType: "DevicePresence", SchemaVersion: 1, Payload: encodedEventPB,
}})
```

分片由 `FNV-1a(partition_key) % partitions` 决定，多分片 topic 必须提供非空 key。Message 使用通用 `repeated HeaderKeyValue` 保存完整 header 快照，MQ 从实际 Publish context 提取，自动支持未来新增的普通 header。投递时恢复快照，from_service 设置为 mq；消费者接收时按现有规则更新 call_from_id/call_id，req_id 保持不变。codec、packer、context-id、旧 deadline 和协议错误字段由 RPC 层按本次调用重新处理。

事务 outbox 应把 `mqclient.CaptureHeaders(ctx)` 和业务事件一起保存。后台发布前调用 `RestoreMessageContext` 恢复原上下文，直接通过 RPC 客户端发布。已接受消息的投递不受原请求取消或 deadline 影响。每条消息最多 1 MiB，header 最多 128 项、总计 32 KiB。

同 topic 内的 event_id 永久去重，重试不覆盖首次消息和 header。业务内容相同返回原位置，不同返回版本冲突。created_at_ms 是接收时间元数据，不参与内容去重。PublishBatch 最多 100 条，逐条返回结果，不是原子批次。

消费者实现普通 littlerpc 方法，使用公共请求响应即可。

```go
func (s *Server) HandleDeviceEvent(ctx context.Context, req *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
    // 在同一个业务事务中按 (subscription_id, event_id) 去重并提交业务修改。
    // req.OwnerEpoch 可用于接收端校验投递代次。
    return &mqpb.DeliveryResponse{Status: &mqpb.Status{Source: "device", Code: 0}}, nil
}
```

必须显式返回非 nil Status。code=0 表示业务已提交；业务错误 10000～20000 且 retryable=true 时退避重试，系统错误 -1 或不可重试结果保留为 BLOCKED。自动重试次数默认不限，达到 max_attempts 后仍保留消息。有序模式中 A 未完成，后续消息全部等待；并发模式按 topic 的 max_inflight_per_partition 执行，单节点总在途上限为 128。B 先完成会单独持久化，连续游标不会越过 A。

服务发现失败或没有消费者节点时可以安全自动重试。RPC 超时或其他结果不明确的传输错误，以及重启时遗留的 INFLIGHT，进入 BLOCKED，避免旧调用可能仍在运行时自动重叠投递。操作员确认消费者结果及幂等状态后调用 RetryDelivery；有序模式只允许重试当前头部消息。业务接收端仍需要事务去重；严格顺序状态还需校验业务序号或投递代次。

## 运维与当前边界

- 管理 RPC 覆盖 topic/订阅 CRUD、配置并发校验、消息与投递查询、积压统计、暂停恢复、重试、独立范围重放、节点状态及 DrainNode。源码和生成客户端列出全部方法。
- PauseDelivery 返回操作状态，已有调用排空前显示 PAUSING；可以按分片操作。修改投递目标需先全订阅暂停并完成排空。普通重放保持原事件 ID、header 和原订阅进度，业务去重可能让已经成功的事件直接返回成功。
- DrainNode 使用 GetNodeStatus 的 owner_epoch 作为 expected_version，摘除注册并退出进程。操作记录保存在数据卷，重启后可查询；单节点退出期间无法通过服务发现轮询该节点。Compose 的 unless-stopped 策略会重启已退出进程，维护停机应配合 compose stop。
- 管理操作成功记录和幂等信息持久化；管理调用日志同时记录失败结果。GetTopicStats/GetSubscriptionStats 提供当前积压及状态计数，速率历史、磁盘容量监控和平台图表需由后续监控接入补齐。
- 首版为单节点，支持本地进程重启恢复，未实现日志副本或跨节点接管。目录锁与 metakv owner 防止误部署成独立多副本。
- 发布确认前先同步消息文件，再通过临时文件、fsync 和 rename 提交磁盘尾部元数据；Linux 同时同步目录项。重启只保留已提交尾部，截去未确认追加；已确认区间缺失、截断或校验失败时拒绝启动，不跳过坏消息。状态日志使用相同持久化路径。
- 消息和状态日志都保留历史，尚未实现安全清理、状态日志压缩或模式/分片迁移。容量配置只计算业务消息 PB 字节，不含消息封装、校验、状态日志和文件元数据。offset 索引、去重索引和状态投影在内存中，历史增长也会增加内存及恢复时间；需要监控整个数据卷和进程内存。
- 上游来源、MIT 许可证和裁剪边界见 [UPSTREAM.md](../../internal/nsqd/UPSTREAM.md)。这是基于 nsqd 代码改造的 airim 队列核心，存储和确认语义包含项目扩展，不能作为兼容 NSQ 协议的替代发行版。
- nameserver 暂无租约清理，异常退出可能留下失效注册。重启使用稳定 node_id 更新原记录，发现失败不会确认或丢弃消息。
- GetMessage/ListMessages 返回授权管理员可读的原始 PB payload，限制条数和响应字节数；调用方应按事件类型解码。当前没有通用业务 PB 字段脱敏功能。

## 验证

```powershell
go -C infra test ./...
$env:AIRIM_MQ_INTEGRATION = "1"
go -C infra test ./service/mq -run TestProcessDiscoveryDeliveryRestartAndCLI -v
Remove-Item Env:AIRIM_MQ_INTEGRATION
```

集成测试构建并启动真实 metakv、nameserver、MQ 和消费者，通过服务发现发布、检查 A 失败阻塞 B、验证跨 JSON/PB 调用的 header 和链路、CLI 管理、正常注销，以及强制终止后的已确认消息和进度恢复，不依赖 Docker daemon。测试逐一验证 gateway 无法调用任何 MQ RPC，同时内部调用和 CLI 无需额外凭证即可使用。
