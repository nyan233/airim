# message 消息服务

每个会话内使用递增的 `msg_id` 排序。客户端提交自己的 `session_token`，私聊使用 `peer_id`，群聊使用 `group_id`。新私聊消息要求双方已建立联系人关系且互未拉黑。群聊发言由 `group` 验证，历史开放给当前群成员。

## 结构化正文

`MessageContent` 是一个 PB `oneof`。请求中的 `kind` 必须与其中的正文类型匹配。

| `kind` | 正文分支 |
| --- | --- |
| 1 | `TextContent`，纯文字 |
| 2 | `RichTextContent`，包含文字和成员提及节点 |
| 3–6 | `MediaContent`，依次表示图片、音频、视频、文件。统一使用 `resource_id` 和可选说明 |
| 7 | `LinkContent`，原始 HTTP(S) URL、可选标题、说明和内嵌 PNG 图标 |
| 8 | `EncryptedContent`，私聊的协议标识、逐设备密文信封及加密媒体资源引用 |

网关发送文字的 JSON 形状如下。

```json
{
  "session_token": "…",
  "peer_id": 123,
  "client_msg_id": "example-1",
  "kind": 1,
  "content": {"text": {"text": "你好"}}
}
```

纯文字上限 8 KiB，序列化正文上限 12 KiB。外部链接由客户端提取预览和打开，消息服务只保留链接字段，不代为访问网站。普通链接的 `logo_png` 不超过 4096 字节，PNG 尺寸不超过 128×128；JSON 二进制字段使用 Base64。已有开发输入应切换到结构化正文。测试旧版本留下的本地消息数据时，使用新的开发数据库。

## 消息和同步

| 网关方法 | 用途 |
| --- | --- |
| `message/Send` | 发送超时后，沿用原 `client_msg_id`、类型和正文重试，返回同一消息 ID。 |
| `message/History` | 按 `before_msg_id` 倒序翻页，`cursor` 为本页最后一条 ID。 |
| `message/Sync`、`message/ConfirmSync` | 默认从当前设备已确认位置开始补拉，客户端落盘后确认页末位置。用 `after=0` 可重新拉取。 |
| `message/ListConversations`、`message/ListGroupConversations` | 发现私聊与群聊，读取最新消息、设备游标及自己的已读位置。 |
| `message/Revoke`、`message/CheckStatus` | 发送者可在五分钟内撤回，历史保留占位。客户端可查询消息的撤回状态及服务端检查时间。 |
| `message/MarkRead`、`message/GetReadState` | 账号多个设备共享自己的连续已读前缀和跳读区间。私聊双方均开启公开已读时可查看对方进度。 |

补拉使用带 `device_instance_id` 登录的令牌。消息 meta、PB 正文和通知使用一个数据库事务提交。MQTT 通知携带会话目标和可选 `msg_id`，设备按通知补拉，按 `event_id` 和消息 ID 合并。群通知分批遍历成员并记录进度。部署沿用当前单实例 MQTT。

密文消息保持与普通消息相同的排序和游标。信封使用设备 ID 和对应密钥包版本，初次提交时选中的对端设备均须在线。拉取时只返回当前设备的信封，未选中的设备读取占位。消息服务持久化密文，由客户端实现加解密与指纹核验。

当前桌面协议为 `airim-sealed-text-v1`（文字）和 `airim-sealed-media-v1`（媒体描述或链接 JSON）。二者都通过接收设备公钥 sealed box 加密并附发送者签名，不使用预先协商的 `ExchangeResponse.session_key`。媒体描述含独立 AES 文件密钥，该字段仅存在于端到端加密正文；外层 `resource_ids` 负责授权引用，不含密钥。

`message` 校验设备归属、公钥包版本及附件引用，接收客户端负责验证内部签名、会话与设备身份及解密。服务端不解密、不验证内部明文内容，12 KiB 正文上限适用于包含全部设备信封的整个加密正文。重试必须保持相同消息标识、密文和设备集合，不自动扩展到新增设备。算法、签名范围、密钥交付与安全限制见 [客户端 E2EE](../../docs/CLIENT_E2EE.md)。

[消息 PB](../../pb/message/api.proto) · [消息架构](../../docs/im-message-architecture.md)
