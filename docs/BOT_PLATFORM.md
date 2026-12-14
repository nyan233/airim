# AirIM 机器人接入框架

**状态：设计草案，尚未实现。** 本文给出平台、商户和客户端之间的约定。示例使用虚构数据，新增 RPC、事件、字段与配置均为拟议契约。现有工程以 [IM 业务架构](IM_ARCHITECTURE.md)、[消息协议](../pb/message/api.proto) 和 [网关设计](GATEWAY.md) 为准。

| 要解决的问题 | 阅读顺序 |
| --- | --- |
| 谁可以上架、谁能添加、商户能看到什么 | [服务边界](#服务边界) → [商户与市场](#商户与市场) → [身份隔离](#身份隔离) → [会话授权](#会话授权) |
| 如何收发消息和实现 AI 回复 | [消息投递](#消息投递) → [商户协议](#商户协议) → [流式回复](#流式回复) |
| 如何给会话增加操作入口 | [命令与菜单](#命令与菜单) → [客户端行为](#客户端行为) |
| 如何拆分开发、验证和发布 | [接口与存储](#接口与存储) → [交付与验收](#交付与验收) |

## 已确定的需求

- `bot` 负责机器人和市场。平台管理员在后台手动开通商户，商户只能在后台发布自己的机器人。公开机器人可从市场添加，未公开的机器人必须凭邀请码添加。
- 每个商户看到独立的用户、群等标识。同一商户内可识别同一对象，跨商户无法直接按 ID 关联。
- 按机器人在具体会话中的授权决定消息回调。允许读取会话时回调新消息，未允许时只有明确 @ 该机器人才触发消息回调。机器人主动发消息必须调用平台 API。
- 支持 Webhook 中直接返回 SSE，AI 的连续输出在聊天中只占一条消息。机器人可在自己的会话中动态注册菜单、命令和消息按钮。

### 贯穿示例

商户「星河」在后台创建 `@astra_bot`。群管理员通过邀请码把它加进研发群，保留默认的「仅 @」。甲发「明早开会」，机器人收不到。乙发「@Astra 帮我解释这段代码」，平台只投递乙这条消息。商户直接在 HTTP 响应中持续输出文本。甲、乙看到同一个逐步更新的气泡，各自设备独立同步。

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
    MSG -->|事务 outbox| Q[MQ]
    Q -->|事件引用| B
    B -->|Webhook 请求| W
    W -.->|同一响应内返回 JSON 或 SSE| B
    MSG -->|MQTT 提示| C
```

| 归属 | 负责的事实和操作 |
| --- | --- |
| `bot` | 商户及其操作员、机器人凭证、市场、邀请码、安装与权限、商户标识映射、命令菜单、Webhook 投递和流式响应解析。首版商户管理放在本服务 |
| `user`、`contact`、`group` | 分配机器人的内部 `user_id` 和 BOT 账号类型，维护头像昵称、私聊联系人、黑名单、群成员和禁言。BOT 账号禁用普通密码登录、设备会话和直接注册 |
| `message`、`media` | 唯一的消息写入与排序入口，负责消息幂等、历史、撤回、流式快照、同步和附件授权。普通聊天的状态与权限规则继续生效 |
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

[现有网关](../infra/service/gateway/adminweb.go) 按服务名区分两类 Header。`bot` 的不同方法面向三种调用者，需要扩展 [PB 方法元数据](../pb/options/method.proto)、注册目录、网关凭证提取和 [限流身份解析](../infra/service/gateway/identity.go)，按方法明确身份类型。旧路由保留原行为，新增 bot 外部方法必须显式声明。未知身份策略拒绝转发。

| 调用者 | HTTP 凭证 | 接口示例 | 限流身份 |
| --- | --- | --- | --- |
| IM 用户 | `IM_SESSION_ID` | 市场、安装、授权、调用命令、停止生成 | IM 用户 |
| 平台管理员 | `ADMIN_SESSION_ID` | `admin/CreateMerchant`、`admin/BanBot` | 管理员 |
| 商户操作员 | `MERCHANT_SESSION_ID` | `bot/CreateBot`、`bot/SetListing`、`bot/CreateInvitation` | 商户及操作员 |
| 机器人程序 | `BOT_TOKEN` | `bot/SendMessage`、`bot/SetCommands` | 机器人，另受商户总配额约束 |

登录等显式匿名入口按来源 IP 限流。网关只接受该路由声明的凭证，禁止从请求体获取会话或身份。`bot` 每次核验凭证、所属商户、机器人状态和目标授权。令牌摘要用于验证，回调密钥需能用于签名，单独加密保管。轮换 Token 不改变机器人身份或 OpenID。

沿用 Valkey 的「接口 + 身份」配额和 `429 / Retry-After`、`503` 行为。并发流数量、回调并发和每群发信频率由 `bot` 另行限制，避免单个商户占满投递资源。

### 商户可见标识

商户 API 和 Webhook 使用独立的对外数据结构。`merchant_id` 来自已验证的凭证或安装归属，只用于划分范围。平台持有加密密钥，不能用可见的商户编号直接充当密钥。

| 对象 | 内部逻辑键 | 星河商户的两个机器人 | 另一商户 |
| --- | --- | --- | --- |
| 用户 | `user_id = 9` | `ou_a81f` | `ou_79c3` |
| 群 | `group_id = G` | `og_729a` | `og_13d0` |
| 会话 | 私聊双方或群消息流 | `oc_fb21` | `oc_1ca3` |
| 消息 | `(会话, msg_id)` | `om_b0f7` | `om_c219` |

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
| `can_send_message` | 关闭，通知型可申请 | 允许调用主动发送接口。对当前事件的一次直接回复使用绑定原会话的回复资格，仍须有发言权限 |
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

`message` 已有 [消息事务](../service/message/send.go) 和 [面向设备的通知](../service/message/delivery.go)。增加面向后端的业务 outbox，复用 [MQ](../infra/service/mq/README.md) 的订阅机制。商户故障不得阻塞用户发消息。

```mermaid
sequenceDiagram
    participant U as 用户
    participant M as message
    participant Q as MQ
    participant B as bot
    participant W as 商户
    U->>M: 群聊中明确 @Astra
    M->>M: 事务提交消息、设备提示和事件引用
    M-->>U: 发送成功
    M->>Q: 提交后发布，按会话分片
    Q->>B: 投递有序事件
    B->>B: 事务去重，记录待投递任务
    B-->>Q: 确认接收
    B->>B: 复核授权、取可见内容、转换 OpenID
    B->>W: POST Webhook
    W-->>B: 204 或 JSON 或 SSE
    B->>M: 有回复时按原事件幂等写入
```

1. 消息写入和撤回均在原事务内写稳定事件 ID、会话、消息 ID、类型与必要追踪信息。事件优先保存引用，避免复制完整聊天正文。按会话顺序发布，失败保留 outbox。MQTT 离线或机器人没有在线设备都不影响此链路。
2. `bot` 消费者按 `(subscription_id, source_event_id)` 去重，为符合条件的安装创建独立投递记录和随机的对外 `event_id`。本地事务完成才确认 MQ。MQ 确认不等待外部 HTTP 请求。商户无法接触 MQ 或内部事件标识。
3. Worker 按 `(installation_id, conversation)` 顺序发起投递，按机器人和商户限制并发与积压。每次向外发送前复查事件可见性和撤回状态。SSE 确认接收并创建流后释放该队列位置，后续生成独立处理。
4. 成功处理普通响应，或记录已接受的 SSE 流后，完成投递。连接中断、超时、429 和 5xx 在尚未确认时以相同 `event_id` 退避重试，每次签名使用新时间戳与 nonce。永久错误或超过上限进入死信，记录原因并允许后续消息推进。后台重投走同一套授权与幂等检查，标记为重投，不承诺恢复原顺序。
5. 机器人收到的事件是**至少一次**语义，商户先按 `event_id` 持久化去重再执行副作用。平台也按事件绑定唯一回复，重复响应不再创建消息。记录尝试次数、响应码、延时、请求 ID 和脱敏错误，避免记录原文、商户密钥或完整 URL 参数。

撤回先使排队中的原文失效。若商户已接收或可能已接收原消息，且安装仍有效，发送仅含已公开消息标识的 `message.revoked` 通知，商户移除对应内容。若原消息尚未出站则不暴露它的存在。对设备的撤回处理仍遵循 [消息撤回约定](im-message-architecture.md)。

### 主动消息

商户持 Bot Token 请求 `POST /api/bot/SendMessage`。`conversation_id` 必须属于这个机器人当前有效的安装。仅在群里见过某个 `ou_` 标识，不获得向该用户私聊的权利。

```json
{
  "conversation_id": "oc_915e",
  "client_msg_id": "deploy-build-42-ok",
  "content": {"type": "text", "text": "构建 42 已完成。"}
}
```

`bot` 验证主动发送权限、状态和配额，反查目标后调用 `message/SendAsBot` 内部 RPC。`message` 核对可信的服务调用与机器人身份，复用 [发送权限和幂等检查](../service/message/send.go)。发件人由平台确定，商户不能传入其他发送者或普通 IM 会话。私聊检查联系人与黑名单，群聊检查成员和发言权。

同一机器人、会话、`client_msg_id` 和相同内容的重试返回同一 `om_`，不同内容返回幂等冲突。主动发送、回调回复、流式创建使用不同的内部幂等前缀。机器人产生的消息默认不触发机器人回调，防止互相回复。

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
    "sender": {"user_id": "ou_a81f", "nickname": "小乙"},
    "content": {"type": "text", "text": "@Astra 帮我解释这段代码"}
  }
}
```

示例是平台已验证提及节点后发给商户的文本视图。私聊省略 `group_id`。按 `event_type` 区分安装、消息、撤回、命令、按钮和流取消。`schema_version` 管理载荷兼容性。事件时间保持不变，签名时间按每次投递生成。本文示例中的 `_ms` 为 Unix 毫秒。

### 回调验证

- 每个机器人独立回调密钥。请求携带 `X-AirIM-Key-Id`、`X-AirIM-Timestamp`（Unix 秒）、`X-AirIM-Nonce` 和 `X-AirIM-Signature`。建议签名为 `hex(HMAC-SHA256(secret, timestamp + "\n" + nonce + "\n" + raw_body))`，按原始字节验签，使用恒定时间比较。商户验证时间窗和签名后原子登记 nonce，再按事件 ID 去重。轮换期间按密钥版本验签。可参考 [Webhook 验签实践](https://docs.github.com/en/webhooks/using-webhooks/validating-webhook-deliveries)。
- 配置时和每次建连时验证回调地址、协议、证书和实际连接 IP。禁止重定向及访问环回、内网、链路本地和云元数据地址。限制响应大小、连接数和超时。出站请求只发送自定义回调头，不转发调用方凭据。参见 [OWASP 出站请求防护](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html)。

### 回应一次事件

| HTTP 响应 | 平台行为 |
| --- | --- |
| `204 No Content` | 已接收，无直接回复。后续主动通知必须另走授权的 Bot API |
| `200 application/json` | 校验 `{"content":{"type":"text","text":"收到"}}`，以原事件为幂等键在原会话回复一次 |
| `200 text/event-stream` | 在本次 Webhook 响应中读取 SSE，绑定同一事件，创建一条流式消息 |

只有准许回复的消息或交互事件允许携带正文，安装、撤回和取消通知只需确认。商户不能在回复中改写目标。平台先持久化已接收的结果或流创建意图，再异步提交给 `message`。下游短暂失败时重试内部写入，无需重新要求商户执行任务。

## 流式回复

### 商户输出

SSE 只用于商户返回给 `bot` 的 HTTP 响应。商户逐段写入并及时 flush，平台遵循 [SSE 事件格式](https://html.spec.whatwg.org/multipage/server-sent-events.html) 解析 UTF-8 文本和空行分隔的事件。以下事件名和数据由 AirIM 约定，最后一个事件也需以空行结束。

```text
event: start
data: {"format":"markdown"}

event: status
data: {"text":"正在整理说明"}

id: 1
event: delta
data: {"text":"这段代码"}

id: 2
event: delta
data: {"text":"用于合并重复请求。"}

event: done
data: {"finish_reason":"stop"}

```

| 事件 | 语义 |
| --- | --- |
| `start` | 每个响应一次，指定 `text` 或 `markdown`。平台绑定原事件并分配消息 ID，商户不能指定发送方和会话 |
| `status` | 可选的短状态提示，例如「正在查询订单」。只展示用户可见的进度，结束时清除，状态不计入正文 |
| `delta` | `id` 从 1 连续递增，`text` 是追加片段。相同 ID、相同内容可去重。冲突、缺口或格式错误使该流失败，禁止拼接不完整的结果 |
| `done`、`error` | 显式成功或失败。没有终止事件就断开按中断处理。首版不假设能自动续接模型推理 |

商户也可主动调用 `bot/StartStream → AppendStream → FinishStream`。该路径要求主动发送权限，使用 `client_msg_id` 和平台返回的商户可见 `stream_id`。两条路径共用消息状态机。现有 [网关](../infra/service/gateway/gateway.go) 以 JSON 请求转发一元 RPC，调用超时为 10 秒。商户主动追加采用短请求，Webhook 响应由 `bot` 独立连接读取，均无需让 gateway 长时间等待模型生成。

### 一次生成只占一个消息位置

在 [MessageContent](../pb/message/api.proto) 扩展 `StreamContent`，字段建议包括 `stream_id`、`format`、`status`、`sequence`、预览、正文引用、开始与结束时间、`finish_reason`。保留旧字段和枚举编号。只有正在生成的流可追加，普通消息和已结束正文沿用不可任意编辑的语义。

1. **创建。** `message/CreateStream` 以稳定的回复键或主动发送键幂等创建，事务内分配一个 `msg_id`、写入 `GENERATING` 占位、发出新消息提示。会话排序、未读和新消息提醒只发生一次。
2. **追加。** `bot` 首段立即提交，后续按时间或字节聚合为批次。批次序号 `sequence` 与商户 SSE 的 `id` 分开。`message/AppendStream` 验证归属、权限、当前写入代次和连续序号。相同批次重试幂等，旧写入者或序号冲突不得覆盖已提交片段。
3. **通知。** 服务端持久化批次后通过 MQTT 合并发送 `message.stream.changed` 提示，包含会话、消息和最新序号。Go 核心库调用 `message/GetStream(after_sequence, limit)` 拉取连续片段，范围过旧时返回可分页的快照。每台在线设备独立合并，不向 MQTT 广播每个 Token。
4. **结束。** `message/FinishStream` 刷入尾批次，将生成态条件更新为 `COMPLETED`、`CANCELLED`、`FAILED` 或 `TIMEOUT`，固化正文与最终序号并通知终端。重复结束返回已生效结果。终态拒绝迟到的追加，原消息撤回后隐藏全部正文和按钮。
5. **恢复。** 新消息同步仍按 `msg_id`。设备持久化未结束流及其 `sequence`，缺段、重连、回到前台或生成长时间无更新时主动补查。即使 `synced_through` 已越过该消息也要补齐。跨设备打开历史时，分页获取已经完成的正文。旧快照不能复活已撤回的消息。

### 取消、中断与资源

- 发起人可点「停止生成」。群内其他普通成员不能代为停止。服务端核验成员、消息、发起人和当前状态后提交取消，通知 `bot` 关闭上游连接，必要时向商户另发 `stream.cancelled`。商户 SDK 将取消传给模型。平台保证停止接纳新片段，上游实际停止时间由商户决定。
- 终端离线不代表取消。商户连接中断、进程重启后失去流所有者或超时，保留已经提交的部分并标记原因。已接受的 SSE 不自动重放整个 Webhook。用户点「重新生成」创建新的请求和消息，明确区分重试同一批次与新一轮生成。
- [普通消息校验](../service/message/content.go) 限制文字 8 KiB、PB 正文 12 KiB。流式长文建议在 database 按消息和批次分块保存，消息记录只放预览与受控引用。分页读取始终检查可见性。避免将整篇长文放入单条提示、MQ 事件或普通正文。以持久记录恢复状态，进程内仅缓冲未提交片段。
- 建议初始参数为首段立即发送，后续 100 ms 或 1 KiB 聚合，首事件等待 30 秒、空闲 60 秒、总时长 30 分钟、单条累计 1 MiB。允许 SSE 注释心跳，心跳不延长总时限。超过限制终止并提示原因。大群按活跃读者和提示合并频率压测，这些数字是候选值。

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
- 命令由 `bot` 产生 `interaction.command` 事件。显式命令独立路由，不再重复转发为普通消息。无效或过期操作提示刷新，保留用户输入。命令也能返回 JSON 或 SSE。示例为 Webhook 的 `data` 部分。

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
  "content": {"type": "text", "text": "请选择目标语言"},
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
- **流式气泡。** 原位更新纯文本或 Markdown，处理未闭合代码块，禁用可执行内容和自动加载外站资源。支持复制、停止、失败提示和重新生成。用户翻阅历史时暂停自动跟随，回到底部再恢复。读屏按段或终态提示，避免逐 Token 重复播报。
- **多端。** Windows、macOS、Android、iOS 通过 [Go 核心库](CLIENT_CORE.md) 接收 PB 快照和事件。Flutter 不直连商户。切换服务器、账号或安装后，旧回调、草稿、授权和表单结果不能写入新会话。

## 接口与存储

### 拟议 RPC 清单

按 [仓库约定](../AGENTS.md) 在 `pb/bot/` 定义业务服务、模型和事件，生成到 `service/bot/`。每个 RPC 显式标记可见性。以下按调用方列出主要接口，商户和机器人使用 `POST /api/<service>/<method>`。商户对外 JSON 由独立 PB 类型表达，`content` 的 `type` 与正文互相校验，禁止原样返回 IM 内部 PB。

| 调用方 | 目标服务 | 可见性 | 主要方法 |
| --- | --- | --- | --- |
| 平台管理员 | `admin` | external | `CreateMerchant`、`SetMerchantStatus`、`BanBot`、`ListBotDeliveries`、`RetryBotDelivery` |
| `admin` | `bot` | internal | `AdminCreateMerchant`、`AdminSetMerchantStatus`、`AdminBanBot`、`AdminListDeliveries`、`AdminRetryDelivery` |
| 商户操作员 | `bot` | external | `MerchantLogin`、`MerchantLogout`、`CreateBot`、`UpdateBot`、`SetListing`、`RotateToken`、`CreateInvitation`、`DisableInvitation`、`ListDeliveries` |
| IM 用户 | `bot` | external | `ListMarket`、`GetBot`、`PreviewInvitation`、`InstallBot`、`ListInstallations`、`UpdatePermissions`、`RemoveBot` |
| IM 用户 | `bot` | external | `GetInteractions`、`InvokeCommand`、`InvokeCallback` |
| 机器人程序 | `bot` | external | `ListMyInstallations`、`SendMessage`、`StartStream`、`AppendStream`、`FinishStream`、`GetHistory`、`DownloadMedia` |
| 机器人程序 | `bot` | external | `SetCommands`、`GetCommands`、`DeleteCommands`、`SetMenu`、`GetMenu`、`DeleteMenu`、`AnswerCallback`、`UpdateMessage` |
| IM 用户 | `message` | external | `GetStream`、`CancelStream` |
| `bot` | `message` | internal | `SendAsBot`、`CreateStream`、`AppendStream`、`FinishStream`、`GetBotVisibleMessage`、`GetConversationBoundary` |
| gateway、MQ、`message` | `bot` | internal | 分别用于凭证校验、业务事件消费、取消生成通知。内部 RPC 不开放 HTTP |

新增 `bot.ErrorCode` 按服务 PB 定义，成功 `BOT_SUCCESS = 0`，系统错误 `BOT_SYSTEM = -1`，业务错误在 10000–20000 内分配。至少区分凭证失效、商户或机器人停用、邀请码不可用、安装失效、能力不足、配置冲突、重复请求内容冲突、按钮失效及流序号冲突。跨服务保留 `source/code/message` 和请求 ID，错误说明不含内部标识或凭据。SDK 按来源和枚举处理，Go 调用方可用 `errors.As` 提取。版本冲突先刷新，结果未知的写请求沿用原幂等键。

### 主要持久化记录

| 所有者 | 逻辑记录 | 关键约束或查询 |
| --- | --- | --- |
| `bot` | Merchant、MerchantOperator、Bot、BotCredential | 商户状态、账号归属、全局机器人用户名与内部用户一一对应、凭证版本和吊销时间 |
| `bot` | BotInvitation、BotInstallation、PermissionVersion | 邀请码摘要唯一，条件核销。安装按机器人和目标查重，按会话查有效安装。权限版本含生效边界 |
| `bot` | OpenIdentity | `(merchant, type, lookup_digest)` 与 `(merchant, open_id)` 分别唯一 |
| `bot` | EventInbox、BotDelivery、BotReply | 消费去重、安装与来源事件唯一、对外事件 ID 唯一、投递状态与下次尝试时间、每次事件至多一个直接回复 |
| `bot` | CommandSet、Menu、Interaction | `(bot, scope, target)` 的配置版本，操作归属、失效时间、调用 ID 和已执行结果 |
| `message` | BotEventOutbox、Stream、StreamChunk | 发布进度与原消息同事务。流唯一绑定会话和消息，批次按 `(stream_id, sequence)` 唯一，条件更新终态 |

管理操作记录操作者、作用对象、版本、变更原因与结果。后台按商户及机器人查看投递成功率、延迟、积压、超时、死信、活跃流和生成耗时。日志与指标限制可识别信息，平台重投需单独授权和审计。

## 交付与验收

### 建议顺序

1. **身份和安装。** 先扩展 PB 元数据、服务注册与 gateway，再加入 `bot`、BOT 账号类型和管理员、商户后台。跑通公开市场、邀请码安装、权限切换和移除。验证普通好友及群成员入口无法绕过安装校验后开放市场。
2. **消息闭环。** 接入事务 outbox、MQ、商户映射、Webhook、普通回复和主动发送。提供商户本地测试程序，覆盖签名校验、去重和故障恢复。媒体与历史能力在各自鉴权测试通过后单独开启。
3. **流式消息。** 先上线分块存储、读写 RPC 和 Go 核心恢复机制，再接 Webhook SSE、主动流及 Flutter 渲染。旧客户端显示可读的占位或完成摘要，无法安全降级时按客户端能力控制启用。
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
| 商户超时、重复投递、回复落库时断线、同一发送键换正文 | 用户发送不被阻塞，事件可追踪，最终至多一条直接回复，键冲突返回可识别错误 |
| 机器人只认识群内某用户或在群内被禁言 | 不可主动私聊该用户，禁言期间禁止普通和流式发言 |
| 通知群安装设为 `NONE` 并授予主动发送权限，模拟安装通知丢失 | 仅通过安装列表即可发送首条告警，群里普通消息、@ 和命令均不回调 |
| SSE 输出多段中文及代码块，重复一个批次，让一台设备离线至流结束 | 同一气泡、同一 `msg_id`、一次未读，重连后正文与在线设备相同且无重复 |
| SSE 提前断开、超时、用户停止、撤回后收到迟到片段 | 中断保留已提交部分，取消停止接收，撤回只留占位，所有终态不会被迟到片段覆盖 |
| 两个机器人注册 `/help`，使用定向命令、表单、动态菜单和一次性按钮 | 无歧义路由，参数一致，菜单自动刷新，角色变更或旧版本拒绝执行，连点仅生效一次 |

### 待定事项

- 商户上架是否需要额外的平台审核，商户操作员能否划分运营、开发和只读角色。
- 权限变更时的群通知样式、历史开放范围及消息投递记录保留期限。确定前默认关闭历史读取，投递记录只展示脱敏元数据。
- 依据大群和长输出压测确定聚合频率、流上限、重试预算及死信保留期。后续再评估模型厂商 SSE 格式适配、长轮询、更多语言 SDK 和机器人独立 E2EE 设备。
