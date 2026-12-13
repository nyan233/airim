# user 用户服务

提供账号注册、登录、登出、会话管理、用户资料（昵称、头像、性别、签名、心情）以及头像上传通道。用户和会话数据都持久化在 database 服务中，不依赖 Redis。

目录：

```text
service/user/
  client/           生成的 Go RPC 客户端和 PB/ORM 模型
  cmd/main.go       进程入口
  server.go         Server 类型、配置与公共辅助
  auth.go           注册/登录/登出/会话
  profile.go        资料查询与更新
  avatar.go         头像上传通道与头像设置
  store.go          database 存储接口、ORM 实现、建表 DDL
  password.go       密码哈希与会话令牌
  validate.go       字段校验
```

## RPC 方法

| 方法 | 鉴权 | 说明 |
| --- | --- | --- |
| `user.Register` | 无 | 账号、密码和一次性邀请码，成功后返回会话令牌和资料 |
| `user.Login` | 无 | 账号 + 密码登录，返回新会话令牌 |
| `user.Logout` | 会话令牌 | 删除会话，幂等 |
| `user.GetProfile` | 无 | 按用户 ID 查询公开资料 |
| `user.GetMyProfile` | 会话令牌 | 查询自己的资料和账号 |
| `user.UpdateProfile` | 会话令牌 | 局部更新昵称/性别/签名/心情 |
| `user.ApplyAvatarUpload` | 会话令牌 | 由服务端代申请 storage 上传通道 |
| `user.SetAvatar` | 会话令牌 | 把已上传的 storage URL 设置为头像；空串清除 |
| `user.RefreshSession` | 会话令牌 | 原子轮换令牌，保留原会话的设备绑定 |
| `user.GetConversationPreferences` | 会话令牌 | 读取本人对指定私聊或群聊的会话设置 |
| `user.SetConversationPreferences` | 会话令牌 | 局部更新置顶、免打扰、隐藏，以及私聊的拉黑和已读公开设置 |

账号规则：3–32 位字母、数字或下划线，保存时统一转小写；密码 8–72 字节（bcrypt 上限）。

注册字段 `invitation_code` 必填。邀请码是 8 字节加密随机数的 16 位十六进制表示，保留前导零。服务去掉首尾空白并统一转小写。只有管理服务可以生成、查询及停用邀请码。存储于 `user_invitation_codes` 的邀请码与账号在同一个数据库事务中更新，账号插入失败时邀请码仍可使用。

未提交、格式错误或未知的邀请码返回 `USER_INVITATION_CODE_INVALID`（10006）。已使用的邀请码返回 `USER_INVITATION_CODE_USED`（10007），已停用的邀请码返回 `USER_INVITATION_CODE_DISABLED`（10008）。

## 设备登录与会话偏好

注册或登录时可传入 `device_instance_id`。客户端为每次独立安装生成并保存 8–100 字符的随机标识，首字符为字母或数字，其余字符可以使用字母、数字或 `_.-`。重复登录沿用该标识，获得同一个 MQTT `device_id`。登录响应返回 `mqtt_url`、`mqtt_topic` 和 `device_key`，客户端按 MQTT 连接协议建立 WebSocket 连接。不同设备应使用不同的标识。省略标识时，签发可用于账号与普通业务 API 的会话令牌。[MQTT 连接协议](../../infra/service/mqtt/README.md#注册连接与权限)

账号创建和邀请码核销提交后才签发会话并注册 MQTT 设备。若会话签发或设备注册失败，账号仍然存在且邀请码已使用。恢复后可用原账号、密码和设备标识登录。

刷新成功后保存新令牌，原令牌立即失效。设备可继续使用已保存的 MQTT 凭证。登出删除当前会话，消息 outbox 向仍持有有效会话的设备发送新通知。

私聊偏好按本人及对方的 `peer_id` 保存，群聊偏好按本人及 `group_id` 保存。各开关默认关闭，省略字段时保留旧值。置顶、免打扰和隐藏由客户端用于会话展示及提醒。拉黑有方向，任一方拉黑都会阻止新的好友申请与私聊消息发送。私聊公开已读需双方均开启。

`InspectSession`、`ListActiveSessionDevices` 和 `GetChatPolicy` 供服务间调用。

## 业务错误

网关转发业务响应时，客户端读取 JSON 的 `status.source`、`status.code` 和 `status.message`。成功响应可省略 `status`。Go 客户端用 `errors.As` 提取 `*rpc.RemoteError`，按 `Source` 选用对应服务的 PB enum。调用跨服务接口产生的业务错误沿用源服务，例如无效会话由 `user` 返回 `USER_UNAUTHENTICATED`。

## 存储设计

启动时通过 database 服务的 `Raw` 接口执行幂等 DDL（Raw 是内网维护接口，不限制语句类型）：

```sql
CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTO_INCREMENT,
  account TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  name TEXT NOT NULL,
  avatar_url TEXT NOT NULL DEFAULT '',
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
- 会话令牌是 32 字节随机数的十六进制串，数据库只保存其 SHA-256 摘要；泄露数据库不会直接得到可用令牌。
- 会话默认 30 天（`AIRIM_SESSION_TTL`），过期后在鉴权时拒绝，登录时会机会式清理该用户的过期会话。
- 时间字段均为 Unix 秒。

## 头像上传流程

1. 客户端登录，拿到 `session_token`。
2. 调用 `user.ApplyAvatarUpload(session_token, size, media_type)`，user 服务用自己持有的 `AIRIM_STORAGE_APPLY_TOKEN` 调 storage 的 `ApplyUpload`，返回临时 `upload_url`。
3. 客户端向 `upload_url` POST 图片字节。
4. storage 返回资源 URL，例如 `http://localhost:8081/objects/<id>`。
5. 客户端调用 `user.SetAvatar(session_token, avatar_url)` 保存头像。

Flutter 个人资料页已接入上述流程：选择图片并预览，通过共享 Go 核心的 `runtime/UploadAvatar` 完成步骤 2–5，保存后更新本地会话资料。JPG/PNG/WebP 裁成 512×512 PNG；GIF 原样上传，保留完整动画，并以 `image/gif` 保存和读取，不会同时提交尚未保存的其他资料字段。宿主与核心的 GIF 大小、尺寸和帧预算见 [客户端核心库](../../docs/CLIENT_CORE.md)。头像是公开资料，不使用聊天媒体的 E2EE 通道。

`SetAvatar` 只接受 `AIRIM_STORAGE_PUBLIC_URL` 下 `/objects/...` 的 URL（空串表示清除），避免把资料指向任意外部地址。当前实现不校验对象是否真实存在。

storage 仅在内网可达：Compose 对 storage 设置 `AIRIM_RPC_DENY_FROM_SERVICE=gateway`，外部客户端不能直接调用 `storage.ApplyUpload`，头像等上传由 user 服务代申请通道。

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
  -d '{"session_token":"<token>","gender":"female","signature":"hi","mood":"happy"}'

# 申请头像上传通道
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/ApplyAvatarUpload \
  -d '{"session_token":"<token>","size":1024,"media_type":"image/png"}'
```

gateway 默认方法白名单见 [compose.yaml 的 `AIRIM_GATEWAY_METHODS`](../../infra/deploy/compose.yaml)，可通过环境变量覆盖。

## 环境变量

| 变量 | 默认 | 说明 |
| --- | --- | --- |
| `AIRIM_DATABASE_ADDR` | 空（服务发现） | database 服务地址，空时经 nameserver 发现 |
| `AIRIM_STORAGE_ADDR` | 空（服务发现） | storage RPC 地址 |
| `AIRIM_STORAGE_PUBLIC_URL` | `http://localhost:8081` | 头像 URL 的允许基址，与 storage 配置一致 |
| `AIRIM_STORAGE_APPLY_TOKEN` | 空 | 代用户申请上传通道的凭证；为空时禁用头像上传 |
| `AIRIM_SESSION_TTL` | `720h` | 会话有效期 |
| `AIRIM_MQTT_PUBLIC_URL` | 空 | 设备登录使用的客户端可访问地址，正式部署使用 `wss://`。Compose 默认使用 `ws://localhost:17748/mqtt` |
| `AIRIM_LOG_LEVEL` | `info` | 日志级别（由 `rpc.Main` 读取） |

## 构建与测试

```sh
go -C service/user test ./...
go -C service/user build ./...
```

测试使用内存 fake store/uploader 覆盖注册、登录、会话过期、资料局部更新、头像校验等逻辑，并用 `sokv/sql` 直接执行生产建表语句，验证 DDL 语法和幂等性。另有 JSON 契约测试固定 gateway 请求/响应形状。

集成测试（真实 metakv/nameserver/database/storage/user 栈）带 `integration` build tag。启动完整服务，并用管理台生成一枚未使用的邀请码。将其填入以下命令：

```sh
AIRIM_INTEGRATION=1 AIRIM_NAMESERVER_HOST=127.0.0.1 AIRIM_TEST_INVITATION_CODE='<invitation_code>' \
  go -C service/user test -tags integration -run TestUserServiceIntegration -v
```

集成测试覆盖注册、登录、资料更新、头像上传通道、直传存储、设置头像、登出和会话失效。

## 当前限制 / 后续

- 只实现账号 + 密码，没有 OAuth、邮箱/短信验证、密码找回和修改密码。
- 没有登录限流、失败次数锁定和验证码。
- 会话表没有“下线所有设备”接口；过期清理只在登录时机会式触发。
- 头像对象存在性、图片内容校验由后续接入；当前仅校验 URL 域和路径前缀。

## 邀请码事务测试

将 `AIRIM_TEST_DATABASE_ADDR` 指向可丢弃的独立 database 实例，执行 `go -C service/user test -tags integration -run '^TestInvitationTransactions$'`。测试将创建用户和邀请码，验证并发注册和停用、重复账号回滚以及生成碰撞重试。
