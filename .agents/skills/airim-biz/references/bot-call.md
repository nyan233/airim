# 机器人回调与音视频通话

## 机器人为何没回复

1. **先分清主体。** 从 [Bot PB](../../../../pb/bot/api.proto) 查方法的 `credential`。平台管理、商户、IM 用户和机器人程序各有凭据。核对 [安装授权](../../../../service/bot/install.go) 的接收模式、当前版本和主动发送权限。`reply_token` 限定回复范围，调用仍要用 `BOT_TOKEN`。
2. **找交接点。** Message 提交后调用 [bot.PublishMessage](../../../../service/bot/delivery.go)。检查是否符合私聊或群提及条件、安装是否有效、去重是否命中。消息提交后交接失败不会回滚消息，Message 不补发 Bot 通知。Bot 已受理时查投递记录和 MQ 确认。
3. **检查回调顺序与内容。** [有序订阅](../../../../service/bot/webhook_queue.go) 按商户和机器人分组，同一机器人跨会话按入队顺序处理。回调前按消息引用重新取可见内容。撤回、机器人自己的消息与 E2EE 密文等需检查过滤规则。
4. **区分 MQ 重投与商户处理。** [Webhook](../../../../service/bot/webhook.go) 每个事件最多尝试一次 HTTP。超时或响应不符合约定时检查 `dropped`，授权失效检查 `skipped`。商户按[回调协议](../../../../service/bot/README.md)验签、检查时间窗和去重，及时确认。回执正文不产生聊天消息。
5. **处理过期或竞争。** [回复资格](../../../../service/bot/reply.go) 按商户、机器人、发送用户共享，跨私聊与群聊。新的合格消息会替换旧资格。核对撤回、用户停止、授权变化和原消息时间。主动发送单独检查 `can_send_message`。
6. **检查流。** `StartStream` 沿用 `client_msg_id`，`AppendStream` 重试沿用 `client_block_id`。对照 [Valkey 流状态](../../../../service/bot/stream_state.go) 与 [Message 内容块](../../../../service/message/blocks.go)。追加期间轮换资格、旧写入者迟到和结束流并发都可能使状态变化。不能由旧回执推进新流。Valkey 临时状态丢失后不从投递历史恢复资格。

## 通话为何未接通

- [call](../../../../service/call/README.md) 处理一对一信令和占用。[Invite](../../../../service/call/calls.go) 检查关系与屏蔽，超时重发沿用原请求 ID。多端响铃核对 [delivery.go](../../../../service/call/delivery.go) 的在线路由、有效登录与响铃确认。
- [专用 Valkey](../../../../service/call/store.go) 原子确定双方占用及接听设备。只有主叫设备和成功接听设备可以交换信令，其他设备收到 `answered_elsewhere` 后应收起。重协商按 `generation` 和各方向 `seq` 检查重复、乱序与缺口。
- 客户端看 [Go 核心](../../../../client/core/call.go) 的独立事件路径。重连、前台恢复或 `call.resync` 后用 `Sync` 核对状态与存活。双方报告连接成功后开始计时。结束时 [message.RecordCall](../../../../service/message/call.go) 按 `call:<call_id>` 去重写入私聊历史。
- WebRTC 媒体走端点直连或 TURN。信令正常但无声、黑屏时查 [Flutter 媒体](../../../../client/desktop/lib/core/call_media.dart)、设备权限和连接状态。聊天代理不能代表媒体网络路径。日志只保留必要的状态、序号和错误分类，避免记录 SDP、候选地址、临时凭据和用户内容。

## 验证

```sh
go -C service/call test -count=1 -v -run 'Test(AnswerOnOneDevice|SignalReplayAndLiveness|MissedAndRetryHistory|NoBypass)$' .
go -C service/bot test -count=1 -v -run 'Test(WebhookRestrictionsAndSignature|WebhookAcknowledgementMetrics)$' .
```

[并发写入回归](../../../../service/bot/stream_state_test.go) 需要隔离的 `AIRIM_SESSION_TEST_VALKEY_ADDR`。[商户队列测试](../../../../service/bot/webhook_queue_test.go) 使用隔离 PG。`TestComposeCall` 在 client/core 的 integration 场景验证跨服务信令，真实音视频还要在目标设备上验证。
