# AirIM 系统通知设计

**状态**　已实现 B 版客户端、服务端分流和管理台测试页。默认只启用 MQTT 路径，远程通道由部署者和设备用户分别开启。见[部署与验证](#部署与验证)。首期只有**聊天新消息（私聊、群聊）和新收到的好友申请**使用 `syspush` 兜底。朋友圈只用 MQTT 提示和客户端上线补拉。远程通道只接 Google Firebase Cloud Messaging（FCM）。[管理台单设备测试](#7-管理台系统推送测试)单独用于验证链路。

**核心决策**　Message 和 Contact 在各自的 MQ 消费回调中按设备投递 MQTT。确认目标设备离线时，才将符合条件的提醒写入独立的 MQ 主题。**`syspush` 只消费推送事件、调用 FCM、向 MQ 返回结果。** 客户端收到 MQTT 事件后自行决定是否调用系统通知管理器，两条路径不等待彼此的回执。

例如，同一账号的电脑在线、手机离线。电脑走 MQTT，手机有有效推送绑定才产生一条 FCM 事件。如果手机锁屏后仍能接收 MQTT，服务端对手机发送 **0 次 FCM**，即使手机最终选择静默。

**已选用 B 版紧凑列表。** 每个会话只保留一条聊天通知，显示最新一条消息的摘要和该会话的未读数。浏览器可分别打开 [Windows 桌面](syspush.prototype.html?platform=win)、[macOS 桌面](syspush.prototype.html?platform=mac)、[手机](syspush.prototype.html?platform=Android&variant=B) 和 [Web](syspush.prototype.html?platform=web&variant=B) 预览。原型使用本地示例，连续点击「模拟接收通知」可查看同一会话的更新效果。各平台的通知外观以真机为准。

## 1. 投递范围和链路

[一对一来电与通话通知](CALL_NOTIFICATIONS.md)由 Android 和 Windows 客户端根据实时通话状态显示。接听、拒接、挂断或主叫取消会更新或撤销同一条通知。它独立于聊天摘要，不走离线推送。Android 只在通话采集期间使用媒体前台服务。

| 业务事件 | 在线设备 | MQTT 无法投递时 |
| --- | --- | --- |
| 私聊、群聊的 `message.new` | 沿用消息同步和本机提醒 | 对确认离线且有资格的收件设备发送 `chat.new` 兜底事件 |
| 新的入站好友申请 | 刷新待处理申请和角标，按本机策略提醒 | 只对被申请人的符合条件的离线设备发送 `contact.requested` 兜底事件 |
| 朋友圈全部 `timeline.*` 事件，包括点赞、评论和动态更新 | MQTT 提示客户端刷新 | 放弃本次提示，上线补拉。永不写入推送主题 |
| 消息已读、撤回、补块，好友申请通过、拒绝、删除和其他关系变更 | 沿用各自同步规则 | 不走 `syspush`。其他业务默认也不接入 |

### 1.1 聊天通知的标题和摘要

**B 版每个会话只显示一条紧凑通知。** 左侧优先显示会话头像，远程通知或没有头像时使用应用图标。第一行显示会话名和未读数，时间靠右。第二行只显示最新一条有效未读消息的摘要，过长时省略。私聊本机优先用联系人备注，其次用对方昵称。远程使用对方昵称，不传本机备注。群聊用群名作标题，摘要前加最新一条消息的发送者名称。

本机通知和 FCM 兜底使用同一套文案。只有 1 条未读时直接显示会话名，2 条及以上在会话名后显示「（N 条未读）」。长会话名优先截短，保留未读数。不同会话各自显示，群里不同成员的消息合并到同一条群通知。

| 收到的消息 | 通知标题 | 通知正文 |
| --- | --- | --- |
| 私聊文本 | 小林 | 我到楼下了 |
| 私聊连续收到 2 条，最新为视频 | 小林（2 条未读） | `[视频]` |
| 群聊里几位成员共发了 3 条，最新为文本 | 周末骑行群（3 条未读） | 陈晨：明早八点出发 |
| 图片 | 小林 | `[图片]` |
| 带配文的图片 | 周末骑行群 | 陈晨：`[图片] 集合地点在这里` |
| 视频 | 小林 | `[视频]` |
| 群聊有 5 条未读，最新为文件 | 项目组（5 条未读） | 小林：`[文件] 会议纪要.pdf` |
| 文件名缺失 | 小林 | `[文件]` |

按[消息类型和内容](../pb/message/api.proto)生成摘要，使用纯文本显示。

- **文本和富文本**取可见文字。富文本按节点顺序拼接，保留可见的 @ 名称。换行和连续空白收为一个空格，过长时按完整字符截断并加省略号。
- **图片、视频和语音**分别使用 `[图片]`、`[视频]`、`[语音]`。有非空配文时在标识后加空格和配文。通知无需下载媒体。
- **文件**优先使用 `[文件] 文件名`，只取文件名和扩展名，去掉目录路径。无可用名称时显示 `[文件]`。文件名取自[附件元数据 `Asset.filename`](../pb/media/api.proto)，`MediaContent.caption` 只作配文，不把资源 ID 或下载地址当文件名。
- **其他类型**优先展示已有文字。链接取标题，缺失时显示 `[链接]`。名片、通话记录和暂无可见文本的多块消息分别用 `[名片]`、`[通话]`、`[消息]`。后续补块不重复提醒。
- **私密消息**仍遵守原有设备授权。只有目标设备本机成功解密并允许预览时，才按实际类型生成摘要。远程兜底固定使用 `AirIM` 和 `[私密消息]`，不上传解密后的文字或附件名。

**合并和清除规则**

- 同一设备上，同一账号的同一会话始终更新原通知，两条消息间隔多久都适用。按会话内 `msg_id` 选最新一条仍未读、未撤回且允许预览的消息。迟到消息可以改变未读数，不能覆盖更新的摘要。
- 未读数按当前账号在该会话中可见的未读来信统计。排除本人发送、已撤回和已读的消息，按消息 ID 去重。沿用[账号已读状态](../service/message/read.go)的连续已读位置和额外已读区间，保留跳读留下的未读消息。重复投递、补块和切换通道都不增加未读数。
- 本机或其他设备读掉部分消息，或最新消息被撤回时，收到状态更新的客户端静默刷新数量和摘要。还有未读就显示剩余消息中最新的一条，全部已读或没有可展示消息时移除通知。用户划掉通知不标已读，下一条新消息到达时仍显示会话的实际未读数。

例如，林夏依次发来文本、图片和文件。通知栏始终只有一条，最后显示「林夏（3 条未读）」和「[文件] 徒步路线.pdf」。文件撤回后改为「林夏（2 条未读）」和「[图片]」。在电脑上读完后，手机同步到已读状态即移除这条通知。

找不到会话名时标题用 `AirIM`，群聊缺少发送者名称时直接显示摘要。私密消息的远程提醒仍只显示固定占位文案。好友申请和管理台测试使用各自的固定文案，独立于聊天通知，不参与会话合并或计数。

### 1.2 投递链路

```mermaid
flowchart TD
    A[私聊或群聊新消息] --> B[Message 消费聊天 MQ 事件]
    R[新的入站好友申请] --> S[Contact 消费联系人 MQ 事件]
    B --> C[按目标设备投递 MQTT]
    S --> C
    C --> D{该设备的 MQTT 投递结果}
    D -->|已调度| E[完成该设备的投递]
    D -->|确认离线| F{允许远程提醒且绑定有效}
    D -->|暂时失败或结果未知| G[沿用原 MQ 事件重试]
    F -->|否| H[跳过提醒]
    F -->|是| I[MQ 主题 syspush.push.v1]
    I --> J[syspush 调用 FCM]
    J -->|确认或可重试错误| K[MQ 记录消费进度或安排重投]
    T[朋友圈 MQ 事件] --> U[Timeline 向在线设备发 MQTT 刷新提示]
    U -->|提示未送达| V[结束本次投递，客户端上线补拉]
```

[私聊](../service/message/push.go)沿用 `message.private.push.v3 → HandlePrivatePush`，[群聊](../service/message/group_push.go)沿用 `message.group.push.v2 → HandleGroupPush`，[好友申请](../service/contact/delivery.go)沿用 `contact.notifications.v1 → HandleNotification`。MQ 管持久化、消费进度和重试，MQTT Broker 管设备路由和实时投递。无需修改 Broker 来识别业务或调用 FCM。

`syspush` 只订阅推送主题。各业务服务决定哪些设备需要兜底，MQ 保存待发事件和重试进度，客户端展示结果留在本机。关闭远程推送时，原有 MQTT、本机通知和历史同步都能独立工作。

## 2. 业务服务按设备分流

### 2.1 保留逐设备结果

[`user.PublishHints`](../service/user/client/notify.go) 默认只查在线设备。[`Hint.Report`](../service/user/client/notify.go) 用来返回逐设备结果，`OnlyDevice` 把管理台测试限制在选中的设备。分发器检查每一页的归属和有效登录，整轮查询完成后才报告离线。

聊天新消息、新入站好友申请和管理台测试按需启用逐设备结果。调用 [`mqtt/BatchListDevices`](../pb/infra/mqtt/api.proto) 时省略 `online` 过滤，按用户翻完设备页，结合 [User 有效登录](../service/user/session_device.go) 过滤。在线设备仍按节点和连接 ID 批量调用 `BatchPublish`。在合并错误前保留原始输入、设备和结果的对应关系。其他调用方继续只查在线设备。

| 结果 | Message 或 Contact 的操作 |
| --- | --- |
| 目标设备已由 Broker 成功调度 | 该设备结束，不生成远程事件。无需等待 MQTT PUBACK、设备保存、通知展示或用户已读 |
| 有效设备明确离线 | 启用逐设备结果时直接用 `refresh=true` 查询，仍为 `ACTIVE` 且 `online=false` 时进入远程提醒筛选。没有在线设备时也能处理 |
| 连接代次冲突或目标返回 `MQTT_OFFLINE` | 沿用现有路由刷新和失败设备重投。新连接可用就走 MQTT，确认已离线才转 MQ。旧连接失效不能证明新连接也已断开 |
| `MQTT_BUSY`、RPC 超时、缺页或结果不完整 | 暂时失败或状态未知，走原投递重试。不能根据超时或在线列表缺项直接发 FCM |
| 设备注销、会话过期、账号不符、设备被排除 | 直接跳过该设备，不转 FCM |

[Broker 的成功结果](../infra/service/mqtt/server.go)表示已调度。若成功后进程才被回收，服务端不会追踪这条消息再补发 FCM，客户端恢复后通过[同步协议](CLIENT_CORE.md#发送和恢复)补齐。下一条消息按当时的连接状态重新分流。

### 2.2 聊天新消息

- **私聊**只提醒收件方。**群聊**沿用 Group 返回的当前成员名单和每页最多 100 人的分发流程，排除发送者的全部设备。按合并前的原始消息判断收件人，保留各自的来源事件 ID。
- Message 在入队前排除已读、已撤回和无权读取的消息，通过 User 批量检查免打扰、拉黑、有效会话以及允许远程通知的绑定。无绑定、关闭通知、平台不支持或已过期时跳过。撤回、已读、补块和旧版纯水位事件不产生新提醒。
- [私密消息](../service/message/push_content.go)只允许提交时选中且带对应信封的设备参与兜底。当前[设备选择约束](../client/desktop/lib/core/privacy.dart)仍要求初次发送时对端设备在线，未选中的设备不推送。
- 对符合兜底条件的普通消息，**Message 在推送入队前生成短标题和摘要**。文本取原事件的 `Entry`。发送者昵称、群名由 [User](../pb/user/api.proto) 和 [Group](../pb/group/api.proto) 提供。需要的显示字段随原始 `message.new` 事件保存快照，避免重投时因改名生成不同载荷。群消息复用同一份摘要，不逐设备回查。缺少资料按第 1.1 节降级，不阻塞聊天发送。
- **未读数由 Message 按收件账号和会话计算。** 仅为需要兜底的收件人批量计算未读快照，按第 1.1 节将数量写进 `title`，`body` 只放最新有效摘要。同一群的成员可以有不同的未读数，同一收件人的多台设备可复用该快照。推送事件重投时沿用首次生成的文案。`syspush` 只转发，不查已读状态、不维护计数。
- **文件名只取一次。** 客户端填写的 `MediaContent.filename` 在计算幂等指纹前清空。普通文件消息使用[发送时校验附件](../service/message/content.go)已取得的 [`Asset.filename`](../service/media/server.go) 去掉路径后写入 `Entry`。MQTT 客户端首次收到文件就能展示文件名，远程摘要也取同一值。私密附件不填此字段。
- 收件人和业务策略在入队时确定。之后重连、已读或撤回可能与在途提醒交错。首版用短有效期限制迟到提醒，点击后重新同步和校验。换绑、注销和权限关闭仍以发送时的有效绑定为准。

### 2.3 好友申请只提醒接收方

[`changeHints`](../service/contact/contacts.go) 按角色区分 MQ 事件。[`NotificationHint`](../pb/contact/api.proto) 对新申请增加 `application_version` 和 `applied_at_ms`，分别用于版本校验和计算提醒截止时间。

1. **标明新申请。** 仅当 `contact/Apply` 实际创建了新一版待处理申请时，将接收方那条 MQ 事件标为 `contact.requested`，携带申请人和 `application_version`。沿用同一个联系人主题和[补发记录](../pb/contact/model.proto)，不额外发布第二条事件。申请人自己的设备仍只收到普通刷新提示。
2. **按版本复核。** Contact 在兜底入队前检查关系仍为 `STATE_PENDING`、`requested_by` 是申请人、目标是另一方、版本匹配且未过期，并检查拉黑、登录和通知权限。重复申请未产生新版本、已处理、已删除或旧版本迟到均跳过。`contact.accepted` 和普通 `contact.changed` 不触发兜底。
3. **按设备投递。** 在线设备继续收到兼容现有客户端的 `contact.changed`，由客户端刷新申请列表。离线设备复用第 3 节的推送主题，固定显示「你有新的好友申请」，不携带申请人资料。若入队后申请已在其他设备处理，点击时以最新待处理列表为准。

### 2.4 朋友圈只做在线提示和补拉

[Timeline](../service/timeline/delivery.go) 保留现有互动收件箱和 `timeline.notifications.v1` 事件。可见性复核通过后，仅向在线设备发 MQTT 刷新提示。某台设备离线或本次 MQTT 发送失败就结束该目标的投递，继续其他目标。**不因 MQTT 失败重投整条朋友圈事件，不查询 FCM 绑定，不写入 `syspush.push.v1`。** 其他服务发出的 `timeline.invalidated` 同样不走兜底。

放弃即时提示不删除互动记录，也不改变业务写入后向原 MQ 交接失败时的补发机制。客户端上线、重连或恢复前台时按[朋友圈同步游标](TIMELINE.md#三种位置分开维护)补拉仍可见的提醒，刷新首页、最近一页和未读数，不逐条补弹旧提醒。

## 3. 由 MQ 可靠交接给 syspush

### 3.1 一台设备一条事件

[推送主题](../service/syspush/client/event.go) `syspush.push.v1`，采用 `SYNC` 持久化和 `CONCURRENT` 消费。订阅 `syspush-push-v1` 通过 LittleRPC 调用内部方法 `syspush/HandlePush`，首版用单条 [`DeliveryRequest / DeliveryResponse`](../pb/infra/mq/api.proto)。生产端按 [`PublishBatch`](../infra/service/mq/README.md#发布与消费) 每批最多 100 条发布。原有聊天主题和会话有序消费方式不变。

| 事件字段 | 约定 |
| --- | --- |
| `event_id` | 取来源主题、原事件 ID 和不可复用的设备绑定引用的稳定摘要。好友申请按申请双方和 `application_version` 标识同一次申请。测试使用测试 ID 作为来源。重投保持 ID 和载荷不变 |
| `event_type`、`schema_version` | 业务模板仅 `chat.new` 和 `contact.requested`。管理台另用 `syspush.test`，均为版本 1。其他类型不调用 FCM |
| `partition_key`、`hash` | 按不透明绑定引用分区，便于分散设备流量 |
| PB 载荷 | 公共字段为绑定引用和绝对过期时间。`chat.new` 另带第 1.1 节生成的 `title`、`body` 和用于合并展示的 `conversation_ref`，测试另带短编号。聊天从 `sent_at_ms`、好友申请从 `applied_at_ms` 起算，提醒在 120 秒后过期，重投不续期。申请本身的有效期不变 |

**区分事件去重和通知合并。** 每条新消息保留自己的 `event_id`，MQ 仍逐事件确认和重试。客户端与 Message 按同一规则生成 `conversation_ref`。对 `airim:1:<owner>:<device>:<key>` 的 UTF-8 字节做 SHA-256，取前 16 字节转小写十六进制并加 `chat-` 前缀。私聊 key 为 `p:<peer>`，群聊为 `g:<group>`。客户端另外按服务器和登录身份隔离点击及去重状态。同一会话的本机通知和远程通知复用它来替换原通知。不同会话即使重名也互不覆盖。此引用不包含可直接读取的账号、群号或会话名，不用作 MQ 去重键。

推送主题只携带展示所需的标题、摘要和投递字段，不复制完整 `Entry`、附件内容、密文信封、账号 ID、FCM 安装 ID（FID）、登录令牌或密钥。绑定引用只能由内部发送端解析。[MQ 日志](../infra/service/mq/eventlog.go)对聊天和推送主题的发布、消费均省略载荷内容，保留事件 ID、大小、耗时和结果。

### 3.2 发布确认与消费重试

1. **Message 或 Contact → 推送 MQ。** 每个原始输入涉及的在线投递完成、应跳过的目标已排除、需要兜底的事件都取得 MQ 发布确认后，才确认该输入。按 [`PublishConfirmed`](../infra/service/mq/client/outbox.go) 的方式逐项核对状态和位置。Message 仅重试受影响的输入，Contact 单条回调沿用 `CONTACT_PUSH_RETRY`。已入队项重发使用原 ID，由 MQ 在保留期内去重。若重算未读时发生跨端已读，MQ 返回已持久化的原记录位置和内容冲突。Message 仅对相同事件 ID、正确主题、已确认重复且带位置的冲突接受首次快照。仍在写入的冲突继续等待重试。
2. **推送 MQ → `syspush`。** MQ 接管后，业务服务无需等待 Google。FCM 慢或失败只影响推送订阅。若推送主题本身无法写入，原业务事件可能等待重试，需监控容量和积压。已过期的提醒直接跳过，不影响聊天记录和好友关系。
3. **`syspush` → FCM。** 校验调用方、主题、订阅、模板、版本和截止时间，通过 User 解析仍有效的绑定。聊天直接使用事件中的标题和摘要，好友申请和测试使用固定模板。`syspush` 不读取聊天记录、联系人、群资料或附件。FCM 的 [TTL](https://firebase.google.com/docs/cloud-messaging/customize-messages/setting-message-lifespan) 只取剩余时间。每次消费至多发起一次外部请求，结果按下表交还 MQ。

| 消费结果 | 返回给 MQ 的处理 |
| --- | --- |
| FCM 已受理 | 返回显式成功状态，记录受理。设备是否展示仍未知 |
| 已过期、绑定已失效或明确永久拒绝 | 记录终止原因并确认消费。`UNREGISTERED` 通知 User 只停用对应绑定代次 |
| 发出请求前的临时故障，或 FCM 明确允许重试 | 返回业务错误码和 `retryable=true`，由 MQ 退避重投。每次重投重新检查有效期和绑定 |
| 请求可能已发出但结果不明 | 返回显式不可重试的业务错误并告警，不自动重发。订阅使用 `retry_unknown=false`，消费 RPC 回包丢失时按 MQ 的 `BLOCKED` 流程核对，过期后重放只做清理 |

[MQ 的消费规则](../infra/service/mq/delivery.go)要求返回非空状态，只有业务错误码配合可重试标记才触发业务重试。现有[聊天提交后发布](../service/message/direct.go)和原主题 `ASYNC` 写入的故障窗口仍存在，新增主题的持久化保证从它确认接收开始。

**重复边界。** 原事件因另一台设备失败而重投时，会重新查询路由。若设备在两次投递间上下线，同一条消息可能先后走过 MQTT 和 FCM。MQ 只去重相同的推送事件，跨通道无法保证只弹一次。首版接受这个小窗口，不为此增加逐消息回执或服务端任务表。

## 4. 接口和数据归属

**User 管设备绑定，Message 和 Contact 各自决定是否兜底，`syspush` 只负责发推送。** 相关接口见 [User](../pb/user/api.proto) 和 [syspush](../pb/syspush/api.proto)。复用 [User 设备会话](../service/user/session_device.go)和[会话偏好](../service/user/preferences.go)。各服务通过所属服务 RPC 访问数据。

| 服务方法 | 可见性 | 用途 |
| --- | --- | --- |
| `user/RegisterPushEndpoint`、`user/UnregisterPushEndpoint` | external | 当前 IM 设备注册、刷新或撤销 FCM 绑定。账号和设备取自网关签名身份 |
| `user/BatchPushTargets` | internal | 为 Message、Contact 和 admin 返回符合策略的设备绑定引用，不返回 FID。管理台页面只展示设备摘要和远程可用性 |
| `user/ResolvePushEndpoint`、`user/InvalidatePushEndpoint` | internal | 供发送端按绑定引用获取有效 FID、平台、应用配置和语言，或按代次停用失效绑定 |
| `syspush/HandlePush` | internal | 唯一的推送入口，接收指定 MQ 订阅的回调，返回消费结果。无面向客户端或管理台的发送接口 |

User 在 `user_push_endpoints` 保存安装实例、账号、设备、应用配置、平台、加密 FID、通知权限、语言、绑定引用和生效时间。安装实例换绑、换账号或撤销后重开时生成新引用。重复注册同一有效绑定保持引用稳定。旧消息不能发给新绑定，旧代次的注销和失败响应不能删除新绑定。

- 绑定随登录和设备权限生效。注册时验证当前设备、安装标识格式和应用配置，同一应用配置下一个 FID 同时只绑定一个账号。退出、禁用、关闭远程提醒或失去通知权限后停用，断网时本机先撤销，联网再按旧代次补偿。解析时再次检查有效登录和绑定状态。
- 在 `service/syspush` 建独立 Go 模块，`pb/syspush/api.proto` 声明 `SERVICE_KIND_BIZ` 和内部方法。沿用 LittleRPC、`airim.common.Status` 和原始 `source/code/message`。仅 external 方法经 Gateway 暴露。对含绑定凭据的 RPC [隐藏请求及响应日志](../infra/rpc/access_log.go)。

## 5. 客户端独立处理本机通知

客户端只根据本机收到的消息、可见性和用户偏好决定提醒。调用系统通知管理器成功、失败或主动静默都留在本机。无需向 `syspush` 报告结果，也无需查询服务端是否已发过 FCM。

| 客户端 | MQTT 和本地通知 | MQTT 确认断开后 |
| --- | --- | --- |
| Android | 后台默认保持同一条 Go MQTT 连接。进程能执行且网络可用时，通过 `NotificationManager` 展示聊天通知 | 满足 [FCM 运行条件](https://firebase.google.com/docs/cloud-messaging/android/get-started)且注册有效时用 FCM。无 GMS 的国行设备依靠 MQTT，恢复后补拉 |
| IM Web | 持有设备锁的标签页维持 MQTT，后台标签页可请求 Service Worker 展示通知 | 支持 FCM Web 的浏览器通过 Service Worker 接收。关闭页面后仍有机会收到，浏览器完全退出时不保证 |
| macOS | 失焦、最小化或选择驻留时保持 MQTT，使用 `UNUserNotificationCenter` | 允许离线提醒并已配 Apple 推送能力时，FCM 经 APNs 送达 |
| Windows | 最小化或驻留托盘时保持 MQTT，使用 `flutter_local_notifications` 的 WinRT Toast 和 COM 激活 | 原生端本期无 FCM，进程退出后下次启动补拉。可单独启用 Web 端的 FCM |
| iOS | 前台保持 MQTT，进入后台时完成必要保存并主动断开，恢复后重连 | 通过同一套 FCM 服务发送可见通知，由 APNs 送达。没有 Apple 推送配置时只能恢复后补拉 |

### 5.1 界面与连接

桌面端的[轻量托盘进程提案](CLIENT_TRAY_HOST.md)把提醒决策与[媒体缓存](CLIENT_IMAGE_CACHE.md#9-桌面多进程缓存)交给常驻 Go 宿主。点击聊天通知恢复聊天 UI，接听则只启动独立的通话进程。两个入口各自通过 UDS + Protobuf 与宿主通信。通知和来电只探测本地有效的个人头像，不触发联网、续期或唤醒聊天 UI。未命中或无法及时取得时直接用应用图标或首字。通话进程无权读取缓存目录。当前桌面端仍通过 Flutter 驻留。

[Flutter 的 `setActive`](../client/desktop/lib/core/chat_model.dart) 通过 `runtime/SetRealtimeMode` 区分前台、后台驻留和暂停。[Go 核心](../client/core/runtime.go) 继续兼容旧宿主的 `SetActive`。新宿主按平台和界面生命周期一次提交运行状态，核心在同一把锁内更新，避免先断再连。下表只描述客户端运行策略，实际连接状态由 MQTT 单独记录。

| 运行状态 | 进入条件 | 连接和界面行为 |
| --- | --- | --- |
| `FOREGROUND` | 当前会话宿主可见 | 连接、订阅、补拉，按页面可见性上报已读 |
| `BACKGROUND` | Android 切到后台或锁屏，桌面失焦或驻留 | 复用连接，断线时按原策略重连。继续处理消息、撤回和读状态。暂停界面刷新任务、动态首页和自动已读 |
| `SUSPENDED` | iOS 进入后台或宿主显式停止运行时 | 关闭连接和重连循环，保存本地状态。登录仍有效时可接受远程兜底 |

仅进入 `SUSPENDED` 时主动暂停连接。短暂失焦、弹出权限框、窗口最小化不能反复重建 MQTT。退出登录、会话失效和切换账号先停止旧任务，再开启新账号的运行时。恢复时订阅成功后补拉，沿用现有重连退避，批量恢复时加入随机抖动。首版保持 Go 和 Web 的 20 秒 Keep Alive，测量锁屏耗电、唤醒次数和实际断线时延后再调整。

### 5.2 Android 默认接收与断线兜底

**Android 只保留默认模式和兜底模式。** 登录后退到后台或锁屏，默认沿用现有 MQTT 连接。用户可在手机系统中自行决定是否让 AirIM 驻留。AirIM 不为 MQTT 启动前台服务或后台服务，不显示常驻通知，也不提供增强模式开关。

1. 登录后建立 MQTT 连接。切换应用或锁屏时直接进入 `BACKGROUND`，无需用户在 AirIM 中开启后台接收。回到前台时复用有效连接，发现断线则重连、订阅并补拉。前后台切换本身不触发 FCM。
2. 在同一进程内由应用级宿主管理可复用的 FlutterEngine、[NativeCore](../client/desktop/lib/core/native_core.dart) 和 [StateHost](../client/desktop/lib/storage/state_host.dart)。Activity 只挂接界面。Activity 重建期间保留引擎及存储 isolate，通知桥接使用应用上下文。界面和 FCM 回调不得另开第二个聊天运行时、SQLite 写入者或 MQTT 连接。
3. 登录后在可见页面统一申请 [Android 13+ 通知权限](https://developer.android.com/develop/ui/compose/notifications/notification-permission?hl=zh-cn)。拒绝时更新绑定的全局权限，之后可在通知设置中手动开启。后台收到符合第 5.3 节条件的事件后调用 [`NotificationManager.notify`](https://developer.android.com/develop/ui/compose/notifications/create-notification)，点击才打开对应页面。关闭通知不影响同步和未读。
4. 在 [Android 8+](https://developer.android.com/develop/ui/compose/notifications/channels?hl=zh-CN) 上，聊天、好友申请和测试通知共用高重要性的「消息与提醒」渠道。沿用原聊天渠道 ID `airim_chat`，升级时保留用户的悬浮和锁屏选择。旧版已创建的其他渠道可能仍在系统列表中，客户端尊重之前单独关闭的类别。合用渠道不改变会话合并、通知标识和点击目标。

**我 → 通知设置** 提供以下引导。

- 点「悬浮与锁屏通知」直达「消息与提醒」，只需配置一次。用户自行决定锁屏是否展示消息内容。系统通知总权限不代表厂商的悬浮和锁屏开关已打开。
- 点「省电策略」可查看后台运行限制。未配置 FCM 且仍受电池优化限制时，由用户主动发起[电池优化豁免申请](https://developer.android.com/training/monitoring-device-state/doze-standby)，系统弹窗由用户确认。豁免可能增加耗电。如果系统不支持对应入口，尝试打开应用信息。返回前台时重读通知权限和系统电池优化状态，厂商额外限制需在系统中确认。
- 「发送本机测试通知」使用同一渠道，无需经过服务器。验证后台 MQTT 收信时，将应用退到后台，再从管理台向该设备发送测试通知。

用户可按机型在最近任务中锁定 AirIM，或在系统电池设置中允许后台运行。两者均为可选操作。系统仍可能[冻结缓存进程](https://source.android.com/docs/core/perf/cached-apps-freezer)，也可能在 [Doze](https://developer.android.com/training/monitoring-device-state/doze-standby) 期间暂停网络。进程留在内存中不能保证实时收信。客户端不尝试自行拉起进程。

**兜底模式**　设备可预先向 User 注册 FCM。只有聊天新消息和新入站好友申请按第 2 节的离线规则入队。手机完全断网时 FCM 也无法立即送达。[系统设置中强行停止应用](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages)后需要用户重新打开。缺少 GMS、未启用 FCM 或无法送达时，连接恢复后补拉。

### 5.3 客户端提醒规则

- **触发。** 在 [Go 核心](../client/core/realtime.go)和 [Web 核心](../client/web/src/core/core.ts)合并 MQTT 新消息并保存后，由宿主异步处理。MQTT 只带水位时先补齐对应消息。首次同步、翻页和纯重连补拉只更新数据和未读，避免断线后逐条重放系统通知。
- **过滤。** 本人消息、已读、已撤回、免打扰、被拉黑、已退群或无法解密的占位消息不提醒。当前会话实际可见时静默，前台其他会话显示应用内提示，后台或最小化时调用系统 API。系统调用失败不影响保存和同步。
- **展示。** 复用 [Flutter 会话标题和消息文本](../client/desktop/lib/core/chat_model.dart)及 [Web 会话预览](../client/web/src/chat.ts)的数据，按[标题和摘要规则](#11-聊天通知的标题和摘要)组装本机通知。附件类型以消息的 `kind` 为准。旧消息缺少文件名时，可用 [Flutter](../client/desktop/lib/core/media_transfers.dart) 或 [Web](../client/web/src/core/media.ts) 已取得的授权附件元数据。仍取不到时直接显示 `[文件]`，不等待下载，不因补齐名称再次响铃。遵守系统的锁屏预览设置。
- **合并。** 先按服务器、账号、设备、会话和消息 ID 去重，再从合并后的会话状态取未读数和最新有效摘要。按 `conversation_ref` 更新同一条系统通知，避免用收到的 MQTT 事件数或弹窗次数累加。已读、撤回和重连补拉只校正或清除已有通知，不重新弹出已划掉的提醒。远程事件按 `notice_ref` 去重，系统已自动展示的通知不再由应用重复弹出。
- **好友申请。** 收到 `contact.changed` 后[刷新联系人](../client/core/contacts.go)，仅对新增的有效入站申请提醒。按当前账号、申请人和申请版本去重。首次同步、纯补拉、本人发出的申请和申请通过提示都不触发新的申请通知。
- **点击。** 本机聊天通知可定位本地会话。远程通知先恢复当前身份并补拉，聊天打开会话列表，好友申请打开待处理申请列表。账号不匹配时不得打开旧账号内容。只有[消息实际可见](../client/desktop/lib/ui/mobile_shell.dart)才调用 `MarkRead`。

### 5.4 Web、macOS 与 Windows

**Web**　[LiveSession](../client/web/src/core/session.ts) 沿用 [Web Locks 和 BroadcastChannel](../client/web/src/core/vault.ts) 的设备接管流程。仅持锁页消费 MQTT 和提交本地通知。页面可见且有焦点、当前会话匹配且消息可见时静默。接管先停旧实例，丢弃旧代次回调。无锁支持时用 IndexedDB 唯一键仲裁一次展示。临时会话和演示模式不注册持久 FCM。

- 用户点击开启后申请浏览器授权，检查 HTTPS、Notifications 和 Service Worker。仅开启远程兜底时检查 FCM `isSupported()`。将自有 worker 打包到生产路径 `/static/imweb/firebase-messaging-sw.js`，scope 限于 `/static/imweb/`。开发环境按 Vite base 计算。worker 文件稳定命名并可重新验证缓存。页面在 MQTT 正常时通过 [`showNotification`](https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorkerRegistration/showNotification) 展示，无需加载 Firebase。
- 开启 FCM 时，将该 worker 的注册对象和 VAPID 公钥显式传给 [Web SDK](https://firebase.google.com/docs/reference/js/messaging.registeroptions)。使用 data 消息，前台 `onMessage` 和后台 `onBackgroundMessage` 共享同一去重记录，只有一个执行者展示。worker 使用收到的标题和摘要展示通知，不持有登录令牌或打开 MQTT。点击时聚焦匹配标签页或打开同源 IM 入口，由页面恢复身份并补拉。[FCM Web 接收规则](https://firebase.google.com/docs/cloud-messaging/web/receive-messages)
- [当前站点 CSP](../infra/deploy/web.toml) 只允许有限的连接目标。将 SDK 与 worker 一起构建，不从 CDN 加载脚本。联调时仅对 IM 站增加实际所需的 Firebase 注册和 Installations 连接源，验证 worker 脚本路径、MIME 和更新，不放宽管理站策略。

**macOS / Windows**　[桌面客户端](../client/desktop/lib/main.dart) 默认开启「关闭窗口后继续接收」，无需通知权限。旧版每次保存通知设置都会写入 `resident`，无法区分自动写入的关闭值和手动选择。升级后统一默认开启，之后按本机保存的 `closeToTray` 选择执行。托盘初始化期间关窗会先最小化，初始化失败或系统未注册图标时可选择最小化或退出。明确退出时停止本地运行时，保持登录且已启用 FCM 的 Mac 仍可接收远程提醒。

| 桌面交互 | Windows | macOS |
| --- | --- | --- |
| 后台收信 | [右下角横幅](syspush.prototype.html?platform=win&view=banner)展示应用名、头像、会话名、未读数和最新摘要 | [右上角横幅](syspush.prototype.html?platform=mac&view=banner)展示紧凑摘要。离线提醒使用应用图标 |
| 收起与清除 | 收起横幅后可从[通知中心](syspush.prototype.html?platform=win&view=shade)打开。移除或全部清除不标已读 | 从[通知中心](syspush.prototype.html?platform=mac&view=shade)查看或清除，未读规则相同 |
| 关闭窗口后继续接收 | 点 × 收起到[系统托盘](syspush.prototype.html?platform=win&view=tray)，单击 AirIM 图标恢复窗口，右键打开菜单 | 关闭窗口后从[菜单栏](syspush.prototype.html?platform=mac&view=tray)图标打开菜单 |
| 暂停通知与退出 | 暂停只关闭提醒，继续同步。退出后停止接收，下次打开补拉 | 暂停时也停用远程提醒。退出后仅在远程提醒已启用且绑定有效时可用 FCM |

在原型中点击本机通知，恢复已有的[三栏聊天窗口](syspush.prototype.html?platform=win&view=chat)并定位会话。看到消息后只清除该会话的通知和未读数。当前会话可见时静默，前台收到其他会话消息时显示应用内提示。点击远程聊天通知时先同步并打开会话列表。可在「通知设置」和驻留菜单调整同一个「关闭窗口后继续接收」选项，关闭该选项后，关窗即退出。原型中的横幅保留到手动收起。

- macOS 使用 [UserNotifications](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app)，统一处理本地和远程点击。Windows 使用[现有 Win32 应用的通知插件](../client/desktop/lib/core/notification_platform.dart)，应用标识为 `io.github.nyan233.airim`，通过 COM 处理激活。已运行时把点击转交原进程，避免同时打开同一份数据库。
- [FlutterFire Messaging 支持的平台](https://pub.dev/packages/firebase_messaging)不含 Windows。Windows 客户端只提供本机通知和驻留，不显示不可用的远程开关。独立 Web 会话有自己的设备身份，不借用它给原生程序代发。

### 5.5 iOS

前台使用 Go 核心，退到后台时主动收尾并断开，不等待系统冻结后再猜测连接状态。如果被挂起前没能断开，按 Broker 最终状态判断。远程使用可见的 APNs alert，不依赖静默推送先执行 Dart 或拉取正文。FCM 未配置时保留前台聊天和恢复补拉。[Apple 后台执行限制](https://developer.apple.com/documentation/uikit/extending-your-app-s-background-execution-time)

## 6. FCM 配置和密钥

### 6.1 必需资源

| 范围 | 要准备的内容 | 存放位置 |
| --- | --- | --- |
| 不启用 FCM | 只需本机通知授权、现有 AirIM 网关和 MQTT | 默认构建与部署可在无 Firebase 配置时工作 |
| `syspush` 服务 | Firebase 项目、启用 Cloud Messaging API、限定目标项目发送权限的服务身份 | 只读 Secret 挂载服务账号 JSON 给 `syspush`。发送器复用短期 OAuth 2.0 访问令牌 |
| Android | 固定 `applicationId`、发布签名和对应 Firebase Android 应用配置 | 构建时注入客户端配置。当前 [Release 仍用调试签名](../client/desktop/android/app/build.gradle.kts)，正式分发前确定升级路径 |
| Web | Firebase Web 应用配置、Web Push 的 VAPID 密钥对 | 客户端仅使用公钥，私钥由 Firebase 管理。部署要求 [HTTPS 和可用的 Service Worker](https://firebase.google.com/docs/cloud-messaging/web/get-started) |
| iOS、macOS | 有推送能力的 Apple 开发者团队、各自的 App ID、Bundle ID、签名和描述文件、APNs 认证密钥 | 客户端包含对应平台配置和签名授权。APNs 私钥交给 Firebase，AirIM 服务端不用保存它 |

**Apple 接入顺序**

1. 为两个 target 分别核对 [iOS](https://developer.apple.com/help/account/reference/supported-capabilities-ios) 和 [macOS](https://developer.apple.com/help/account/reference/supported-capabilities-macos) 的团队权限，注册对应的 Firebase Apple 应用。Xcode 开启 Push Notifications，更新描述文件，检查签名产物中的 [APNs 环境](https://developer.apple.com/documentation/usernotifications/registering-your-app-with-apns)。iOS 为 `aps-environment`，macOS 为 [`com.apple.developer.aps-environment`](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.aps-environment)。
2. 按 [FlutterFire 配置](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)，在 iOS 签名构建前核对 Background fetch 和 Remote notifications，保留所需的 method swizzling。默认工程未开启后台模式。本期使用可见通知，不依赖静默推送或后台任务维持 MQTT。macOS 核对 [Keychain Sharing](https://firebase.google.com/docs/flutter/setup)。现有 [iOS AppDelegate](../client/desktop/ios/Runner/AppDelegate.swift) 使用 UIScene 生命周期，按插件要求在启动回调返回前安装通知代理，协调本地通知与 FCM 回调。
3. 在 Apple Developer 创建具备 APNs 权限的[认证密钥](https://developer.apple.com/help/account/keys/create-a-private-key)，妥善备份 `.p8`。在 Firebase 项目 Cloud Messaging 对应 Apple 应用中上传 `.p8`，填写 Key ID 和 Team ID，核对密钥的应用范围与开发、生产环境。轮换时先验证新密钥覆盖的所有应用和环境，再撤销旧密钥。[密钥下载与撤销](https://developer.apple.com/help/account/keys/revoke-edit-and-download-keys)
4. 在真机授权并完成 APNs 注册，确认拿到 APNs device token 后再进行 FCM 注册。AirIM 只向 FCM 发送。APNs token、Firebase 安装 ID、AirIM 的 `device_id` 各有独立用途。没有密钥时可先验收 Mac 本机通知、iOS 前台和恢复同步，Apple 离线场景单列为未通过。

### 6.2 注册与发送

选择 [Firebase Installation ID（FID）注册接口](https://firebase.google.com/docs/cloud-messaging/migrate/tokens-to-fids)。锁定支持该接口的 SDK 版本。原生 Flutter 在 Android Manifest 和 Apple Info.plist 分别启用 `firebase_messaging_installation_id_enabled` 和 `FirebaseMessagingInstallationIdEnabled`。按用户选择控制自动初始化，先监听 `onRegistered` 再执行 `register()`。Web 使用[同一套注册流程](https://firebase.google.com/docs/reference/js/messaging)。不混用旧版 `getToken()`。同一有效绑定的重复上报保留首次生效时间，`unregister()` 后再注册可能复用 FID。

`syspush` 使用 [FCM HTTP v1](https://firebase.google.com/docs/cloud-messaging/send/v1-api)，通过 `POST /v1/projects/{project_id}/messages:send` 定向发送，目标为 `message.fid`。只有推送 MQ 订阅可以触发发送。聊天、好友申请和管理台测试共用发送器。自部署客户端与后端必须匹配 Firebase 项目，部署者自行提供凭据。预先检查服务端出站和[终端网络条件](https://firebase.google.com/docs/cloud-messaging/network-configuration)。

| 目标 | 载荷和展示 |
| --- | --- |
| Android | 按原样传递 `message.notification.title` 和 `body`，将 [`android.notification.tag`](https://firebase.google.com/docs/reference/fcm/rest/v1/projects.messages) 设为 `conversation_ref`。本机[更新通知](https://developer.android.com/develop/ui/compose/notifications/create-notification#update)时复用同一会话的 tag 和通知 ID。后台由系统展示，前台交给本机决策 |
| iOS、macOS | `apns-push-type=alert`，在 [`aps.alert`](https://developer.apple.com/library/archive/documentation/NetworkingInternet/Conceptual/RemoteNotificationsPG/CreatingtheNotificationPayload.html) 中填入 `title` 和 `body`。用 `conversation_ref` 设置 [`apns-collapse-id`](https://developer.apple.com/library/archive/documentation/NetworkingInternet/Conceptual/RemoteNotificationsPG/CommunicatingwithAPNs.html)，限制在 64 字节内。`apns-expiration` 与任务截止时间一致。前台由统一代理决定展示 |
| Web | 用 `data.title`、`data.body` 和 `data.conversation_ref` 交给 [Service Worker](https://firebase.google.com/docs/cloud-messaging/web/receive-messages) 展示。两条通道使用相同的 [通知 tag](https://notifications.spec.whatwg.org/#using-the-tag-member)，`webpush.headers.TTL` 取剩余秒数 |

**离线期间的显示。** 远程通知显示入队时的未读快照。系统代为展示时可能遇到乱序、跨通道重复，或其他设备已读后数字仍滞后。[FCM 折叠](https://firebase.google.com/docs/cloud-messaging/customize-messages/collapsible-message-types)不能保证有序或恰好一次。客户端恢复同步后按会话校正或清除已有通知。已读和撤回不额外触发 FCM。

**预览的可见范围。** 普通聊天走远程兜底时，FCM 和下游平台会收到会话名、未读数、摘要，以及摘要中可能包含的发送者昵称和文件名。短文本可能完整显示。[FCM 传输不提供端到端加密](https://firebase.google.com/docs/cloud-messaging/customize-messages/set-message-type)，开启远程提醒时应向用户说明这一点。私密消息只发送占位文案。除展示字段外，还传版本、提醒类型、`notice_ref`、绑定引用的不可逆摘要 `recipient_ref` 和聊天合并用的 `conversation_ref`，测试通知另带 `test_code`，不附加原消息、附件地址、凭据或密文。

**错误处理**　按 [FCM 错误码](https://firebase.google.com/docs/cloud-messaging/error-codes) 区分注册失效、限流和配置故障。`UNREGISTERED` 仅停用匹配代次。`INVALID_ARGUMENT` 先检查载荷，不能直接批量删除绑定。429 遵循 `Retry-After` 和配额退避下限。仅当 MQ 订阅的重试间隔满足要求且未超过截止时间时返回可重试结果，否则停止本次提醒并记录限流原因。鉴权、项目不匹配或 APNs 凭据故障按平台暂停并告警，不影响 MQTT。

服务账号私钥、APNs 密钥、更新凭据和注册标识不进仓库、镜像、命令行或日志。检查网关和错误追踪的脱敏设置。

## 7. 管理台系统推送测试

在 AdminWeb「系统运维 → 系统推送测试」增加 `/static/adminweb/#/syspush`。页面随推送功能一起交付。**admin 负责发起测试和查询结果，沿用第 2 节的设备分流规则。** 测试只面向选中的设备，不生成聊天记录、不修改未读数，也不提供群发、强制断线或强制 FCM 操作。

### 7.1 页面与接口

1. 按完整账号或用户 ID 复用 [`admin/ListUsers` 和 `admin/GetUser`](../service/admin/accounts.go)。展示昵称、账号、ID 和禁用状态。换用户时清空旧选择和结果。
2. 在设备列表单选目标，默认不选。显示设备 ID、平台、最近在线时间、MQTT 状态、最近上报的通知权限和 FCM 可用性。未知项标为「未知」。离线设备保留在列表内。
3. 点击「发送测试通知」，核对用户、设备、预计通道和通知预览，填写原因后确认。提交期间禁用重复点击。固定标题「AirIM 推送测试」，正文示例「测试编号 7F2A6C，无需回复」。每次新测试生成独立短编号，便于和真机比对。
4. 结果区显示可复制的请求 ID、测试 ID、短编号、实际通道、阶段时间和跳过原因。发送超时保留请求 ID，提供「查询结果」。刷新页面、查询结果均不重新发送。

沿用 [AdminWeb 请求封装](../service/adminweb/src/api.ts)和 [admin 鉴权](../service/admin/auth.go)。以下 [admin 外部接口](../service/admin/push.go) 已接入[测试页面](../service/adminweb/src/views/SysPush.vue)。通过 `ADMIN_SESSION_ID` 访问同域 `/api/admin/`。查看设备和测试结果需 `admin.users.read` 与 `admin.syspush.read`，发送另需 `admin.syspush.test`。沿用 root 规则，逐次检查授权，同步[角色权限清单](../service/adminweb/src/rolePermissions.ts)。

| 方法 | 输入及处理 |
| --- | --- |
| `admin/ListPushTestDevices` | 传用户 ID 和游标。由 admin 调用 MQTT 和 User 获取设备、有效会话和推送能力，返回可选状态、原因和 `can_test`。没有 FCM 绑定也能测试在线 MQTT |
| `admin/SendPushTest` | 传用户 ID、单个设备 ID、请求 ID 和审计原因。重新核对设备归属及有效登录，调用同一分发器，仅允许目标设备。在线发 `syspush.test` MQTT 事件，确认离线且允许远程提醒时写入 `syspush.push.v1` |
| `admin/GetPushTest` | 按当前操作者和原请求 ID 查测试记录。远程分支通过 [`mq/GetDelivery`](../pb/infra/mq/api.proto) 查询订阅进度。返回投递阶段和错误来源，保留 `source/code/message`，隐藏凭据 |

admin 用 `admin_push_tests` 记录手动操作，以 `(admin_id, request_id)` 防止重复提交。先记录操作者、目标、原因、测试 ID 和截止时间，再保存 MQTT 结果或推送事件 ID 与 MQ 返回的位置。重复请求返回原记录，参数冲突则拒绝。按固定时间窗限流，同一操作者每秒一次，同一设备每 5 秒一次。测试引用和短编号不含用户信息。客户端识别 `syspush.test` 后按本机权限展示独立测试通知，不覆盖聊天通知。

### 7.2 结果与真机验证

管理台区分「MQTT 已调度」「推送已入队」「MQ 重试中」「消费完成」和「结果未知」。消费完成也可能是过期或已失效。仅在有 `admin.infra.logs.read` 权限且能用事件 ID 关联到 `syspush` 发送日志时显示 FCM 请求次数和受理结果。**实际展示和点击由测试人员在设备上核对**，客户端无需接入测试回执。页面、日志和审计记录都不展示 FID、密钥或会话凭据。

| 场景 | 操作和预期结果 |
| --- | --- |
| 只测 MQTT | 同一账号登录两台设备，选中一台退到后台，确认在线后发送。只有目标机显示匹配短编号，FCM 请求为 0。关闭 FCM 后也能通过 |
| 验证 FCM | 测试机先完成注册，在测试网络中仅暂停该设备访问 MQTT 入口，保留系统推送网络。刷新确认离线后发送。核对 MQ 位置、订阅结果、FCM 受理和真机短编号。恢复连接不重放测试通知 |
| 异常与权限 | 无绑定且离线时显示跳过原因。路由未知不发 FCM。重复提交只受理一次，撤销发送权限后原会话也不能再次发送 |

## 部署与验证

### 默认部署

[Compose](../infra/deploy/compose.yaml) 和 [Swarm](../infra/deploy/stack.yaml) 包含 `syspush`，只在内部网络监听 RPC。常规部署不需要 Firebase 文件。User 启动时创建 `user_push_endpoints`，admin 创建 `admin_push_tests`。首次升级需保证两个服务有各自表的建表权限。先更新服务注册表、User 和 Group，再升级 Message、Contact、管理台和客户端。由于好友申请扩展了原 MQ 事件类型，升级 Contact 时先停旧消费者。

客户端在「设置 → 系统通知」授权。Android 默认保持进程内 MQTT，桌面端默认关闭窗口后驻留。使用[管理台单设备测试](#7-管理台系统推送测试)先验证在线设备。未启用远程提醒时，测试页仍可查看设备的权限和在线状态。

### 可选 FCM

| 组件 | 配置 |
| --- | --- |
| User | `AIRIM_FCM_PROJECT_ID` 填 Firebase 项目 ID，`AIRIM_PUSH_KEY_FILE` 指向独立的 32 字节随机密钥的标准 Base64 文本。用 AES-GCM 加密 FID，所有 User 副本使用同一个密钥。丢失密钥需重新注册 |
| syspush | 同一 `AIRIM_FCM_PROJECT_ID`，`GOOGLE_APPLICATION_CREDENTIALS` 指向同项目服务账号 JSON。只向此容器提供该文件。订阅在启用时自动创建，4 个分区，单次消费超时 15 秒，重试间隔 60 秒 |
| Message、Contact、admin、syspush | 通过 `AIRIM_SYSPUSH_ENABLED=1` 开启。分阶段部署时先启动消费端并检查订阅，再启用生产端。关闭时反向操作 |
| Android、iOS、macOS | 按平台配置 `AIRIM_FIREBASE_PROJECT_ID`、`AIRIM_FIREBASE_APP_ID`、`AIRIM_FIREBASE_API_KEY`、`AIRIM_FIREBASE_SENDER_ID`，用 Flutter 的 `--dart-define-from-file` 从本机忽略目录加载。Apple 签名和 APNs 配置另外完成 |
| Web | 构建阶段设置 `VITE_FIREBASE_PROJECT_ID`、`VITE_FIREBASE_APP_ID`、`VITE_FIREBASE_API_KEY`、`VITE_FIREBASE_MESSAGING_SENDER_ID` 和 `VITE_FIREBASE_VAPID_KEY`。只传 Web 端应用配置和 VAPID 公钥，参见 [Web 说明](../client/web/README.md#系统通知) |

Compose 叠加 [compose.syspush.yaml](../infra/deploy/compose.syspush.yaml)，由宿主环境提供上表两个文件的路径和项目 ID。请确认容器用户 10001 可读对应文件。可选 Web 构建参数中的项目 ID 自动取同一值。Swarm 叠加 [stack.syspush.yaml](../infra/deploy/stack.syspush.yaml)，事先建立外部 Secret `airim_push_key` 和 `airim_fcm`。这些只读文件不进入构建上下文。启用后还需在受支持的客户端单独开启离线提醒。

可用 `syspush_fcm_requests_total`、`syspush_fcm_accepted_total`、`syspush_fcm_unknown_total` 核对请求、受理和结果未知的次数。日志用事件 ID 关联，平台实际展示情况以设备为准。部署前可执行 `go -C service/syspush test ./...` 检查各平台请求、过期、无效绑定和重试。使用隔离的 PostgreSQL 运行 `go -C service/message test -tags=integration -run TestOfflineHandoffAndUnreadGaps .` 可验证未读计算和部分发布失败，需按 [dbtest](../infra/database/dbtest) 启用测试库。

## 8. 实施与验收

1. **独立交付客户端。** 验证后台 MQTT、本机通知和点击恢复，并确认无 Firebase 配置也能构建。设置页分别展示通知权限、实际 MQTT 状态和 FCM 可用性。Android 只提供系统驻留说明和远程提醒开关。
2. **先建订阅，再开启生产。** 更新 PB、Go、Dart、Web 绑定、[本地路由](../client/core/protocol.go)、[服务表](../services.json)和部署配置。先接入 User 绑定、推送主题和 `syspush` 消费端，用假发送器验证。所有 Contact 消费实例都能识别 `contact.requested` 后再发布新事件。分别启用 Message 和 Contact 的逐设备分流。
3. **同步交付测试页。** 在 [AdminWeb 路由](../service/adminweb/src/router.ts)和[工作区](../service/adminweb/src/views/Workspace.vue)接入。用 Playwright 覆盖桌面和窄屏的选择、确认、权限、超时查询。逐平台执行第 7.2 节，再分别用聊天、好友申请和朋友圈互动验证兜底范围。回滚先停新事件入队，再处理已入队项，保留原 MQTT 和同步路径。

| 必测场景 | 验收标准 |
| --- | --- |
| 同一组样例分别经 MQTT 和 FCM 提醒 | 按第 1.1 节核对私聊和群聊标题、发送者、文本、富文本、图片、视频、语音和带配文媒体。验证未下载文件时能显示文件名，缺少文件名时只显示 `[文件]`。截断不破坏表情，不展示本地路径或资源 ID |
| B 版会话合并 | 同一会话间隔发送文本、图片、文件，始终只显示一条，最后展示 3 条未读和文件名。不同会话分别保留。群聊不同成员共用一条，摘要标明最后一位发送者 |
| 未读数和最新摘要 | 同一消息重复到达不加数，乱序到达不覆盖更新的摘要。撤回最新一条后回退到上一条并减数。跳读保留未读缺口，跨端全部读完后同步清除。划掉通知不改变未读数 |
| MQTT 与 FCM 切换 | 同一会话复用展示标识，不同消息保留独立事件 ID。不同收件人的群聊标题显示各自的未读数。离线快照滞后时恢复同步校正，不补弹历史消息 |
| 私密消息与日志 | 私密消息的远程载荷无明文和文件名。MQ 发布、消费和发送日志均不打印通知内容 |
| 私聊、群聊、同账号多设备、所有设备离线 | 逐台分流。发送者、免打扰、无信封或无有效绑定的设备不产生远程事件。在线设备只走 MQTT |
| 好友申请、重复提交、同时申请、迟到的旧版本 | 只给当前新申请的接收方离线设备入队。同一版本不重复。已处理、过期、删除或版本不符时跳过，申请方及通过、拒绝提示不走兜底 |
| 朋友圈点赞、评论、动态更新，目标离线或 MQTT 投递失败 | 推送主题新增事件和 FCM 请求均为 0。失败不影响其余设备。重连后补齐仍可见的互动和未读数，不重放旧提醒 |
| 旧连接迟到关闭、重连、路由超时、Broker 繁忙 | 刷新只重投失败设备。在线或结果未知时无 FCM。已调度后客户端静默、通知失败或退出均不触发二次补发 |
| 推送 MQ 部分发布成功、发布响应丢失、原事件重投 | 未确认项关联的原始输入可重试，相同目标的 ID 和载荷稳定。确认交接后 FCM 故障只重试推送订阅 |
| FCM 限流、消费 RPC 超时、积压过期、设备换绑 | 分别验证退避、未知结果阻塞、过期跳过、旧绑定无法发给新账号。MQ 消费完成不能记为用户已读 |
| Android 锁屏、Activity 重建、冻结、无 GMS、拒绝通知 | 同一进程只保留一条 MQTT 和一个存储写入者。无保活服务和常驻通知。测量存活时间和耗电，恢复补拉不重复弹历史消息 |
| Web 多标签、Windows 托盘、macOS 和 iOS 真机 | Web 仅一个展示者。Windows 退出后无原生远程提醒。Apple 分别核对开发和生产签名、APNs 注册、远程通知和点击，缺密钥时标为未验证 |

监控区分 MQTT 已调度、确认离线、远程入队失败、MQ 积压和阻塞、过期跳过、FCM 尝试及受理。聊天、好友申请和管理台测试分开统计。比较上线前后原业务订阅延迟和设备查询开销。指标标签不包含账号、设备、会话、FID 或消息 ID。
