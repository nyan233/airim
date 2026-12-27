# 网关路由与限流

业务 HTTP 路由由 Protobuf 元数据产生。只有 `biz` 服务中标注为 `external` 的方法允许通过 `/api/<service>/<method>` 转发。`infra`、`internal`、未知或未注册的方法均不开放。admin 是 biz 服务，其 external 方法可以通过业务网关访问，但使用独立的管理员会话和权限校验；IM 会话不能代替管理员会话。

## 入口与原始 HTTP

[Traefik](WEB_INGRESS.md) 按域名与服务前缀分流。普通 RPC 使用 `POST /api/<service>/<method>`，只接收 JSON。标记 `(airim.raw_http) = true` 的方法限于 `biz/external`，必须使用 [RawReq 和 RawRsp](../pb/common/http.proto)，并通过独立路径绑定。副本模式不一致时暂停该方法。Raw 方法也需要会话或显式匿名授权，并应用相同的限流规则。

`AIRIM_GATEWAY_RAW_FILE` 指定可选的 TOML 文件。示例绑定要求服务另行声明 `orders.Notify`，并为 Webhook 域名配置专用入口。

```toml
[[bindings]]
host = "hooks.example.com"
method = "POST"
path = "/hooks/orders"
route = "orders/Notify"
request_headers = ["X-Signature"]
response_headers = ["X-Receipt"]
```

请求和响应正文各限 1 MiB，头白名单最多传递 64 项、合计 16 KiB。Content-Type 走专用字段。原文、头和查询串不记录到 RPC 日志。通用绑定不能占用 `/api/` 或 `/internal/`。启用监控后，网关为 `admin.GrafanaAuth` 单独注册可信入口 `GET /internal/grafana/auth`。若设置 `AIRIM_GATEWAY_METHODS`，须包含 `admin/GrafanaAuth`。

## PB 定义

在服务定义中导入 `options/method.proto`：

```proto
service example {
  option (airim.service_kind) = SERVICE_KIND_BIZ;
  option (airim.default_rate_per_second) = 100;
  rpc Get(GetRequest) returns (GetResponse) {
    option (airim.visibility) = METHOD_VISIBILITY_EXTERNAL;
    option (airim.rate_per_second) = 200;
    option (airim.burst) = 300;
  }
}
```

服务类型与方法可见性必须明确声明，生成器拒绝缺失或未知值。方法速率为 0 时继承服务默认值；服务默认值为 0 时采用 100。方法 burst 为 0 时与解析后的速率相同。message 服务默认速率与突发容量为 500，其他现有服务默认 100。单位为每秒请求数，burst 是桶容量，允许短时突发。

生成的 `GatewayMetadata` 提供完整接口目录与解析后的默认值。元数据方法不暴露为 littlerpc 业务 RPC。新增和修改定义后需重新运行 service-gen 并更新生成物。

外部方法默认需要登录。确实允许未登录访问时，在方法内声明 `option (airim.allow_anonymous) = true;`。生成器和注册入口都只接受 `biz/external` 的匿名声明。当前允许匿名访问的方法为 `user/Register`、`user/Login`、`user/GetProfile`、`admin/Login` 和 `bot/MerchantLogin`。机器人方法同时声明凭据域。

## 注册与恢复

服务在 RPC 监听就绪后，向 gateway 的内部 RPC 8083 调用 `RegisterService`，上报服务名、节点标识与接口元数据。失败后指数退避，成功后每 10 秒续期；停机时取消该协程。gateway 校验调用方服务名必须与上报服务一致。

节点元数据租约为 45 秒。滚动部署期间只开放活跃节点共同支持的外部方法；内部可见性和较保守的默认额度优先。只有全部活跃副本都明确允许匿名访问时，网关才允许未登录调用。旧副本缺少此字段时按需要登录处理。转发按 `rpc.Discover` 核对 DNS 任务的节点 ID，从具有有效目录租约的节点中随机选择。租约过期的节点不能通过旧发现记录继续接收流量。更改可见性后仍应保留业务端鉴权，已进入执行中的请求不追溯取消。

目录和管理员覆盖保存在 metakv 的 `gateway/route-catalog/v1`，采用 CAS 防止多个 gateway 并发丢失更新。metakv 对 gateway 仅例外放行该 key 的 Get/Put。任务 DNS 和内部 `airimNode.Identity` 负责实例发现，均不开放为 HTTP 路由。

## 限流与身份

Gateway [按方法提取 HTTP 凭据](../infra/service/gateway/adminweb.go)，去掉协议前缀后按 UUID 调用一次 [session.Get](../infra/session/session.go)。[身份解析](../infra/service/gateway/identity.go)和限流复用同一份结果。所有网关共用 Valkey 令牌桶，同一路由按 `rbac_key` 计数，同一用户多设备、多次登录共享额度。

| 凭据来源 | 线上格式 | 预期 type | rbac_key 示例 |
|---|---|---|---|
| `IM_SESSION_ID` | UUID | `user` | `im:42` |
| `ADMIN_SESSION_ID` | `adm_` + UUID | `admin` | `admin:42` |
| `MERCHANT_SESSION_ID` | `mer_` + UUID | `merchant` | `merchant:42` |
| `BOT_TOKEN` | `bt_` + UUID | `bot` | `bot:42` |

| 请求情况 | 网关处理 |
|---|---|
| 未开放、内部、基础设施或未注册的方法 | HTTP 404，不读取会话 |
| 缺失、格式无效、过期、已撤销或类型不符的会话 | 按 IP 限流。允许匿名访问的方法不带身份转发，其余返回 HTTP 401 和 `gateway/GATEWAY_UNAUTHENTICATED=10007` |
| 选定的凭据头重复、含空白或逗号，或 bot 凭据头与方法不符 | HTTP 400 |
| 会话有效且类型符合 | 按 `rbac_key` 限流，将经过验证的身份写入 RPC 头 |
| Valkey 读取失败、超时或记录损坏 | HTTP 503，不能当作未登录继续执行 |

身份校验不会信任 HTTP 请求体中的令牌，也不会复制客户端自填的身份头。对需要登录的方法，IP 限流可以先返回 429。会话失效时客户端应重新登录。

### 读取 RPC 身份

网关向业务服务传递 [`rpc.Identity`](../infra/rpc/identity.go)。`Type` 确定凭据域，`Key` 是业务主键，`RBACKey` 是带命名空间的权限主体，`Role` 是签发时的角色快照。可选字段包括设备 ID 和账号版本。只有签发服务会收到用于撤销或核对令牌的摘要。原始令牌和会话内的私有 `data` 不随 RPC 转发。

```go
actor, ok := rpc.IdentityFromContext(ctx)
if !ok || actor.Type != "user" {
    return nil, ErrUnauthenticated
}
userID, ok := userclient.UserID(actor)
if !ok {
    return nil, ErrUnauthenticated
}
```

IM 服务可直接调用 [`users.Identity(ctx, token)`](../service/user/client/identity.go) 取得用户和设备 ID。它从已验证的上下文读取 `Key`，不会把 `RBACKey` 拆成用户 ID。只有未经过网关且没有身份的内部调用可使用旧的令牌参数。私聊发信由 message 检查联系人关系，user 的 `GetChatPolicy` 在一次业务调用中检查双方账号状态和双向拉黑。管理操作仍按当前账号版本和实时权限授权。

网关和业务服务使用共享的 `AIRIM_RPC_IDENTITY_KEY` 对身份头做 HMAC-SHA256 签名校验，签名同时绑定 RPC 方法、调用方、调用 ID、请求 ID 和截止时间。业务服务代用户调用带 `session_token` 字段的内部 RPC 时会重新签名，省略会话摘要。MQ、outbox 的头快照、数据库请求和新建根调用不继承身份。持有密钥的服务属于信任边界，RPC 端口仍须放在受信网络内。部署与版本切换见[部署说明](../infra/deploy/README.md)。

排查 503 时可按[网关返回的原因](../infra/service/gateway/gateway.go)区分阶段。`rate limit identity unavailable` 表示 Valkey 会话查询超时、读取失败或记录损坏，网关在扣令牌前拒绝请求。`rate limiter unavailable` 表示共享令牌桶操作失败。两种错误都不会降级放行。

Lua 脚本在 Valkey 原子执行补充、检查、消费及 TTL 更新，并使用 Valkey 的时间。修改配置不会生成新的桶绕过旧余额；较旧配置不能覆盖桶中已看到的新版本。只有可信代理来源可以影响转发 IP 解析。

超限返回 HTTP 429、`Retry-After` 以及 `status.source=gateway`、`GATEWAY_RATE_LIMITED=10004`。Valkey 不可用返回 HTTP 503 和 `GATEWAY_LIMITER_UNAVAILABLE=10005`，不会无限放行。客户端保留源服务错误码、HTTP 状态和请求 ID；重试有副作用的操作时必须沿用原业务幂等标识。

## 管理与配置版本

admin 对外提供 `ListGatewayRoutes`、`GetGatewayRateLimit`、`UpdateGatewayRateLimit`、`ResetGatewayRateLimit`。读操作需要 `admin.gateway.read`，修改和重置需要 `admin.gateway.write`，并填写审计原因。

管理服务通过内部 gateway RPC 操作配置；用户无法通过 HTTP 直调 gateway 管理 RPC。写操作提交所看到的 route version，过期版本返回冲突。页面应刷新并让操作者重新确认，不静默覆盖其他管理员的修改。

PB 默认值与管理员覆盖分别保存。服务重启、重复注册和 PB 默认更新不会抹掉管理员覆盖；恢复默认仅清除覆盖。管理员只能改开放接口的速率和突发容量，不能变更服务类型、接口可见性或匿名访问策略。各 gateway 周期读取共享目录，配置传播存在短暂延迟。

## 运维边界

Valkey 保存会话和令牌桶，metakv 保存持久化配置。默认清单的 Valkey 没有持久化，重启可能丢失会话和短期额度。从旧版随机令牌升级时先启用 Valkey，再一起切换签发方和网关。旧版随机凭据没有对应的会话记录，需要重新登录或轮换机器人令牌。配置、操作影响和验证见[部署说明](../infra/deploy/README.md)。

内部 RPC 沿用项目现有受信网络与 from_service 标识，不应发布到公网；该标识不是加密身份认证。接口开放范围在 gateway HTTP 转发入口校验，不能代替业务服务自身的身份和权限校验。

## HTTP 会话与 HTTP/2

Traefik 把 IM 的 `/api/` 和管理域的 `/api/admin/` 路由到 gateway。IM 域排除管理前缀。静态服务只托管页面。

HTTP 凭据由请求头提供，见[限流与身份](#限流与身份)。bot 的各外部方法用 PB 元数据指定凭据域。网关移除请求体顶层的会话字段，缺失 Header 时不会回退到请求体。登录响应继续使用 `session_token`，RPC/FFI PB 无需变更。

Traefik 终止外部 TLS 和 HTTP/2。gateway 使用 `ddio/http`，只在可信内网接收明文 HTTP/1.1。直接调用 gateway 的工具也要使用 HTTP/1.1。旧的 TLS 证书和私钥配置已移除，不再接受 h2c。请求头上限 64 KiB，从首字节到响应写队列排空的时限为 30 秒，空闲连接保留 60 秒。下游 RPC 仍使用 10 秒超时。

[HTTP 入口](../infra/service/gateway/main.go)使用 ddio v0.3.1 的普通模式，reactor 数为 `max(1, runtime.NumCPU()/2)`。ddio 收齐请求体后为每个请求启动独立的 goroutine。同一连接上的请求按序执行。当前发布版只允许固定 worker 使用 `EpollOneShot`，普通模式保持关闭。

[转发处理](../infra/service/gateway/gateway.go)在回调内借用 `Ctx.Body()`，调用结束前用 `Ctx.Reply` 一次提交响应。业务正文上限为 1 MiB。HTTP 解析器额外接收一个字节用于判断越界，超过解析上限的请求由 ddio 直接返回 413 并关闭连接，可能没有网关生成的 JSON 错误体和请求 ID。

普通 JSON 请求必须是合法对象。网关移除顶层的 `session_token` 和 `sessionToken`，包括大小写变体及转义键名。无需移除字段时保留原始字节。向下游调用 LittleRPC 的 `PostWithBytes` 时仍指定 JSON 编解码器，由业务服务解码请求并编码响应。网关检查响应 JSON、业务状态和监控登录结果。独立绑定的 Raw HTTP 继续使用 PB。

Header 名在 HTTP/2 线上小写，语义大小写不敏感。外部反向代理必须允许带下划线的请求头，并保留对应的会话 Header。HTTP/2 不改变接口属性、鉴权、共享限流或错误码。

单网关的跨机测试见 [新版普通模式和 OneShot 实验](GATEWAY_BENCH_NATIVE.md)、[10 万条 HTTP/1.1 长连接对照](GATEWAY_BENCH_35.md)和 [ddio 首请求与尾延迟复测](GATEWAY_BENCH_DDIO.md)。
