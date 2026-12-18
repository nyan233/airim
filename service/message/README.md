# message 消息服务

每个会话内使用递增的 `msg_id` 排序。HTTP 客户端通过 `IM_SESSION_ID` 传递会话。网关将签名身份写入 RPC 头，message 直接读取用户主键和设备 ID。私聊使用 `peer_id`，群聊使用 `group_id`。新私聊消息由 `contact.CheckRelationship` 检查联系人关系，`user.GetChatPolicy` 检查双方账号状态和双向拉黑。群聊发言由 `group` 验证，历史开放给当前群成员。

### 私聊发送的校验开销

2026-12-17 在 35 的隔离环境中，用 16 对不同的已建立联系人关系的用户各发送一条新文本消息。按 HTTP `X-Request-ID` 关联 `message.Send`，再通过 RPC 的 `call_id` 与 `call_from_id` 统计同步校验调用。16 条均成功。

| 校验调用 | RPC 次数 | 主库查询次数 |
|---|---:|---:|
| `user.InspectSession` | 0 | 0 |
| `contact.CheckRelationship` | 16 | 16 |
| `user.GetChatPolicy` | 16 | 80 |
| 合计 | 32 | 96 |

每条消息查一次联系人关系、一次接收方资料、两次账号状态和两次会话偏好。与原流程相比，去掉了会话表与设备绑定查询，发送方状态校验移入聊天策略。统计范围不含 Valkey、事务控制、消息库读写和异步通知。本次验证调用次数，未测吞吐上限。

## 独立库与哈希分表

Message 通过 `ForTable(ctx, "message_schema")` 发现目标库。默认[路由](../../infra/database/config/routes.toml)把全部消息表放在 `message` 库，业务代码只使用逻辑表名。主库和消息库共享同一实例的内存与 WAL，连接池分开。[直连配置与启动](../../infra/database/README.md)说明了如何启用 PG。

| 逻辑表 | 物理布局 | 用途 |
| --- | --- | --- |
| `message_meta` | `message_meta_000` 至 `message_meta_255` | 会话序号、幂等、撤回、流式状态 |
| `message_payloads` | `message_payloads_000` 至 `message_payloads_255` | 普通正文 |
| `message_multi_block` | `message_multi_block_000` 至 `message_multi_block_255` | 流式内容和结束块 |
| 会话目录、群聊目录、设备游标、已读状态 | 各一张表 | 定位会话、分页和同步进度 |
| 群通知、Bot 业务事件 | 各一张表 | 按到期时间查询待办 |

[分片键](../../infra/database/routing.go)为会话内部 ID。私聊双方按较小、较大用户 ID 定位同一会话。群聊使用群流 ID 的相反数。[哈希函数](../../infra/database/shard.go)取有符号 ID 的补码，按小端序编码为 8 字节，计算 CRC32-IEEE 后对 256 取余。例如 `42` 落在 `247`，`-42` 落在 `097`。变更算法、编码或分表数都需要迁移数据。

同一会话的消息头、正文和内容块使用同一编号。发送、重试、同步、历史、撤回、状态检查和媒体授权都只查目标分片。会话序号和消息在同一事务中提交。群通知和需要转发给 Bot 的业务事件仍随这笔事务落库。后台任务通过有过滤条件和条数上限的跨分片查询清理过期流。单个热点群仍落在一个分片。

## 私聊推送

[早期直推测试](../../docs/IM_MQTT_DIRECT_35.md)仍经过 database 中间件。改为直连 PostgreSQL 并换用 fib 后，[10 万台在线私聊压测](../../docs/IM_DM_100K_35.md)的两轮 400 QPS 短测均送达双方，450 QPS 时直推队列满，部分通知被丢弃。

新消息、撤回、已读状态与私聊分块提示通过 [writeWithHints](direct.go) 在提交成功后交给进程内的推送协程。事务冲突重试时清空上次的提示，重复请求命中已有消息、重复撤回、已读状态无变化或事务失败时不再生成提示。已读状态发给自己的在线设备。对端回执须双方允许共享，投递前再次核实。

每个 message 实例启动 16 个推送协程，最多缓冲 2,048 份提示。一次私聊新消息通常产生两份。推送沿用服务生命周期，单次最多 5 秒。队列满时直接跳过本次提示，推送失败不影响已提交的消息，也不触发服务端持久化重试。进程退出、提交结果未知等情况也可能漏发。设备重连或在线期间每分钟通过[客户端核心](../../client/core/realtime.go)按游标同步。客户端按消息 ID 合并，不能假设通知按发送顺序到达。

[监控指标](../../infra/metrics/README.md)中，`airim_message_direct_pending` 包括排队中及执行中的提示，`airim_message_direct_dropped_total` 记录队列溢出，`airim_message_direct_failed_total` 记录投递返回错误。指标无法证明设备收到提示，压测另行核对真实 MQTT 收件。

新库不建 `message_outbox`。升级不删除、迁移或重放旧表里的私聊提示。如需投递剩余提示，可在旧实例停写后先清空待办再切换。群消息沿用 [message_group_outbox](delivery.go) 分页投递和重试，`message_bot_outbox` 仍用于后端 Bot 业务事件。

## 存量消息迁移

以下操作仅迁移同一 PostgreSQL 实例内主库的旧表。已有相同分片布局时无需重做。原 sokv 文件需单独导入和核对。

空库首次启动自动建表。默认库存在非空旧消息表且没有完成标记时，正常启动会拒绝切换。迁移适用于上一版本的完整表结构。更老的库应先用上一版本补齐字段。

1. 停止所有旧版 Message 副本及投递任务，备份数据库卷。确认附加库名单包含 `message`。
2. 在能直连该 PG 的环境中运行新版 Message 二进制并加 `-migrate`。容器中为 `/usr/local/bin/airim -migrate`，从源码运行可用 `go -C service/message run ./cmd -migrate`。使用和 Message 相同的 PG 环境变量和路由。
3. [迁移程序](migration.go)按原主键每批读取 32 行，保留会话 ID、序号、幂等键、已读状态、群通知和 Bot 业务待办。每批在目标库中事务提交。中断后保持旧库停写，重跑同一命令。重跑会核对已存在的行，遇到内容差异会报错。只有全部完成后才写入 `message_schema` 的版本 1。
4. 迁移进程成功退出后启动新版 Message。核对私聊双方与群聊历史、发送去重及待投递数量。原库保留旧数据。新库开始写入后回退旧版前需同步新增数据，避免丢失切换后的消息。

在仓库根目录执行 `go -C service/message test -tags integration -run 'TestMessageStoreMigration|TestStreamExpiryDatabase' -count=1 .` 验证临时数据库。提前配置专用 PG 并设置 `AIRIM_TEST_POSTGRES=1`，测试自动创建、清理独立 schema。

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

`KIND_MULTI_BLOCK = 10` 只标识主表里的消息头。普通 IM 发送接口不接受这个类型。`SendAsBot`、`AppendBlock`、`FinishStream` 仅接受来自 bot 的内部 RPC。首块在会话所属的 `message_meta_NNN` 创建一行，全部内容从块 0 起写入同编号的 `message_multi_block_NNN`。每个内容块都复用本服务的 `Kind` 和 `MessageContent`，不产生 `message_payloads` 副本。文本直接拼接，换行要写在文本内。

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

补拉使用带 `device_instance_id` 登录的令牌。消息 meta 和 PB 正文在同一数据库事务中提交。MQTT 通知携带会话目标和可选 `msg_id`，设备按通知补拉，按 `event_id` 和消息 ID 合并。群通知分批遍历成员并记录进度。私聊、群聊和流式消息提示共用 `user/client.PublishHint`，按在线设备的节点分组，通过 littlerpc 定向发送。跨实例重连验证见 [MQTT 进程测试](../../infra/service/mqtt/README.md#验证)。

密文消息保持与普通消息相同的排序和游标。信封使用设备 ID 和对应密钥包版本，初次提交时选中的对端设备均须在线。拉取时只返回当前设备的信封，未选中的设备读取占位。消息服务持久化密文，由客户端实现加解密与指纹核验。

当前桌面协议为 `airim-sealed-text-v1`（文字）和 `airim-sealed-media-v1`（媒体描述或链接 JSON）。二者都通过接收设备公钥 sealed box 加密并附发送者签名，不使用预先协商的 `ExchangeResponse.session_key`。媒体描述含独立 AES 文件密钥，该字段仅存在于端到端加密正文；外层 `resource_ids` 负责授权引用，不含密钥。

`message` 校验设备归属、公钥包版本及附件引用，接收客户端负责验证内部签名、会话与设备身份及解密。服务端不解密、不验证内部明文内容，12 KiB 正文上限适用于包含全部设备信封的整个加密正文。重试必须保持相同消息标识、密文和设备集合，不自动扩展到新增设备。算法、签名范围、密钥交付与安全限制见 [客户端 E2EE](../../docs/CLIENT_E2EE.md)。

[消息 PB](../../pb/message/api.proto) · [消息架构](../../docs/im-message-architecture.md)
