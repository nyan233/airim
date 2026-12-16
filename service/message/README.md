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

向网关发送文字时使用 `IM_SESSION_ID` 请求头，JSON 正文示例如下。

```json
{
  "peer_id": 123,
  "client_msg_id": "example-1",
  "kind": 1,
  "content": {"text": {"text": "你好"}}
}
```

纯文字上限 8 KiB，序列化正文上限 12 KiB。外部链接由客户端提取预览和打开，消息服务只保留链接字段，不代为访问网站。普通链接的 `logo_png` 不超过 4096 字节，PNG 尺寸不超过 128×128；JSON 二进制字段使用 Base64。已有开发输入应切换到结构化正文。测试旧版本留下的本地消息数据时，使用新的开发数据库。

## 机器人多块消息

`KIND_MULTI_BLOCK = 10` 只标识主表里的消息头。普通 IM 发送接口不接受这个类型。`SendAsBot`、`AppendBlock`、`FinishStream` 仅接受来自 bot 的内部 RPC。首块创建一条 `message_meta`，全部内容从块 0 起写入 `message_multi_block`。每个内容块都复用本服务的 `Kind` 和 `MessageContent`，不产生 `message_payloads` 副本。文本直接拼接，换行要写在文本内。

每次写入都登记 `message.block.written`，首块额外登记一次 `message.new`。用 `message/ListBlocks` 按会话和 `msg_id` 读取，首次不传 `after_block_id`，之后传上次连续保存的块号，单页最多 50 块。`has_more=false` 只表示已到当前末尾，收到 `type=end` 才算结束。发起人可用 `message/CancelStream` 主动停止。`is_finished` 和 `finished_normally` 只保存在服务端。首块满 24 小时后禁止新增块，启动时与每日零点自动补齐到期消息的结束块。

[机器人服务与演示](../bot/README.md) · [协议设计](../../docs/BOT_PLATFORM.md)

## 个人名片消息

[好友推荐](../user/README.md#个人名片与好友推荐) 使用新增的 `KIND_CONTACT_CARD` 和 `MessageContent.contact_card` 分支。甲把好友乙推荐给好友丙时，消息发送者是甲，私聊收件人 `peer_id` 是丙，名片内的 `contact_id` 是乙的用户 ID。[消息 PB](../../pb/message/api.proto) 中 `KIND_CONTACT_CARD = 9`，`contact_card` 使用字段 6。

```proto
message ContactCardContent {
  int64 contact_id = 1;    // 被推荐人的 Profile.id
  string user_avatar = 2;  // 公开头像地址，对应 Profile.avatar_url
  string user_name = 3;    // 昵称，对应 Profile.name
  string user_sign = 4;    // 被推荐人自定义的个性签名，取 Profile.signature
}
```

- **发送。** 首版支持好友间私聊。甲、乙、丙须为不同用户，甲与丙、甲与乙分别为有效好友且互未拉黑。服务端首次接受发送时按 `contact_id` 取得乙的公开资料，填充或校准三个展示字段。未设置的头像或个性签名按空字符串保存。不能将甲的私人备注、标签或自填内容当作乙的公开资料。
- **历史展示。** 名片保存发送时的资料快照，气泡显示头像、昵称、个性签名和「个人名片」。`user_sign` 为空时隐藏签名行。列表摘要为「[个人名片] 昵称」。重试同一 `client_msg_id` 先查幂等结果，重用第一次保存的快照，避免乙改名导致重复消息或指纹冲突。
- **查看和申请。** 丙点击名片，按 `contact_id` 打开乙的最新公开资料并刷新关系。若乙已更换头像、昵称或个性签名，资料页展示新内容，历史气泡保留原快照。丙确认后直接用乙的 `contact_id` 调用 [`contact/Apply`](../contact/README.md#从用户资料发起申请)。申请人由丙的登录会话确定，无需提交推荐人的 ID、原消息 ID 或名片展示字段。
- **撤回。** 按普通消息规则撤回后，原气泡和列表摘要替换为撤回提示，不能再从该消息打开名片。撤回不使已经获知的 `contact_id` 失效，也不撤销已提交的好友申请或已建立的好友关系。
- **兼容。** 沿用消息同步、去重和撤回流程。旧客户端对未知类型显示升级提示，仍可推进同步游标。私密发送模式下若尚未支持加密名片，明确提示且不自动降级。

## 消息和同步

| 网关方法 | 用途 |
| --- | --- |
| `message/Send` | 发送超时后，沿用原 `client_msg_id`、类型和正文重试，返回同一消息 ID。 |
| `message/History` | 按 `before_msg_id` 倒序翻页，`cursor` 为本页最后一条 ID。 |
| `message/Sync`、`message/ConfirmSync` | 默认从当前设备已确认位置开始补拉，客户端落盘后确认页末位置。用 `after=0` 可重新拉取。 |
| `message/ListConversations`、`message/ListGroupConversations` | 发现私聊与群聊，读取最新消息、设备游标及自己的已读位置。 |
| `message/Revoke`、`message/CheckStatus` | 发送者可在五分钟内撤回，历史保留占位。客户端可查询消息的撤回状态及服务端检查时间。 |
| `message/MarkRead`、`message/GetReadState` | 账号多个设备共享自己的连续已读前缀和跳读区间。私聊双方均开启公开已读时可查看对方进度。 |

补拉使用带 `device_instance_id` 登录的令牌。消息 meta、PB 正文和通知使用一个数据库事务提交。MQTT 通知携带会话目标和可选 `msg_id`，设备按通知补拉，按 `event_id` 和消息 ID 合并。群通知分批遍历成员并记录进度。私聊、群聊和流式消息提示共用 `user/client.PublishHint`，按在线设备的节点分组，通过 littlerpc 定向发送。跨实例重连验证见 [MQTT 进程测试](../../infra/service/mqtt/README.md#验证)。

密文消息保持与普通消息相同的排序和游标。信封使用设备 ID 和对应密钥包版本，初次提交时选中的对端设备均须在线。拉取时只返回当前设备的信封，未选中的设备读取占位。消息服务持久化密文，由客户端实现加解密与指纹核验。

当前桌面协议为 `airim-sealed-text-v1`（文字）和 `airim-sealed-media-v1`（媒体描述或链接 JSON）。二者都通过接收设备公钥 sealed box 加密并附发送者签名，不使用预先协商的 `ExchangeResponse.session_key`。媒体描述含独立 AES 文件密钥，该字段仅存在于端到端加密正文；外层 `resource_ids` 负责授权引用，不含密钥。

`message` 校验设备归属、公钥包版本及附件引用，接收客户端负责验证内部签名、会话与设备身份及解密。服务端不解密、不验证内部明文内容，12 KiB 正文上限适用于包含全部设备信封的整个加密正文。重试必须保持相同消息标识、密文和设备集合，不自动扩展到新增设备。算法、签名范围、密钥交付与安全限制见 [客户端 E2EE](../../docs/CLIENT_E2EE.md)。

[消息 PB](../../pb/message/api.proto) · [消息架构](../../docs/im-message-architecture.md)
