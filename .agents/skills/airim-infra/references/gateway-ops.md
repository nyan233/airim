# Web 入口、身份与运行排查

## 先定入口，再看状态码

用一次失败请求的协议、Host、端口、路径、方法和 `X-Request-ID` 定位。对照[入口流程图](../../../../docs/WEB_INGRESS.md)、[生产路由](../../../../infra/deploy/traefik/routes.toml)和[站点表](../../../../infra/deploy/web.toml)。请求 ID 在 gateway 处关联 `req_id`，用 `call_from_id` 找父 `call_id`。区分入口拒绝、网关拒绝和 HTTP 成功但业务失败。日志与截图隐去身份头、Cookie、签名 URL、邀请码、正文和信令。

| 请求 | 上游与检查点 |
| --- | --- |
| IM 或管理域的 `/`、`/static/` | Traefik 交给 [ddio/http Web 进程](../../../../infra/cmd/webserver/main.go)。按站点确认根跳转、`/static/imweb/` 或 `/static/adminweb/`、版本化 WASM 与资源缓存。增加静态站先查站点表和镜像内容 |
| IM 域 `/api/`、管理域 `/api/admin/` | Traefik 按域和前缀隔离。gateway 从 PB 目录选择方法，普通 RPC 使用 `POST` 和 JSON 对象。Raw HTTP 另查[绑定规则](rpc.md) |
| 实时域 `/mqtt` | WebSocket 到 MQTT VIP。检查登录返回的 WSS 地址、Upgrade 和设备 CONNECT。内部 RPC 仍发现具体实例 |
| 对象域 | 直达 S3 Gateway。核对签名时的 Host、端口、原始路径、查询串、分片回执及 CORS。storage 只提供内部 RPC |
| 管理域 `/grafana/` | 先走 ForwardAuth，通过后再转发至 Grafana。内部回调不在公网路由表中 |

Swarm 用 File Provider 和服务 VIP。入口不依赖 Docker Socket 或服务标签。域名模式发布 TCP 443。[单 IP 覆盖](../../../../infra/deploy/stack.lan.yaml) 用 443 承载 IM 与 MQTT、8443 承载管理台与 Grafana、9443 承载对象访问。核对证书 IP SAN、客户端信任、运维网段 `AIRIM_OPS_CIDRS` 和三个对外源。Compose 的[回环配置](../../../../infra/deploy/traefik/local.toml)另有端口和 Host 规则，普通本地 HTTP 环境不提供监控登录。

## 网关认证与目录

1. [提取凭据](../../../../infra/service/gateway/adminweb.go)只接受当前方法对应的单一请求头。IM 用 `IM_SESSION_ID`，管理员用 `ADMIN_SESSION_ID`，商户和机器人分别用 `MERCHANT_SESSION_ID` 与 `BOT_TOKEN`。检查代理是否保留下划线。网关移除 JSON 顶层的 `session_token` 和 `sessionToken`。
2. [会话查找](../../../../infra/service/gateway/identity.go)和限流复用同一次 Valkey 查询。有效会话按 `rbac_key` 计数，无身份按可信来源 IP 计数。匿名请求仅在方法允许时放行。检查 `AIRIM_GATEWAY_TRUSTED_PROXY_CIDRS` 是否仅包含可信代理。限流、身份和业务权限分别核对。
3. [签名 RPC 身份](../../../../infra/rpc/identity.go)传递业务主键、设备等声明。只向凭据归属服务传会话摘要。下游重新签名，异步消息头快照不继承登录身份。检查各参与进程的 `AIRIM_RPC_IDENTITY_KEY` 配置是否一致，避免把密钥打到终端。
4. [注册](../../../../infra/rpc/gateway_registration.go)每 10 秒续租，[目录](../../../../infra/service/gateway/catalog.go)节点租约 45 秒。滚动发布只开放活跃副本共同支持的外部方法。核对 `AIRIM_GATEWAY_METHODS`、可见性、匿名标记、凭据域与 Raw 标记。路由覆盖与默认值分开，恢复默认只移除覆盖。
5. [服务发现](../../../../infra/rpc/discovery.go)在 Swarm 查询 `tasks.<service>`，与目录中有效节点 ID 取交集。检查 `AIRIM_DISCOVERY_MODE`、`AIRIM_NODE_ID`、监听地址和 `AIRIM_SERVICES_FILE`。不要用服务 VIP 代替 MQTT 持有连接的节点。

## Grafana 登录与撤权

- [gateway](../../../../infra/service/gateway/monitor.go) 在管理域 HTTPS 登录或改密成功时写入 `__Secure-airim_monitor`，限制 `/grafana/`、Secure、HttpOnly、SameSite=Strict。与管理员会话共用截止时间，最长 24 小时。新标签页直接打开看板。检查 `AIRIM_GRAFANA_PUBLIC_URL`、转发协议和主机、各副本的 `AIRIM_MONITOR_KEY_FILE`。不要把会话拼入 URL。
- Traefik 发起内部 `GET /internal/grafana/auth`。gateway 核对代理来源、转发的 Host、HTTPS、方法、原始 URI、浏览器来源与 Cookie，再用签名身份调用 [admin.GrafanaAuth](../../../../service/admin/monitor.go)。admin 复查持久会话、账号版本、改密要求和当前权限。普通管理员需要 `admin.infra.read`，再按同一角色的附加授权决定 Viewer、Editor 或 Admin。
- 核对客户端伪造身份头被清除、仅从鉴权响应透传 `X-WEBAUTH-USER` 和 `X-WEBAUTH-ROLE`，且 Grafana 不能被绕过代理直连。测试注销、改密、撤权和依赖不可用后的下一次请求。参见[监控部署](../../../../infra/deploy/MONITORING.md)。

## 按现象定位

| 现象 | 排查顺序 |
| --- | --- |
| HTTP 200 但业务失败 | 看 `status.source/code`，检查中间服务及生成响应的 `RPCError()` |
| 400、401、403 | 查重复或错域请求头、非法 JSON、登录失效、入口网段、ForwardAuth 来源和业务授权。普通网关 401 对应 `gateway/10007` |
| 404、405 | 分别核对站点、路径和方法、对外规则、PB 元数据、绑定及滚动发布中的副本差异 |
| 429 | 查 `Retry-After`、`gateway/10004`、路由覆盖版本、限流主体与真实来源 IP |
| 503 | 按[处理顺序](../../../../infra/service/gateway/gateway.go)区分目录过期、会话查询、Valkey 令牌桶和无有效节点。身份依赖异常不能降级为匿名放行 |
| 502、504 | 区分入口上游不可达、RPC 调用失败、响应非法、超时。写入结果未知先按业务幂等标识核对 |

## 选取验证

```sh
go -C infra test -count=1 -v ./service/gateway -run 'Test(CatalogRolloutAndOverridesAcrossInstances|GatewayVerifiedIdentityAndTrustedProxy|RawHTTPBinding|MixedRawReplicasAreNotPublic|MonitorLoginAndForwardAuth)$'
go -C infra test -count=1 ./cmd/webserver
docker compose -f infra/deploy/compose.yaml config --services
```

- [Swarm 发布说明](../../../../infra/deploy/README.md)列出必需变量。用 `docker stack config` 验证基础清单和所选覆盖组合，避免输出含凭据的渲染结果。变更不可变 config 时更新 `AIRIM_CONFIG_REVISION`。联调看实际发布端口、服务副本、站点和失败路径。
- [test-ingress.sh](../../../../infra/deploy/test-ingress.sh) 需要 Linux Docker、已构建的 Web 镜像及 Traefik，设置 `AIRIM_WEB_TEST_IMAGE` 后从根目录执行 `bash infra/deploy/test-ingress.sh`。它使用模拟上游检查域名与 LAN 规则。真实账号和存储另选隔离环境。
- [Server CI](../../../../.github/workflows/server.yml) 与 [test-compose.sh](../../../../infra/deploy/test-compose.sh) 覆盖完整联调。脚本在支持 io_uring 的 Linux 上创建临时项目和测试数据，结束后清理该项目。包测试用独立 Valkey，避免与 Compose 服务共用会话和设备路由。按[日志](../../../../infra/logging.md)与[指标](../../../../infra/metrics/README.md)逐实例核对，避免用请求或用户 ID 当指标标签。
