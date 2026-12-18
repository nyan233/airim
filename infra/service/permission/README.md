# permission RBAC 权限服务

permission 是 infra 内部服务，使用 littlerpc，通过 DNS 发现节点。角色、权限配置和主体绑定通过 PostgreSQL ORM 持久化，不依赖 user 表、不保存本地授权缓存。入口为本目录 `main.go`，共享 `infra/go.mod`。[RPC 契约](../../../pb/infra/permission/api.proto) · [表模型](../../../pb/infra/permission/model.proto)

## 权限模型

每个主体 key 最多绑定一个角色，权限来自该角色的配置。key 是不透明 UTF-8 字符串，可以是 user_id 的字符串，也可以是设备、服务或其他业务标识。服务不解释、不去除空格、不转换数字；`42`、`user:42`、`device:42` 是不同主体。建议调用方统一命名空间。key 长度为 1～512 字节，不允许 NUL。

启动时创建五种内置角色；已存在角色的配置在重启时保留。

| role_id | 显示名 | 初始权限 |
| --- | --- | --- |
| `user` | 用户 | 空，按业务配置 |
| `operator` | 运营 | 空，按业务配置 |
| `ops` | 运维 | 空，按业务配置 |
| `admin` | 管理员 | 空，按业务配置 |
| `superadmin` | 超管 | 全部权限 |

角色之间不按级别自动继承。权限名采用精确字符串匹配，例如 `user.profile.read`、`mq.topic.update`；`mq.*` 不作为通配授权。只有内置 `superadmin` 允许配置 `permissions: ["*"]`，并可通过任意合法权限名的检查。内置角色不能删除，超管的全权限语义不能改写；其他内置角色可修改显示名与权限，也可以创建自定义角色。

未知 key、未绑定角色、已撤销绑定或不存在的有效角色，检查结果均为拒绝。未知 key 不自动获得 user 角色，也不会自动绑定超管。查询未知主体返回该 key、空 role_id 和 version 0，不产生数据库记录。

每个角色最多配置 256 个权限，重复权限去重并排序；角色 ID 匹配 `[a-z][a-z0-9_-]{0,63}`，权限名匹配 `[A-Za-z0-9][A-Za-z0-9_.:/-]{0,127}`。一次 Check 接受 1～128 个权限，结果顺序与输入一致。空权限列表返回参数错误。

## RPC 与一致性

| 方法 | 用途 |
| --- | --- |
| `PutRole` | 创建角色或替换角色的显示名及完整权限集合 |
| `GetRole` / `ListRoles` | 读取角色或分页查询；GetRole 可读取已删除角色的版本，ListRoles 默认隐藏已删除项 |
| `DeleteRole` | 删除未被任何主体使用的自定义角色，内置角色拒绝删除 |
| `SetSubjectRole` | 原子替换 key 的唯一角色；role_id 为空时撤销绑定 |
| `GetSubject` / `ListSubjects` | 读取主体绑定及版本，或按 key 分页查询 |
| `Check` | 返回逐项允许结果、匹配角色、all_allowed 和主体绑定版本 |
| `GetNodeStatus` | 检查监听就绪及 PostgreSQL 可用性，供内部探针使用 |

PutRole 和 SetSubjectRole 使用 `expected_version`：0 表示首次创建，修改时必须携带查询到的当前版本；成功后版本递增。DeleteRole 要求正版本。冲突返回 `PERMISSION_VERSION_CONFLICT`，调用方重新读取并确认目标后再修改，不自动覆盖并发变更。响应丢失时先读取当前配置及版本，确认上次操作是否已生效，再决定是否重试。

撤权保留空绑定及递增版本，删除角色保留带版本的 tombstone，避免旧版本请求在删除后重新创建状态。恢复已删除的自定义角色需要其当前 tombstone 版本，绑定前校验角色有效。删除检查、角色变更和主体绑定均使用 PostgreSQL 写事务，并共同更新数据库中的 policy revision，使跨表、跨实例的并发写入发生冲突，避免删除与绑定同时成功而产生悬空授权。并发修改可能返回版本冲突，即使两次操作针对不同主体；授权配置写入优先保证一致性。Check 在同一只读事务中读取主体和角色；后续检查立即读取已提交变更，不等待缓存刷新。

分页默认 100 条、最多 500 条，使用 after_role_id 或 after_key 游标。无后续页时 next_after_* 为空。ListSubjects 包含已撤权的空绑定，便于继续按版本更新。跨页不维持同一个数据库快照。

鉴权拒绝是一次成功的 Check，status 为成功且 allowed 为 false。参数、版本、角色引用等错误使用本服务 PB enum；Go 客户端将响应错误转为可通过 `errors.As` 提取的 `*rpc.RemoteError`，保留源服务、数值和说明。数据库或 RPC 不可用时不返回允许结果；调用方不能把错误作为授权通过。

## 业务接入与管理边界

所有 RPC 通过公共 perm 插件始终拒绝 `from_service=gateway`，不加入网关开放列表，不另设管理 token。内部 RPC 沿用通用 headers、req_id、调用链及日志规则。Compose 默认关闭请求/响应快照，避免日志中保存主体授权配置。

业务服务负责认证调用者，将可信身份映射为 key，再调用 Check 或客户端 Require。授权管理接口只供可信内部后端/运维工具调用；综合管理平台后端必须自行验证操作者身份和管理权限，不能让终端任意指定待鉴权的 key 或直接调用授权写接口。公共 from_service 策略用于内网调用约束，不能替代用户认证。当前没有自动给所有业务 RPC 注入 RBAC 检查，具体权限名由各业务接口定义并接入。

Go 客户端传空地址即使用 DNS 发现节点，也支持显式地址和 JSON codec：

```go
permissions := permissionclient.NewClient("")

// 从可信管理后端绑定主体；这里的 key 也可以是其他业务标识。
current, err := permissions.GetSubject(ctx, &permissionpb.GetSubjectRequest{Key: "user:42"})
if err != nil { return err }
_, err = permissions.SetSubjectRole(ctx, &permissionpb.SetSubjectRoleRequest{
    Key: "user:42", RoleId: permissionclient.RoleOperator,
    ExpectedVersion: current.Subject.Version,
})
if err != nil { return err }

// 在业务处理前检查；运营角色需要预先配置这个精确权限。
if err := permissions.Require(ctx, "user:42", "image.review"); err != nil {
    return err
}
```

客户端还提供 `Allowed(ctx, key, permission) (bool, error)` 和生成的完整 RPC 方法。Require 在拒绝时返回本服务 `PERMISSION_DENIED` 类型化错误，下游转发须保留其归属。

## 启动与部署

本地 Compose：

```sh
docker compose -f infra/deploy/compose.yaml up -d --build permission
```

启动依赖 PostgreSQL；permission 无本地数据卷，RPC 端口 **9072** 登记在根目录 `services.json`，不发布到宿主机。启动完成表初始化和内置角色初始化并登记节点后，探针才报告就绪。Docker 镜像包含 `permissioncheck -addr host:9072`；该探针会检查 PostgreSQL，不只检查端口。

源码运行 `go -C infra run ./service/permission`；使用公共 `AIRIM_SERVICES_FILE`、`AIRIM_DISCOVERY_MODE`、`AIRIM_ADVERTISE_HOST`、`AIRIM_NODE_ID` 等配置。按[直连配置](../../database/README.md)提供 PG 凭据。首次绑定超管使用可信内部 Go 客户端，服务不会猜测管理员 user_id。

正式部署目标为 [Swarm](../../deploy/README.md)。服务本身共享 PostgreSQL，无本地授权状态；多副本部署仍需完成统一的实例地址与异常节点清理适配。首版清单运行一个实例。

验证命令：

```sh
go -C infra test ./service/permission/... ./cmd/permissioncheck
AIRIM_TEST_POSTGRES=1 AIRIM_PERMISSION_INTEGRATION=1 go -C infra test ./service/permission -run TestProcessRBACPersistenceAndDiscovery -count=1
```

集成测试使用专用 PG（`AIRIM_TEST_POSTGRES=1`）和真实 metakv、permission 子进程，覆盖单角色替换、撤权、超管、自定义角色、在用角色删除、版本冲突、分页、PB/JSON 调用、gateway 拒绝和进程重启恢复及数据库不可用时拒绝授权。
