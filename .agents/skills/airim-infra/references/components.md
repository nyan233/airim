# 接入已有基础设施

按要保存的状态和失败后的恢复方式选组件。通用缓存用进程内 LRU，B-tree KV 用 sokv，跨网关限流单独用 Valkey。

## 业务表与事务

参考 [PostgreSQL 直连包](../../../../infra/database/transaction.go) 和 [注册与邀请码核销](../../../../service/user/store.go)。业务表通过 database 的 Go ORM 访问。

- 在服务的 `model.proto` 用 `Model*` 消息和 [ORM options](../../../../pb/orm/options.proto) 描述表、列与索引。按 [生成流程](rpc.md) 刷新模型。同步更新启动时执行的 `Migrate` 或已有迁移逻辑，检查已有库能否升级。只改模型或 `CREATE TABLE IF NOT EXISTS` 不会补齐旧表的新列。
- 服务启动时用 `db.Open(ctx)` 创建连接池，等待服务排空后关闭。对自动生成 ID 或有默认值的列，`Insert` 显式选择要写的列。`db.First[T]` 无结果时是 `nil, nil`。局部更新用 `db.Set`，分别处理未提供、零值和 SQL NULL。`Update`、`Delete` 带条件，条件写检查 `RowsAffected`。进程内 `Raw` 可执行维护 SQL，不向客户端暴露。
- `orm.Transact(ctx, false, func(tx *db.Tx) error { … })` 是写事务，回调内所有关联读写走同一个 `tx`。遇到 `ErrTransactionConflict` 回调可能重跑，局部结果每轮重新计算。只读一致快照传 `true`。不要把未知提交结果当作已回滚。
- 同一事务写业务记录和待投递事件，提交后再发通知。用稳定的事件 ID 支持重试。并发测试验证最多一次生效、失败不留下半份数据、重复投递不产生第二次业务变化。

## 版本、配置与服务发现

| 调用位置 | 传入什么版本 | 失败后如何处理 |
| --- | --- | --- |
| metakv 原生 `Put/Delete` 条件写 | 当前版本加一。省略版本允许服务端分配 | 即使 err 为 nil 也检查 `Conflict`，重读并合并。删除后仍保留版本 |
| `configctl -expected-version`、permission 资源变更 | 操作者读到的当前版本 | 冲突后重读，重新判断变更是否仍成立 |
| admin 调整 gateway 限流 | 该路由的 `version` | 重新获取路由，保留其他人的修改。目录 KV 版本会因续租变化，不能代替路由版本 |

- [metakv 订阅](../../../../infra/service/metakv/client/watch.go) 先 Get，再从该版本 Subscribe。回调成功才推进游标。`errors.Is(err, client.ErrCompacted)` 表示事件缺口。只关心最新状态时重新 Get 并续订，需要完整历史的业务应显式处理缺口。
- [配置库](../../../../infra/config/README.md) 用 `NewTomlConfig` 或 `NewJsonConfig`。metakv 的配置 key 是 `config/<service>/<name>`。每次业务操作只 Load 一次快照，内部 map 和 slice 只读。运行时非法更新保留上个有效值，删除后检查 `Present`。
- `infra/rpc/discovery.go` 按需解析 DNS。Swarm 使用 `tasks.<service>`。普通 RPC 随机选址，按节点 ID 定向时使用 `rpc.Discover` 确认任务身份。参见 `infra/rpc/discovery_test.go`。

## 区分服务间事件与终端通知

| 任务 | 参照实现 | 关键检查 |
| --- | --- | --- |
| 持久化投递给后端消费者 | [MQ](../../../../infra/service/mq/README.md) | 同 topic 用稳定的 `event_id`，多分片提供 `partition_key`。消费者在业务事务中按订阅和事件去重。顺序投递不能跳过失败项，并发完成不能越过未完成的游标缺口 |
| 设备上下线与路由 | [设备表](../../../../infra/service/mqtt/store.go) 和 [Valkey 缓存](../../../../infra/service/mqtt/cache.go) | 上下线提交后更新 90 秒缓存，投递时在原节点检查连接代次，按需修正失效路由 |
| 聊天、已读等事件通知设备 | [私聊推送](../../../../service/message/direct.go)、[群通知](../../../../service/message/delivery.go) 和 [MQTT](../../../../infra/service/mqtt/README.md) | 核对在线设备和有效会话，逐设备检查 Publish 结果。通知可能丢失或重复，重连通过业务同步补齐。MQTT 确认不能推进业务同步或已读游标 |

设备每次重连调用 `NewConnectPassword` 生成新凭据。排查收不到消息时，分别确认业务事务、私聊推送指标或群通知 outbox、设备订阅和客户端补拉。先根据真实投递路径判断是否涉及 MQ。

## 权限和文件

- [permission](../../../../infra/service/permission/README.md) 的主体 key 按原字符串匹配，每个 key 最多绑定一个角色。身份从已验证会话取得。`Check` 调用成功也可能拒绝，检查 `AllAllowed` 或用 `Require`。覆盖未绑定、撤权、下游故障和版本冲突。
- [storage](../../../../pb/infra/storage/storage.proto) 的 `ApplyUpload` 由业务服务持内部凭据调用，终端只拿临时上传地址。区分容器内 RPC 地址与客户端可访问的 `AIRIM_STORAGE_PUBLIC_URL`。头像直传可参考 `service/message/storage_integration_test.go`。
- 聊天附件走 [media 分块接口](../../../../service/media/README.md)，元数据和分块保存在 PostgreSQL。下载检查消息可见性、撤回状态与资源引用，密文还需检查接收设备范围。不要把附件改成持有静态 URL 即可读取。
