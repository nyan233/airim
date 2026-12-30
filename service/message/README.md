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
| `message_revocation_heads`、`message_revocations` | 消息库各一张表 | 每个发生过撤回的会话一条最新序号，每条撤回一条记录，不含正文 |
| `message_push_retry` | 消息库单表 | 仅保存 MQ 未确认的私聊和群聊设备提示 |

[分片键](../../infra/database/routing.go)为会话内部 ID。私聊双方按较小、较大用户 ID 定位同一会话。群聊使用群流 ID 的相反数。[哈希函数](../../infra/database/shard.go)取有符号 ID 的补码，按小端序编码为 8 字节，计算 CRC32-IEEE 后对 256 取余。例如 `42` 落在 `247`，`-42` 落在 `097`。变更算法、编码或分表数都需要迁移数据。

同一会话的消息头、正文和内容块使用同一编号，读写这些数据只访问目标分片。会话序号和消息在同一事务中提交。设备提示的提交边界见下文。后台任务通过有过滤条件和条数上限的跨分片查询清理过期流。单个热点群仍落在一个分片。

[通知 Bot](bot_events.go)只在消息事务成功提交后执行。确认对端是普通用户的私聊跳过通知。候选消息、撤回和用户停止流式回复直接调用 `bot.PublishMessage`，只传消息引用和路由所需的提及用户 ID。回滚和幂等命中不会触发通知。`AIRIM_BOT_EVENTS=off` 可关闭此调用。

Message 最多等待 Bot RPC 2 秒，不等待商户 HTTP。调用失败只记日志，客户端仍收到已提交的结果。若提交后进程退出或 Bot 未收到请求，此次通知可能丢失，Message 不补发。MQ 发布和商户回调由 [Bot 服务](../bot/README.md#消息与回调)负责。升级不会再建、读取、迁移或删除旧的 `message_bot_outbox`。

## 私聊推送

[早期直推测试](../../docs/IM_MQTT_DIRECT_35.md)仍经过 database 中间件。改为直连 PostgreSQL 并换用 fib 后，[10 万台在线私聊压测](../../docs/IM_DM_100K_35.md)的两轮 400 QPS 短测均送达双方，450 QPS 时直推队列满，部分通知被丢弃。[批量推送复测](../../docs/IM_DM_BATCH_35.md)中，三轮 450 QPS 各持续 60 秒，收发双方共收到 162,000 次通知，无丢弃或重复，收件 P95 为 414～540 ms。切换到 [持久化 MQ 后复测](../../docs/IM_DM_MQ_35.md)，相同发起速率下三轮合计窗口内成功吞吐降至 225.31 QPS，收件 P95 为 9.69 秒。

[逻辑分片与异步批写复测](../../docs/IM_DM_MQ_HASH_35.md)的窗口内成功吞吐为 449.58 QPS，收件 P95 为 352 ms。上述压测均在取消发送本机回推前完成。后续单账号单设备压测应分别核对收件端送达和发送本机零回推，多端场景还要核对发送账号的其他在线设备。

1. [写入事务](direct.go)收集本次提交的事件。回滚和幂等命中不会发布，重试前清空上一轮事件。提交后 `PublishBatch` 每条私聊新消息或撤回只写一个事件，`partition_key` 是发送者，`peer_id` 是对端。新消息携带提交时的 `Entry`，包括可用的全部设备信封。已读和内容块仍按目标设备所属账号单独调度。
2. `message.private.push.v3` 使用一条物理日志，`message-private-push-v3` 按会话有序消费。私聊用两端用户 ID 从小到大拼成 `low:high` 再计算 MurmurHash3 64 位值。正反方向的新消息、撤回、已读、内容块共享同一 hash。一个 hash 同时只有一个队头在途，其他会话可并发。每批最多 500 个事件，MQ 通过 [HandlePrivatePush](push.go) 交付。
3. Message 将新消息与撤回分发给收发双方，按用户合并不同会话的更新。发起发送的设备已从 `Send` 得到结果，通过 `exclude_device_id` 排除该设备的新消息回推。来源设备 ID 不发到终端。撤回仍发给双方所有有效设备。已读回执在消费时复查双方共享设置。

   [投递正文](push_content.go)直接使用 MQ 中的消息。收件设备按 MQTT 在线路由和 User 有效登录过滤。每台设备只收到自己的密文信封，未选中的设备收占位。只有发送者本人可以看到自己的 `client_msg_id`。消费端无需再读消息库，也不维护消息头缓存。

   附件传资源引用和描述。流式回复传主消息，内容块仍按提示拉取。旧版引用事件、组装失败或聚合后的 `NotificationHint` 超过 60 KiB 时只发序号提示，客户端按本地游标补拉。

4. 同一 MQ 事件分发到两方时，任一方调度失败都保留原事件重试。客户端按会话和消息 ID 去重。MQ 确认表示调度已完成，设备保存进度由同步接口单独确认。

### 投递失败和升级

- 私聊和群聊主题显式启用 `ASYNC` 和 `retry_unknown`。正常接收只等写入页缓存。MQ 每 100 ms 或累计至少 1,000 条同步消息，滚动文件和正常退出也会同步。异常退出可能丢失尚未同步的提示，或重投已送达的提示。消息正文已在 PG 提交，可由客户端同步补齐。
- 发送接口在 PG 提交后等待 MQ 接收结果，单次发布超时 2 秒。MQ 只确认部分事件时，Message 仅把未确认事件（含原始消息体）写入 `message_push_retry`，启动或收到失败信号后补发，复用原事件 ID。无失败时不轮询该表。PG 提交与 MQ 发布之间仍有进程崩溃窗口，两者都无法保存提示时依赖客户端重连及每分钟一次的补同步。推送失败不改变消息写入结果。
- 观测 [Message 指标](direct.go) `airim_message_push_published_total`、`deferred_total`、`lost_total`、`consumed_total`、`notifications_total`、`retry_total`（同一前缀）。其中 `notifications_total` 统计合并后的用户通知任务，实际 MQTT 投递量还取决于设备数和本机过滤。在 MQ 查看订阅各分片积压和阻塞状态。当前主题初始容量为 8 GiB，按业务消息 PB 计量，MQ 默认在整段连续确认后再保留一小时，随后释放历史和对应的内存索引。详见 [MQ 清理和日志](../../infra/service/mq/README.md#已确认消息的保留与排查)。容量耗尽会导致新发布失败，补发记录随之增长。
- 有序消费依据 MQ 追加顺序。PG 提交后并发发布、失败补发、重放或结果未知的调用仍可能乱序或重复。撤回会删除 PG 正文并追加撤回记录，已写入 MQ 的原事件和补发表不会随之改写。迟到的正文不能覆盖本机已经收到的撤回占位。离线丢失撤回通知时，重连或定时同步按撤回序号补齐。MQ 的 INFO 事件日志仍记录载荷前 512 字节，可能包括正文。
- 旧版私聊 v1、v2 和群聊 v1 事件仍按原格式消费。旧主题和订阅保留，失败补发沿用原主题、载荷和事件 ID。新旧主题之间没有顺序保证。升级时先停写并排空旧积压和补发，再切换所有 Message 实例，确认新订阅就绪后恢复写入，避免旧实例收到新格式回调。MQTT 协议和客户端同步接口不变。
- [双节点进程测试](mqtt_cluster_test.go)暂停订阅，向同一用户的 500 个不同私聊各写一条新消息。恢复订阅后两台设备各收到一条含 500 个会话更新的通知。同一会话内的消息仍按队头顺序处理。

新库不建 `message_outbox`。升级不删除、迁移或重放旧表里的私聊提示。如需投递剩余提示，可在旧实例停写后先清空待办再切换。

## 群聊推送

群聊使用 [MQ 批量消费与分流投递](group_push.go)，不再创建、写入或扫描 `message_group_outbox`。切换方案、订阅生命周期和失败语义见[群消息订阅推送](../../docs/im-message-architecture.md#6-群消息订阅推送)。

PG 提交后，群消息正文只写一次 `message.group.push.v2`。`message-group-push-v2` 按群 ID 的 MurmurHash3 64 位值有序消费。Message 对批内的群 ID 去重，调用 `group.ResolvePushTargets`。小群直接使用返回的成员 ID。大群即使已有订阅，也按每页最多 100 人调用 `group.ListDeliveryMembers` 取当前成员，再筛选有效在线设备，定向调用 `BatchPublish`。这样异步更新的旧订阅无法单独授权正文投递。所有成员页共享同一份消息正文，排除各设备自己发送的消息，群推送省略 `client_msg_id`。成员查询和设备路由开销随群规模增加。

撤回与内容块仍逐事件发送提示。订阅就绪的群对这两类提示继续调用 `PublishSubscription`。

## 存量消息迁移

以下操作仅适用于现版将同一 PostgreSQL 实例内主库的旧表迁至消息库。已有相同分片布局时无需重做。原 sokv 文件需单独导入和核对。群通知切换单独按[订阅推送升级步骤](../../docs/im-message-architecture.md#失败恢复与切换)处理。

空库首次启动自动建表。默认库存在非空旧消息表且没有完成标记时，正常启动会拒绝切换。迁移适用于上一版本的完整表结构。更老的库应先用上一版本补齐字段。

1. 停止所有旧版 Message 副本及投递任务，备份数据库卷。确认附加库名单包含 `message`。
2. 在能直连该 PG 的环境中运行新版 Message 二进制并加 `-migrate`。容器中为 `/usr/local/bin/airim -migrate`，从源码运行可用 `go -C service/message run ./cmd -migrate`。使用和 Message 相同的 PG 环境变量和路由。
3. [迁移程序](migration.go)按原主键每批读取 32 行，保留会话 ID、序号、幂等键和已读状态。每批在目标库中事务提交。中断后保持旧库停写，重跑同一命令。重跑会核对已存在的行，遇到内容差异会报错。只有全部完成后才写入 `message_schema` 的版本 1。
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

每次写入都登记 `message.block.written`，首块额外登记一次 `message.new`。用 `message/ListBlocks` 按会话和 `msg_id` 读取，首次不传 `after_block_id`，之后传上次连续保存的块号，单页最多 50 块。`has_more=false` 只表示已到当前末尾，收到 `type=end` 才算结束。发起人可用 `message/CancelStream` 主动停止。`is_finished` 和 `finished_normally` 只保存在服务端。首块满 24 小时后禁止新增块，[cronjob](../../infra/cronjob.md#现有任务盘点) 默认每天 UTC 零点派发 `message.expire_streams`，由一个 Message 副本补齐到期消息的结束块。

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
| `message/BatchSync` | 一次最多 50 个私聊，每页所有会话合计最多 50 条消息。`positions` 中每项指定 `peer_id` 和本地已保存的 `after`。仅在 `confirm_after=true` 时确认该位置。各页按请求顺序返回。 |
| `message/ListConversations`、`message/ListGroupConversations` | 发现私聊与群聊，读取最新消息序号、最新撤回序号、设备游标及自己的已读位置。 |
| `message/Revoke`、`message/CheckStatus` | 发送者可在五分钟内撤回，历史保留占位。客户端可按撤回序号补拉或按消息 ID 查状态。 |
| `message/MarkRead`、`message/GetReadState` | 账号多个设备共享自己的连续已读前缀和跳读区间。私聊双方均开启公开已读时可查看对方进度。 |

单个会话的同步页和历史页先按序取消息头，再在同一事务内批量取本页正文，跳过撤回占位和多块消息。同步游标已到最新时直接返回空页。

会话列表按页批量读取当前账号的已读位置、当前设备的保存游标和每个会话的 `latest_revocation_seq`。群聊列表以 `group.ListMyGroups` 返回的成员关系和顺序为准。尚无消息的群也会出现在列表里，群流内部 ID 不返回客户端。

首次撤回在同一事务里标记消息、删除正文、递增会话撤回序号并记录变更。重复撤回沿用原结果。撤回记录随消息保留。`CheckStatus` 在校验会话访问权限后接受以下两种互斥的请求。

- 提供 `after_revocation_seq`（允许显式传 0）时，按序返回严格大于该值的至多 100 条撤回记录。客户端按连续的 `revocation_seq` 逐页处理，追至会话列表给出的序号。
- 提供 `msg_ids` 时，一次查同一会话的 1 至 100 个消息 ID，按请求顺序返回，保留重复项。任一消息不存在时返回 `MESSAGE_NOT_FOUND`。

**升级顺序。** 先升级所有 Message 写入实例，再发布新版客户端。启动时自动为现有 v1 消息库建表，沿用原分片路由。旧实例不会写撤回记录，新版客户端启用增量同步后应避免旧实例继续处理撤回。升级前的撤回仍在消息头中，已有缓存首次建立撤回游标时按 ID 核对一次。全新缓存直接从消息同步页获得撤回占位。旧版服务端省略最新撤回序号，客户端会继续按 ID 核对。

补拉使用带 `device_instance_id` 登录的令牌。消息 meta 和 PB 正文在同一数据库事务中提交。设备按会话和消息 ID 合并 MQTT 正文与同步页，游标只能跨过连续收到的消息或服务端确认的分页范围。推送调度在 Message 进程内运行。[定向推送](../user/client/notify.go)用 `mqtt.BatchListDevices` 和 `user.ListActiveSessionDevices` 分别向数据所属服务查询在线设备与有效登录。同批次的通知按节点合并，定向调用 `mqtt.BatchPublish`。遇到连接代次变更时，仅刷新并重投失败的设备和事件。跨实例重连验证见 [MQTT 进程测试](../../infra/service/mqtt/README.md#验证)。

密文消息与普通消息共用排序和游标。信封按设备 ID 和公钥包版本封装，首次提交由 [key](../key/README.md) 复核每台对端设备的登记、登录及密钥状态。离线设备通过同步补齐。推送和拉取时只返回当前设备的信封，未选中的设备读取占位。消息服务持久化密文，客户端负责加解密与指纹核验。

当 `user.GetChatPolicy` 返回发送方的 `require_e2ee` 时，普通私聊消息会在入库前被拒绝，错误码为 `MESSAGE_E2EE_REQUIRED`。检查在幂等命中之后执行。接收方的加密偏好不限制发送方。群聊、机器人和通话记录保持原有行为。

当前桌面协议为 `airim-sealed-text-v1`（文字）和 `airim-sealed-media-v1`（媒体描述或链接 JSON）。二者都通过接收设备公钥 sealed box 加密并附发送者签名，不使用预先协商的 `ExchangeResponse.session_key`。媒体描述含独立 AES 文件密钥，该字段仅存在于端到端加密正文；外层 `resource_ids` 负责授权引用，不含密钥。

`message` 校验设备归属、公钥包版本及附件引用，接收客户端负责验证内部签名、会话与设备身份及解密。服务端不解密、不验证内部明文内容，12 KiB 正文上限适用于包含全部设备信封的整个加密正文。重试必须保持相同消息标识、密文和设备集合，不自动扩展到新增设备。算法、签名范围、密钥交付与安全限制见 [客户端 E2EE](../../docs/CLIENT_E2EE.md)。

[消息 PB](../../pb/message/api.proto) · [消息架构](../../docs/im-message-architecture.md)
