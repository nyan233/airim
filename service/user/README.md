# user 用户服务

提供账号注册、登录、登出、会话管理、用户资料（昵称、头像、性别、签名、心情）以及头像上传通道。账号、会话摘要及设备绑定保存在 PostgreSQL 主库。网关从 Valkey 读取有效会话并向业务服务传递签名身份。

[添加联系人与用户资料设计](#添加联系人与用户资料) · [我的二维码](#我的二维码) · [按名字搜索](#按名字搜索) · [个人名片与好友推荐](#个人名片与好友推荐) · [用户资料页](#用户资料页)

目录：

```text
service/user/
  client/           生成的 Go RPC 客户端和 PB/ORM 模型
  cmd/main.go       进程入口
  server.go         Server 类型、配置与公共辅助
  auth.go           注册/登录/登出/会话
  profile.go        资料查询与更新
  avatar.go         头像上传通道与头像设置
  store.go          PostgreSQL 存储接口、ORM 实现、建表 DDL
  password.go       密码哈希与会话令牌
  validate.go       字段校验
```

## RPC 方法

| 方法 | 鉴权 | 说明 |
| --- | --- | --- |
| `user.Register` | 无 | 账号、密码和一次性邀请码，成功后返回会话令牌和资料 |
| `user.Login` | 无 | 账号 + 密码登录，返回新会话令牌 |
| `user.Logout` | 会话令牌 | 删除会话，幂等 |
| `user.SearchProfiles` | 会话令牌 | 仅按昵称前缀搜索，过滤本人、停用和双向拉黑 |
| `user.IssueContactQR` | 会话令牌 | 签发或取回当前用户个人码，`refresh=true` 轮换 |
| `user.ResolveContactQR` | 会话令牌 | 核验 `code` 并返回最新资料 |
| `user.GetProfile` | 无 | 按用户 ID 查询公开资料 |
| `user.GetMyProfile` | 会话令牌 | 查询自己的资料和账号 |
| `user.UpdateProfile` | 会话令牌 | 局部更新昵称/性别/签名/心情 |
| `user.ApplyAvatarUpload` | 会话令牌 | 由 user 通过 media 申请加密上传参数 |
| `user.SetAvatar` | 会话令牌 | 检查并保存头像文件 ID，空串清除 |
| `user.RefreshSession` | 会话令牌 | 原子轮换令牌，保留原会话的设备绑定 |
| `user.GetConversationPreferences` | 会话令牌 | 读取本人对指定私聊或群聊的会话设置 |
| `user.SetConversationPreferences` | 会话令牌 | 局部更新置顶、免打扰、隐藏，以及私聊的拉黑和已读公开设置 |

账号规则：3–32 位字母、数字或下划线，保存时统一转小写；密码 8–72 字节（bcrypt 上限）。

注册字段 `invitation_code` 必填。邀请码是 8 字节加密随机数的 16 位十六进制表示，保留前导零。服务去掉首尾空白并统一转小写。只有管理服务可以生成、查询及停用邀请码。存储于 `user_invitation_codes` 的邀请码与账号在同一个数据库事务中更新，账号插入失败时邀请码仍可使用。

未提交、格式错误或未知的邀请码返回 `USER_INVITATION_CODE_INVALID`（10006）。已使用的邀请码返回 `USER_INVITATION_CODE_USED`（10007），已停用的邀请码返回 `USER_INVITATION_CODE_DISABLED`（10008）。

## 设备登录与会话偏好

注册或登录时可传入 `device_instance_id`。客户端为每次独立安装生成并保存 8–100 字符的随机标识，首字符为字母或数字，其余字符可以使用字母、数字或 `_.-`。重复登录沿用该标识，获得同一个 MQTT `device_id`。登录响应返回 `mqtt_url`、`mqtt_topic` 和 `device_key`，客户端按 MQTT 连接协议建立 WebSocket 连接。不同设备应使用不同的标识。省略标识时，签发可用于账号与普通业务 API 的会话令牌。[MQTT 连接协议](../../infra/service/mqtt/README.md#注册连接与权限)

账号创建和邀请码核销提交后才签发会话并注册 MQTT 设备。若会话签发或设备注册失败，账号仍然存在且邀请码已使用。恢复后可用原账号、密码和设备标识登录。

设备路由由 MQTT 的 `mqtt_devices` 和 90 秒 Valkey 缓存统一维护。user 保留登录与设备的绑定，内部方法 `ListActiveSessionDevices` 过滤已退出或过期的会话。业务推送通过 `user/client.PublishHint` 查询 MQTT 设备、核实登录并按节点投递。详见 [MQTT 服务说明](../../infra/service/mqtt/README.md)。

刷新成功后保存新令牌，原令牌立即失效。设备可继续使用已保存的 MQTT 凭证。登出删除当前会话，推送端仅向仍持有有效会话的设备发送新通知。

私聊偏好按本人及对方的 `peer_id` 保存，群聊偏好按本人及 `group_id` 保存。置顶、免打扰、隐藏和拉黑只针对单个会话。拉黑有方向，任一方拉黑都会阻止新的好友申请与私聊消息发送。

账号通过 `GetChatDefaults` 和 `SetChatDefaults` 读写自己的私聊默认值。`share_read_receipts` 和 `e2ee` 初始均关闭，写入时只传要改的字段。新好友及没有单独设置的私聊实时继承，添加好友和查询都不会创建会话配置。群聊和机器人不继承。共享回执需双方都开启且互未拉黑，E2EE 只约束本人发出的新消息。

`GetConversationPreferences` 和 `SetConversationPreferences` 返回生效值，`share_read_receipts_overridden`、`e2ee_overridden` 表明该项是否单独设置。写入不同于账号默认值的字段会保存覆盖，省略字段保留原状。写回当前默认值或传 `inherit_share_read_receipts: true`、`inherit_e2ee: true` 可逐项恢复跟随。同一项不能同时设值并请求恢复。恢复最后一项后清理空行，保留拉黑版本历史。

升级时保留旧会话行里的已读开关。旧数据无法区分主动关闭和其他操作产生的关闭值，均按单独设置处理。新会话用 SQL NULL 表示继承。请先升级所有 User 实例，再升级 Message 和客户端，避免旧 User 读取空值或返回不完整的策略。

仅当 `blocked` 实际变化时，User 在事务提交后向 `user.notifications.v1` 发布双方各一条 `timeline.invalidated`。内部订阅 `user-notifications-v1` 通过 `HandleNotification` 将提示投递到各自的在线设备。提示不含正文、对方 ID 或拉黑方向。只有未获 MQ 确认的事件进入 `user_policy_outbox`，启动时处理旧记录，失败后重试。提交到发布之间发生进程中断可能丢失实时提示，读取时仍会核对当前拉黑关系。

`InspectSession`、`ListActiveSessionDevices` 和 `GetChatPolicy` 供服务间调用。

## 添加联系人与用户资料

服务端、Go 核心、[TUI](../../client/README.md#联系人操作) 和 [Flutter](../../client/desktop/README.md#添加朋友与个人名片) 已接入。「通讯录 → + → 添加朋友」支持按名字搜索和识别个人二维码。macOS 提供摄像头和图片入口，Windows 通过图片识别。移除用户 ID 输入框，纯数字也只按名字匹配。朋友之间还可以在聊天中互相推荐好友，收件人从名片打开同一份用户资料页。名片是聊天消息，不增加一个手工查找入口。

所有路径都先展示对方的 User Profile。扫码、选中搜索结果、收发名片、打开或关闭资料页都不会发起好友申请。只有用户核对资料并点击「添加到通讯录」才提交申请，对方确认后才建立好友关系。

```mermaid
flowchart TD
    A[通讯录 · 添加联系人] --> Q[扫一扫或识别图片]
    A --> S[按名字搜索]
    S --> R[从同名结果中选择]
    C[聊天中收到个人名片] --> V[校验来源及当前关系]
    Q --> V
    R --> V
    V --> P[查看用户资料]
    P -->|未添加且用户确认| F[发送好友申请]
    F -->|对方同意| E[申请方收到 contact.accepted]
    E --> G[聊天首页 · 点击进入私聊打招呼]
    F -->|对方拒绝| D[静默结束 · 可立即重发]
    P -->|已经是好友| M[发消息]
    P -->|收到对方申请| H[接受或拒绝]
    P -->|返回| X[不改变关系]
```

### 我的二维码

用户在「我的资料 → 我的二维码」展示个人码，也可从扫一扫页面切换到自己的码。客户端调用`user/IssueContactQR`，用当前登录身份取得二维码字段，在本地序列化 PB 并生成二维码图片。服务端只签发用于核对来源的凭据，不生成或托管二维码图片。

[user PB](../../pb/user/api.proto) 定义以下载荷。时间沿用用户服务的 Unix 秒。二维码使用字节模式承载原始 Protobuf 字节，扫码端保留二进制数据，不经过 UTF-8 文本转换。与注册邀请码、机器人邀请码和 E2EE 安全码分开解析。

```proto
message ContactQRCode {
  uint32 version = 1;        // 首版为 1
  string purpose = 2;        // 固定为 "airim.contact"
  string issuer = 3;         // 当前 AirIM 部署的稳定标识
  int64 user_id = 4;         // 展码人的用户 ID
  int64 generated_at = 5;    // 生成时间
  int64 expires_at = 6;      // 到期时间
  bytes proof = 7;           // 仅用于解析联系人来源的随机凭据
}
```

- `user` 从会话确定展码人并生成时间、有效期及随机凭据，保存凭据摘要和绑定字段。客户端不得传入任意目标 ID 代他人申请个人码。码内不含登录令牌、密码、设备密钥、账号名、个性签名或自动登录地址。
- 扫描方先检查载荷长度、PB 格式、用途、版本和当前部署。只提交给当前登录的网关，不按二维码内容切换服务器或访问网址。服务端按摘要核对全部绑定字段和有效期，拒绝伪造 ID、修改时间、跨部署或已失效的码。
- 有效期默认 24 小时，可通过 `AIRIM_CONTACT_QR_TTL` 配置（至少 1 秒）。登录和刷新会话返回 `contact_issuer`。同一数据库的实例共享签发密钥。扫码时调用 `user/ResolveContactQR`，校验通过后返回当前公开资料。展码人可以主动刷新使旧码失效。仅查看已生成的码不应反复轮换。到期后提示「二维码已失效，请对方刷新」，不回退到按 ID 查询或发申请。个人码只用于定位候选人，不能替代本人确认或对方接受。
- 手机支持相机扫码及从相册识别，桌面支持选取或粘贴二维码图片。拒绝相机权限后仍可选择图片或按名字搜索。扫码成功后停止重复识别，扫到本人转到自己的资料。

### 按名字搜索

`user/SearchProfiles` 要求登录，传 `name`、可选 `cursor` 和 `limit`（默认 20，上限 50），下一页使用 `next_cursor`。网关默认限流为每秒 10 次。唯一搜索字段为 [`Profile.name`](../../pb/user/api.proto)，即用户设置的昵称。搜索范围为可发现的 IM 用户，区别于通讯录内已有联系人的本地筛选。

| 规则 | 客户端与服务端行为 |
| --- | --- |
| 输入 | 去除首尾空白，沿用 [名字校验](validate.go) 的 1–32 个字符限制。空输入不发请求。优先精确匹配，再按名字前缀匹配 |
| 字段边界 | 不按 `user_id`、登录账号、手机号、邮箱或私人备注查询。输入 `123` 只匹配名字为 `123` 或以其开头的用户。注册时未填昵称可能沿用账号文本，仍只查询 `name` 列 |
| 结果 | 返回目标用户 ID、头像、名字和个性签名（`Profile.signature`）。重名用户分别展示，允许逐一查看资料，不自动选中第一人或按名字发申请 |
| 分页 | 按匹配优先级、名字和稳定内部键排序，使用绑定查询词的游标及有上限的 `limit`。切换关键词重置分页，忽略迟到的旧响应 |
| 可见性 | 不列出本人、停用账号或任一方向拉黑的用户。已是好友时可从资料页直接发消息。限制搜索频率，区分无结果、加载中、失败和限流等待 |

扫码成功后取已校验的 `user_id`，搜索结果取 `Profile.id`，个人名片取 `contact_id`。三者在提交申请时都使用 `contact_id` 表示目标用户。用户无需记忆或输入数字 ID。同名、改名和更换头像都不会改变申请目标。

### 个人名片与好友推荐

例如甲与乙、丙都是好友。甲想把乙推荐给丙，可以在乙的资料页选择「推荐给朋友 → 丙」，或在与丙的聊天里点「＋ → 个人名片 → 乙」。两条路径都先展示「将乙的名片发送给丙」，由甲确认后发送。

[个人名片消息](../message/README.md#个人名片消息) 包含被推荐人的四个字段。

| 字段 | 来源与用途 |
| --- | --- |
| `contact_id` | 乙的 `Profile.id`。打开资料和申请好友时使用的目标 ID |
| `user_avatar` | 乙的公开头像 `Profile.avatar_url` |
| `user_name` | 乙的昵称 `Profile.name` |
| `user_sign` | 乙自己设置的个性签名，取发送名片时的 `Profile.signature`。未设置时为空字符串 |

丙在聊天里看到的是甲推荐时乙的资料快照。点击后，客户端按 `contact_id` 读取乙的最新公开资料，由丙决定是否发送申请。推荐不会自动建立好友关系，也不分享甲给乙设置的备注、标签、聊天内容或朋友圈权限。

### 用户资料页

搜索结果、扫码、好友名片、通讯录头像、私聊头像和收到的好友申请都可以打开资料页。展示最新的公开头像、名字、个性签名、性别和心情，空字段隐藏。好友备注只对设置者显示，并保留对方真实昵称。自己的资料沿用 `GetMyProfile` 与编辑入口，他人资料不展示登录账号、用户 ID 和私有设置。查看资料不授予 [朋友圈访问权限](../../docs/TIMELINE.md#可见性)。

用户可在自己的[资料编辑页](../../client/desktop/lib/ui/user_settings.dart)设置或清空「个性签名」。公开资料使用已有的 [`Profile.signature`](../../pb/user/api.proto)。调用 `UpdateProfile` 时，省略 `signature` 保留原值，传空字符串清空签名。[服务端](validate.go)去除首尾空白后最多允许 200 个字符。

| 当前状态 | 主操作 |
| --- | --- |
| 本人 | 编辑资料、我的二维码 |
| 尚非好友且无活跃申请 | 添加到通讯录。提交期间防止连点，成功后显示「等待验证」 |
| 我已发起申请，未满 15 天且仍待处理 | 等待验证，重复提交不续期、不重复通知 |
| 对方已申请且仍有效 | 查看资料后接受或拒绝，携带当前 `application_version` |
| 已为好友 | 发消息、推荐给朋友 |
| 已拒绝或已过期 | 下次查看或刷新资料时显示「重新申请」。被拒绝后可以立即重发，无需等满 15 天 |
| 本人已拉黑 | 管理黑名单，解除后重新检查关系 |
| 被对方拉黑或账号停用 | 禁止申请或推荐。对不可用账号给出统一提示，不披露对方的黑名单设置 |

用户确认后，客户端以 `contact_id` 直接调用 `contact/Apply`。**同一 `(my_user_id, contact_id)` 在 15 天内只有一条活跃申请。** 服务端从当前会话确定申请人。被拒绝就结束本次申请，重发成功后重新计时。详情见 [15 天活跃申请规则](../contact/README.md#15-天活跃申请规则)。

对方同意后，`contact` 向申请方发送[申请通过事件](../contact/README.md#申请通过事件)。申请方可从[聊天首页](../../docs/CLIENT_CORE.md#好友通过后的首页问候)直接打开与新好友的私聊，主动打招呼。对方拒绝时不发送事件。

### 设计验收场景

| 操作 | 预期结果 |
| --- | --- |
| 手机展示个人码，另一台手机扫码或桌面端导入图片 | 两端解析出同一 PB，进入正确用户的资料页。返回后没有好友申请 |
| 修改码内用户 ID、时间或部署标识，使用已刷新或过期的码，误扫 E2EE 安全码 | 扫码流程拒绝无效载荷，不切换服务器，不把其他用途的二维码当成联系人 |
| 搜索同名用户或纯数字昵称，再从选中用户的资料页提交申请 | 能区分同名结果，数字只匹配名字，申请使用选中用户的 `contact_id` |
| 甲将乙推荐给丙，乙随后改名并清空个性签名 | 名片保留发送时的昵称和 `user_sign`。点击后资料页显示乙的新名字并隐藏签名，申请目标始终是乙的 `contact_id` |
| 甲撤回名片，丙此前已发申请 | 气泡不再显示名片。撤回不撤销已提交的申请，不重置 15 天期限 |
| 丙通过名片、扫码和搜索重复申请乙，或两台设备同时提交 | 同一方向只有一条活跃申请，收件人只收到一次新申请提醒，原到期时间不变 |
| 乙同意丙的申请，丙在线 | 丙的首页显示乙的问候入口。点击打开双方私聊，保留历史和草稿。未发送前无新增聊天消息或未读数 |
| 乙同意时丙离线，丙重连后又收到同一事件 | 自动恢复一个入口，打开后重投不会再次提示。若关系已解除、任一方拉黑或申请版本已变，不展示旧提示 |
| 乙拒绝丙的申请 | 双方都不收到本次拒绝的事件。丙的首页不新增会话，重新查看资料即可再次申请 |
| 乙拒绝后丙立即重发，随后第一次申请的网络重试迟到 | 新申请成功且有新版本，旧请求不产生第三条申请，旧版本的接受或拒绝不能处理新申请 |
| 申请到期前 1 毫秒、恰好到期分别尝试重发 | 前者返回旧申请，到期后允许新申请。过期项从待处理列表和角标中移除 |
| 查看资料后对方拉黑、先发来申请或本机切换账号 | 重新核对关系与当前账号。拉黑后拒绝提交，入站申请显示接受或拒绝，旧账号的操作不跨账号提交 |

## 业务错误

网关转发业务响应时，客户端读取 JSON 的 `status.source`、`status.code` 和 `status.message`。成功响应可省略 `status`。Go 客户端用 `errors.As` 提取 `*rpc.RemoteError`，按 `Source` 选用对应服务的 PB enum。调用跨服务接口产生的业务错误沿用源服务，例如无效会话由 `user` 返回 `USER_UNAUTHENTICATED`。

## 存储设计

服务启动时通过本地 ORM 直连 PostgreSQL 执行幂等 DDL。

```sql
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTO_INCREMENT,
  account TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  name TEXT NOT NULL,
  avatar_url TEXT NOT NULL DEFAULT '',
  avatar_file_id TEXT NOT NULL DEFAULT '',
  background_palette TEXT NOT NULL DEFAULT '',
  background_pattern TEXT NOT NULL DEFAULT '',
  background_file_id TEXT NOT NULL DEFAULT '',
  background_url TEXT NOT NULL DEFAULT '',
  background_updated_at INTEGER NOT NULL DEFAULT 0,
  gender TEXT NOT NULL DEFAULT '',
  signature TEXT NOT NULL DEFAULT '',
  mood TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE UNIQUE INDEX users_account ON users(account);

CREATE TABLE user_sessions (
  token_hash TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);
CREATE INDEX user_sessions_user ON user_sessions(user_id);
CREATE INDEX user_sessions_expires ON user_sessions(expires_at);
```

- 密码使用 bcrypt 哈希，数据库不保存明文。
- 每次注册、登录或刷新通过 [session 包](../../infra/session/README.md) 签发独立的 UUID v4 令牌，数据库只保存其 SHA-256 摘要。多台设备共享 `im:<用户 ID>` 的限流额度。刷新、注销、停用账号和撤销会话时，同步删除 Valkey 对应的旧记录。网关用 `IM_SESSION_ID` 查询会话，内部 RPC 可通过 `rpc.IdentityFromContext` 读取已验证的身份。
- 会话默认 30 天（`AIRIM_SESSION_TTL`），过期后在鉴权时拒绝，登录时会机会式清理该用户的过期会话。
- 资料的创建、更新时间使用 Unix 秒，`background_updated_at` 使用 Unix 微秒，便于区分同一秒内的背景替换。

## 个人背景

先升级 storage 和 media 以支持 `profile_background`，再启动 user。启动时会用幂等的 `ALTER TABLE users ADD COLUMN IF NOT EXISTS` 补齐已有账号的背景列。升级前确保运行账号有权修改这张表。最后发布客户端。

`user.UpdateProfile` 仅修改提供的字段，省略 `background` 会保留原值。设置时传入以下一种组合。

- `palette` 为 `mint`、`blue`、`sunset` 或 `violet`，`pattern` 可选 `bubbles` 或 `stars`。
- `file_id` 为本人的已完成横幅文件。user 通过 `media.CheckAttachment` 核实归属、用途和完成状态。客户端不能直接提交 `preview_url`。
- `palette` 为 `default`，清除个人资料中的照片引用和图案。

完整资料返回当前背景。预览图与其他公开资料同范围，非好友也可能看到。更换或移除不会收回已下载的图片。搜索结果为摘要，不携带背景。

## 头像上传流程

1. `user.ApplyAvatarUpload` 校验会话、图片类型和 5 MiB 大小上限，调用 `media.PreUpload`，用途为 `avatar`。申请时建议传入稳定的 `request_id`。
2. 共享 Go 核心在 `runtime/UploadAvatar` 中按返回的 AES 参数加密 PNG 或 GIF。将密文 PUT 到预签名 `upload_url`，用任务 ID 和 ETag 调用 `media.CompleteUpload` 确认。
3. `user.SetAvatar` 接收 `avatar_file_id`，调用 `media.CheckAttachment` 核对所有权、用途和就绪状态。提交空 ID 清除头像。禁止提交任意 `avatar_url`。
4. `Profile.avatar_url` 仅为无需鉴权的 JPEG 缩略图，动图预览显示首帧。普通原件保留在私有桶。通过 `media.Get` 传入 `avatar_user_id` 和 `resource_id` 获取当前头像的下载信息。服务端核对当前资料引用。

## Gateway 调用示例

外部客户端通过 gateway 的 `POST /api/user/<Method>` 访问；请求/响应字段为 JSON（snake_case）。

```sh
# 注册。先将占位值替换为管理台生成的未使用邀请码。
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/Register \
  -d '{"account":"alice_1","password":"password123","name":"Alice","invitation_code":"<invitation_code>"}'

# 登录
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/Login \
  -d '{"account":"alice_1","password":"password123"}'

# 更新资料
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/UpdateProfile \
  -H 'IM_SESSION_ID: <token>' \
  -d '{"gender":"female","signature":"hi","mood":"happy"}'

# 申请头像上传通道
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/ApplyAvatarUpload \
  -H 'IM_SESSION_ID: <token>' \
  -d '{"size":1024,"media_type":"image/png"}'
```

gateway 默认方法白名单见 [compose.yaml 的 `AIRIM_GATEWAY_METHODS`](../../infra/deploy/compose.yaml)，可通过环境变量覆盖。

## 环境变量

| 变量 | 默认 | 说明 |
| --- | --- | --- |
| `PGHOST`、`PGUSER`、`PGPASSFILE` | 见 pgx | [PostgreSQL 直连配置](../../infra/database/README.md) |
| `AIRIM_MEDIA_ADDR` | 空（服务发现） | media RPC 地址 |
| `AIRIM_SESSION_TTL` | `720h` | 会话有效期 |
| `AIRIM_MQTT_PUBLIC_URL` | 空 | 设备登录使用的客户端可访问地址，正式部署使用 `wss://`。Compose 默认使用 `ws://localhost:17748/mqtt` |
| `AIRIM_LOG_LEVEL` | `info` | 日志级别（由 `rpc.Main` 读取） |

## 构建与测试

```sh
go -C service/user test ./...
go -C service/user build ./...
```

测试使用内存 fake store/uploader 覆盖注册、登录、会话过期、资料局部更新、头像校验等逻辑，并用 `sokv/sql` 直接执行生产建表语句，验证 DDL 语法和幂等性。另有 JSON 契约测试固定 gateway 请求/响应形状。

集成测试（真实 metakv/PostgreSQL/storage/user 栈）带 `integration` build tag。启动完整服务，并用管理台生成一枚未使用的邀请码。将其填入以下命令：

```sh
AIRIM_INTEGRATION=1 AIRIM_METAKV_HOST=127.0.0.1 AIRIM_TEST_INVITATION_CODE='<invitation_code>' \
  go -C service/user test -tags integration -run TestUserServiceIntegration -v
```

集成测试覆盖注册、登录、资料更新、头像上传通道、直传存储、设置头像、登出和会话失效。

## 当前限制 / 后续

- 只实现账号 + 密码，没有 OAuth、邮箱/短信验证、密码找回和修改密码。
- 没有登录限流、失败次数锁定和验证码。
- 会话表没有“下线所有设备”接口；过期清理只在登录时机会式触发。
- 头像原件从私有桶读取，`media` 确认文件、校验图片并生成可公开读取的缩略图。

## 邀请码事务测试

配置独立 PG 测试实例并设置 `AIRIM_TEST_POSTGRES=1`，执行 `go -C service/user test -tags integration -run '^TestInvitationTransactions$'`。测试将创建用户和邀请码，验证并发注册和停用、重复账号回滚以及生成碰撞重试。
