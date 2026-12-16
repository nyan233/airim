# 网关与运行排查

## 先辨认请求经过的进程

- 管理页面由 `service/adminweb/server.mjs` 托管。同源 `/api/` 经 HTTP/2 发到统一 gateway，再转到 admin。Compose 默认页面入口为 `http://127.0.0.1:8082/admin/`，直连 gateway 为 `http://127.0.0.1:8080`。gateway 的 `/admin/` 返回 404 是预期行为。
- 业务请求为 `POST /api/<service>/<method>`，body 是 JSON 对象。IM 用 `IM_SESSION_ID`，管理员用 `ADMIN_SESSION_ID`。网关从目标服务对应的请求头填充 RPC 的 `session_token`，不接受 body 里的凭据。检查代理是否允许下划线请求头。`client/core/protocol.go` 和 `service/adminweb/src/api.js` 是两端请求封装。
- [网关协议](../../../../docs/GATEWAY.md) 兼容 HTTP/1.1、明文 h2c prior knowledge 和 TLS h2。容器内 provider 使用 h2c。切到 TLS 时同时配置 `AIRIM_GATEWAY_TLS_CERT`、`AIRIM_GATEWAY_TLS_KEY`，并核对上游地址 `ADMIN_API_URL` 与证书信任。

## 按现象定位

从响应的 `X-Request-ID` 查 `req_id`，按 `call_from_id` 指向父 `call_id` 还原链路。避免在日志或回复中输出会话、邀请码、上传密钥等凭据。区分 provider 错误、gateway HTTP 状态和响应内的业务状态。

| 现象 | 先查什么 |
| --- | --- |
| HTTP 200 但业务失败 | 读取响应的 `status.source/code`，按原服务 PB 枚举识别。转发后错误消失时查响应的 `RPCError()` |
| HTTP 404 | 查路径、PB 属性、生成的 `GatewayMetadata`、`AIRIM_GATEWAY_METHODS` 和有效节点共同支持的方法。滚动发布期间旧节点可能暂时限制新方法 |
| HTTP 429 | 查 `Retry-After`、gateway 10004、实际路由覆盖值和限流主体。匿名请求若共用一个 IP，查 provider 或入口代理与可信 CIDR 配置 |
| HTTP 503 | gateway 10005 可来自目录过期、Session 查询失败或 Valkey 故障。根据响应说明和网关日志区分。`no service node available` 则核对 `rpc.Discover` 返回的任务 ID与目录中节点 ID 的交集 |
| HTTP 502 或 504 | 页面服务连接 gateway 失败也会返回 502。对照直连 gateway、请求 ID 和下游日志，区分 provider 连接、RPC 错误、非法响应及 deadline 到期 |

以 [HTTP 处理顺序](../../../../infra/service/gateway/gateway.go) 为准。需要增加观测时查看 [日志](../../../../infra/logging.md) 与 [指标](../../../../infra/metrics/README.md)。按具体实例采集 RPC 指标，避免将用户 ID、请求 ID 放入指标标签或日志流标签。

## 服务发现与限流

1. `services.json` 分配端口，`AIRIM_SERVICES_FILE` 可覆盖路径。Swarm 中检查 `AIRIM_DISCOVERY_MODE=swarm`，从调用方查询 `tasks.<service>`，核对每个 IP 的监听和 `AIRIM_NODE_ID`。
2. [gateway 元数据上报](../../../../infra/rpc/gateway_registration.go) 每 10 秒续租，目录租约 45 秒。核对 `rpc.Discover` 返回的节点 ID 和目录租约，DNS 本身不决定接口可见性。
3. [目录](../../../../infra/service/gateway/catalog.go) 和管理员覆盖通过 metakv 的 `gateway/route-catalog/v1` 做 CAS。`infra/rpc/perm.go` 为 gateway 放行该 key 的 Get/Put，另允许 Get/Watch 服务节点和 Put 自身节点。默认速率每秒 100，message 为 500，方法可覆盖，burst 缺省等于速率。管理员通过 admin 读写路由版本与额度，写操作带原因。恢复默认只清除覆盖。
4. `identity.go` 用 `user/GetMyProfile` 或 `admin/Me` 验证限流主体。用户与管理员分开计数，匿名按来源 IP。身份缓存仅用于选桶，业务服务仍负责鉴权。`ratelimit.go` 用 Valkey Lua 在多个网关间共享桶，依赖故障返回 503。限流配置不能开放内部接口。

## 选用集成验证

从仓库根目录执行。先用包测试覆盖目标行为，按需要选择下列场景。

```sh
# HTTP/2、会话隔离、滚动发布、覆盖值、权限范围
go -C infra test -count=1 -v ./service/gateway ./rpc -run 'Test(GatewayHTTP2|SessionHeadersAreIsolated|CatalogRolloutAndOverridesAcrossInstances|GatewayCatalogPermissionScope)$'
# 独立进程测试会启动真实服务，使用测试临时目录和端口
AIRIM_MQ_INTEGRATION=1 go -C infra test -count=1 -v ./service/mq -run '^TestProcess'
AIRIM_MQTT_INTEGRATION=1 go -C infra test -count=1 -v ./service/mqtt -run '^TestProcess'
AIRIM_PERMISSION_INTEGRATION=1 go -C infra test -count=1 -v ./service/permission -run '^TestProcess'
```

- `TestValkeyLimiter` 需要指向隔离实例的 `AIRIM_GATEWAY_TEST_VALKEY_ADDR` 和相应的 `AIRIM_GATEWAY_TEST_VALKEY_PASSWORD`。未指定地址会跳过。不要把测试指向实际部署的数据服务。
- 仅检查清单可运行 `docker compose -f infra/deploy/compose.yaml config --services`。新增服务同时核对 `infra/deploy/Dockerfile`、Compose、Swarm、健康检查与依赖。adminweb 单独构建。Swarm 修改静态服务表等 config 时递增 `AIRIM_CONFIG_REVISION`。持久卷、单实例限制见 [部署说明](../../../../infra/deploy/README.md)。
- 完整 Linux 联调参见 [Server CI](../../../../.github/workflows/server.yml) 和 [test-compose.sh](../../../../infra/deploy/test-compose.sh)。脚本要求 Docker Compose 和支持 io_uring 的内核，会创建独立项目、初始化账号、修改测试密码、生成邀请码，退出时清理测试卷、镜像和临时文件。先确认目标环境和删除授权。仅整理文档或运行包测试无需启动、清理或部署 Docker 服务。
