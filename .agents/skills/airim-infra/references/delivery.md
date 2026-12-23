# 异步投递与定时任务

先找最终记录的所有者，再确定哪一步承诺成功。私聊写入成功、MQ 接收事件、MQTT 调度通知、终端保存进度和用户已读都有各自的证据。

## 从业务提交到 MQ

1. 对照 [MQ 发布与消费](../../../../infra/service/mq/README.md) 确定 topic、订阅、确认模式和顺序范围。重投沿用同一 `event_id`，保持分区和 hash 一致。顺序消费检查同一 hash 是否被前一项阻塞。其他分组完成不能直接越过连续游标的缺口。
2. 事务可重跑时，每轮重新收集提示，提交后才发送。查实际服务的补偿语义。比如 [Message](../../../../service/message/direct.go) 只保存未确认提示，[通知客户端](../../../../infra/service/mq/client/notifications.go) 由业务方提供事件编码和失败记录，[Storage](../../../../infra/service/storage/events.go) 在提交后发布，失败再记录。核对提交与发布之间进程退出时靠什么补齐。需要与业务变更一起持久化的事件要明确设计事务边界。
3. 批量发布和消费按输入项核对结果。只重投未确认项，消费者用稳定业务键去重。启用 `retry_unknown` 先证明超时或崩溃后重复执行安全。`ASYNC` 写入页缓存后即可确认，异常退出时可能丢失尚未同步的数据。
4. [OutboxWake](../../../../infra/service/mq/client/outbox.go) 合并唤醒信号，恢复依赖服务自己的持久记录。`Run` 启动时排空，之后等唤醒或失败重试。按已知时间到期的记录可用 `RunAt`。排查时区分未确认表、MQ 订阅积压、回调已确认但用户仍未同步。

## 从 MQTT 连接到设备

- [MQTT](../../../../infra/service/mqtt/README.md) 每次 CONNECT 生成新签名和 nonce。多副本在 Valkey 上共同检查重放。连接复用同一设备 ID 时，旧连接迟到的关闭不能覆盖新连接。区分新建连接失败、已有连接可用和设备路由缓存失效。
- [设备记录](../../../../infra/service/mqtt/store.go) 与 [Valkey 缓存](../../../../infra/service/mqtt/cache.go) 按账号核对。完整设备列表与仅在线子集含义不同。批量拉取注意分页。业务投递还需确认有效登录。
- 发送到持有连接的实例时，用 `rpc.Discover` 匹配节点 ID，再核对设备和连接代次。`BatchPublish` 只处理本机连接，逐项看结果。仅在目标明确返回旧连接失效时按旧连接 ID 修正路由。网络超时不能推断设备离线。群订阅广播走各节点的 `PublishSubscription`。
- 业务重连补拉、撤回、已读及通知合并见[消息投递与同步](../../airim-biz/references/messaging.md)。

## 从计划到业务执行器

- 从 [cronjob 文档](../../../../infra/service/cronjob/README.md) 查五段表达式、时区、并发和结果语义。先看计划是否启用及生效版本，再按运行、分片、尝试查回执。一直等待派发时核对 [master](../../../../infra/master/master.go) 在 metakv 的租约、[调度任期](../../../../infra/service/cronjob/scheduler.go)、执行器发现和数据库状态。
- 新类型在目标服务 PB 声明内部 `ExecuteCronJob`，复用 [ExecuteRequest 与 ExecuteResponse](../../../../pb/infra/cronjob/api.proto)。用 [client.Execute](../../../../infra/service/cronjob/client/executor.go) 检查调用方、分片和截止时间。执行器校验业务参数，幂等键按运行和分片设计，重试沿用同一个业务操作。
- 在 [类型目录](../../../../infra/service/cronjob/executor.go) 登记服务、参数校验、`MaxExecutors` 和 `RetrySafe`。仅可安全重放的任务开启自动重试。结果未知时先核对业务记录，再决定补跑或在管理台处理。调度器接管不能证明上一轮未产生副作用。
- [内置计划](../../../../infra/service/cronjob/maintenance.go) 首次补齐缺项，保留管理员修改。`message.expire_streams`、`storage.expire_uploads`、`media.recover_uploads` 由各服务处理。调整计划前区分快速事件触发、本机修复循环和周期扫描。

## 选择验证

```sh
go -C infra test -v -count=1 ./service/mq -run 'Test(Batch500PartialRetryRestart|UnknownRPCResultBlocksOrderedPartitionAndRecovery)$'
go -C infra test -v -count=1 ./service/mqtt -run 'Test(BatchPublishOnlyTouchesLocalConnections|CloseConnectionTargetsOnlyOriginalSocket)$'
go -C infra test -v -count=1 ./service/cronjob -run 'Test(FiveFieldSchedule|MaintenanceDefaults|RPCBoundaries)$'
```

`TestMaintenanceDefaults` 需要隔离 PostgreSQL 和 `AIRIM_TEST_POSTGRES=1`。多进程选主接管测试见 [process_test.go](../../../../infra/service/cronjob/process_test.go)，需隔离 PostgreSQL 及 `AIRIM_TEST_POSTGRES=1`、`AIRIM_CRONJOB_INTEGRATION=1`。MQTT 多节点回归按 [test-compose.sh](../../../../infra/deploy/test-compose.sh) 准备独立的数据库、Valkey 和可用端口。
