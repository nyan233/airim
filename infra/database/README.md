# PostgreSQL 直连与分表

`github.com/nyan233/airim/infra/database` 是进程内的 Go 包。服务在启动时调用一次 `db.Open(ctx)`，复用返回的 ORM。传入的 context 限制启动时间。等待在途请求及 MQTT 断开回调处理完成后调用 `Close`。`Use` 和 `ForTable` 返回共享连接池的视图。

## 连接与上线

- 预建主库 `database` 和消息库 `message`，使用有建表、索引、读写和序列权限的普通账号。pgx 读取 `PGHOST`、`PGPORT`、`PGUSER`、`PGPASSFILE`、`PGSSLMODE`。凭据文件须匹配两个库，部署也可通过 `AIRIM_PG_PASSWORD_FILE` 挂载单独的密码文件。不要把密码写在命令行中。库名由包指定，附加库列表为 `AIRIM_DATABASE_NAMES`，默认 `message`。
- `AIRIM_PG_MAX_OPEN` 默认 8，按每个进程、每个库单独计算。最大空闲数与之相同，空闲连接 5 分钟后回收。所有使用方在主库校验路由，其他库按需连接。增加副本前按访问各库的进程数核算总量，预留运维和滚动升级余量。可以按服务覆盖上限。用 `pg_stat_activity` 的 `application_name` 区分连接来源。
- [Compose](../deploy/compose.yaml) 在新卷初始化本地 PostgreSQL。[Swarm](../deploy/stack.yaml) 直连外部 PG。原 PG 中间件使用相同的库名、表、路由摘要和序列，切换时保持相同的配置信息。停流并备份，更新注册表和全部使用方，核对后再下线旧服务。旧 sokv 文件不能直接作为 PG 卷使用，需先独立导入和校验。
- [消息旧表迁移](../../service/message/README.md#存量消息迁移) 仅用于同一 PG 实例内从主库旧表迁到消息库。直接使用既有 PG 分表不需要重分片。

## 路由

默认配置嵌入可执行文件。用 `AIRIM_DATABASE_ROUTES` 指定容器内 TOML 文件可完整替换配置，重启时读取。例子展示了私聊和群聊共用的三组表，完整配置还包括会话目录、游标和待办。

```toml
[[pool]]
name = "message"
tables = ["message_schema", "message_conversations"]

[[pool.shard]]
tables = ["message_meta", "message_multi_block"]
column = "conversation_id"
prefix = "record_key"
count = 256

[[pool.shard]]
tables = ["message_payloads"]
prefix = "record_key"
count = 256
```

- PG 结构化 CRUD 留空库名时，配置内的表自动选库，其他表使用主库。显式库名必须与配置相符。业务可以用 `orm.ForTable(ctx, "message_schema")` 取得该库的 ORM，执行初始化和事务。
- `count` 为 1 至 256。按有符号整数的小端 8 字节计算 CRC32-IEEE 并取余，表名和索引名追加三位十进制后缀。`prefix` 表示以冒号分隔的复合键的首段，使用规范十进制整数。配置了两列时，插入要求两者一致。查询、更新和删除可用分片键的等值条件，或对复合键使用非空的 `db.In`。后者要求所有键的分片前缀相同，即使不同前缀恰好落在同一张表也会拒绝。分片键不能原地修改。
- 例如 `message_meta` 中会话 1 的行写入 `message.message_meta_247`，会话 -1 的行写入 `message.message_meta_028`。这里点号分别表示库与表。用 `record_key = '1:5'` 查询正文会选择同一编号的 `message_payloads_247`。
- PG 首次运行在主库 `airim_routing` 记录布局摘要。改库、增删路由、改键或改分表数都会拒绝启动。应先离线迁移、核对布局和数据，再同步更新布局摘要。无在线再分片功能。
- 普通查询缺少分片键会报错。过期流清理显式用 `ScanShards`，需要筛选条件和 1 至 500 的全局上限。PG 通过 `UNION ALL` 统一排序截取。
- `Raw` 供受信的内部管理调用使用。仅对模型生成的 `CREATE TABLE IF NOT EXISTS` 和 `CREATE [UNIQUE] INDEX IF NOT EXISTS` 展开分表。普通手写 SQL 要明确指定库和物理表。查询由只读事务和单条预编译语句执行。自增字段由模型元数据识别，插入时用 `RETURNING` 取回 ID。

## 本地事务

`orm.Transact(ctx, readOnly, func(tx *db.Tx) error { ... })` 在第一条 SQL 到来时按表选库并开启 `REPEATABLE READ`。同一事务不能跨库。连接用完时由 `database/sql` 等待调用方的截止时间。调用上下文取消会回滚底层事务，未执行任何语句的事务不占用连接。使用 `Begin` 时仍须在每条退出路径上提交或回滚。

只对明确的序列化失败或死锁重试写事务，最多 17 次。使用相同的业务幂等键，推送等外部动作放在提交成功之后。已存在的唯一键冲突和提交结果未知的错误不自动重放。`QueryRaw` 只读、单语句，最多返回 500 行或约 1 MiB，调用者须检查 `Truncated`。

## 验证

在仓库根目录执行 `go -C infra test ./database/...`。真实 PG 测试使用独立测试实例上的 `database` 和 `message`。测试角色需要创建 schema 的权限。按上面的方式配置 pgx 凭据，设置 `AIRIM_TEST_POSTGRES=1` 后执行 `go -C infra test -count=1 -run '^TestPostgres' ./database`。每个测试创建随机 schema 并在结束时清理。
