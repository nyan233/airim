# 消息投递与同步

从 [Message 契约](../../../../pb/message/api.proto) 和[服务说明](../../../../service/message/README.md)选择一种会话。用脱敏后的会话标识、`client_msg_id`、`msg_id`、设备和请求 ID 关联记录。排查多设备时区分发送设备、发送者其他设备和接收者。

## 写入与幂等

- [send.go](../../../../service/message/send.go) 与 [targets.go](../../../../service/message/targets.go) 处理会话和发送约束。私聊核对 `contact.CheckRelationship` 和 `user.GetChatPolicy`，群聊核对 `group.CheckAccess`。密文还要看目标设备和密钥。先确认是否是同一操作重试，再判断是否需要重新校验或重新生成快照。
- [store.go](../../../../service/message/store.go) 和[分片配置](../../../../infra/database/config/routes.toml)决定落库位置。`msg_id` 只在会话内排序。私聊双方定位同一会话，群聊使用群流对应的内部 ID。元数据、正文和多块内容需要相同分片。会话序号与消息一起提交。
- 请求超时后沿用原 `client_msg_id`、目标与内容。检查 [CheckStatus](../../../../service/message/sync.go) 或重试结果。事务重跑要丢弃上轮提示，回滚和幂等命中不重复投递。撤回、追加内容块、停止回复分别检查 [blocks.go](../../../../service/message/blocks.go) 和原消息状态，流到期由 [maintenance.go](../../../../service/message/maintenance.go) 处理。

## 已提交但设备没收到

| 观察位置 | 下一步 |
| --- | --- |
| [提交后发布](../../../../service/message/direct.go) | 私聊按接收账号、群聊按群事件发引用。按每项 MQ 回执判断是否写入 `message_push_retry`。部分成功只补发未确认项。客户端同步仍需覆盖提交后进程退出或异步提示丢失 |
| [私聊消费](../../../../service/message/push.go) | `message.private.push.v2` 批量回调 `HandlePrivatePush`。新消息可按会话合并。发送端已拿到响应，只排除相应的发送设备。检查同账号不同设备、排除条件不同的多条事件，避免合并吞掉较早的有效提示 |
| [群聊消费](../../../../service/message/group_push.go) | `group.ResolvePushTargets` 决定投递方式。小群按成员查设备，准备订阅期间仍按页取成员。就绪后向各 MQTT 实例发 `PublishSubscription`。检查 [Group 切换](../../../../service/group/delivery.go) 和 [订阅绑定](../../../../service/group/subscriptions.go)，已切换的群缩员后保持订阅模式 |
| [设备调度](../../../../infra/service/mqtt/batch.go) | 对照有效登录、在线设备、节点 ID 与连接代次。核对逐项失败和重投，明确离线的设备靠同步补齐。MQ 回执和 MQTT 调度均不能代表用户已读 |
| [Bot 分支](../../../../service/message/bot_events.go) | 确认对端是普通用户时跳过。提交后单独调用 `bot.PublishMessage`，没有由 Message 维护的 Bot 补发表。继续查[机器人回调](bot-call.md) |

## 设备保存、已读与内容可见性

- 对照 [服务端分页](../../../../service/message/sync.go) 与 [核心补拉](../../../../client/core/sync.go)。设备先持久化再 `ConfirmSync`。`BatchSync` 输入每个私聊本地已保存的 `after`，只有 `confirm_after=true` 才确认这个位置。重连、重复提示和历史页重叠时按会话和消息 ID 合并。跨页检查每个会话自己的进度。
- [已读](../../../../service/message/read.go) 按账号合并连续前缀与跳读区间。保留未读缺口。私聊查看对方进度还取决于双方共享设置。补拉、收到推送和页面实际可见需分别验证。
- 撤回后检查预览、历史、未读、已缓存内容以及通过该消息申请的新媒体授权。独立上传和该消息引用有不同生命周期，见[媒体授权](social-media.md)。

## 可复现的验证

```sh
go -C service/message test -v -count=1 -run 'Test(PartialPublishKeepsOnlyUnconfirmedHints|MixedPrivatePushKeepsLatestEligibleUpdatePerDevice|GroupBroadcastMergesByGroupAndKeepsOtherSender|MergeReadPreservesGapsUntilAnotherDeviceFillsThem)$' .
go -C client test -v -count=1 -run 'Test(MergedHintBatchSyncDurableCursors|OfflineRevocationAndDuplicateNotification|PendingMessageReplayedAfterRestart)$' ./core
```

隔离 PG 上加 `-tags integration` 运行 [TestPrivateHintsOnlyAfterCommit 和 TestPrivateMQRecoveryAndBatchSync](../../../../service/message/store_integration_test.go)、[TestGroupPushPromotion](../../../../service/group/delivery_integration_test.go)。双节点实际连接见 [TestProcessMQTTCluster](../../../../service/message/mqtt_cluster_test.go)，还需测试 Valkey、相应服务与进程测试开关。
