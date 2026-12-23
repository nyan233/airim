# contact 联系人服务

使用当前会话识别调用者。每对用户共享一条联系人关系，双方各自维护备注和分组标签。对称关系和个人资料都保存在 PostgreSQL 主库的 `contact_pairs` 表中。

[Go 核心与 TUI](../../client/README.md#联系人操作) 支持下列接口。网关请求用 `IM_SESSION_ID` 传递会话，内部 RPC 对应字段为 `session_token`。

| 网关方法 | 用途 |
| --- | --- |
| `contact/Get` | 按 `peer_id` 读取本人视角的关系。无关系或申请已过期时返回 `STATE_UNSPECIFIED`，已过期的申请保留原版本和截止时间。 |
| `contact/Apply` | 提交好友申请，响应包含接收方接受或拒绝时需要的 `application_version`。重复申请返回现有待处理关系。双方同时申请时，先提交的申请仍需由另一方确认。 |
| `contact/Respond` | 接收方按 `peer_id` 和 `application_version` 接受或拒绝。版本校验防止延迟响应误处理后续申请。 |
| `contact/List` | 默认列出已建立的联系人。指定 `state=1` 查询待处理申请，通过 `requested_by` 区分收件和发件。下一页使用返回的 `next_peer_id` 作为 `after_peer_id`。 |
| `contact/Update` | 修改本人对该联系人的 `remark` 或 `label`。省略字段时保留当前值，空字符串清除该字段。 |
| `contact/Remove` | 解除联系人关系或关闭待处理申请。用户可在之后发起一次新申请。 |

任一方拉黑时，拒绝新申请与接受申请。接受后，`message` 通过内网 `contact.CheckRelationship` 查询关系。已提交的私聊历史仍由原参与者读取。

## 从用户资料发起申请

客户端通过[扫码、按名字搜索或好友名片](../user/README.md#添加联系人与用户资料)找到目标，先展示最新资料，再由用户确认。**接口允许直接用 `contact_id` 发起申请。** `contact_id` 是对方的用户 ID，`my_user_id` 由服务端从已验证的 `IM_SESSION_ID` 会话取得。客户端不提供手工输入用户 ID 的搜索入口。

扫码、搜索、名片最终都走同一个 `POST /api/contact/Apply`。申请不依赖名片消息、二维码或资料预览凭据。示例中用户 9 登录后，向用户 28 发起申请。

```json
{
  "contact_id": 28,
  "request_id": "apply-9-28-01"
}
```

`request_id` 标识一次明确的申请操作，网络重试沿用原值。服务端检查目标存在且可用、不能添加本人、双方未拉黑、当前关系允许申请。满足这些条件也只会创建待确认申请，对方同意后才能建立好友关系。

### 15 天活跃申请规则

申请按有方向的 `(my_user_id, contact_id)` 判重。**同一方向最多一条活跃申请，首次成功提交后有效 15 天。对方拒绝后立即失效，申请人可以马上重发。** 换设备、换名片、换入口或改请求 ID 都不会绕开这条规则。不同目标各自计算。

```text
active = state == STATE_PENDING
      && requested_by == my_user_id
      && target_id == contact_id
      && server_now_ms < expires_at_ms

expires_at_ms = applied_at_ms + 15 × 24 × 60 × 60 × 1000
```

以服务端首次成功写入时间为准。有效区间为 `[applied_at_ms, expires_at_ms)`，到期时刻即可重发。下面的「再次申请」均指用户主动提交的新操作。

| 当前关系 | 再次申请的结果 |
| --- | --- |
| 首次申请 | 创建待确认申请，递增 `application_version`，开始 15 天有效期，通知双方刷新 |
| 同方向仍在有效期内 | 返回现有申请和原到期时间，不重置计时，不增加版本，不重复通知 |
| 对方已拒绝 `STATE_DECLINED` | 拒绝提交后即可重发。新申请使用新版本和自己的 15 天有效期 |
| 原申请已满 15 天，仍未处理 | 旧申请过期，不再允许接受或拒绝。再次提交生成新版本，过期本身不自动重发 |
| 反向已有活跃申请 | 沿用现有双向关系模型，返回收到的申请，让当前用户接受或拒绝。不能自动同意或覆盖对方申请 |
| 已为好友 | 返回已建立关系，不创建申请 |
| 已解除关系或已按 `Remove` 关闭申请 | 沿用现有关闭语义，旧关系不再占用活跃名额，重新检查是否允许申请 |
| 任一方向拉黑、目标无效或本人 | 拒绝创建。被拒绝过或已到期都不能绕过这些限制 |

例如 1 月 1 日 10:00 发出的申请，在同一时区的 1 月 16 日 10:00 到期。若对方 1 月 2 日 09:00 拒绝，申请人当时就可以重发。若 09:05 重发成功，新申请从 1 月 2 日 09:05 计时，至 1 月 17 日 09:05 到期。

### 并发、幂等与过期处理

- **关系和方向。** 复用 [`contact_pairs`](../../pb/contact/model.proto) 的无序用户对唯一键和 `requested_by`。申请方是 `requested_by`，目标是该对中的另一人。在同一[关系事务](contacts.go)内检查状态和期限，条件更新版本和时间，事务提交后发布通知。并发同向请求只创建一条申请，双方同时申请仍由先提交的一方发起。
- **重试和重发。** 按 `(my_user_id, request_id)` 记录请求目标和处理结果。同一请求换目标返回冲突。重复请求只返回原操作结果，不重新激活旧版本。即使拒绝、到期或删除后旧请求迟到，也不能生成新申请。用户点击「重新申请」才生成新 `request_id`。客户端根据最新关系版本展示状态。
- **接受与拒绝。** `Respond` 只处理发给当前用户、仍在有效期内且 `application_version` 相符的申请。首次处理时检查状态和期限，接受前复查黑名单。重复确认同一已完成结果保持幂等，旧版本不得操作新申请。拒绝在写入 `STATE_DECLINED` 的同一事务中释放活跃名额。
- **列表与角标。** `List`、资料页和申请角标按相同的服务端时间规则过滤过期项。到期不必等待后台清理。客户端按返回的截止时间刷新，收到 `contact.changed`、重连或切回前台时重新拉取，防止旧通知重新点亮角标。

### 申请通过事件

**只有申请通过时才向申请方发送 `contact.accepted`。拒绝时不发事件。** 例如用户 9 向用户 28 发起第 3 版申请，用户 28 同意后，用户 9 在聊天首页看到用户 28 的头像、名字和「已通过你的好友申请，打个招呼吧」，点击即可进入双方的私聊。

| `Respond` 首次生效的结果 | 申请方（用户 9） | 处理方（用户 28） |
| --- | --- | --- |
| `PENDING → ACCEPTED` | 向有效在线设备投递同一个 `contact.accepted`，该事件同时触发通讯录刷新，无需再发一份 `contact.changed` | 当前设备根据响应移除待处理项并刷新好友列表，其他设备可沿用 `contact.changed` 刷新 |
| `PENDING → DECLINED` | 无拒绝事件、通用变更提示、系统消息或问候会话。下次查看资料或主动刷新关系时允许重新申请 | 只返回操作结果，当前设备移除待处理项并更新角标，其他设备下次同步时校正 |

沿用 MQTT `Notification` 信封，`event_type` 为 `contact.accepted`，`schema_version` 为 1。目标账号取关系记录的 `requested_by`，载荷里的 `peer_id` 是通过申请的人。以下为 [contact PB](../../pb/contact/api.proto) 载荷。

```proto
message ContactAcceptedHint {
  int64 peer_id = 1;               // 示例为 28
  int64 application_version = 2;   // 示例为 3
  int64 accepted_at_ms = 3;        // 服务端确认通过的 Unix 毫秒时间
}
```

1. **提交后发布。** [关系事务](contacts.go) 按状态变化选择事件类型和收件人，提交成功后批量发布到 `contact.notifications.v1`。MQ 通过内部 [HandleNotification](delivery.go) 回调 Contact，再投递 MQTT。接受时申请方收到通过事件，拒绝时双方都不发送提示。
2. **同一申请只通知一次。** 以申请人、通过人、`application_version` 和事件类型标识一次逻辑事件，重投沿用相同 `event_id`。重复同意、过期或版本不匹配、事务回滚均不得新增通过事件。删除后重新申请并通过使用新版本。
3. **离线恢复。** 在关系记录和 `Contact` 响应中补充 `accepted_at_ms`，只有本轮通过后才有值。申请方重连、恢复前台或丢失事件时，通过 `List` 中的已接受关系、`requested_by`、版本和通过时间恢复[首页问候入口](../../docs/CLIENT_CORE.md#好友通过后的首页问候)。旧好友无通过时间时不批量提示。
4. **以当前关系为准。** `contact` 根据申请人、当前关系、通过时间和双向黑名单计算响应字段 `can_greet`，仅允许申请方在关系有效且双方未拉黑时展示问候。客户端核对版本，旧事件不能恢复已删除、已拉黑或已被新申请替代的关系。拒绝后立即释放活跃名额。

### 接口与数据迁移

先升级 `user`，再升级 `contact` 和 `message`，最后升级 Go 核心及 TUI。迁移时停掉旧版 contact 写入实例。`ApplyRequest` 保留字段 1 和 2，目标 JSON 字段名改为 `contact_id`，必须提供非空 `request_id`（最多 128 字节）。直接 HTTP 调用方需同步升级。新版 Go Runtime 仍能将旧绑定传入的 `PeerRequest` 转为新请求。`Respond`、`Remove` 和关系响应继续使用 `peer_id`。

未获 MQ 确认的提示写入 `contact_outbox`，提交后直接唤醒补发，启动时也恢复积压，空闲时不轮询。进程若在业务提交与提示交接之间退出，依赖客户端重新同步关系。

启动时给旧关系与 outbox 补列，旧待处理记录以首次迁移时间开始计时。已有好友的通过时间保留为零，旧 outbox 按 `contact.changed` 处理。申请结果永久保存在 `contact_application_requests`，按申请人及请求 ID 回放。`can_greet` 由 `Get` 和 `List` 根据当前关系与用户策略计算。

### CLI 验证

在隔离测试环境运行，使用与 User 服务相同的 PG 连接配置。每条集成测试都需要独立、未使用的注册邀请码。

```sh
go -C service/contact test ./...
AIRIM_TEST_POSTGRES=1 AIRIM_TEST_USER_ADDR=127.0.0.1:8132 \
  AIRIM_TEST_INVITATION_CODES='<code1>,<code2>' \
  go -C service/contact test -tags integration -run '^TestApplicationTransactions$' -count=1 -v
AIRIM_TEST_GATEWAY_URL=http://127.0.0.1:8080 AIRIM_TEST_INVITATION_CODES='<code3>,<code4>,<code5>' \
  go -C client test -tags integration ./core -run '^TestContactJourney$' -count=1 -v
```

错误响应和 Go 错误类型遵循[用户服务的错误说明](../user/README.md#业务错误)。接口和状态枚举见 [contact PB](../../pb/contact/api.proto)。
