# 管理操作与授权

从 [Admin 契约](../../../../pb/admin/api.proto)、[当前权限表](../../../../service/admin/README.md) 和实际处理函数确认操作。管理台经同域 `/api/admin/` 访问业务网关，admin 负责授权后调用所属服务。界面隐藏按钮只能减少误操作。

## 对照身份和当前权限

- [auth.go](../../../../service/admin/auth.go) 核对签名身份中的会话摘要、持久记录、账号归属、有效期和账号版本。管理员登录与改密颁发 24 小时会话。区分首次强制改密、停用、登出和权限不足。改密后旧身份不能继续使用。
- [角色绑定](../../../../service/admin/roles.go) 以当前账号主体为准。核对 root 专属操作、普通管理员逐项授权和授权依赖故障。撤权测试使用同一已登录会话再次请求，避免重新登录掩盖问题。
- [监控访问](../../../../service/admin/monitor.go) 经 Traefik → gateway → `GrafanaAuth`，核对 `admin.infra.read` 和同角色的附加授权。链路追踪、日志检索分别要求 `admin.infra.traces.read`、`admin.infra.logs.read`，独立于看板角色。回调与 Cookie 见[入口排查](../../airim-infra/references/gateway-ops.md)。

## 按操作查实现

| 操作 | 核对项 |
| --- | --- |
| [邀请码](../../../../service/admin/invitations.go)、[账号](../../../../service/admin/accounts.go) | 管理员和 IM 用户分域。跟到 User 的内部 RPC。批量生成后响应丢失先查结果，避免再次发放 |
| [网关额度](../../../../service/admin/gateway.go)、[配置](../../../../service/admin/config.go) | 核对操作权限、修改原因、用户读取的版本和下游冲突。区分配置已保存与全部副本已加载。限流不能改变方法可见性 |
| [定时任务](../../../../service/admin/cronjob.go) | 按操作检查 read、write、run。区分修改计划、触发运行和核对未知结果。按运行 ID 查分片尝试后决定是否重放 |
| [对象存储](../../../../service/admin/storage.go) | 读取、修改目标和上传公开文件分别授权。公开上传经 `ManageStorage` 申请，客户端按顺序返回 ETag 确认。与聊天附件的 media 授权路径分开 |
| [SQL](../../../../service/admin/sql.go) | 仅 root。查询走 `QueryRaw` 并显示截断状态。写入显式选择写模式，检查原因、审计和受影响行数。错误保留 database 来源。勿在业务记录或日志中回显敏感 SQL 和结果 |
| [可观测性](../../../../service/admin/observability.go) | 区分日志、请求列表、单请求追踪的过滤条件与权限。检查时间边界、游标、截断和依赖超时，保留原始时间与请求关联 |

## 验证

```sh
go -C service/admin test -count=1 -v -run 'Test(MonitorRole|ObservabilityRequiresSessionBeforeQuery|ExecuteSQLRequiresSession)$' .
go -C infra test -count=1 -v -run 'TestMonitorLoginAndForwardAuth$' ./service/gateway
```

[TestAdminSessionRequiresCurrentRecord](../../../../service/admin/auth_integration_test.go) 需要隔离 PG 和测试 Valkey，同时覆盖会话轮换与登出后拒绝监控访问。[TestComposeAdminManagement](../../../../service/admin/compose_integration_test.go) 会实际修改临时管理员、权限和配置，使用 [Compose 集成环境](../../../../infra/deploy/test-compose.sh)。
