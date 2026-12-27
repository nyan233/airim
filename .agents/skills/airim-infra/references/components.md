# 接入已有基础设施

按要保存的状态和失败后的恢复方式选组件。普通缓存用进程内 LRU，B-tree KV 用 sokv。先查现有 Valkey 数据的所有者、命名空间和失效条件。会话、网关共享令牌桶、MQTT 路由和防重放各有独立语义，通话使用专用实例。

## 业务表与事务

参考 [PostgreSQL 直连包](../../../../infra/database/transaction.go) 和 [注册与邀请码核销](../../../../service/user/store.go)。[database](../../../../infra/database/README.md) 是进程内 Go 包。先确定表的所有者与路由，跨服务走所属服务 RPC。

- 在服务的 `model.proto` 用 `Model*` 消息和 [ORM options](../../../../pb/orm/options.proto) 描述表、列与索引。按 [生成流程](rpc.md) 刷新模型。同步更新启动时执行的 `Migrate` 或已有迁移逻辑，检查已有库能否升级。只改模型或 `CREATE TABLE IF NOT EXISTS` 不会补齐旧表的新列。
- 服务启动时用 `db.Open(ctx)` 创建连接池，等待服务排空后关闭。对自动生成 ID 或有默认值的列，`Insert` 显式选择要写的列。`db.First[T]` 无结果时是 `nil, nil`。局部更新用 `db.Set`，分别处理未提供、零值和 SQL NULL。`Update`、`Delete` 带条件，条件写检查 `RowsAffected`。[固定服务查询](../../../../infra/database/scan.go)用参数化的 `ScanRow`、`ScanRows`，使用 PostgreSQL 原生占位符。管理台的受限 SQL 路径单独看 [admin/sql.go](../../../../service/admin/sql.go)，不要将交互输入交给这些内部查询函数。
- `orm.Transact(ctx, false, func(tx *db.Tx) error { … })` 是写事务，回调内所有关联读写走同一个 `tx`。遇到 `ErrTransactionConflict` 回调可能重跑，局部结果每轮重新计算。只读一致快照传 `true`。不要把未知提交结果当作已回滚。
- 按 [routes.toml](../../../../infra/database/config/routes.toml) 和 [routing.go](../../../../infra/database/routing.go) 查逻辑表、库和分片键。首次 SQL 确定事务所在库，单个事务不能跨库。普通分表查询需带分片键，跨分片维护扫描应显式限制筛选条件和条数。变更布局先核对数据库路由摘要和离线迁移路径。
- 提交后的 MQ 提示、失败补发、专用 outbox 和 cronjob 恢复见[投递与调度](delivery.md)。验证冲突重跑、回滚不投递、部分确认和重复消费。

## 版本、配置与服务发现

| 调用位置 | 传入什么版本 | 失败后如何处理 |
| --- | --- | --- |
| metakv 原生 `Put/Delete` 条件写 | 当前版本加一。省略版本允许服务端分配 | 即使 err 为 nil 也检查 `Conflict`，重读并合并。删除后仍保留版本 |
| `configctl -expected-version`、permission 资源变更 | 操作者读到的当前版本 | 冲突后重读，重新判断变更是否仍成立 |
| admin 调整 gateway 限流 | 该路由的 `version` | 重新获取路由，保留其他人的修改。目录 KV 版本会因续租变化，不能代替路由版本 |

- [metakv 订阅](../../../../infra/service/metakv/client/watch.go) 先 Get，再从该版本 Subscribe。Subscribe 通过 WatchStream 收取完整事件，回调成功才推进游标，临时断线自动续订。`errors.Is(err, client.ErrCompacted)` 表示事件缺口。只关心最新状态时重新 Get 并续订，需要完整历史的业务应显式处理缺口。
- [配置库](../../../../infra/config/README.md) 用 `NewTomlConfig` 或 `NewJsonConfig`。metakv 的配置 key 是 `config/<service>/<name>`。每次业务操作只 Load 一次快照，内部 map 和 slice 只读。运行时非法更新保留上个有效值，删除后检查 `Present`。
- `infra/rpc/discovery.go` 按需解析 DNS。Swarm 使用 `tasks.<service>`。普通 RPC 随机选址，按节点 ID 定向时使用 `rpc.Discover` 确认任务身份。参见 `infra/rpc/discovery_test.go`。


## 会话与权限

- [session](../../../../infra/session/README.md) 给登录签发独立 UUID。`SetUntil` 以 Unix 秒对齐持久记录，`NoExpiry` 只供 bot 程序凭据。`RevokeHash` 使用去掉协议前缀后的 ID 摘要。区分用户会话、管理员会话和 MQTT 连接。会话轮换时覆盖旧凭据、账号停用和不同设备并发。
- [permission](../../../../infra/service/permission/README.md) 按主体原字符串匹配，每个 key 最多绑定一个角色。`Check` 成功仍可能拒绝，看逐项决策或 `AllAllowed`，必要时用 `Require`。鉴权使用已经核实的主体，角色快照不代表当前授权。覆盖未绑定、撤权、版本冲突和依赖故障。

## 存储与预签名

- 从 [Storage 契约](../../../../pb/infra/storage/storage.proto) 和 [状态机](../../../../infra/service/storage/upload.go) 开始。业务服务通过内部 RPC 申请与确认。对象数据由客户端直传 S3，PG 保存任务、回执与业务元数据。重复申请绑定原任务和目标，配置切换后也要能确认未完成的上传。
- [签名](../../../../infra/service/storage/sign.go) 区分内网源站和 `AIRIM_STORAGE_S3_PUBLIC_URL`，以及独立读、写身份。外部 URL 保留原 Host、端口、路径和查询参数。`internal` 用于受信服务访问内网，不能由外部请求直接决定。私有下载需要业务授权后签发短期 URL，公开缩略图另走公开桶。
- 回执要按片号顺序核对 ETag、长度与完整性。检查丢失 PUT 响应后重新申请、合并超时、重复确认、过期中止与删除清理。浏览器读不到 ETag 先核对对象域 CORS。授权场景见[媒体与可见性](../../airim-biz/references/social-media.md)。
- `go -C infra test -v -count=1 ./service/storage -run 'Test(AdminAndPrivateAreIsolated|RouteSwitchPreservesFilesAndOpenUploads|CronJobUploadExpiry)$'`。完整 [TestSeaweedFSLifecycle](../../../../infra/service/storage/s3_integration_test.go) 会建删桶，使用隔离 PostgreSQL、回环 S3 和临时读写身份。
