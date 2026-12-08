# message 私聊消息服务

私聊会话由两个数字用户 ID 确定，双方共享会话内的递增 `msg_id`。客户端请求携带自己的 `session_token` 和对方的 `peer_id`。新消息要求双方已建立联系人关系，且双方均未拉黑对方。原会话双方可以继续查询已提交的历史。

| 网关方法 | 用途 |
| --- | --- |
| `message/Send` | 接收文字（`kind=1`）或富文本（`kind=2`），正文上限 8 KiB。发送超时后，沿用原 `client_msg_id`、类型和正文重试，成功时返回原消息 ID。同一 ID 对应不同正文时返回冲突。 |
| `message/History` | 按 `before_msg_id` 倒序翻页，`cursor` 是本页最后一条 ID。 |
| `message/Sync` | 按设备游标升序补拉。显式传入 `after=0` 可重新拉取。默认用当前设备的确认位置。 |
| `message/ConfirmSync` | 客户端落盘后提交 `synced_through`，同一设备游标单调推进。 |
| `message/ListConversations` | 发现会话并取得最新消息位置、本设备游标和账号级已读位置。下一页使用 `next_conversation_id`。 |
| `message/Revoke` | 发送者可在发送后五分钟内撤回。撤回后拉取结果保留占位，历史正文被移除。 |
| `message/CheckStatus` | 查询最多 100 个消息的撤回状态，返回服务端的保守检查时间 `checked_at_ms`，供设备重连后复查缓存。 |
| `message/MarkRead` | 上报实际看过的连续前缀 `read_through`，或提交跳读区间 `ranges`。 |
| `message/GetReadState` | 读取多设备共享的账号级已读状态。只有双方都允许公开且互未拉黑时，才返回对方的已读位置。 |

补拉和确认要求使用带 `device_instance_id` 登录的令牌。客户端确认游标前保存整页消息，并以同一会话中的 `msg_id` 合并通知、发送响应和历史。富文本正文是由节点组成的 JSON 字符串，支持 `{"type":"text","text":"你好"}` 与 `{"type":"mention","text":"显示名","user_id":123}`，提及对象须为会话参与者。

消息 meta、正文和 MQTT 通知记录使用现有 sokv SQL 服务存入独立的 `message_*` 表。单个事务分配消息序列、写入正文和 outbox。通知通过设备专属主题发送，包含 `peer_id` 与可选的 `msg_id`，客户端收到后按需调用业务接口。服务重试通知时复用 `event_id`。离线设备重连后先发现会话并补拉，再检查上次校验时仍可能撤回的缓存消息。

当前运行范围为单实例 MQTT 下的普通私聊，正文保留。群聊、媒体授权、E2EE 和多实例 MQTT 路由分别随对应服务或基础设施上线。

[消息 PB](../../pb/message/api.proto) · [消息架构](../../docs/im-message-architecture.md)
