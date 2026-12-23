# Session 会话包

[infra/session](session.go) 是 Gateway、User、Admin 和 Bot 共用的 Go 包。调用方直接读写 Valkey。会话格式由 [session.proto](../../pb/infra/session/session.proto) 定义。没有独立进程、RPC 或 HTTP 接口。

| 函数 | 行为 |
|---|---|
| `session.Set(ctx, client, record, ttl)` | 每次写入都返回全新的 UUID v4。相同主体的多个会话独立到期。 |
| `session.Get(ctx, client, sessionID)` | 仅按 UUID 读取原始 PB 记录，读取不续期。 |
| `session.SetUntil(ctx, client, session, expiresAt)` | 使用 Unix 秒时间戳设置绝对到期时间，与持久会话共用同一截止时间。 |
| `session.ValidHash(digest)` | 检查摘要是否为 64 位小写十六进制字符串。会话的归属和有效期由签发方核对。 |
| `session.RevokeHash(ctx, client, digest)` | 签发方按未加协议前缀的 UUID 的 SHA-256 小写十六进制摘要删除会话。重复调用安全。 |

`type`、`key` 和 `rbac_key` 均须包含非空白字符，每项最多 512 字节，不能含 NUL、回车或换行。业务决定凭据类型和自身的 key。跨业务共用的主体标识 `rbac_key` 带命名空间，例如 `im:42`。`role` 是签发时的角色，`device_id` 和 `account_version` 供需要的业务使用。可选的 `data` 保存业务自行编码的 PB 字节。没有按 `type + key` 查询或覆盖的索引。

## 使用

服务启动时调用 `session.Open()` 读取 `AIRIM_SESSION_VALKEY_ADDR`（默认 `valkey:6379`）和 `AIRIM_SESSION_VALKEY_PASSWORD`，进程退出时调用 `client.Close()`。也可以直接复用已有的 `valkey.Client`。

```go
import "github.com/nyan233/airim/infra/session"

// client 是当前进程复用的 Valkey 客户端。
id, err := session.Set(ctx, client, &session.Session{
    Type: "user", Key: "42", RbacKey: "im:42", Data: payload,
}, 24*time.Hour)
if err != nil {
    return err
}
record, err := session.Get(ctx, client, id)
```

## 存储和生命周期

- 存储键为 `airim:session:v2:<SHA-256(session_id)>`，值为 PB 二进制。v1 可能保留已注销的记录，升级后不再读取。使用 `SET NX PX` 原子写入内容和 TTL，写入成功后才返回 ID。登录会话的 TTL 至少为 1 毫秒，只有 `type=bot` 的机器人程序令牌可显式使用 `session.NoExpiry`。
- 每次重试 Set 都会签发另一条会话。业务先校验凭据，在自动重试的事务外签发一次，提交成功后再将令牌交给客户端。禁止在日志中输出令牌。
- Get 返回 `session.ErrInvalid` 表示 ID 格式无效，`session.ErrNotFound` 表示不存在或已过期。使用 `errors.Is` 区分。Valkey 故障或记录损坏时返回错误，[Gateway](../../docs/GATEWAY.md#限流与身份) 拒绝请求并返回 503。
- 网关读取会话后向目标业务传递签名身份，业务仍负责封禁、权限、设备及资源校验。刷新和注销时，签发方先撤销 Valkey 中的旧会话，再完成数据库删除。两者无法原子提交，数据库回滚时原令牌可能已失效，需要重新登录。机器人令牌轮换由业务表中的当前摘要保证旧令牌失效，成功后清理旧键。
- 部署时仅向需要会话的进程提供 Valkey 凭据。默认开发环境没有持久化，升级和数据丢失影响见[部署说明](../deploy/README.md)。

## 生成与验证

在仓库根目录执行以下命令。运行真实存储测试时将 `AIRIM_SESSION_TEST_VALKEY_ADDR` 和可选的 `AIRIM_SESSION_TEST_VALKEY_PASSWORD` 指向独立测试实例。

```sh
protoc -I pb --go_out=. --go_opt=module=github.com/nyan233/airim pb/infra/session/session.proto
go -C infra test -count=1 -v ./session ./service/gateway
```
