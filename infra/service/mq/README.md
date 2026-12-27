# MQ 服务

MQ 基于 NSQ v1.3.0 的 nsqd 服务端代码裁剪改造 Topic、Channel、Message，并扩展 go-diskqueue v1.1.0 磁盘后端，形成嵌入式队列核心，对外统一提供 littlerpc RPC。核心位于 `infra/internal/nsqd`，服务入口为本目录 `main.go`，共用 `infra/go.mod`。不启动 NSQ TCP/HTTP listener、nsqlookupd 或其他内部通信服务。

当前版本提供单节点持久化发布、event_id 去重、独立订阅、有序及并发投递、管理 RPC、Go 客户端、mqctl、服务发现和 Compose 部署。完整接口见[服务 PB](../../../pb/infra/mq/api.proto)，设计背景见 [MQ 设计](../../mq.md)。综合管理平台可以直接使用客户端或 RPC；本次没有新增平台页面。

## 启动

先启动 metakv，再启动 MQ。服务恢复日志、去重索引和消费状态，启动监听后接受新发布和调度投递。正常退出时先停止接收新工作，再排空在途工作。

```powershell
go -C infra install ./cmd/mqctl
docker compose -f infra/deploy/compose.yaml up -d --build metakv mq
```

本机运行时设置 `AIRIM_METAKV_HOST=127.0.0.1`，调用方设置 `AIRIM_MQ_HOST=127.0.0.1`，然后执行 `go -C infra run ./service/mq`。默认本地数据目录为 `data/mq`，可通过 `AIRIM_DATA_DIR` 修改。RPC 端口从根目录 services.json 读取。

| 配置 | 行为 |
| --- | --- |
| `AIRIM_RPC_DENY_FROM_SERVICE` | 公共 RPC perm 插件的额外拒绝调用方列表；MQ 始终拒绝 gateway |
| `AIRIM_NODE_ID` | 默认 mq-single；重启保持稳定，Compose 已设置 |
| `AIRIM_DATA_DIR` | MQ 身份文件、`engine/topics/` 分片日志和 `engine/runtime/` 状态日志；Compose 使用 mq-data 卷 |

MQ 复用 infra 公共 RPC perm 插件，按 `from_service` 校验调用方。所有 RPC 都拒绝 `gateway`，包括发布、管理查询、写操作和 GetNodeStatus；这项规则在服务入口默认启用，环境拒绝列表为空时仍生效。其他内部服务、mqctl 和综合管理平台后端使用普通 RPC 客户端直接调用。Compose 不向主机公开 MQ 端口，并默认关闭 MQ RPC 的 req/rsp 正文日志。

## 配置和命令行

mqctl 默认通过 DNS 发现 MQ；`-addr HOST:PORT` 可用于显式连接。所有 flag 放在命令前，RPC 客户端自动附带 `from_service=mqctl`。配置及运维写请求必须带唯一 operation_id 和 reason；同操作重试沿用同一 ID 和完全相同的请求。资源更新的 expected_version 是 GetTopic/GetSubscription 返回的版本，创建时为 0。

```powershell
mqctl -data '{"topic_config":{"name":"device.events","partitions":1,"mode":1,"max_inflight_per_partition":1,"max_bytes":268435456},"operation_id":"create-device-events","reason":"initial setup"}' topic create
mqctl -data '{"subscription_config":{"id":"device-handler","topic":"device.events","target_service":"device","target_method":"HandleDeviceEvent","timeout_ms":5000,"retry_interval_ms":1000},"operation_id":"create-device-handler","reason":"initial setup"}' subscription create
mqctl topic list
mqctl -data '{"subscription_id":"device-handler"}' stats subscription
mqctl -data '{"subscription_id":"device-handler","expected_version":1,"operation_id":"pause-device-handler","reason":"maintenance"}' pause delivery
mqctl -data '{"operation_id":"pause-device-handler"}' operation get
```

JSON 使用 jjs-go，enum 数值 `mode=1` 表示 ordered，`mode=2` 表示 concurrent。较大的请求通过 `-file request.json` 或 `-file -` 输入。`mqctl -h` 列出命令别名，也可以直接使用 PB 中的方法名。列表返回不透明 next_page_token，下次原样作为 page_token 传入；单次最多 200 项，消息列表另有 4 MiB 响应预算。

配置、配置审计和配置操作幂等记录统一保存在 metakv 的单个 `/airim/mq/catalog` key，通过版本 CAS 原子提交。MQ 通过 `metakv.WatchStream` 监听这个 key，短暂断线后按版本续订，历史截断时重新读取快照再续订。目录归属保存在 `/airim/mq/owner`。独立数据目录无法加入同一部署，以免不同本地队列被随机负载均衡。

## 逻辑分片、写入和确认

`Message.hash` 是发布方指定的 64 位无符号整数，随消息 PB 一起写盘。未指定和显式传 0 共用一条逻辑队列，包括不同 `partition_key` 的消息。旧日志中缺少 hash 的记录也按 0 处理。`partition_key` 保留原始业务标识供消费者读取。订阅各自维护进度。

| 模式 | 同一 hash | 不同 hash |
| --- | --- | --- |
| `ORDERED` | 只投递第一条未完成消息，成功确认后才能投递下一条。重试或阻塞期间保留队头 | 可以同时调用目标服务。批量回调中每个 hash 最多一条 |
| `CONCURRENT` | 允许同时投递多个批次，预取时尽量把相同 hash 的消息放在一起 | 共享订阅的并发预算，批内可包含多个 hash |

`partitions` 只设置物理日志数量。`hash % partitions` 选择日志，每条日志按 16 MiB 分段。同一文件里的 hash 1 和 5 有各自的逻辑队头。并发模式的 `max_inflight_per_partition` 限制每个订阅在一条物理日志上的在途 RPC 数。有序模式沿用配置值 1 表示每个 hash 只允许一条在途消息。全节点上限为 128 个在途 RPC。

例如同一日志按顺序追加 A1、A2、B1、B2。A1 失败时，B1 和 B2 仍可依次完成。持久化的连续游标停在 A1，另外保存 B1、B2 的完成记录。重启时从游标、例外记录和消息中的 hash 重建逻辑队列。A1、A2 成功后，连续游标一次越过 B1、B2，释放相应的记录。没有为每个 hash 创建文件或常驻协程。

升级时如果生产者从隐式的 0 改用业务 hash，且新旧事件间有严格的顺序要求，应先停发并排空旧积压。旧物理日志之间没有跨文件的全局顺序。Bot 商户回调按商户 ID 和机器人 ID 计算 hash，切换步骤见 [Bot 服务](../../../service/bot/README.md#消息与回调)。

[发布写入](publish.go)按物理日志合并多个请求，收集窗口为 2 ms，每批最多 256 条或 512 KiB，超出批大小的合法单条消息单独写入。每条日志的待写上限为 2,048 条或 8 MiB，满时返回 `MQ_BUSY`。写文件和刷盘期间不持有调度锁。在途的重复发布共享同一结果。

| 主题 `sync_mode` | 发布方收到成功的时点 | 消费进度 |
| --- | --- | --- |
| `SYNC`（0，默认） | 本批消息文件和尾部元数据完成同步 | 先记在途再调用。成功、失败和连续进度按批同步写入状态日志 |
| `ASYNC`（1，显式开启） | 已写入操作系统页缓存 | `retry_unknown=true` 的幂等订阅可先确认，后台先同步消息再写进度。其他订阅仍在调用前同步消息和在途状态 |

异步日志每 100 ms、累计写入至少 1,000 条、切换文件或正常关闭时同步。定时器间隔不保证刷盘的完成时间。异常退出会截去最后一个持久化尾部之后的记录，可能丢失已返回成功的异步发布，也可能重投已消费但进度未落盘的消息。清理只认已持久化的连续确认位置。主题创建后不能直接修改物理日志数、投递模式或同步策略。

## 已确认消息的保留与排查

- Topic 的可选字段 `retention_seconds` 默认 3,600 秒。显式设为 0 后，在下一次扫描中回收满足条件的完整文件。调整时用 `topic get` 读取当前配置，`topic update` 提交完整配置和当前版本。缩短保留期会永久移除到期的历史。
- 每 5 秒检查分片的普通订阅，按最慢的连续确认进度确定可清理前缀。暂停、重试、阻塞和未完成的在途投递都计入。没有普通订阅时保留原有数据。有限范围的重放只保护尚未确认的范围。若第 25 条卡住，26～30 的完成标记会保留，游标在第 25 条等待。
- 每个分片按 16 MiB 分段。整段满足条件后开始计时，活跃尾段要等写满或停止追加至少 5 秒。更改订阅集合会保守地重新计时。分段混有未确认记录时，前面的已确认记录也会继续占用磁盘。计时不采用生产者的消息时间。
- 先持久化新起点，再删除文件、位置索引和该段事件的去重索引。绝对 offset 永不回绕。释放后同一个 event_id 可能再次写入，消费者仍需幂等。旧格式磁盘队列可以原地升级，首次写入新元数据后旧版无法读取，回退需使用升级前备份。
- 运行状态日志累计约 64 MiB、距前次快照 5 分钟且有新记录，或回收消息段后，写入带校验的 `engine/runtime.snapshot`。原子替换并同步目录成功后才能删除已覆盖的日志。快照保留游标、未完成投递、缺口之后的完成记录和运行控制信息。
- `stats subscription` 的每个分片可查区间为 `[base_offset, next_offset)`。不指定起点的列表从现有最早位置读取。查询已过期的位置、使用过期分页令牌或请求过期范围的重放返回 `MQ_HISTORY_LOST`。连续确认前缀的状态由游标和消息重建，历史尝试次数及各次错误以日志为准。

```powershell
mqctl -data '{"topic":"device.events","partition":0,"page_size":10}' message list
mqctl -data '{"topic":"device.events","partition":0,"offset":25}' message get
mqctl -data '{"subscription_id":"device-handler","partition":0,"offset":25}' delivery get
mqctl -data '{"subscription_id":"device-handler","partition":0,"page_size":10}' delivery list
```

INFO 级别的 `mq pub` 和 `mq sub` 逐条记录时间、topic、event_id、hash、物理分片、offset、耗时和结果。批量回调通过 batch_id 关联，投递记录还包含订阅、目标、尝试次数、重试时间和状态码。body 直接取 payload 的前 512 个字节，附带原始长度和截断标志。可打印 UTF-8 直接输出，二进制用 Base64 表示。不会打印 RPC header。事件日志与队列数据分开管理，生产环境需要按日志增长量配置滚动和保留周期。

## 发布与消费

每个订阅通过 `timeout_ms` 设置单次消费 RPC 的超时，单条和批量调用均适用。允许范围为 1 至 3,600,000 毫秒（上限 3600 秒）。创建或更新订阅时，未设置、为 0 或超过上限都会被拒绝。已有订阅保持原值。需要等待流式响应结束的有序订阅，应预留完成业务写入和返回确认的时间。

`PublishBatch` 的各项可以携带独立的 `CaptureHeaders` 快照。MQ 校验并恢复每条消息的追踪信息，过滤旧身份和截止时间。无快照的项沿用批次 RPC 的请求头。单项头部无效仅拒绝对应消息，按顺序核对每一项的发布结果。

```go
c := mqclient.NewClient("") // 通过 DNS 发现 mq
_, err := c.Publish(ctx, &pb.PublishRequest{Message: &pb.Message{
    EventId: eventID, Topic: "example.order.status.v1", PartitionKey: orderID, Hash: orderHash,
    EventType: "OrderStatusChanged", SchemaVersion: 1, Payload: encodedEventPB,
}})
```

Message 使用通用 `repeated HeaderKeyValue` 保存完整 header 快照，MQ 从实际 Publish context 提取，自动支持未来新增的普通 header。投递时恢复快照，from_service 设置为 mq；消费者接收时按现有规则更新 call_from_id/call_id，req_id 保持不变。codec、packer、context-id、旧 deadline 和协议错误字段由 RPC 层按本次调用重新处理。

事务 outbox 应把 `mqclient.CaptureHeaders(ctx)` 和业务事件一起保存。后台发布前调用 `RestoreMessageContext` 恢复原上下文，直接通过 RPC 客户端发布。已接受消息的投递不受原请求取消或 deadline 影响。每条消息最多 1 MiB，header 最多 128 项、总计 32 KiB。

同 topic 内的 event_id 在消息物理保留期间去重，hash 参与内容校验，重试不覆盖首次消息和 header。业务内容相同返回原位置，不同返回版本冲突。created_at_ms 是接收时间元数据，不参与内容去重。PublishBatch 最多 100 条，每条独立提交并返回结果。

MQ 按订阅的 `target_service` 和 `target_method` 发起普通 LittleRPC 调用。单条投递使用 `DeliveryRequest`，批量投递使用 `DeliveryBatchRequest`。消费者在每次调用的响应中返回处理结果。

```go
func (s *Server) HandleDeviceEvent(ctx context.Context, req *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
    // 在同一个业务事务中按 (subscription_id, event_id) 去重并提交业务修改。
    // req.OwnerEpoch 可用于接收端校验投递代次。
    return &mqpb.DeliveryResponse{Status: &mqpb.Status{Source: "device", Code: 0}}, nil
}
```

必须显式返回非 nil Status。code=0 表示业务已提交；业务错误 10000～20000 且 retryable=true 时退避重试，系统错误 -1 或不可重试结果保留为 BLOCKED。自动重试次数默认不限，达到 max_attempts 后仍保留消息。有序模式只阻塞该 hash 的后续消息，连续游标会等待所有缺口得到确认。

服务发现失败或没有消费者节点时可以安全自动重试。RPC 超时或其他结果不明确的传输错误，以及重启时遗留的 INFLIGHT，默认进入 BLOCKED，避免旧调用可能仍在运行时自动重叠投递。操作员确认消费者结果及幂等状态后调用 RetryDelivery；有序模式只允许重试对应 hash 的头部消息。业务接收端仍需要事务去重；严格顺序状态还需校验业务序号或投递代次。

### 预取与批量投递

- `batch_size` 为 0 或 1 时使用单条回调。两种模式都可以设置 2～500，启用 [DeliveryBatchRequest / DeliveryBatchResponse](../../../pb/infra/mq/api.proto)。生产者 `PublishBatch` 每次最多 100 条。
- [调度器](schedule.go)由发布、回调结束、配置变更、手动重试或重试到期唤醒。每轮每条物理日志最多新增预取 4,096 个位置，遇到同一 hash 的长队列会继续向后寻找其他可投递的 hash。只对选入回调的消息读取正文，连续位置合并读。
- 每个回调只含同订阅、同物理日志的消息，达到条数或约 2 MiB 时停止装入，无需等满。原始 header 随各条消息传递，整个批次不继承某个用户的身份。调用方按输入顺序返回等长的逐项结果。用于聚合的批次可能按 hash 重排，不能根据最后一个 offset 推断确认范围。
- [投递器](batch.go)分别处理每一项。幂等订阅可开启 `retry_unknown`，允许对结果不明的调用重试。切换批量大小、投递目标或此选项前先暂停并排空订阅。接入实例见 [Message 私聊推送](../../../service/message/README.md#私聊推送)。

## 运维与当前边界

- 管理 RPC 覆盖 topic/订阅 CRUD、配置并发校验、消息与投递查询、积压统计、暂停恢复、重试、独立范围重放、节点状态及 DrainNode。源码和生成客户端列出全部方法。
- PauseDelivery 返回操作状态，已有调用排空前显示 PAUSING；可以按分片操作。修改投递目标需先全订阅暂停并完成排空。普通重放保持原事件 ID、header 和原订阅进度，业务去重可能让已经成功的事件直接返回成功。
- DrainNode 使用 GetNodeStatus 的 owner_epoch 作为 expected_version，排空并退出进程。操作记录保存在数据卷，重启后可查询；单节点退出期间无法通过服务发现轮询该节点。Compose 的 unless-stopped 策略会重启已退出进程，维护停机应配合 compose stop。
- 管理操作成功记录和幂等信息持久化；管理调用日志同时记录失败结果。GetTopicStats/GetSubscriptionStats 提供当前积压及状态计数，速率历史、磁盘容量监控和平台图表需由后续监控接入补齐。
- 首版为单节点，支持本地进程重启恢复，未实现日志副本或跨节点接管。目录锁与 metakv owner 防止误部署成独立多副本。
- 默认同步模式在发布确认前同步消息文件，再通过临时文件、fsync 和 rename 提交磁盘尾部元数据；Linux 同时同步目录项。重启只保留已提交尾部，截去未同步的追加；已确认区间缺失、截断或校验失败时拒绝启动，不跳过坏消息。状态日志使用相同持久化路径。
- 容量上限仅计算保留的业务消息 PB 字节。同步关注 `airim_mq_retained_messages`、`airim_mq_retained_payload_bytes`、`airim_mq_delivery_records`、`airim_mq_journal_bytes`、`airim_mq_subscription_cursor_lag_messages` 和磁盘可用空间。文件封装、运行状态、快照、日志都需要额外空间。长期未确认的缺口仍会增加内存占用和恢复时间。
- 上游来源、MIT 许可证和裁剪边界见 [UPSTREAM.md](../../internal/nsqd/UPSTREAM.md)。这是基于 nsqd 代码改造的 airim 队列核心，存储和确认语义包含项目扩展，不能作为兼容 NSQ 协议的替代发行版。
- 节点退出后，DNS 更新期间客户端可能仍持有旧地址。重启沿用稳定的 node_id，发现失败不会确认或丢弃消息。
- GetMessage/ListMessages 返回授权管理员可读的原始 PB payload，限制条数和响应字节数；调用方应按事件类型解码。当前没有通用业务 PB 字段脱敏功能。

## 验证

```powershell
go -C infra test ./...
$env:AIRIM_MQ_INTEGRATION = "1"
go -C infra test ./service/mq -run TestProcessDiscoveryDeliveryRestartAndCLI -v
Remove-Item Env:AIRIM_MQ_INTEGRATION
```

集成测试构建并启动真实 metakv、MQ 和消费者，通过服务发现发布、检查 A 失败阻塞 B、验证跨 JSON/PB 调用的 header 和链路、CLI 管理、正常排空，以及强制终止后的已确认消息和进度恢复，不依赖 Docker daemon。测试逐一验证 gateway 无法调用任何 MQ RPC，同时内部调用和 CLI 无需额外凭证即可使用。
