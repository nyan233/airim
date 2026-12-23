# AirIM 机器人接入框架

**实现进度**　[服务与 TUI 使用指南](../service/bot/README.md) 列出了已开放的接口和本地演示方法。当前已实现商户管理、机器人市场、邀请安装、授权、消息回调、主动发送、多块消息、命令和回调菜单。后文保留完整设计目标，具体接口和字段以 [bot PB](../pb/bot/api.proto) 和 [message PB](../pb/message/api.proto) 为准。

当前版本采用带类型前缀的商户级 HMAC 标识。主动发送按机器人和已授权的会话标识查找安装记录。用户附件下载和历史查询暂未授权给商户。取消事件由 Message 直接通知 Bot，客户端只拉取结束块。[Flutter 客户端](../client/desktop/README.md#机器人) 已接入市场、邀请码预览、私聊与群聊授权、结构化提及、命令、回调按钮、分块渲染和停止生成。

| 要解决的问题 | 阅读顺序 |
| --- | --- |
| 谁可以上架、谁能添加、商户能看到什么 | [服务边界](#服务边界) → [商户与市场](#商户与市场) → [身份隔离](#身份隔离) → [会话授权](#会话授权) |
| 如何收发消息和实现 AI 回复 | [消息投递](#消息投递) → [商户协议](#商户协议) → [流式回复](#流式回复) → [写入期限与凌晨自动结束](#写入期限与凌晨自动结束) |
| 如何给会话增加操作入口 | [命令与菜单](#命令与菜单) → [客户端行为](#客户端行为) |
| 如何拆分开发、验证和发布 | [接口与存储](#接口与存储) → [交付与验收](#交付与验收) |

## 已确定的需求

- `bot` 负责机器人和市场。平台管理员在后台手动开通商户，商户只能在后台发布自己的机器人。公开机器人可从市场添加，未公开的机器人必须凭邀请码添加。
- 每个商户看到独立的用户、群等标识。同一商户内可识别同一对象，跨商户无法直接按 ID 关联。
- 按机器人在具体会话中的授权决定消息回调。允许读取会话时回调新消息，未允许时只有明确 @ 该机器人才触发消息回调。机器人主动发消息必须调用平台 API。
- Webhook 仅通知事件。商户读取自己的 SSE 数据源，携带 `reply_token` 分块调用 Bot API。只有 `bot` 服务能发送和追加正文。消息主表保留整条消息，`message_multi_block` 存放各内容块和最后的 `type=end` 结束块。每写入一块，平台通过 MQTT 提醒接收设备拉取。
- 用户回复的写入期限最多为原消息发出后 24 小时，主动流从首块发出时计时。`message` 每天凌晨为到期且未结束的消息补写结束块。是否正常结束只在主表记录，客户端统一按 `type=end` 停止生成。
- 机器人可在自己的会话中动态注册菜单、命令和消息按钮。

### 贯穿示例

商户「星河」在后台创建 `@astra_bot`。群管理员通过邀请码把它加进研发群，保留默认的「仅 @」。甲发「明早开会」，机器人收不到。乙发「@Astra 帮我解释这段代码」，平台只投递乙这条消息。商户确认回调后，携带回复 token 分块发送文本。甲、乙看到同一个逐步更新的气泡，各自设备独立同步。

乙再点「总结群聊」时，机器人只能收到这次命令和显式参数。历史读取未授权时，平台拒绝读取之前的对话。即使后来打开「读取全部新消息」，之前的「明早开会」也不会补发。

以下服务划分、默认值、数值上限和实现步骤是建议方案，待实现时按验收结果收敛。

## 服务边界

商户运行自己的程序，AirIM 托管身份、授权、消息和投递进度。外部业务 API 走现有网关，商户回调由 `bot` 向外发起。

```mermaid
flowchart LR
    A[平台后台] --> G[Gateway]
    M[商户后台] --> G
    C[IM 客户端] --> G
    W[商户机器人程序] -->|主动调用| G
    G --> AD[admin]
    AD -->|内部管理 RPC| B[bot]
    G --> B
    G --> MSG[message]
    B -->|发送与流式写入| MSG
    B -->|账号与关系| U[user / contact / group]
    MSG -->|提交后 PublishMessage| B
    B -->|发布投递引用| Q[MQ]
    Q -->|HandleWebhook| B
    B -->|Webhook 请求| W
    W -->|凭 BOT_TOKEN 和 reply_token 调用回复接口| G
    MSG -->|MQTT 提示| C
```

| 归属 | 负责的事实和操作 |
| --- | --- |
| `bot` | 商户及其操作员、机器人凭证、市场、邀请码、安装与权限、商户标识映射、命令菜单、Webhook 投递、回执监控与回复凭证。首版商户管理放在本服务 |
| `user`、`contact`、`group` | 分配机器人的内部 `user_id` 和 BOT 账号类型，维护头像昵称、私聊联系人、黑名单、群成员和禁言。BOT 账号禁用普通密码登录、设备会话和直接注册 |
| `message`、`media` | 唯一的消息写入与排序入口，负责消息幂等、历史、撤回、多块存储、逐块通知、同步和附件授权。普通聊天的状态与权限规则继续生效 |
| `admin`、`permission` | 管理员开通商户、设置配额、下架、封禁、审计和受控重投。沿用 `adminweb → gateway → admin → bot 内部 RPC` |
| `gateway` | 统一路由、凭证提取、按身份共享限流。只公开 `biz + external`。不持有回调连接，不执行商户代码 |
| MQ、MQTT | MQ 在服务间传递持久事件。MQTT 提醒在线设备拉取变化，补拉、已读和商户投递分别确认 |

进程间沿用 Go、littlerpc 和 PB。业务记录用 database ORM，JSON 用 `jjs-go`。机器人管理页可与 adminweb 复用页面组件，商户和管理员使用各自的登录、会话存储、路由权限和 API 封装。

## 商户与市场

### 发布与运行

1. 平台管理员创建商户、指定首位操作员、设置机器人数量和调用配额。没有公开的商户自助注册入口。商户操作员只管理所属商户的资源。
2. 商户在后台创建机器人，登记唯一用户名、头像、名称、简介、分类、Webhook 地址和申请能力。为每个机器人独立签发 Bot Token 和回调签名密钥。后台支持轮换、吊销，明文凭证仅签发时展示。
3. 在后台选择公开上架或仅邀请码添加。机器人程序的 Token 无权创建商户、修改所属关系、发布机器人或自行扩大授权。
4. 客户端市场提供分类、搜索、详情、我的机器人和邀请码入口。详情显示商户、申请的权限及数据去向。通过邀请码打开详情时先预览，确认添加才核销。

| 变化 | 新增安装 | 已有安装 |
| --- | --- | --- |
| 公开上架 `PUBLIC` | 市场可发现，按私聊或群授权添加 | 继续使用 |
| 未上架或商户下架 `INVITE_ONLY` | 市场和普通搜索不展示，每次新增安装都验码 | 继续使用 |
| 停用、平台封禁、商户禁用 | 从市场隐藏，拒绝添加和核销 | 停止收发、回调、按钮和在途生成，保留审计。商户禁用影响其全部机器人 |
| 用户删除或群移除 | 再次添加按当时的发布策略校验 | 终止对应安装，其他会话不受影响 |

可见性和运行状态独立保存。平台希望阻止全部安装或收发时使用停用或封禁。恢复后不补发停用期间的内容，也不恢复已撤销的安装。

### 邀请码与安装

机器人邀请码与 [IM 注册邀请码](../README.md) 使用独立命名空间和存储。建议随机生成、仅存摘要，绑定 `bot_id`、私聊或群适用范围、失效时间、最大使用次数、已用次数和禁用状态。默认一次，可由商户配置多次。后台可生成、复制、查看使用进度和禁用。

- 私聊由本人确认，群聊由群主或管理员选择目标群并确认。普通用户拿到邀请码也没有群管理权。公开机器人同样要完成授权。
- 一次安装绑定 `(bot_id, target_type, target_id)`。私聊目标是用户，群聊目标是群。每个目标至多一个有效安装，每次重装生成新 `installation_id`。公开转私密后，已安装的用户再邀请入另一个群也要验码。
- `InstallBot` 携带稳定 `request_id`。在 `bot` 的事务中检查商户、发布状态与邀请码，按条件占用名额并创建 `PENDING` 安装。按安装 ID 幂等建立联系人或群成员关系，确认成功后激活并核销。失败明确后释放预留并补偿已建立的关系。结果未知时按原 ID 对账，避免重复扣次。激活前再次检查资格和权限。
- `PENDING` 不可收发。移除先关闭授权，再清理关系。普通 [添加群成员](../service/group/members.go) 和 [好友申请](../service/contact/contacts.go) 识别 BOT 目标，统一导向安装流程，禁止直接凭内部用户 ID 绕过邀请码或授权。群踢出、删除好友、拉黑和禁用也需使受影响的授权失效。

## 身份隔离

### 凭证和限流

[网关](../infra/service/gateway/adminweb.go) 按 [PB 方法元数据](../pb/options/method.proto) 选择凭据头，使用 [session 包](../infra/session/README.md) 从 Valkey 读取会话，按 `rbac_key` 限流并传递签名身份。bot 外部方法必须显式声明身份类型，未知身份策略拒绝转发。

| 调用者 | HTTP 凭证 | 接口示例 | 限流身份 |
| --- | --- | --- | --- |
| IM 用户 | `IM_SESSION_ID` | 市场、安装、授权、调用命令、停止生成 | IM 用户 |
| 平台管理员 | `ADMIN_SESSION_ID` | `admin/CreateMerchant`、`admin/BanBot` | 管理员 |
| 商户操作员 | `MERCHANT_SESSION_ID` | `bot/CreateBot`、`bot/SetListing`、`bot/CreateInvitation` | `merchant:<商户 ID>` |
| 机器人程序 | `BOT_TOKEN` | `bot/SendMessage`、`bot/SetCommands` | `bot:<机器人用户 ID>` |

登录等显式匿名入口按来源 IP 限流。网关只接受该路由声明的凭证，禁止从请求体获取会话或身份。`bot` 从 RPC 身份获取商户或机器人主键，并按操作核对商户版本、当前程序令牌摘要、账号状态和目标授权。令牌摘要用于验证，回调密钥需能用于签名，单独加密保管。轮换 Token 不改变机器人身份或 OpenID。

沿用 Valkey 的「接口 + 身份」配额和 `429 / Retry-After`、`503` 行为。并发流数量、回调并发和每群发信频率由 `bot` 另行限制，避免单个商户占满投递资源。

### 商户可见标识

商户 API 和 Webhook 使用独立的对外数据结构。`merchant_id` 来自已验证的凭证或安装归属，只用于划分范围。平台持有加密密钥，不能用可见的商户编号直接充当密钥。

| 对象 | 内部逻辑键 | 星河商户的两个机器人 | 另一商户 |
| --- | --- | --- | --- |
| 用户 | `user_id = 9` | `ou_a81f` | `ou_79c3` |
| 群 | `group_id = G` | `og_729a` | `og_13d0` |
| 会话 | 私聊双方或群消息流 | `oc_fb21` | `oc_1ca3` |
| 消息 | `(会话, msg_id)` | `om_b0f7` | `om_c219` |
| 附件 | `resource_id` | `or_chart` | `or_1dd7` |

示例 ID 已缩短。建议使用商户级随机映射，设计参考 [NIST 成对假名标识符](https://pages.nist.gov/800-63-4/sp800-63c.html#ppi) 和 [RFC 5116](https://www.rfc-editor.org/rfc/rfc5116)。

1. 正向查找时，用独立的索引密钥对规范编码的商户、类型和内部键计算 HMAC。映射不存在时生成带类型前缀的 128 位随机 OpenID。并发首次创建依靠唯一约束返回同一映射。
2. 平台使用每个商户独立的密钥对内部键做认证加密，关联数据绑定商户、类型和 OpenID。反向查找时先按商户和 OpenID 定位密文，再验证并解密。密钥版本随记录保存，轮换时迁移密文和索引，保持已发出的 OpenID 稳定。

反查成功后仍需检查当前机器人在目标会话的授权。甲机器人知道同商户乙机器人使用的 ID，也不能借用乙的安装。普通用户 ID、群 ID、消息序号、设备 ID、原始 `client_msg_id`、内部请求头及会话凭据不得进入商户载荷。

递归处理 @ 节点、引用、按钮、资源、头像地址和错误详情。附件下载通过受控接口复核授权。跨商户标识隔离只能防止直接按 ID 关联，昵称、相同正文和用户自行输入的信息仍可能关联，按需提供资料并在安装时说明。

## 会话授权

权限保存在 `BotInstallation`。同一机器人在研发群可读取全部新消息，在交流群仅接收 @，在告警群只主动发通知。平台允许、商户申请、安装者授予三者取交集，叠加当前成员资格、禁言、封禁和黑名单等业务限制。

### 消息接收模式

| 触发条件 | `NONE` 仅通知 | `MENTION` 仅 @ | `ALL` 全部新消息 |
| --- | --- | --- | --- |
| 普通成员发送文字、链接、图片等 | 不投递 | 不投递 | `message.received` |
| 结构化 @ 当前机器人 | 不投递 | `message.mentioned` | `message.mentioned` |
| @ 其他人、@ 全体、纯文本碰巧含机器人昵称 | 不投递 | 不投递 | `message.received` |
| 用户明确选择该机器人的命令 | 拒绝 | `interaction.command` | `interaction.command` |
| 用户点击该机器人的回调按钮 | 拒绝 | `interaction.callback` | `interaction.callback` |
| 自己、其他机器人、系统通知、E2EE 消息 | 不投递 | 不投递 | 不投递 |

建议群聊默认 `MENTION`，私聊在用户确认后默认 `ALL`。`NONE` 是只发通知的可选模式。缺省或未知枚举不能扩大权限。仅依据服务端校验过的 [富文本提及节点](../service/message/content.go) 判定 @，使用内部目标用户 ID 去重。命令和按钮是用户明确指向某个机器人的交互，只发送必要参数，同一次操作只产生一种事件。没有普通消息读取权的机器人不会因点击按钮收到整个会话。

| 单独开关 | 建议默认 | 约束 |
| --- | --- | --- |
| `can_send_message` | 关闭，通知型可申请 | 允许调用主动发送接口。回复用户使用绑定原会话的 `reply_token`，仍须有发言权限 |
| `can_read_history` | 关闭 | 开启后也只能查询在该次安装期间、当时和当前均获准的消息。`NONE` 不可读，`MENTION` 仅限合规提及 |
| `can_download_media` | 关闭 | 消息可见、附件仍被该消息引用、未撤回，且当前安装仍有效 |
| `can_list_members`、`can_manage_members` | 关闭 | 独立申请，后续开放时继续校验群角色和具体目标 |

### 授权变化的边界

- 按会话消息序号记录安装和各版授权的生效边界。开通或扩大读取权限时，取 `message` 确认的当前末尾序号，从下一条开始。留存版本与范围，避免旧 MQ 事件迟到时按新权限补发。边界未确认时不外发。
- 事件选取、投递、重试、详情查询、附件下载和回复分别检查安装 ID、事件发生时的权限及当前权限。缩权立即使越权任务失效。取消的旧任务在重新扩权或重装后也不得复活。
- 移除、封禁或撤销相应授权时，阻止新的外发，取消待处理回调、尚未结束的相关流和过期按钮。已交付的正文无法保证从商户设备删除。
- 首版机器人不参与 [E2EE](CLIENT_E2EE.md)。不向普通 Webhook 发送密文信封、密钥、私密链接预览或附件。用户选择私密发送时明确提示能力限制，禁止自动转为明文。
- 用户要求「总结全群」、给出群 OpenID 或引用历史消息，都不能绕开历史权限。未授权引用只保留不可见占位，不展开原文和附件。

## 消息投递

### 获取已授权会话

安装激活后，`bot` 向对应机器人发送 `installation.created`。权限变化和移除分别发送 `installation.updated`、`installation.removed`。这三类管理事件只描述安装状态，不带聊天正文、成员列表或操作者身份。它们与消息订阅分开，`NONE` 也能获知可用的通知目标。移除事件只携带已知安装标识与终止状态，不授予新访问权。停用或封禁期间停止外发。

机器人可调用 `POST /api/bot/ListMyInstallations` 分页对账，只返回本机器人仍有效的安装。下面是一项通知群安装，商户用返回的 `conversation_id` 发送第一条告警，无需群成员先发消息。

```json
{
  "installation_id": "ins_b746",
  "conversation_id": "oc_915e",
  "conversation_type": "group",
  "receive_mode": "NONE",
  "can_send_message": true,
  "version": 1
}
```

### 被动消息

`message` 在[消息事务](../service/message/send.go)提交后直接[通知 Bot](../service/message/bot_events.go)。Bot 自行发布和消费[商户回调队列](../service/bot/webhook_queue.go)。用户发消息时无需等待商户 HTTP 响应。

```mermaid
sequenceDiagram
    participant U as 用户
    participant M as message
    participant Q as MQ
    participant B as bot
    participant W as 商户
    U->>M: 群聊中明确 @Astra
    M->>M: 事务提交消息
    M->>B: PublishMessage，传消息引用和提及用户 ID
    B->>B: 检查安装和权限，按安装和消息去重
    B->>Q: 发布 bot.webhooks.v1，按商户和机器人计算 hash
    B-->>M: 发布结果
    M-->>U: 发送成功
    Q->>B: 同一 hash 一次调用一个 HandleWebhook
    B->>M: GetBotVisibleMessage 取可见内容
    B->>B: 复核授权、转换 OpenID
    B->>W: POST Webhook
    W-->>B: HTTP 回执和可选业务码
    B->>B: 记录 HTTP 状态、业务码和耗时
    B-->>Q: 确认消费，放行下一条
    W->>B: 通过 gateway 使用回复 token 发送消息或分块
    B->>M: 按原会话和用户写入
```

1. 消息发送或撤回时，确认对端为普通用户的私聊跳过 Bot RPC。回滚和幂等命中不通知。提交成功后，Message 调用 `bot.PublishMessage`，最多等待 2 秒。RPC 失败只记日志，消息结果不变。Message 不保留待办，若进程在提交后退出或 Bot 未收到请求，此次通知可能丢失。
2. Bot 为符合条件的安装创建独立投递记录和稳定的对外 `event_id`，在本次调用内直接发布到 MQ。投递记录保存消息引用，MQ 只携带投递记录的键。正文由 Bot 在回调前向 Message 获取。用户停止流式回复直接更新流状态，无需等待该机器人的回调队列。
3. `bot` 自行发布并订阅 `bot.webhooks.v1`。分组键为十进制商户 ID、斜线、机器人 ID 拼成的字符串，以 MurmurHash64 计算 hash。MQ 对同一 hash 按入队顺序逐条调用 `bot.HandleWebhook`，不同 hash 可并行。安装、消息和交互事件共用这个顺序。调用前复查权限和消息可见性，HTTP 回执或请求失败后放行下一条。
4. **每条事件最多发起一次 HTTP 请求。** 成功、跳过、连接中断、超时、429、5xx 或响应格式错误都会结束本次消费。失败记为 `dropped` 并确认 MQ，不补发，也不允许后台重投。MQ 发布未确认时可用原事件 ID 补交。消费端通过条件更新阻止重复 HTTP 请求。
5. 商户仍可按 `event_id` 对业务副作用去重。商户用稳定的 `client_msg_id` 和 `client_block_id` 重试写入。标记发送后进程退出可能丢失该次回调，商户处理后网络中断也可能让平台记录失败。

撤回先使排队中的原文失效。若商户已接收或可能已接收原消息，且安装仍有效，发送仅含已公开消息标识的 `message.revoked` 通知，商户移除对应内容。若原消息尚未出站则不暴露它的存在。对设备的撤回处理仍遵循 [消息撤回约定](im-message-architecture.md)。

### 主动消息

商户持 Bot Token 请求 `POST /api/bot/SendMessage`。`conversation_id` 必须属于这个机器人当前有效的安装。仅在群里见过某个 `ou_` 标识，不获得向该用户私聊的权利。

```json
{
  "conversation_id": "oc_915e",
  "client_msg_id": "deploy-build-42-ok",
  "kind": 1,
  "content": {"text": {"text": "构建 42 已完成。"}}
}
```

`bot` 验证主动发送权限、状态和配额，反查目标后调用 `message/SendAsBot` 内部 RPC。`message` 核对可信的服务调用与机器人身份，复用 [发送权限和幂等检查](../service/message/send.go)。发件人由平台确定，商户不能传入其他发送者或普通 IM 会话。私聊检查联系人与黑名单，群聊检查成员和发言权。

同一机器人、会话、`client_msg_id` 和相同内容的重试返回同一 `om_`，不同内容返回幂等冲突。主动发送与回复使用不同的幂等前缀，回复还包含来源事件 ID。机器人产生的消息默认不触发机器人回调，防止互相回复。

## 商户协议

### Webhook 事件

平台向商户登记的 HTTPS 地址发送 UTF-8 JSON。以下示例中，`sender.user_id`、`group_id`、`conversation_id`、`message_id` 全是商户范围内的标识。

```json
{
  "schema_version": 1,
  "event_id": "evt_632d",
  "event_type": "message.mentioned",
  "bot_id": "bot_astra",
  "timestamp_ms": 1797235200000,
  "data": {
    "conversation_type": "group",
    "conversation_id": "oc_fb21",
    "group_id": "og_729a",
    "message_id": "om_b0f7",
    "reply_token": "<仅本次回复使用的凭证>",
    "reply_expires_at_ms": 1797321600000,
    "sender": {"user_id": "ou_a81f"},
    "kind": 1,
    "content": {"text": {"text": "@Astra 帮我解释这段代码"}}
  }
}
```

示例是平台已验证提及节点后发给商户的文本视图。私聊省略 `group_id`。按 `event_type` 区分安装、消息、撤回、命令和按钮。`schema_version` 管理载荷兼容性。事件时间保持不变，签名时间按每次投递生成。本文示例中的 `_ms` 为 Unix 毫秒。

### 回调验证

- 每个机器人独立回调密钥。请求携带 `X-AirIM-Key-Id`、`X-AirIM-Timestamp`（Unix 秒）、`X-AirIM-Nonce` 和 `X-AirIM-Signature`。建议签名为 `hex(HMAC-SHA256(secret, timestamp + "\n" + nonce + "\n" + raw_body))`，按原始字节验签，使用恒定时间比较。商户验证时间窗和签名后原子登记 nonce，再按事件 ID 去重。轮换期间按密钥版本验签。可参考 [Webhook 验签实践](https://docs.github.com/en/webhooks/using-webhooks/validating-webhook-deliveries)。
- 配置时和每次建连时验证回调地址、协议、证书和实际连接 IP。禁止重定向及访问环回、内网、链路本地和云元数据地址。限制响应大小、连接数和超时。出站请求只发送自定义回调头，不转发调用方凭据。参见 [OWASP 出站请求防护](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html)。

### 回调回执

商户验签后立即返回 `204` 或带整数业务码的 JSON，例如 `{"code":0}`。也支持 `data_code` 字段。平台只处理回执，HTTP 成功和业务码缺省或为 0 表示接收成功。每次请求最多等待 10 秒，JSON 正文上限为 64 KiB。即使返回旧版消息 JSON 或 SSE，平台也不会据此写入消息。HTTP 状态码、业务码、结果和耗时见 [Bot 监控](../service/bot/README.md#回执与监控)。

### 回复资格

- 长期 `BOT_TOKEN` 认证机器人。最新一条有权接收的用户消息通过 Webhook 的 `data.reply_token` 指定回复对象。命令、按钮、安装和撤回通知不产生回复资格。
- 每个商户、机器人、发送用户组合同时只接受一个 token。新消息在 Bot 登记时就取代上条消息，私聊和群聊共用该范围。较早的通知仍可投递，但没有回复 token。撤回、停止生成、权限变更和超过 `reply_expires_at_ms` 均不可继续写入。新凭证不能接管旧流。
- Bot 在签发时把会话、发起人和授权版本写入 Valkey。凭证在用户消息发出 24 小时后到期。普通回复调用 `SendMessage`，传 `reply_token`、`client_msg_id`、`kind` 和 `content`。指定回复时不传 `conversation_id`。主动发送仍单独校验 `can_send_message` 和 `conversation_id`。
- Bot 通过 Valkey 串行处理同一条流的追加与结束，不在这两个接口中读写 PostgreSQL。Message 负责块幂等和持久化。Valkey 中的凭证或流丢失时拒绝写入，详见[回复状态与并发](../service/bot/README.md#回复状态与并发)。

## 流式回复

**一条回复在消息主表中占一行，共用一个 `msg_id`。** 首个内容块从 `block_id = 0` 开始。接收端按块号拉取，在同一个气泡中展示正文，读到 `type=end` 时结束。

**内容块直接复用 [`pb/message/api.proto`](../pb/message/api.proto) 中 `SendRequest` 和 `Entry` 的 `Kind kind` 与 `MessageContent content`。** 从普通发送、SSE 写入到历史补拉，正文都使用同一个 `MessageContent.body` 的 `oneof`。块号和结束标识属于传输与存储元数据。`bot` 直接引用现有 PB 类型，不再定义一套消息类型或正文结构。

| 系统消息类型 | `kind` | `content` 使用的现有分支 |
| --- | --- | --- |
| 文字 | `KIND_TEXT = 1` | `text`（`TextContent`） |
| 图片 | `KIND_IMAGE = 3` | `media`（`MediaContent`） |
| 视频 | `KIND_VIDEO = 5` | `media`（`MediaContent`） |
| 文件 | `KIND_FILE = 6` | `media`（`MediaContent`） |

### 商户输出

商户在自己的程序中消费上游 SSE，把增量输出合并成完整内容块，再通过 gateway 短请求依次写入。每次请求在 `BOT_TOKEN` 头中提供机器人凭证，在 JSON 中提供同一个 `reply_token`。下列请求分别对应创建、追加和结束。

```json
{"reply_token":"<回调中的值>","client_msg_id":"build-42","kind":1,"content":{"text":{"text":"构建成功。"}}}
```

`POST /api/bot/StartStream` 返回 `stream_id` 和 `message_id`。收到首块再创建流。后续使用 `POST /api/bot/AppendStream`，文本直接拼接，换行写在正文内。

```json
{"reply_token":"<回调中的值>","stream_id":"<创建时返回的值>","client_block_id":"part-2","kind":1,"content":{"text":{"text":"\\n以下是测试结果。"}}}
```

上游生成完成后调用 `POST /api/bot/FinishStream`。

```json
{"reply_token":"<回调中的值>","stream_id":"<创建时返回的值>"}
```

同一块重试使用原写入键。收到 `BOT_FORBIDDEN` 时停止生成，旧块不能转投新凭证。主动流仍在创建时提供 `conversation_id`，后续提交 `stream_id` 和对应参数，全程不携带回复 token。

### 一次生成只占一个消息位置

下图按[群消息订阅推送](im-message-architecture.md#6-群消息订阅推送)展示设备提示的成功路径。私聊和群聊都由 `message` 提交后发布 MQ，再由 `message` 消费并调度 MQTT。机器人写入的块不会触发新的 Webhook。

```mermaid
sequenceDiagram
    participant B as bot
    participant M as message
    participant D as PostgreSQL
    participant Q as MQ
    participant T as MQTT
    participant C as 接收设备
    B->>M: SendAsBot，multi_block=true，首块
    M->>D: 同一事务提交主表消息 42 和内容块 0
    M->>Q: message.new 和 message.block.written(42, 0)
    M-->>B: msg_id=42，block_id=0
    Q->>M: 批量投递设备提示
    M->>T: 私聊和小群定向投递或大群订阅广播
    T-->>C: 通知有新消息和首块
    C->>M: Sync 后 ListBlocks(42)，省略块游标
    M-->>C: 块 0
    loop 后续每个块
        B->>M: AppendBlock(42, client_block_id, kind, content)
        M->>D: 同一事务提交块 N 并更新主表末尾
        M->>Q: message.block.written(42, N)
        M-->>B: msg_id=42，block_id=N
        Q->>M: 批量投递设备提示
        M->>T: 发布块 N 提示
        T-->>C: 第 N 块已写入
        C->>M: ListBlocks(42, after_block_id=本地连续末尾)
        M-->>C: 按块号升序返回缺少的块
    end
    B->>M: FinishStream(42)
    M->>D: 同一事务提交结束块并标记主表已结束
    M->>Q: message.block.written(42, N+1)
    M-->>B: 返回最终块号
    Q->>M: 批量投递设备提示
    M->>T: 发布结束块提示
    T-->>C: 最后一块已写入
    C->>M: ListBlocks(42, after_block_id=N)
    M-->>C: block_id=N+1，type=end
```

**发送和追加正文只对 `bot` 开放。** `message/SendAsBot`、`message/AppendBlock` 和 `message/FinishStream` 均标记为 `METHOD_VISIBILITY_INTERNAL`。参照 [AuthorizeMedia](../service/message/targets.go)，在入口检查 `rpc.HeadersFromContext(ctx).FromService == "bot"`。缺失、`gateway` 或其他调用方一律返回 `MESSAGE_FORBIDDEN`。公开的 `message/Send` 只接收普通消息，拒绝多块模式和多块容器。商户和 IM 客户端不能直接写块。结束块由 `message` 在结束事务中生成。

[`from_service`](../infra/rpc/headers.go) 由 RPC 框架填写，表示直接调用方。它依赖[内网信任边界](../infra/rpc/perm.go)，不能从商户 JSON 或 HTTP 请求头取值。`bot` 每次核对安装、回复资格或主动发送权限。`message` 校验 BOT 身份、会话归属及当前发言权，追加还须匹配原机器人、安装和写入代次，禁止跨会话、跨机器人或重装后接续旧消息。

| 内部 RPC | 请求与事务语义 |
| --- | --- |
| `SendAsBot` | 缺省沿用普通发送。`multi_block=true` 时提交目标、`client_msg_id`、首块 `kind + content`。复用[普通发送](../service/message/send.go)的会话序号和幂等检查，同一事务内分配 `msg_id`、插入主表记录和内容块 0。提交后发布 `message.new` 和首块写入提示。返回 `msg_id`、`block_id=0` |
| `AppendBlock` | 提交目标、`msg_id`、`client_block_id`、`expected_last_block_id` 和本块 `kind + content`。仅在[写入期限](#写入期限与凌晨自动结束)内向未撤回、未结束的消息追加内容。事务内分配 `last_block_id + 1`，写块并更新主表末尾。提交后发布写入提示，返回实际块号。禁止调用方直接提交 `type=end` |
| `FinishStream` | 调用[结束事务](#结束块与主表状态)。成功或幂等重试都只返回最终块号 |

### 多块消息存储

**消息头、普通正文和流式内容块均保存在独立的 `message` 库。** 下文使用[逻辑表名](../pb/message/model.proto)。SSE 与普通消息共用 `message_meta`，按[会话 ID 哈希](../service/message/README.md#独立库与哈希分表)选取 `000` 至 `255` 的物理表后缀。发件人、会话、`msg_id`、发送时间、幂等键和撤回状态仍由主表维护。会话列表、历史分页、同步和已读均按这条记录处理。追加正文和结束都不会产生第二条消息、改变排序或增加未读。

| 主表字段 | 首块提交时 | 结束事务提交后 |
| --- | --- | --- |
| `kind`、`sent_at_ms` | `KIND_MULTI_BLOCK`，服务端首次发送时间 | 保持不变 |
| `is_finished` | `false` | `true`，禁止继续追加 |
| `last_block_id` | `0`，每次追加后更新为最新块号 | 最后一个 `type=end` 的块号 |
| `finished_normally` | `is_finished=false` 时忽略 | 仅在主表记录是否正常结束，正常完成为 `true`，其余为 `false` |

主表的 `KIND_MULTI_BLOCK` 只标识这条消息按块存储。扩展 [`getEntry`](../service/message/server.go) 时，`Sync` 和 `History` 返回消息头和 `last_block_id`，客户端据此拉取各块。消息头不包含正文，`MessageContent` 保持现有定义。`is_finished`、`finished_normally` 仅供服务端使用。

**SSE 的全部 `content` 只存入 `message_multi_block`，包括首块。** 普通消息继续从 `message_payloads` 读写正文。SSE 结束时保留原块，主表和 `message_payloads` 都不保存正文副本。

| 块表字段 | 含义与约束 |
| --- | --- |
| `record_key` | 由 `conversation_id:msg_id:block_id` 生成。`msg_id` 只在[所属会话](../service/message/targets.go)内唯一 |
| `conversation_id`、`msg_id`、`block_id` | 三列联合唯一，支持按消息和块号范围顺序读取。每条消息从 0 连续自增，结束块占用最后一个序号 |
| `type` | 仅用于块控制。`type=end` 标记最后一个块，由 `message` 生成，无 `kind`、`content` 或结束原因 |
| `kind`、`content` | 内容块沿用普通消息的 `Kind` 枚举值，`content` 存完整 `MessageContent` 的 PB 序列化结果。逐块使用现有消息解码器和校验逻辑 |
| `client_block_id`、`fingerprint` | `(conversation_id, msg_id, client_block_id)` 唯一。首块和结束块各有服务端保留键，调用方不得占用。内容指纹覆盖块类型和规范编码后的正文 |
| `resource_id`、`created_at_ms` | 媒体块从正文提取资源引用，按会话、消息和资源建立查询索引。写入时间取服务端时钟 |

- **首块幂等。** 回复从来源事件 ID 和商户 `client_msg_id` 派生写入键，主动发送沿用调用方的稳定键。指纹包含发送模式、首块的 `kind` 和 `content`。重试返回原 `msg_id` 和块 0，不重复分配消息或发出新提示。
- **追加幂等。** 商户按流串行提交，使用稳定的 `client_block_id`。`message` 在校验归属后先查同键记录。同键同内容返回原块号，换内容返回 `MESSAGE_IDEMPOTENCY_CONFLICT`。新块按预期末尾、未结束、未撤回和未到期条件更新主表，检查受影响行数。并发冲突或回滚时整次写入不生效，不跳号。结果未知时用原键重试。
- **块内容。** 同一条回复允许图文和其他媒体混排。逐块沿用[类型、大小和附件检查](../service/message/content.go)，禁止嵌套多块消息、密文信封、半份 PB 和原始文件分片。文本块允许单独的换行、空格和缩进，保留原文，空字符串无效。该例外仅用于多块文本，普通文字校验不变。
- **附件。** 商户先通过 `bot` 上传附件，平台按机器人身份存入 `media`，上传完成后返回资源 OpenID。写块时 `bot` 解析该标识，`message` 核对资源归属和类型。下载时 [`AuthorizeMedia`](../service/message/targets.go) 先核对当前会话权限及撤回状态，再确认该资源确实被这条消息的某个块引用。附件字节仍走 `media` 的下载分块协议。

### 结束块与主表状态

**客户端只需要知道消息已结束。** 正常完成、取消、失败、超时和凌晨自动结束都生成同样的 `type=end`。结束块、MQTT、`ListBlocks`、`Sync` 和 `History` 均不携带结束原因或是否正常结束的标记。

服务端在 `message_meta` 中用 `is_finished` 判断能否继续写入。仅在已结束时读取 `finished_normally`。商户调用 `FinishStream` 正常完成回复记为 `true`，取消、失败、超时和凌晨自动结束均记为 `false`。主表无需另存具体原因。

1. 按会话和 `msg_id` 读取主表并校验结束路径。已结束时直接返回最终块号，保留原标记。对未结束的消息，按 `is_finished=false`、未撤回、原 `last_block_id` 及相应的时间条件更新，检查实际受影响行数。
2. 取原末尾加一作为结束块号，在同一事务中写入唯一的 `type=end`，同步设置主表的 `is_finished=true`、`last_block_id` 和 `finished_normally`。事务成功提交后发布该块的 `message.block.written` 事件。
3. 追加、结束、撤回或多个扫描实例并发时，条件更新失败的一方重读主表。若追加先提交，结束块紧随新的末尾。若结束先提交，后续追加失败。终态不可改写，重试不会产生第二个结束块或第二次通知。

上例中消息 42 的四个内容块占用 0 至 3。正常结束后，主表记录 `is_finished=true`、`last_block_id=4`、`finished_normally=true`。无论如何结束，客户端拉取到的最后一块都如下所示。

```json
{"msg_id":42,"block_id":4,"type":"end"}
```

### 写入期限与凌晨自动结束

**用户回复同时受回复 token 和消息自身的期限约束。** Bot 从用户消息发出时计算 24 小时，Message 从首块写入时计算 24 小时。任一到期即拒绝继续写入。主动流仅受后者限制。追加、重试和服务重启均不延长。以下为 Message 自身的判断。

```text
deadline_ms = sent_at_ms + 86_400_000
can_append = kind == KIND_MULTI_BLOCK && !is_finished
             && revoked_at_ms == 0 && server_now_ms < deadline_ms
```

- **到期前。** 在写事务中校验期限，事务重试时重新取时间。必须同时满足调用权限和 `can_append`。即使请求在到期前发出，执行条件写时已到期也拒绝。
- **到期后、扫描前。** 即使主表仍为 `is_finished=false`，也拒绝追加正文和新发起的主动结束、取消写入。旧请求的幂等重试只能返回已提交的结果。仍允许读取已写入的块。客户端保留待补拉记录，直至收到结束块或消息撤回。
- **凌晨扫描。** `cronjob` 默认在 UTC 每天零点向一个 `message` 副本派发 `message.expire_streams`，管理员可修改时区和计划。固定本轮 `cutoff_ms = scan_started_at_ms - 86_400_000`，遍历所有未撤回、`kind=KIND_MULTI_BLOCK`、`is_finished=false` 且 `sent_at_ms <= cutoff_ms` 的主表记录。按 `(kind, is_finished, sent_at_ms, record_key)` 建索引，用发送时间和主键作游标分页，包含以前漏扫的记录。
- **自动结束。** 对每条候选消息在事务内复查条件，执行[结束事务](#结束块与主表状态)。任务补写唯一的 `type=end`，在主表设置 `is_finished=true` 和 `finished_normally=false`。失败记录可重试，任务中断后可从头补扫，已处理的消息不会重复结束。

例如 12 月 15 日 10:00 发送首块，12 月 16 日 00:00 扫描时尚未到期。即使 12 月 16 日 09:59 又追加一块，10:00 起也不能再写入。若仍未结束，12 月 17 日 00:00 的任务会补写结束块。

### 逐块通知与拉取

**每个内容块和最后的结束块各对应一个 `message.block.written` 事件。** 首块另发 `message.new` 以复用会话发现和未读逻辑。结束块的写入提示就是结束通知。服务端不合并不同块的事件，重复提交和回滚不会新增事件。

1. **提交后投递。** [私聊](../service/message/README.md#私聊推送)按目标用户发布，[群聊](im-message-architecture.md#6-群消息订阅推送)按群发布。事件 ID 区分会话、`msg_id`、事件类型、`block_id` 和投递目标。只有 MQ 未确认的提示才写入 `message_push_retry`，重投沿用同一个 `event_id`。
2. **MQTT 载荷。** 沿用 [`Notification`](../pb/infra/mqtt/api.proto) 信封，`schema_version = 1`。扩展 `NotificationHint`，使用 `peer_id` 或 `group_id` 定位会话，携带 `msg_id` 和 `optional int64 block_id`。明确传递首块的零值。提示不含正文和附件内容。
3. **拉取消息块。** 新增外部 RPC `message/ListBlocks`，以 IM 会话鉴权。请求指定 `peer_id` 或 `group_id`、`msg_id`、`optional int64 after_block_id` 和 `limit`。省略游标从块 0 开始，显式传 0 从块 1 开始。每页重新校验可见性和撤回状态，从同一快照读取主表和块表。按 `block_id` 升序返回块列表、`has_more` 和 `last_block_id`。内容块携带现有的 `kind + content`，结束块只携带消息号、块号和 `type=end`。
4. **设备恢复。** Go 核心按会话和 `msg_id` 维护已连续接收的最大块号，宿主按服务器和账号保存该状态。未知消息先同步消息头，再拉缺块。重复或乱序提示可以共用一次分页拉取，游标只推进到连续落盘的位置。消息头与待补拉任务一并落盘后才确认会话同步。MQTT 确认、会话 `synced_through` 和已读位置都不能代替块游标。
5. **丢失提示。** 设备重连、回到前台、打开历史或长时间没有新块时，检查所有未结束或尚有缺块的消息。`has_more=false` 仅表示该页已读到当前末尾。即使主表已结束，也要连续拉齐至 `type=end` 才能移除补拉任务。撤回优先于任何迟到的块和旧响应。

例如设备已保存消息 42 的块 0，先收到结束块 4 的提示。调用 `ListBlocks(msg_id=42, after_block_id=0, limit=2)` 得到块 1 和 2，落盘后从 2 继续拉取，得到内容块 3 和结束块 4。客户端只渲染内容块。稍后块 1 的提示重投时，气泡内容和未读数都不会变化。

### 取消、中断与资源

- 发起人可在写入期限内通过 `message/CancelStream` 停止生成，群内其他普通成员无权代为停止。服务端核验成员、消息、发起人和当前状态，执行结束事务并通知 `bot` 吊销对应回复 token。商户应在下一次写入被拒时停止自己的上游生成。取消操作不能写入正文。
- 设备离线不影响商户分块提交。授权被替换或撤销时，Bot 立即尝试补写结束块。授权自然到期、商户停止推送或本次收尾失败时，由消息服务的到期任务补齐。
- 撤回按首块的发送时间执行[普通撤回规则](im-message-architecture.md)，追加不会延长期限。撤回与追加竞争同一条消息元数据。撤回成功后停止写入和拉取，历史只返回占位，附件拒绝下载，客户端清除整条消息缓存的块与按钮。
- 单块文本上限 8 KiB，序列化 `MessageContent` 上限 12 KiB。结束块不占正文配额。大群按每块的实际通知量及设备补拉次数压测。

## 命令与菜单

一个机器人可以给私聊、群或具体成员注册不同操作。机器人程序持自己的 Token 配置，商户后台可预览。只允许配置自己的机器人与有效安装范围。用户在客户端选择命令或按钮，服务端根据已登录用户和当前会话完成路由。

### 注册与覆盖

`SetCommands` 和 `SetMenu` 各自按作用域原子替换整份配置。提交 `expected_version`，并发变更返回冲突。删除该层配置恢复继承，显式空列表表示隐藏。建议按下列顺序选取首个命中的配置，角色不符的作用域跳过。

```text
CONVERSATION_MEMBER  指定会话内的特定成员
CONVERSATION         指定会话
GROUP_ADMIN          群主或管理员
PRIVATE / GROUP      对应会话类型
DEFAULT              机器人默认配置
```

机器人在群 `oc_fb21` 注册命令的 `POST /api/bot/SetCommands` 请求示例。存储名不带斜杠，客户端展示 `/translate`。首版建议限制命令名为 1–32 位小写字母、数字或下划线，同一作用域内不得重名。

```json
{
  "scope": "CONVERSATION",
  "conversation_id": "oc_fb21",
  "expected_version": 0,
  "commands": [
    {"command": "help", "description": "查看使用帮助"},
    {
      "command": "translate",
      "description": "翻译文本",
      "parameters": [
        {"name": "language", "label": "目标语言", "type": "string", "required": true},
        {"name": "text", "label": "原文", "type": "string", "required": true}
      ]
    }
  ]
}
```

同一会话的 `POST /api/bot/SetMenu` 示例。`COMMAND` 引用已注册命令，`CALLBACK` 触发独立事件，`FILL_INPUT` 只填草稿，`SUBMENU` 展开子菜单，`OPEN_URL` 在展示目标域名后打开经校验的 HTTPS 地址。限制层级、条目数、文本和回调值长度，禁止执行商户脚本。

```json
{
  "scope": "CONVERSATION",
  "conversation_id": "oc_fb21",
  "expected_version": 0,
  "title": "助手",
  "items": [
    {"title": "使用帮助", "type": "COMMAND", "value": "help"},
    {"title": "翻译", "type": "FILL_INPUT", "value": "/translate "},
    {
      "title": "我的设置",
      "type": "SUBMENU",
      "items": [
        {"title": "切换模型", "type": "CALLBACK", "value": "model:choose"}
      ]
    }
  ]
}
```

### 调用和回调

- 输入 `/` 按机器人分组展示匹配的命令与说明。私聊 `/help` 直接定位会话机器人。多人群中 `/help@astra_bot` 或点选命令定位唯一目标。裸命令有多个匹配时先选择，不能广播。以结构化目标和服务端的命令记录分发，昵称文字不作为授权依据。
- 支持按参数声明生成原生表单。`/translate en 你好` 和点菜单填写表单走同一 `InvokeCommand`。缺少必填参数先补齐，取消不发消息。服务端复核参数类型、长度、枚举、角色、版本及执行权限。展示范围不能代替执行鉴权。
- 命令由 `bot` 产生 `interaction.command` 事件。显式命令独立路由，不再重复转发为普通消息。无效或过期操作提示刷新，保留用户输入。命令回调只接收回执，不签发回复 token。示例为 Webhook 的 `data` 部分。

```json
{
  "conversation_id": "oc_fb21",
  "sender": {"user_id": "ou_a81f"},
  "command": "translate",
  "arguments": {"language": "en", "text": "你好"},
  "invocation_id": "inv_e572"
}
```

- 消息内按钮随机器人自己的正文一起发送。每行可含多个按钮。常驻菜单和消息按钮共用动作类型，消息按钮额外绑定消息、版本、可操作人和有效期。示例为一条含按钮的普通回复。

```json
{
  "kind": 1,
  "content": {"text": {"text": "请选择目标语言"}},
  "inline_keyboard": [
    [
      {"title": "英语", "type": "CALLBACK", "value": "language:en"},
      {"title": "日语", "type": "CALLBACK", "value": "language:ja"}
    ]
  ]
}
```

- 客户端只提交平台下发的操作标识、版本和稳定调用 ID。`InvokeCallback` 查找对应的服务端配置，向目标机器人回调 `interaction.callback`，附 `callback_id`、会话、点击者、配置值和可选消息 ID。点击不在聊天中发送按钮文字。一次性按钮条件消费，连点或重试只生效一次。敏感操作另行确认，商户仍须核验自己的业务权限。
- `AnswerCallback` 可向点击者反馈成功或失败。`UpdateMessage` 首版限定更新机器人自己消息的按钮和交互状态，不提供任意改写历史正文的能力。撤回、过期、换账号或失去授权后拒绝执行旧按钮。
- 配置或作用域变化后发送 `bot.commands.changed`、`bot.menu.changed` 提示，Go 核心按当前用户和安装重新拉取有效配置。重连或角色改变时复核版本，移除安装时清除缓存。

## 客户端行为

- **市场与安装。** 在联系人或群管理提供「添加机器人」。详情展示 BOT 标记、商户、申请的数据范围、是否允许主动发送、是否可下载附件。确认页明确告知「消息将发送到第三方商户服务器」。确认前可取消，失败保留目标会话，重复点击不会消耗额外名额。
- **授权可见。** 群资料持续展示已安装机器人和接收范围。安装、扩大读取权限、移除时发送系统提示，说明从何时生效。普通成员只读，管理员可切换范围、禁用能力或移除。私聊设置允许本人修改权限、删除或拉黑。
- **输入。** 私聊输入框旁展示机器人菜单，群聊输入 `/` 后按机器人分组。输入 `@` 时选取真实成员节点。桌面支持方向键选择、Enter 确认和 Esc 关闭，中文输入法组词优先。手机用自适应列表或底部面板，键盘弹起保持提交键可见。表单与子菜单返回时保留原草稿。
- **按钮。** 点击显示处理中，成功更新按钮或给点击人短提示。失败时区分已过期、权限变化和可重试错误。恢复焦点与阅读位置，敏感表单值不自动写进群消息。
- **流式气泡。** 按 `block_id` 顺序在原气泡中展示连续的内容块，复用普通消息的渲染组件。相邻文本按原文拼接，保留换行和缩进。图片、视频和文件按顺序展示。收到 `type=end` 且前面的内容齐全后停止生成动画，不显示结束原因或额外气泡。支持复制、停止和重新生成。翻阅历史时暂停自动跟随，读屏按段或结束时提示。
- **多端。** Windows、macOS、Android、iOS 通过 [Go 核心库](CLIENT_CORE.md) 接收 PB 快照和事件。Flutter 不直连商户。切换服务器、账号或安装后，旧回调、草稿、授权和表单结果不能写入新会话。

## 接口与存储

### 拟议 RPC 清单

按 [仓库约定](../AGENTS.md) 在 `pb/bot/` 定义业务服务、模型和事件，生成到 `service/bot/`。每个 RPC 显式标记可见性。商户和机器人使用 `POST /api/<service>/<method>`。商户协议单独定义会话、授权和事件字段，正文直接导入 [`airim.message.Kind` 和 `airim.message.MessageContent`](../pb/message/api.proto)。出入站仍须转换商户范围内的标识并过滤未授权内容。

| 调用方 | 目标服务 | 可见性 | 主要方法 |
| --- | --- | --- | --- |
| 平台管理员 | `admin` | external | `CreateMerchant`、`SetMerchantStatus`、`BanBot`、`ListBotDeliveries`、`RetryBotDelivery` |
| `admin` | `bot` | internal | `AdminCreateMerchant`、`AdminSetMerchantStatus`、`AdminBanBot`、`AdminListDeliveries`、`AdminRetryDelivery` |
| `message` | `bot` | internal | `PublishMessage` 通知新消息、撤回和用户停止流式回复 |
| `mq` | `bot` | internal | `HandleWebhook` 处理单次商户回调 |
| 商户操作员 | `bot` | external | `MerchantLogin`、`MerchantLogout`、`CreateBot`、`UpdateBot`、`SetListing`、`RotateToken`、`CreateInvitation`、`DisableInvitation`、`ListDeliveries` |
| IM 用户 | `bot` | external | `ListMarket`、`GetBot`、`PreviewInvitation`、`InstallBot`、`ListInstallations`、`UpdatePermissions`、`RemoveBot` |
| IM 用户 | `bot` | external | `GetInteractions`、`InvokeCommand`、`InvokeCallback` |
| 机器人程序 | `bot` | external | `ListMyInstallations`、`SendMessage`、`StartStream`、`AppendStream`、`FinishStream`、`GetHistory`、`UploadMedia`、`DownloadMedia` |
| 机器人程序 | `bot` | external | `SetCommands`、`GetCommands`、`DeleteCommands`、`SetMenu`、`GetMenu`、`DeleteMenu`、`AnswerCallback`、`UpdateMessage` |
| IM 用户 | `message` | external | `ListBlocks` 拉取消息块，`CancelStream` 请求停止生成 |
| `bot` | `message` | internal | `SendAsBot` 发送普通消息或首块，`AppendBlock` 追加一块，`FinishStream` 结束生成，`GetBotVisibleMessage`、`GetConversationBoundary` 查询授权范围内的消息与边界 |
| gateway、MQ、`message` | `bot` | internal | 分别用于凭证校验、业务事件消费、取消生成通知。内部 RPC 不开放 HTTP |

成功和系统错误复用[公共错误码](../pb/common/error.proto)。`bot.ErrorCode` 在 10000–20000 范围内定义业务码。至少区分凭证失效、商户或机器人停用、邀请码不可用、安装失效、能力不足、配置冲突、重复请求内容冲突、按钮失效及流序号冲突。跨服务保留 `source/code/message` 和请求 ID，错误说明不含内部标识或凭据。SDK 按来源和枚举处理，Go 调用方可用 `errors.As` 提取。版本冲突先刷新，结果未知的写请求沿用原幂等键。

### 主要持久化记录

| 所有者 | 逻辑记录 | 关键约束或查询 |
| --- | --- | --- |
| `bot` | Merchant、MerchantOperator、Bot、BotCredential | 商户状态、账号归属、全局机器人用户名与内部用户一一对应、凭证版本和吊销时间 |
| `bot` | BotInvitation、BotInstallation、PermissionVersion | 邀请码摘要唯一，条件核销。安装按机器人和目标查重，按会话查有效安装。权限版本含生效边界 |
| `bot` | OpenIdentity | `(merchant, type, lookup_digest)` 与 `(merchant, open_id)` 分别唯一 |
| `bot` | BotDelivery | 投递去重和状态、未确认的 MQ 发布恢复。每个事件至多一次 HTTP 请求 |
| `bot` | Valkey | 当前回复凭证摘要、路由、授权版本、流进度、写入锁、到期收尾索引和附件 ID 映射 |
| `bot` | CommandSet、Menu、Interaction | `(bot, scope, target)` 的配置版本，操作归属、失效时间、调用 ID 和已执行结果 |
| `message` | `message_meta` | 消息主体、发送时间、末尾块号及服务端的 `is_finished` 和 `finished_normally`。按类型、结束标识和发送时间扫描到期消息 |
| `message` | [`message_multi_block`](#多块消息存储) | 全部 SSE 正文和唯一的结束块，按 `(conversation_id, msg_id, block_id)` 唯一，按写入键去重 |
| `message` | `message_push_retry` | 私聊和群聊共用的设备提示补发表，仅保存 MQ 未确认的事件 |

管理操作记录操作者、作用对象、版本、变更原因与结果。后台可查询事件的投递状态。旧版 `failed` 事件的人工重投仍需授权与审计，新版 `dropped` 是终态。

## 交付与验收

### 建议顺序

1. **身份和安装。** 先扩展 PB 元数据、服务注册与 gateway，再加入 `bot`、BOT 账号类型和管理员、商户后台。跑通公开市场、邀请码安装、权限切换和移除。验证普通好友及群成员入口无法绕过安装校验后开放市场。
2. **消息闭环。** 接入 `PublishMessage`、MQ、商户映射、Webhook、普通回复和主动发送。提供商户本地测试程序，覆盖签名校验、去重和故障恢复。媒体与历史能力在各自鉴权测试通过后单独开启。
3. **流式消息。** 新建 `message_multi_block`，迁移主表的结束字段和扫描索引，旧消息保持原类型和正文。先上线读写 RPC、提交后 MQ 提示、凌晨自动结束任务和 Go 核心补拉机制，再接 商户逐块回复、主动流及 Flutter 渲染。旧客户端显示可读的占位或完成摘要，无法安全降级时按客户端能力控制启用。
4. **交互。** 上线命令、菜单、内联按钮和参数表单。更新 [核心库路由](../client/core/protocol.go)、[Flutter PB 生成入口](../client/desktop/tool/generate.sh) 和桌面、移动端测试。商户 Go SDK 可在 `client/bot/` 封装验签、事件分发、流式写入与取消。

新增机制分阶段启用，优先部署可读取新数据的版本。保留旧消息字段编号，迁移存量普通账号和旧路由的默认行为。回滚时关闭新增安装和流创建，终止或排空在途任务，保留已经提交的正文与审计记录。

### 验收用例

使用两个商户、同商户下两个机器人、一个普通成员、一个群管理员和两台终端。所有数据均为测试数据。下面是后续开发的验收标准。

| 操作 | 预期结果 |
| --- | --- |
| 普通用户或机器人 Token 请求创建商户、发布机器人，交叉使用四类 Header | 拒绝越权；只有平台管理员能开通商户，商户只能发布自有机器人 |
| 未上架机器人通过市场、普通好友申请、群成员 ID 尝试添加，再并发兑换同一个一次性码 | 不公开、不绕过，只有一个目标成功，原请求重试不再扣次 |
| 下架、禁用商户、重新启用、移除后重装 | 下架保留已有安装，禁用停止全部收发，恢复不补发，重装不继承旧回调和按钮 |
| 同一用户向三个机器人发消息，跨商户复用 OpenID，跨机器人复用授权 | 同商户同 ID，异商户不同 ID，两种越权均拒绝。检查嵌套 @、引用和附件地址 |
| 在 `MENTION` 群发普通消息、纯文字 @、真实 @、定向命令 | 只有真实 @ 产生消息回调，命令仅到指定机器人一次，摘要和历史查询不泄漏未授权内容 |
| `ALL` 降为 `MENTION` 后重投积压消息，再提高权限 | 未授权旧消息不会外发。已撤回正文、无权限附件和 E2EE 内容不可见 |
| 商户超时、重复投递、回复落库时断线、同一发送键换正文 | 用户发送不被阻塞，事件可追踪，同一回复幂等键至多创建一条消息，键冲突返回可识别错误 |
| 机器人只认识群内某用户或在群内被禁言 | 不可主动私聊该用户，禁言期间禁止普通和流式发言 |
| 通知群安装设为 `NONE` 并授予主动发送权限，模拟安装通知丢失 | 仅通过安装列表即可发送首条告警，群里普通消息、@ 和命令均不回调 |
| 仅发 `start` 后断开，再用新事件发送上例四个内容块并结束 | 首次没有空白消息。第二次主表只有一行，块表有内容块 0 至 3 和结束块 4，`message_payloads` 无副本。一次新消息提醒、五个块写入事件，未读只增加一条 |
| 正常结束后重复调用结束接口，再尝试追加 | 主表标记已正常结束。重试只返回原结束块号，追加失败，结束块不可覆盖 |
| 同一用户连续发消息、旧回调迟到、跨用户复用、回复满 24 小时 | 最新消息之前的 token 全部失效，其他用户不受影响。新 token 不得写旧流。到期拒绝追加且不能续期 |
| 主动流距首块发送满 24 小时前 1 毫秒、恰好满 24 小时及扫描前分别提交新块 | 前者允许写入且不续期，后两者拒绝，未增加块号和通知。读请求仍能获取已提交的块 |
| 凌晨任务跨页扫描，两个实例并发执行，重启后补扫 | 只处理已到期、未撤回、未结束的多块消息。每条补写一个结束块，主表标记已结束且 `finished_normally=false`。已结束、未到期及普通消息保持原状 |
| 结束事务中途失败或结束块的 MQTT 通知丢失 | 事务失败时主表和块表一起回滚，不发布提示。提交后通知丢失时，设备重连补齐结束块，气泡停止生成 |
| 对相同文字、图片、视频、文件分别走普通消息和多块消息，使用同一资源引用 | 两条路径使用相同的 `Kind` 和 `MessageContent`，同一个解码器可以读取两者。相邻文字直接拼接，保留单独的 `\n` 和缩进 |
| 分别正常完成、取消、失败、超时和凌晨自动结束 | 仅正常完成时主表的 `finished_normally=true`。所有结束块均只含 `msg_id`、`block_id` 和 `type=end`，通知、同步、历史、补拉均不泄露结束原因 |
| 不同会话中 `msg_id` 相同，重试首块、并发追加、回滚后重试、同键换正文 | 各自从 0 开始，互不串写。重试命中原块，回滚不占块号，冲突不覆盖原块且不重复通知 |
| 先收到块 3，再收到块 0，另一台设备离线至结束且已同步过消息头 | 两台设备均从本地连续位置补齐。省略游标包含块 0，传 0 不重复拉首块。内容、顺序和未读数一致 |
| 公开 `Send` 发送多块容器，或缺失调用方、非 `bot` 服务、另一机器人尝试追加 | 内部写接口不可经网关访问，所有越权写入均失败，消息、块号和通知保持原状 |
| SSE 提前断开、超时、用户停止、撤回后收到迟到块或下载旧附件 | 中断保留已提交的块，终态拒绝新块。撤回只留占位，旧响应不能恢复内容，下载被拒绝 |
| 两个机器人注册 `/help`，使用定向命令、表单、动态菜单和一次性按钮 | 无歧义路由，参数一致，菜单自动刷新，角色变更或旧版本拒绝执行，连点仅生效一次 |

### 待定事项

- 商户上架是否需要额外的平台审核，商户操作员能否划分运营、开发和只读角色。
- 权限变更时的群通知样式、历史开放范围及消息投递记录保留期限。确定前默认关闭历史读取，投递记录只展示脱敏元数据。
- 依据大群和长输出压测确定单流块数、写入速率、拉取页大小、重试预算及死信保留期。后续再评估模型厂商 SSE 格式适配、长轮询、更多语言 SDK 和机器人独立 E2EE 设备。
