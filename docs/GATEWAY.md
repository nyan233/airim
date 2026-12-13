# 网关路由与限流

业务 HTTP 路由由 Protobuf 元数据产生。只有 `biz` 服务中标注为 `external` 的方法允许通过 `/api/<service>/<method>` 转发。`infra`、`internal`、未知或未注册的方法均不开放。admin 是 biz 服务，其 external 方法可以通过业务网关访问，但使用独立的管理员会话和权限校验；IM 会话不能代替管理员会话。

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

## 注册与恢复

服务在 RPC 监听就绪后，独立于 nameserver 注册流程向 gateway 的内部 RPC 8083 调用 `RegisterService`，上报服务名、节点标识与接口元数据。失败后指数退避，成功后每 10 秒续期；停机时取消该协程。gateway 校验调用方服务名必须与上报服务一致。

节点元数据租约为 45 秒。滚动部署期间只开放活跃节点共同支持的外部方法；内部可见性和较保守的默认额度优先。转发只选择同时存在于 nameserver 和有效目录中的节点。租约过期的节点不能通过旧发现记录继续接收流量。更改可见性后仍应保留业务端鉴权，已进入执行中的请求不追溯取消。

目录和管理员覆盖保存在 metakv 的 `gateway/route-catalog/v1`，采用 CAS 防止多个 gateway 并发丢失更新。gateway 只获准对该专用 key 执行 Get/Put，不能读取其他 metakv 数据。其控制面存储、服务发现调用不会开放为 HTTP 路由。

## 限流与身份

全部 gateway 使用同一个 Valkey 令牌桶空间，按“接口 + 身份”共享额度。登录用户通过业务服务验证后按用户 ID 计数；管理员和 IM 用户使用不同身份命名空间。匿名请求按来源 IP 计数，不能从请求自报的用户 ID 推导身份。身份缓存仅用于选择桶，不替代业务服务对每次请求的授权检查。

Lua 脚本在 Valkey 原子执行补充、检查、消费及 TTL 更新，并使用 Valkey 的时间。修改配置不会生成新的桶绕过旧余额；较旧配置不能覆盖桶中已看到的新版本。只有可信代理来源可以影响转发 IP 解析。

超限返回 HTTP 429、`Retry-After` 以及 `status.source=gateway`、`GATEWAY_RATE_LIMITED=10004`。Valkey 不可用返回 HTTP 503 和 `GATEWAY_LIMITER_UNAVAILABLE=10005`，不会无限放行。客户端保留源服务错误码、HTTP 状态和请求 ID；重试有副作用的操作时必须沿用原业务幂等标识。

## 管理与配置版本

admin 对外提供 `ListGatewayRoutes`、`GetGatewayRateLimit`、`UpdateGatewayRateLimit`、`ResetGatewayRateLimit`。读操作需要 `admin.gateway.read`，修改和重置需要 `admin.gateway.write`，并填写审计原因。

管理服务通过内部 gateway RPC 操作配置；用户无法通过 HTTP 直调 gateway 管理 RPC。写操作提交所看到的 route version，过期版本返回冲突。页面应刷新并让操作者重新确认，不静默覆盖其他管理员的修改。

PB 默认值与管理员覆盖分别保存。服务重启、重复注册和 PB 默认更新不会抹掉管理员覆盖；恢复默认仅清除覆盖。管理员只能改开放接口的速率和突发容量，不能变更服务类型或接口可见性。各 gateway 周期读取共享目录，配置传播存在短暂延迟。

## 运维边界

Valkey 保存短期计数，metakv 保存持久化配置。Valkey 重启和异步复制故障切换可能重置部分短期额度，因此限流不提供业务事务的一次性保证；邀请码、消息幂等仍由业务数据库保障。当前部署为单实例 Valkey，扩容与高可用需要明确主从或集群设计。

内部 RPC 沿用项目现有受信网络与 from_service 标识，不应发布到公网；该标识不是加密身份认证。接口开放范围在 gateway HTTP 转发入口校验，不能代替业务服务自身的身份和权限校验。

## HTTP 会话与 HTTP/2

唯一 API 入口为 gateway，adminweb 独立 HTTP provider 只提供页面，并将 `/api/` 转发到统一网关。adminweb → gateway → admin 是管理 API 的调用链路；gateway 不再打包或提供管理页面，也不再部署 admin-gateway。

HTTP 凭据由请求头提供：IM 服务使用 `IM_SESSION_ID`，admin 服务使用 `ADMIN_SESSION_ID`。网关根据目标服务只读取对应 Header，移除请求体里的会话字段后，将 Header 值填入内部 RPC 的 session_token。两种 Header 不互相替代，缺失 Header 时不会回退到请求体。登录响应仍返回 session_token，RPC/FFI PB 无需变更。旧 HTTP 客户端必须随本次发布升级。

Go 1.24 原生协议配置同时开启 HTTP/1.1、HTTPS HTTP/2 和明文 prior-knowledge HTTP/2（h2c）。adminweb provider 的容器内 API 转发使用 h2c。浏览器直接使用 HTTP/2 需要 HTTPS；明文网页连接仍可使用 HTTP/1.1。网关通过 `AIRIM_GATEWAY_TLS_CERT` 与 `AIRIM_GATEWAY_TLS_KEY` 同时配置证书和私钥路径后启用 TLS；使用部署 override 挂载证书，并将 adminweb 的 ADMIN_API_URL 改为对应 HTTPS 域名，配置受信任 CA。默认容器内明文通信不要求证书。不要用跳过证书验证的方式部署 HTTPS。

Header 名在 HTTP/2 线上小写，语义大小写不敏感。外部反向代理必须允许带下划线的请求头，并保留这两种 session Header。HTTP/2 不改变接口属性、鉴权、共享限流或错误码。
