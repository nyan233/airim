# admin 管理服务

`admin` 使用独立的 `admin_accounts` 和 `admin_sessions` 表。管理员密码使用 bcrypt，会话令牌只保存 SHA-256 摘要。管理员账号与 IM 用户可以同名，会话各自鉴权。

## 登录与入口

首次启动创建 `root`，默认密码为 `123456`。使用 `Login` 取得会话后，先调用 `ChangePassword` 设置 12–72 字节的新密码。改密返回新会话并使此前的会话失效。可通过 `AIRIM_ADMIN_BOOTSTRAP_PASSWORD` 为新环境指定初始密码，重启沿用数据库中的账号。

管理台由 [web](../../infra/cmd/webserver/) 提供，路径为 `/static/adminweb/`。Traefik 将同域 `/api/admin/` 交给 gateway。管理员通过 `ADMIN_SESSION_ID` 传递会话。登录和改密签发的会话均为 24 小时。同源管理台还会收到同一截止时间的监控 Cookie，仅发往 `/grafana/`。详见[完整流程](../../docs/WEB_INGRESS.md#grafana-鉴权)和[前端说明](../adminweb/README.md)。

## 可用功能

| 功能 | 方法 | 所需权限 |
| --- | --- | --- |
| 会话 | `Login`、`Me`、`ChangePassword`、`Logout` | 登录后的会话用于查看账号、改密和登出 |
| 管理员账号 | `CreateAccount`、`ListAccounts`、`SetAccountDisabled` | root |
| IM 用户 | `GetUser`、`ListUsers` | `admin.users.read` |
| IM 用户修改 | `UpdateUser` | `admin.users.write` |
| 查询系统推送测试 | `ListPushTestDevices`、`GetPushTest` | `admin.users.read` 和 `admin.syspush.read` |
| 单设备测试通知 | `SendPushTest` | 查询权限及 `admin.syspush.test` |
| 注册邀请码查询 | `ListInvitationCodes` | `admin.invitations.read` |
| 注册邀请码管理 | `GenerateInvitationCodes`、`DisableInvitationCode` | `admin.invitations.write` |
| 角色查询 | `GetRole`、`ListRoles`、`GetAccountRole` | `admin.roles.read` |
| 角色与绑定变更 | `PutRole`、`DeleteRole`、`SetAccountRole` | root |
| 运维查询 | `ListServices`、`DiscoverService`、`GetNodeMetrics`、`ListMQTopics`、`GetMQTopicStats`、`GetMQTTStatus`、`ListMQTTDevices`、`GetPermissionStatus` | `admin.infra.read` |
| 定时任务 | `ManageCronJobs` | 按操作分别检查 `admin.cronjob.read`、`admin.cronjob.write`、`admin.cronjob.run` |
| [Grafana 访问](../../infra/deploy/MONITORING.md) | `GrafanaAuth` | 基础权限 `admin.infra.read`，可叠加 `admin.monitor.edit` 或 `admin.monitor.admin` |
| 链路追踪 | `ListRequestTraces`、`QueryRequestTrace` | `admin.infra.traces.read` |
| 日志检索 | `QueryLogs`、旧版 `QueryRequestLogs` | `admin.infra.logs.read` |
| JSON 配置 | `GetServiceConfig`、`PutServiceConfig` | root |
| SQL 控制台 | `ExecuteSQL` | root |
| 网关接口和限流查询 | `ListGatewayRoutes`、`GetGatewayRateLimit` | `admin.gateway.read` |
| 修改或恢复限流 | `UpdateGatewayRateLimit`、`ResetGatewayRateLimit` | `admin.gateway.write` |
| 查看通话中继配置与版本 | `ManageCallRelay` 读取 | `admin.call.read` |
| 修改中继配额、带宽与签发策略 | `ManageCallRelay` 提交策略、版本和原因 | `admin.call.write` |

「服务管理 → 通话中继」只读写配置，策略由 call 管理。给运维人员同时授予读写权限才能从管理页面查看并调整策略。通用 JSON 配置入口排除 `call/relay_policy`。节点管理程序安装与生效条件见[换网恢复与中继管理](../../docs/CALL_RELAY.md)。通话路径、用量和节点状态见 [Prometheus 指标](../../infra/metrics/README.md#通话中继指标)。

除登录外，HTTP 请求通过 `ADMIN_SESSION_ID` 传递会话。网关验证后传递管理员身份，admin 按摘要核对数据库会话的归属、有效期和账号版本，并检查账号状态。root 在改密后拥有全部管理权限，root 账号和角色绑定受保护。其他管理员的身份映射为 `admin:<id>`，由 permission 检查精确权限。

新建管理员首次登录后须改密，授权变更在下一次权限检查时生效。监控访问在同一次查询中检查 `admin.infra.read` 和监控附加权限，仅持有附加权限无法访问监控。角色写入、删除和授权绑定使用 permission 的版本校验。撤销绑定时传入空 `role_id` 并携带当前版本。

IM 用户管理可以按账号或游标查询、改昵称、禁用与恢复、撤销现有会话。禁用时 `user` 撤销 Valkey 会话，并在数据库事务中删除会话和设备通知绑定。恢复后用户重新登录。控制的是账号及业务会话，MQTT 的连接和设备凭证由 MQTT 服务管理。

IM 用户注册需要管理员生成的一次性邀请码。管理台可以单次或批量生成邀请码（默认 1 个，最多 100 个），按状态或完整邀请码查询，并停用尚未使用的邀请码。生成和停用均需要填写原因。已停用的邀请码永久失效，重复停用返回现有状态。已使用的邀请码关联注册用户，继续停用返回 `user` 的 `USER_INVITATION_CODE_USED`。

配置以 `service/name` 标识，限端口登记表中已有服务。先读取 `version`，写入时提交 `expected_version`、JSON 文档与变更原因。版本冲突后可重新读取。写操作的审计日志记录管理员 ID、目标和原因。

限流以 `service/method` 标识，按接口对各已验证 IM 用户或匿名来源 IP 分别计数。目录显示接口的服务类型、可见性、默认与当前的速率和突发容量。只有外部业务接口可以覆盖限流。修改或恢复默认时提交读取时的 `version` 和变更原因。版本冲突后重新读取接口配置。

## 系统推送测试

在管理台「系统运维 → 系统推送测试」选择一个用户和一台设备。请求 ID 为浏览器随机生成的 16 字节小写十六进制串，前六位转大写作为预览编号。服务端生成独立测试 ID，并在分发前写入 `admin_push_tests`。同一管理员重复提交同一请求 ID 会返回原测试，更改目标或原因会被拒绝。数据库唯一索引限制每位管理员每个自然秒一次，同一设备每个固定五秒窗口一次。

在线设备经 MQTT 接收独立的 `syspush.test` 事件。只有确认离线、远程推送已启用（`AIRIM_SYSPUSH_ENABLED=1`）且存在有效绑定时才写入 `syspush.push.v1`。请求超时后用原请求 ID 查询。管理员只能查看自己发起的记录。查询会核对 MQ 位置、订阅和事件 ID，拥有 `admin.infra.logs.read` 且能匹配发送日志时还会显示 FCM 请求次数和最近一次结果。真机展示与点击请按[验证流程](../../docs/SYSTEM_NOTIFICATIONS.md#72-结果与真机验证)核对。

## 可观测性

Metrics 沿用 Grafana 鉴权。Traces 与 Logs 由 admin 通过 `AIRIM_VICTORIALOGS_URL` 访问 [VictoriaLogs](../../infra/logging.md#63-管理平台查询)。Swarm 和 Compose 日志扩展已设置内部地址。缺少该配置时返回 `ADMIN_UNAVAILABLE`。

- `ListRequestTraces` 默认列出最近 24 小时的链路，每页 50 条，上限 100 条。按请求 ID 聚合，按最后一次调用完成时间倒序排列，返回入口元数据、根调用数、Span 数和错误数。仅统计时间窗内的调用，窗口内缺少根调用的链路也可打开。默认隐藏成功的 `mqctl` → `mq.GetNodeStatus` 探活，`include_probes=true` 可显示。续查时保持筛选不变，将 `next_cursor` 传入 `cursor`，游标固定首次查询的时间窗。
  - `service` 精确匹配服务名，`operation` 按不区分大小写的字面子串匹配 RPC 方法或 HTTP 路径。两者同时指定时须命中同一调用，可匹配下游调用。返回 `matched_span` 标记耗时最长的匹配调用，计数仍覆盖时间窗内的整条链路。
  - `min_duration_ms`、`max_duration_ms` 以毫秒为单位，允许非负小数，包含边界，可单独指定。指定耗时条件时仅匹配有唯一根调用的链路，比较根调用耗时。
  - `has_error` 留空查询全部，`true` 匹配任一调用出错的链路，`false` 匹配没有记录到错误的链路。所有条件在分页前生效。
  - 列表分批查找最近完成的调用，再按候选请求 ID 汇总原时间窗内的所有调用。按最后完成时间降序、请求 ID 升序排列，入口返回后的异步调用也会更新排序。整页查询共用 10 秒超时，超时会返回错误。筛选条件很少命中时可缩短时间范围再查。
- `QueryRequestTrace` 必填 `request_id`，默认最近 24 小时，仅返回 HTTP 和 RPC 调用的元数据。最多读取 2000 条访问记录，Span 结果预算约 512 KiB。关注 `truncated`、`skipped` 和 `parent_missing`。调用 ID 为十进制字符串。
- `QueryLogs` 默认最近 15 分钟，每页 50 条，上限 100 条。支持 `service`、`instance`、`level`、`keyword`、`request_id`、`call_id`、`include_access`。按时间倒序，续查时保持筛选不变并将 `next_cursor` 传入 `cursor`。结果约 512 KiB，单条超大时仅返回部分字段并标记 `truncated`。
- 以上三个接口允许指定 RFC3339 格式的 `start_time` 和 `end_time`，左闭右开，最多 24 小时。旧版 `QueryRequestLogs` 保持原有请求 ID 查询和响应格式，供旧客户端使用。

升级时先核对已有 `admin.infra.logs.read` 授权，该权限现在可以不指定请求 ID 检索。仅需调用元数据的角色可单独授予 `admin.infra.traces.read`，双向查看需要两项权限。先发布 admin 并确认网关已发现新方法，再更新 adminweb。配置过网关方法白名单时同步加入 `admin/ListRequestTraces`、`admin/QueryRequestTrace` 与 `admin/QueryLogs`。更新 gateway 和各 RPC 服务后，新记录会包含明确的开始时间和业务错误码。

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
