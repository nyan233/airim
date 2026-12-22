# admin 管理服务

`admin` 使用独立的 `admin_accounts` 和 `admin_sessions` 表。管理员密码使用 bcrypt，会话令牌只保存 SHA-256 摘要。管理员账号与 IM 用户可以同名，会话各自鉴权。

## 登录与入口

首次启动创建 `root`，默认密码为 `123456`。使用 `Login` 取得会话后，先调用 `ChangePassword` 设置 12–72 字节的新密码。改密返回新会话并使此前的会话失效。可通过 `AIRIM_ADMIN_BOOTSTRAP_PASSWORD` 为新环境指定初始密码，重启沿用数据库中的账号。

Compose 管理台默认为 `http://127.0.0.1:8082/admin/`，端口通过 `AIRIM_ADMIN_HTTP_PORT` 配置。Swarm 的 `adminweb:8080` 提供页面 HTTP 服务，其 API 请求统一转发到 `gateway:8080`。各网关均通过 `/api/admin/` 提供管理 API，并通过 `ADMIN_SESSION_ID` Header 使用独立的管理员账号和会话鉴权；IM 使用 `IM_SESSION_ID`。[前端发布说明](../adminweb/README.md)

## 可用功能

| 功能 | 方法 | 所需权限 |
| --- | --- | --- |
| 会话 | `Login`、`Me`、`ChangePassword`、`Logout` | 登录后的会话用于查看账号、改密和登出 |
| 管理员账号 | `CreateAccount`、`ListAccounts`、`SetAccountDisabled` | root |
| IM 用户 | `GetUser`、`ListUsers` | `admin.users.read` |
| IM 用户修改 | `UpdateUser` | `admin.users.write` |
| 注册邀请码查询 | `ListInvitationCodes` | `admin.invitations.read` |
| 注册邀请码管理 | `GenerateInvitationCodes`、`DisableInvitationCode` | `admin.invitations.write` |
| 角色查询 | `GetRole`、`ListRoles`、`GetAccountRole` | `admin.roles.read` |
| 角色与绑定变更 | `PutRole`、`DeleteRole`、`SetAccountRole` | root |
| 运维查询 | `ListServices`、`DiscoverService`、`GetNodeMetrics`、`ListMQTopics`、`GetMQTopicStats`、`GetMQTTStatus`、`ListMQTTDevices`、`GetPermissionStatus` | `admin.infra.read` |
| 定时任务 | `ManageCronJobs` | 按操作分别检查 `admin.cronjob.read`、`admin.cronjob.write`、`admin.cronjob.run` |
| [Grafana 访问](../../infra/deploy/MONITORING.md) | `GetMonitorAccess` | 基础权限 `admin.infra.read`，可叠加 `admin.monitor.edit` 或 `admin.monitor.admin` |
| 请求日志 | `QueryRequestLogs` | `admin.infra.logs.read` |
| JSON 配置 | `GetServiceConfig`、`PutServiceConfig` | root |
| SQL 控制台 | `ExecuteSQL` | root |
| 网关接口和限流查询 | `ListGatewayRoutes`、`GetGatewayRateLimit` | `admin.gateway.read` |
| 修改或恢复限流 | `UpdateGatewayRateLimit`、`ResetGatewayRateLimit` | `admin.gateway.write` |

除登录外，HTTP 请求通过 `ADMIN_SESSION_ID` 传递会话。网关验证后传递管理员身份，admin 仍检查账号状态、账号版本和实时权限。root 在改密后拥有全部管理权限，root 账号和角色绑定受保护。其他管理员的身份映射为 `admin:<id>`，由 permission 检查精确权限。新建管理员首次登录后须改密，授权变更在下一次权限检查时生效。角色写入、删除和授权绑定使用 permission 的版本校验。撤销绑定时传入空 `role_id` 并携带当前版本。

IM 用户管理可以按账号或游标查询、改昵称、禁用与恢复、撤销现有会话。禁用时 `user` 撤销 Valkey 会话，并在数据库事务中删除会话和设备通知绑定。恢复后用户重新登录。控制的是账号及业务会话，MQTT 的连接和设备凭证由 MQTT 服务管理。

IM 用户注册需要管理员生成的一次性邀请码。管理台可以单次或批量生成邀请码（默认 1 个，最多 100 个），按状态或完整邀请码查询，并停用尚未使用的邀请码。生成和停用均需要填写原因。已停用的邀请码永久失效，重复停用返回现有状态。已使用的邀请码关联注册用户，继续停用返回 `user` 的 `USER_INVITATION_CODE_USED`。

配置以 `service/name` 标识，限端口登记表中已有服务。先读取 `version`，写入时提交 `expected_version`、JSON 文档与变更原因。版本冲突后可重新读取。写操作的审计日志记录管理员 ID、目标和原因。日志查询按请求 ID 返回最近 24 小时内的调用链，需配置 `AIRIM_VICTORIALOGS_URL`。

限流以 `service/method` 标识，按接口对各已验证 IM 用户或匿名来源 IP 分别计数。目录显示接口的服务类型、可见性、默认与当前的速率和突发容量。只有外部业务接口可以覆盖限流。修改或恢复默认时提交读取时的 `version` 和变更原因。版本冲突后重新读取接口配置。

## SQL 控制台

`ExecuteSQL` 仅允许已改密的根管理员使用。该功能通过本地 ORM 访问 PostgreSQL 主库，包括账号和会话数据。查询在只读事务内执行，变更必须提供审计原因。

默认通过 `RawRequest.query` 只读执行。响应带实际库名，列名与行内单元格按位置对应。整数和写入统计使用十进制字符串，时间使用 UTC RFC3339，二进制值加 `base64:` 前缀，NULL 通过 `is_null` 标识。查询被截断时返回 `truncated=true`。

写入或修改表结构须显式提交 `write=true` 和非空的 `reason`（最多 512 字节）。成功后记录管理员 ID、库名和原因。SQL 和结果集不写入 RPC 快照。不要将敏感数据填入审计原因。

网关响应保留源服务、错误码和说明。Go 调用方可用 `errors.As` 取出 `*rpc.RemoteError`。接口字段见 [admin PB](../../pb/admin/api.proto)。

## 对象存储

工作台的「系统运维 → 对象存储」通过 `admin.ManageStorage` 访问内部 RPC。`storage/object_storage` 不允许通过通用服务配置读写。首次配置与启动密钥见[部署说明](../../infra/deploy/README.md#seaweedfs-与-s3-部署)。

| 权限 | 操作 |
| --- | --- |
| `admin.storage.read` | 读取脱敏配置和副本版本 |
| `admin.storage.write` | 测试连接、保存新目标与业务路由。保存需要当前版本和原因 |
| `admin.storage.upload` | 申请、确认后台公开文件，不经过 media |
| `admin.media.read` | 凭文件 ID 和访问原因审计读取 IM 文件，不返回 E2EE 明文密钥 |

配置写入只影响新上传。保留旧凭据以支持历史下载。IM 审计读取使用独立授权，浏览器验证普通文件的 AES-GCM 标签和 SHA-256 后才交付文件。

## 定时任务

「系统运维 → 定时任务」通过 `ManageCronJobs` 访问 [cronjob](../../infra/service/cronjob/README.md)。admin 用当前会话覆盖 `request.actor_id`，检查权限后调用内部 RPC。默认通过服务发现访问，可用 `AIRIM_CRONJOB_ADDR` 指定调试地址。

| `request.action` | 权限 | 行为 |
| --- | --- | --- |
| `list`、`preview`、`runs`、`detail` | `admin.cronjob.read` | 查询配置、预览下五次计划、查询历史或详情 |
| `save` | `admin.cronjob.write` | 创建、修改、启停、归档，携带 `expected_version` |
| `run`、`resolve` | `admin.cronjob.run` | 手动运行或登记未知结果的核对结论 |

后台用户需要查看权限才能打开列表。写入、运行与核对都要填写原因，成功后写入管理员审计日志。详见[运行语义和字段](../../infra/cronjob.md#admin-管理)。
