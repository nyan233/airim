# airim 后端基础设施设计

本文约定基础设施服务、开发工具，以及 airim 所有服务的部署和运维方式。下文标为「建议」的内容是首版实现提案，示例中的字段名和端口号用于说明约定。

Agent 开发与排查可使用 [`$airim-infra`](../.agents/skills/airim-infra/SKILL.md)。例如「用 $airim-infra 排查DNS 已能解析服务，但新增接口仍返回 404 的原因」。

## 仓库布局

仓库根目录的 `service/` 存放业务服务，每个业务服务各自维护 `go.mod`。与它并列的 `infra/` 维护基础设施服务、工具和部署文件。每个基础设施服务在 `infra/service/<服务名>/` 下维护服务实现、Go 客户端和自己的进程入口 `main.go`。这些服务与 `infra/cmd/` 下的工具共用 `infra/go.mod`，各服务可独立构建和启动。

```text
pb/                            所有服务共享的 .proto 源文件，按服务或公共用途分目录
services.json                  全局服务及端口描述
service/
  user/                        账号、会话、用户资料与头像上传服务
    go.mod
    client/                    生成的 RPC 客户端、PB 与 ORM 模型
    cmd/main.go                进程入口
infra/
  go.mod
  config/                       服务配置库，支持 TOML 和 metakv JSON
  logging.md                   日志基础设施设计（JSON 日志与 VictoriaLogs）
  mqtt.md                      MQTT 设备接入与事件通知设计
  mq.md                        MQ 投递模式、管理与运维 RPC 设计
  session/                     直接读写 Valkey 的共享 Go 会话包
  master/                      基于 metakv 的多副本选主与任期管理
  database/                    直连 PostgreSQL 的 Go ORM、连接池与分表规则
  service/
    cronjob/                   分钟级定时调度、执行记录和执行器接入
    metakv/
      client/                  Go KV 客户端
      main.go                  metakv 进程入口
    gateway/
      main.go                  gateway 进程入口
    storage/
      client/                  上传通道 RPC 客户端
      main.go                  storage 进程入口
    mqtt/                      设备准入、设备路由与 WebSocket 通知服务
      client/
      main.go
    mq/                        持久化消息与 RPC 投递服务
      client/
      main.go
    permission/                通用 key 的单角色 RBAC 权限服务
      client/
      main.go
  cmd/
    metakvctl/                 KV 命令行客户端
    configctl/                 读取、修改和删除 metakv 配置
    mqctl/                     MQ 管理与运维工具
    permissioncheck/           权限服务及 PostgreSQL 就绪检查
    orm-model-gen/             从 PB 表模型生成 Go 代码
    service-gen/               从服务 proto 生成或补齐 Go 服务骨架
  deploy/
    README.md                  Swarm 部署、扩容边界与迁移验收
    stack.yaml                 基础设施和业务服务的 Swarm 清单
    stack.local.yaml           单节点联调的覆盖清单
```

## 公共资源

**PB 文件库。** 服务的 RPC 方法及其请求、响应类型，业务表的 `Model*` 消息，以及定义 ORM 属性的公共 options 都放在 `pb/`。服务端、类型化 Go 客户端和模型生成器使用同一份定义。建议把生成的公共 Go 类型放在各 Go module 均可导入的包中，以便业务服务直接使用 infra 客户端。

**服务描述文件。** 仓库根目录的 `services.json` 由 `service-gen` 在生成服务时更新，顶层是数组。建议每项描述一个服务，`ports` 中每项记录端口用途和端口号。例如，一个服务可以同时申请 RPC 和 WebSocket 监听端口。

```json
[
  {"service": "example", "ports": [{"kind": "rpc", "port": 7102}, {"kind": "websocket", "port": 7103}]}
]
```

端口号在整个数组中唯一，包括同一服务的不同用途。加载时检查服务名、端口用途、端口范围和重复分配；冲突应指出两处申请者。服务启动时按服务名和用途读取端口，Swarm 通过任务 DNS 提供运行中的节点地址。端口文件描述静态分配；同一服务部署到不同主机时可以沿用它申请的端口。

## RPC 公共头

公共调用头通过 littlerpc 元数据传递，适用于默认 PB 调用、JSON 调用和生成的类型化客户端。

| 头字段 | Go 字段 | 用途 |
| --- | --- | --- |
| `from_service` | `FromService` | 直接调用方服务名；客户端自动填当前进程服务名 |
| `call_from_id` | `CallFromID` | 上一次调用的 `call_id`，Go 类型为 `uint64` |
| `call_id` | `CallID` | 服务端接收请求时生成的 64 位随机调用标识，Go 类型为 `uint64` |
| `req_id` | `ReqID` | 请求标识 |

调用前用 `rpc.WithHeaders` 创建 context，再传给 RPC 客户端。服务端方法通过 `rpc.HeadersFromContext(ctx)` 读取头。初始请求的 `call_id` 缺省为 0，接收方设置 `call_from_id=0` 并生成新的 `call_id`。继续将收到的 context 或其派生 context 传给下游时，下游将传入的 `call_id` 设为自己的 `call_from_id`，再生成新的 `call_id`。例如，A 收到初始请求后为 `(0, 123)`，B 收到 A 的调用后为 `(123, 456)`。随机值由 `crypto/rand` 生成，取非零值并保证与本次父调用标识不同，通过 RPC 元数据以十进制字符串传输。

`from_service` 由 RPC 客户端自动填为当前进程的服务名（由 `rpc.Main(service, ...)` 配置），因此下游看到的是直接调用方，而不是最初入口。`req_id` 由入口服务生成并沿调用链继续传播，用来关联一次外部请求。调用下游不需要手工修改 `from_service`；如果确实需要覆盖，可在调用前自行 `WithHeaders`，但当前实现总是以本进程服务名发送。

服务可以设置 `AIRIM_RPC_DENY_FROM_SERVICE`（逗号分隔）拒绝指定调用方。Swarm 清单默认对 metakv、storage 拒绝来自 gateway 的请求。metakv 允许 gateway 读写 `gateway/route-catalog/v1`。`from_service` 用于内网边界和误配置防护，不能阻止内网调用方伪造头。

```go
// from_service 由客户端自动附带；调用方只需要提供入口生成的 req_id。
ctx = rpc.WithHeaders(ctx, rpc.Headers{
    ReqID: "req-789",
})
reply, err := client.GetUser(ctx, request)
```

## service-gen

`service-gen` 按 proto 声明的服务名定位目录、注册 RPC 和构造客户端。一个 proto 最多声明一个服务，可包含一元 RPC 和内部服务端流。导入 `options/method.proto` 后，服务须显式声明 `airim.service_kind`，每个方法须显式声明 `airim.visibility`。infra 的方法只能标为 internal。参见[接口声明示例](../docs/GATEWAY.md#pb-定义)。

内部服务端流在 PB 中声明为 `rpc WatchStream(WatchRequest) returns (stream WatchFrame)`，参见 [metakv 契约](../pb/infra/metakv/api.proto)。手写方法接收 `ctx, req, send`，逐次调用 `send(*pb.WatchFrame)`，检查发送错误并在 context 取消时退出。生成的 Go 客户端返回类型化的 LittleRPC Receiver，调用方应在打开成功后立即安排 `defer receiver.Close()`，循环调用 `Recv()`。流沿用调用方的 context，不加一元请求默认的 5 秒超时。当前生成器拒绝外部流、客户端流、双向流以及对流应用一元响应的 `map_status_errors`。

从仓库根目录可直接执行 `go -C infra run ./cmd/service-gen ../pb/infra/gateway` 生成指定服务，或执行 `go -C infra install ./cmd/service-gen ./cmd/orm-model-gen ./cmd/metakvctl` 安装命令。代码生成需要在 PATH 中提供 `protoc` 和 `protoc-gen-go`。仓库中已有生成物使用的版本不完全相同，生成前检查目标 `*.pb.go` 的版本头，避免无关的工具链差异。

### 从哪里运行

| 调用示例 | 处理范围 |
| --- | --- |
| `service-gen pb/profile/api.proto` | 处理指定文件，并按公共 `pb/` 导入路径解析依赖 |
| `service-gen pb` | 递归处理服务端 PB。`pb/client/` 由[客户端生成器](../client/README.md#更新客户端协议)单独处理 |
| `service-gen` | 建议从当前目录向上定位仓库根。在服务目录或其子目录中，按所属服务定位 proto；在 `pb/` 内处理当前子树；在仓库根处理整个 `pb/` |

显式路径相对当前工作目录解析。建议业务服务的定义归在 `pb/<服务名>/`，infra 服务归在 `pb/infra/<服务名>/`，分别映射到 `service/<服务名>/` 和 `infra/service/<服务名>/`。例如，在 `infra/service/metakv/` 运行 `service-gen` 时，由所属服务目录定位到 `pb/infra/metakv/`。纯消息、模型和公共 options 文件可以没有 `service`，参与类型生成或导入解析，无须创建服务目录。一个文件声明多个服务、多个文件声明同一服务名，或当前目录无法确定目标时，报告相关路径，由开发者修正定义或显式指定输入。

### 首次生成

生成服务时，`service-gen` 按 proto 声明的服务名查找 `services.json` 记录。文件尚未创建时，以空数组开始。新服务从 **5000 至 20000（含两端）** 的可用端口中随机选取一个，追加服务记录并将端口用途记为 `rpc`。已有记录若仅登记了 HTTP 或 WebSocket 等其他用途，则向该记录补入 RPC 端口。已有 RPC 端口的服务直接复用原值，重复生成不会重新分配。

可用端口须排除文件内所有服务、所有用途已登记的端口，以及本次批量生成中已选的端口。若可用数量不足，生成器报告缺少的端口数，整批分配不写入文件。并发运行生成器时，建议对读取、分配和写回加同一把仓库级锁，并原子替换文件，避免端口重复或覆盖其他服务的登记。

以普通服务 `profile` 为例，建议生成以下骨架。已有服务目录也可作为输入定位点，工具按缺项补齐。

```text
service/profile/
  go.mod
  client/
    pb/                 protoc 生成的请求、响应等 Go 类型
    model/              orm-model-gen 为本服务的 Model* 消息生成的 ORM 类型
    client_gen.go       类型化 RPC 客户端和 NewClient 构造函数
  config/config.toml    服务 TOML 配置模板
  cmd/main.go           服务启动入口
  server.go             Server 类型和默认的 UnImpl 方法桩
```

infra 服务沿用共享的 `infra/go.mod`，启动入口生成在 `infra/service/<服务名>/main.go`，与同目录的 `server.go` 同属 `package main`。`main.go` 模板按服务名读取分配的 RPC 端口，构造 `Server`，调用生成的注册入口，再启动监听。建议注册入口按当前 proto 的方法表向 littlerpc 暴露方法。即使开发者暂时保留了从 proto 移除的 Go 方法，该方法也随下一次更新注册绑定而退出 RPC 接口。

建议生成类型化的 `NewClient`。例如，调用方以 `profileclient` 导入 `service/profile/client`，用 `profileclient.NewClient(...)` 获取可复用的客户端，然后直接调用 `c.GetUser(ctx, req)`，得到对应的 PB 响应和 Go 错误。airim 的 RPC 客户端默认使用 PB 编解码，可通过客户端参数覆盖。构造函数封装服务名和 littlerpc 方法绑定，并接受服务发现配置。PB 的 `go_package` 应指向唯一的 Go 包，跨服务引用同一个公共消息时复用其包，避免生成多份 Go 类型。

### 方法分文件与重复生成

方法默认落在 `server.go`。建议扩展 Protobuf 的 `MethodOptions`，例如在 `GetUser` 声明中写 `option (airim.impl_file) = "users.go";`，便可将该方法桩追加到服务包的 `users.go`。目标文件须在同一服务包内。首次生成的方法保留 proto 对应的 Go 签名，返回可识别的未实现错误，开发者可就地替换方法体。

| proto 或工作区的变化 | 下次运行 service-gen 的行为 |
| --- | --- |
| 新增方法 | 扫描服务包内 `Server` 的已有方法，只向目标文件补入缺少的方法桩和必要导入 |
| 开发者已实现方法，或已将方法移到同包其他文件 | 按接收者和方法名识别已有实现，保留方法体和位置；再次运行相同输入应产生零差异 |
| 已有方法改了 `impl_file` | 新位置只影响尚未生成的方法，已有方法由开发者按需移动 |
| 删除或重命名 proto 方法 | 旧 Go 方法留给开发者手动清理；新名字按新增方法处理 |
| 同名方法的请求或响应类型改变 | 指出 proto 方法和已有 Go 声明的位置，提示开发者调整签名，保留原实现 |

服务骨架采用只增策略。配置和启动入口首次创建后由开发者维护。PB 类型、ORM 类型、类型化客户端和注册绑定属于可再生文件，建议用标准生成标记明确归属，随当前契约重新生成。生成器应先检查目标包、签名和文件归属，再写入产物，避免一次冲突留下半套新绑定。

## Docker Swarm 部署与运维

本地联调和正式部署统一使用 [Swarm stack](deploy/stack.yaml)，清单包含 Prometheus、Vector 和 VictoriaLogs。发布、扩容边界和迁移验收见 [Swarm 部署说明](deploy/README.md)。

### 本地开发与单机联调

单节点 Swarm 叠加 [stack.local.yaml](deploy/stack.local.yaml)，使用固定的宿主机端口。按[本地开发启动](../README.md#本地开发启动)准备部署变量并发布。各服务通过任务 DNS 发现副本，依赖暂不可用时通过重试和重启策略恢复。

### 正式部署与扩容约定

- 镜像预先构建并推送至所有节点可访问的仓库；Swarm 清单使用版本化 config 挂载 `services.json`，敏感文件使用 secrets。Swarm 不负责构建镜像。
- gateway 和无状态业务服务优先开放多副本。扩缩容时检查任务 DNS、网关元数据租约和按副本统计的请求量。
- metakv 和 mq 保持单副本。storage 通过共享上传任务协调多副本，见 [SeaweedFS 与 S3 部署](deploy/README.md#seaweedfs-与-s3-部署)。MQTT 支持多副本，设备路由直接由 MQTT 维护，业务通知按节点定向投递。Swarm 的任务副本不会替代服务自己的状态协调与数据复制。
- 持久化服务使用独立数据卷并固定数据节点，默认 local volume 不会随任务跨节点迁移。更新采用 `stop-first`；存储格式变更前正常停机并备份，恢复时使用与备份格式兼容的镜像。

正式运维使用 `docker stack services`、`docker stack ps`、`docker service logs`、`docker service scale` 和 `docker service rollback`；清单、镜像及配置版本保持一致。具体命令与迁移验收见 [Swarm 部署设计](deploy/README.md)。

| 配置 | 用途 |
| --- | --- |
| `AIRIM_STORAGE_APPLY_TOKEN` | `media` 申请 IM 桶上传的内网凭据。Swarm 使用对应的 `_FILE` 变量挂载，后台桶另用 `AIRIM_STORAGE_ADMIN_TOKEN_FILE`。 |
| `AIRIM_STORAGE_S3_PUBLIC_URL` | 预签名使用的外部 HTTPS 对象源，在 Swarm 中从 `AIRIM_OBJECTS_HOST` 生成。读写身份分别使用 `AIRIM_STORAGE_S3_READ_FILE` 和 `AIRIM_STORAGE_S3_WRITE_FILE`。 |
| `AIRIM_GATEWAY_METHODS` | 逗号分隔的 `服务/方法` 列表。默认空，按已注册的 biz/external 路由转发。设置后只能进一步收窄范围。 |
| `AIRIM_RPC_DENY_FROM_SERVICE` | 服务级调用方黑名单，逗号分隔并匹配 `from_service`。Swarm 清单对 metakv、storage 设置 `gateway`，拒绝经网关转发的外部调用。metakv 对网关目录有专用例外。 |
| `AIRIM_SESSION_TTL` | user 服务会话有效期，默认 `720h`。 |

源码运行时，`AIRIM_SERVICES_FILE` 可显式指向端口文件。Swarm 通过 config 挂载该文件。开发者在本机直接启动多个进程时，按实际依赖把 `PGHOST`、`AIRIM_MQ_HOST`、`AIRIM_METAKV_HOST` 等设为 `127.0.0.1`。

## PostgreSQL

需要数据库的服务使用 [database 包](database/README.md) 直连 PostgreSQL。主库名为 `database`。消息表按[逻辑表路由](database/config/routes.toml)放在 `message` 库，消息元数据、正文和多块数据各分 256 张表。两库可以共享 PG 实例，事务不可跨库。

### Go ORM 与 orm-model-gen

在进程启动时调用一次 `orm, err := db.Open(ctx)`，使用 `orm.ForTable(ctx, "message_schema")` 选择目标库。结构化操作使用参数绑定，`Update` 和 `Delete` 需要筛选条件。部分更新用 `db.Set` 区分缺省字段、零值与 SQL NULL。事务用 `Transact`，或显式调用 `Begin`、`Commit`、`Rollback`。详见 [Message 的物理布局与迁移](../service/message/README.md#独立库与哈希分表)。

`orm-model-gen` 读取名称以 `Model` 开头的消息。例如，`ModelUser` 生成 `client/model` 下的 `User` 和表、列、索引元数据。导入 `orm/options.proto` 后，使用 `(airim.orm.table)` 描述表和复合索引，使用 `(airim.orm.column)` 描述列、主键、可空性、常量默认值和单列索引。[ORM options 定义](../pb/orm/options.proto)

ORM 兼容现有模型 DDL。整数、二进制和浮点字段分别使用 `BIGINT`、`BYTEA`、`DOUBLE PRECISION`，自增主键使用 PG identity。维护语句使用 `Raw`，只读查询使用 `QueryRaw`。

## metakv

metakv 直接使用 sokv 保存 key、value 和该 key 的版本，通过 littlerpc 提供读、写、删及按 key 订阅变更的能力。Go 客户端覆盖全部接口，`metakvctl` 复用客户端，分别提供 `get`、`put`、`delete`、`watch` 操作。读取返回值和版本，命令行写入可以指定新版本。

版本校验按 key 进行。携带版本的写请求只有在新版本等于当前版本加一时才能成功。例如，当前版本为 10，只接受版本 11。校验与写入在同一个 sokv 写事务中完成；两个并发的版本 11 请求最多成功一个。冲突时返回版本冲突，保留已提交的数据。建议新 key 从版本 1 开始，未携带版本的普通写入由服务端原子分配下一版本。

### 通过 WatchStream 订阅变更

[`Client.Subscribe(ctx, key, after, receive)`](service/metakv/client/watch.go) 使用 LittleRPC v0.6.0 的服务端流。配置库、MQ 目录和 `metakvctl watch` 共用这条路径。先用 `Get` 取得快照和版本，例如读到版本 10 后从 10 订阅。服务端会补发在读取和建流之间已经提交的版本 11，之后沿用同一条流推送新事件。空闲时仅有连接级心跳。

| 情况 | 订阅行为 |
| --- | --- |
| 写入或删除 | 按版本顺序交给回调。删除保留版本，下一次重建继续递增。空值写入和删除由 `Deleted` 区分。 |
| 短暂断线、流量控制超时或达到流数量上限 | 从 50 毫秒开始退避，上限 2 秒。从上次回调成功的版本重连，丢弃未收全的分片和已处理的重复版本。 |
| 历史截断 | 每个 key 保留最近 128 个事件。`compacted_before` 给出最早可读版本。需要完整历史的调用方检查 `errors.Is(err, client.ErrCompacted)` 并处理缺口。配置库和 MQ 重新读取快照并续订。 |
| 回调失败或取消 context | 关闭流并返回错误。后续操作由调用方决定。 |

[服务端](service/metakv/watch.go) 在同一笔 sokv 事务中保存状态和事件，提交成功后唤醒该 key 的所有等待者。读者先取通知信号再打开读快照，每批最多读取 32 个版本，追上最新版本后等待通知。等待期间和向慢客户端发送时都已结束读事务。每个 `WatchFrame` 至多携带 16 KiB 原始值，为 LittleRPC 的 32 KiB 数据帧留出编码空间。客户端核对版本、总长度和偏移，组装完整后才调用回调。

**升级顺序**　先升级 metakv，再升级订阅方。旧客户端仍可调用一元 `Watch`，其 `max_wait_ms` 和忙碌响应保持原语义。新版 `Subscribe` 需要服务端提供 `WatchStream`。

## cronjob 与 master

[cronjob 定时任务服务](cronjob.md)面向分钟级及更低频率的任务。多个副本通过 metakv 选出一个主调度器。任务所属服务执行具体工作，管理员可维护五段 crontab 表达式和执行器数量、手动运行并查看每次执行的参数、时间和结果。

首版内置 `cronjob.probe` 连通性检查。如何试跑、接入业务执行器及验证主节点切换，见 [cronjob 接入说明](service/cronjob/README.md)。

[master 选主包](master.md)独立提供任期管理和租约失效通知。需要单主执行的秒级或毫秒级任务可在任期内使用进程内定时器。[任务盘点](cronjob.md#现有任务盘点)列出已经接入的消息流收尾、上传过期计划及其余服务的事件和恢复机制。

## 服务发现

[RPC 的 DNS 存储](rpc/discovery.go) 实现 littlerpc `ns.Storage`。`services.json` 定义端口，Swarm 的 `tasks.<服务名>` 提供副本 IP。显式地址始终直连。

1. Swarm 清单设置 `AIRIM_DISCOVERY_MODE=swarm`，单机联调也使用任务 DNS。`AIRIM_<SERVICE>_HOST` 覆盖主机名，Swarm 模式会在它前面加 `tasks.`。直接从源码启动时默认解析服务名，也可用 `AIRIM_<SERVICE>_RPC_ADDRS` 提供逗号分隔的 `host:port` 列表，按节点身份探测结果筛选。
2. 首次访问一个服务时才发起查询。并发请求共用结果，每个请求可按自己的截止时间退出等待。后续读取内存快照，每 3 秒刷新，单次查询上限 2 秒。记录去重和排序后再比较。空记录或 NXDOMAIN 返回 `rpc.ErrNoNodes`，临时解析故障最多保留上次成功结果 30 秒。
3. PB 和 JSON 客户端均使用 `WithNsSchemeRandom`。当前 littlerpc 的 `SyncMap118.Store` 使用 `LoadOrStore`，更新回调无法替换已缓存的服务。地址集合变化后，AirIM 从新快照等概率随机选一个地址传给同一个客户端，复用连接池。刷新期间仍可能命中刚退出的任务，RPC 层不自动重放请求。
4. [rpc.Discover](rpc/node.go) 按需向各任务的内部 `airimNode.Identity` 校验服务名并取得 `AIRIM_NODE_ID`，后台更新，供 MQTT 定向投递、网关目录租约校验及逐节点监控使用。身份探测复用 RPC 端口，沿用调用方限制，不进入 HTTP 接口目录。
5. 监听就绪后执行 `Ready`，服务另行向 gateway 续租接口元数据。停机前通过 `BeforeDrain` 停止接收新工作，`Drain` 处理剩余工作。MQTT 按设备路由定向投递，在目标节点校验内存连接及连接代次。

## storage

[对象存储设计](../docs/STORAGE.md)确定本地开发和自建集群使用 **SeaweedFS**，统一通过 [Docker Swarm](../docs/STORAGE.md#docker-swarm-部署架构) 部署。云上也可接腾讯云 COS、阿里云 OSS 和 Amazon S3。`storage` 通过 S3 API 访问配置的后端，负责单文件上传授权、结果确认和下载凭证。`media` 统一管理头像、附件和服务端生成的 IM 文件，关联 `file_id` 与 `upload_id`。admin 的公开资源直接使用 `storage`。

[对象存储](../docs/STORAGE.md#服务边界)为 IM 和后台上传使用不同的私有桶。消息中的附件只引用 `file_id`。`media` 保存文件标识、MIME 类型、大小、SHA-256 和音视频时长。通过业务授权后才返回[短时下载地址](../docs/STORAGE.md#下载与清理)和允许返回的解密参数。地址过期后，客户端用原上下文重新申请并续传。[缩略图](../docs/STORAGE.md#缩略图和视频封面)只保存公开 URL，完整封面保留独立 ID 和加密保护。

[上传确认](../docs/STORAGE.md#自动确认与失败恢复)时 storage 向 S3 核实回执并合并，media 完成文件核验后才允许引用。`CompleteUpload` 直接触发确认。创建后 24 小时仍未确认的任务到期，后台扫描并中止分片上传。

管理员通过 `admin → storage` 维护 [metakv 中的 JSON 配置](../docs/STORAGE.md#storage-后端配置与文件定位)，各副本用 `config.NewJsonConfig` 订阅。更换写入目标只影响新申请的上传，已有文件和在途任务保留原位置。

[Swarm 部署](deploy/README.md#seaweedfs-与-s3-部署)中，`storage` 不持有本地文件卷。每个副本从 PostgreSQL 的 `storage_uploads` 读取任务，使用版本号条件更新，在确认或过期提交后向 `storage.uploads` 发布通知。`storage_upload_outbox` 仅暂存未确认的事件。Media 收到通知后直接开始验证，`media.recover_uploads` 每 5 分钟补查遗漏和中断的任务。业务令牌和文件授权头分别使用，客户端不能直接调用基础设施 RPC。

[头像上传](../service/user/README.md#头像上传流程)由 `user` 调用 `media.PreUpload`。普通文件用服务端生成的文件密钥在客户端加密，PUT 到指定 URL。写入授权最长 15 分钟，重新申请不改变 24 小时的截止时间。私有文件凭 60 秒预签名地址 GET，可带单段 Range。缩略图与后台公开文件只需 URL。

## MQTT

MQTT 服务基于 fib 提供 WebSocket 接入，由内置 Broker 管理设备连接和通知。PostgreSQL 的 `mqtt_devices` 统一保存设备凭证、状态和路由。服务端校验 HMAC 签名后，在共享 Valkey 中原子登记一次性 nonce。设备列表按账号缓存到 Valkey 90 秒。目标实例投递时修正失效连接。内部 RPC 接入 DNS 发现和公共 perm，Swarm 发布 WebSocket 入口。启动、WSS 和协议限制见 [MQTT 服务说明](service/mqtt/README.md)。

## MQ

MQ 服务基于 nsqd 服务端代码裁剪改造的 Topic/Channel 和磁盘队列，通过 littlerpc 接收消息，并按 topic 和订阅配置调用业务服务。topic 配置保存在 metakv，支持 `ordered` 分片内串行和 `concurrent` 分片内并发两种投递模式。设备上下线使用有序模式，前序失败保留分片阻塞；图片审核等独立任务允许并发及独立重试。首版为单节点嵌入式核心，业务消息保留在分片日志中，完成状态与消费进度通过 PB 状态日志原子提交。

MQ 恢复持久化状态并启动监听后就绪，正常下线先排空，再保存进度和关闭引擎。生产者、Go 客户端、mqctl 和综合管理平台通过服务发现调用 MQ；MQ 投递时按订阅中的服务名发现消费者实例。配置服务名和方法即可，无需固定 MQ 或消费者的实例地址。多节点消息归属与异常节点清理的边界见 [MQ 服务生命周期](mq.md#服务注册发现与生命周期)。

所有 topic 共用 PB `Message`，使用 header 键值列表遍历保存和恢复 littlerpc 的公共头，新增普通 header 无须修改消息 PB 或 MQ 的逐字段代码。身份头及其签名从快照中排除，恢复任务时同时清空继承的用户身份。投递器从快照恢复 ctx 及日志字段，沿用 req_id，发送时设置 from_service=mq；消费者按现有规则将传入 call_id 作为 call_from_id 并生成新的 call_id。outbox 同样保存业务上下文，重试、重启和多订阅均可关联原始链路。消费尝试使用自己的超时与取消生命周期，旧的传输控制字段由 RPC 层覆盖。

管理与运维接口同样通过 littlerpc 提供，供 Go 客户端、`mqctl` 和综合管理平台共用，覆盖 topic/订阅配置、积压和失败查询、消息检查、暂停恢复、重试、历史重放、节点排空与操作审计。所有 MQ RPC 统一使用公共 perm 插件拒绝 `from_service=gateway`，内部服务和工具直接调用。配置更新使用版本校验，耗时操作返回可查询的操作 ID；运维不能绕过有序消息的未完成位置。启动、调用方权限、CLI 和消费接口示例见 [MQ 服务说明](service/mq/README.md)，目标设计见 [MQ 设计](mq.md)。

## HTTP gateway

普通 JSON 接口使用 `POST /api/{service}/{method}`。[Traefik](../docs/WEB_INGRESS.md) 终止 TLS 和 HTTP/2，把站点请求交给 web，把 API 请求通过 HTTP/1.1 交给 gateway 的 `ddio/http` 监听器。IM 会话使用 `IM_SESSION_ID` Header，admin 使用 `ADMIN_SESSION_ID`。网关读取 Valkey 会话并通过[签名 RPC 头](../docs/GATEWAY.md#读取-rpc-身份)传递业务主键、权限主体和角色。请求体不提供凭据。

gateway 校验 JSON 对象并移除顶层会话字段，再用 LittleRPC 的 `PostWithBytes` 按 `json` 编解码器转发。业务服务在同一 RPC 端口上用 `jjs-go` 解码请求和编码响应。服务间的普通 RPC 调用默认使用 PB。Raw HTTP 按独立路径绑定并用 PB 传递原文。

以 `POST /api/profile/GetUser` 为例：

1. 网关检查 HTTP 方法、对外开放的路由和请求体的 JSON 语法，通过 `rpc.Discover` 取得 `profile` 的节点地址。
2. 网关将请求体作为一个已编码的 JSON 参数调用 `GetUser`。例如，HTTP 请求体 `{"id":42}` 在 RPC 负载中仍是 JSON 对象。转发时须保留数值精度，并避免将整个对象再次编码为字符串或 Base64。
3. 下游 JSON 编解码器将请求读入方法声明的 Go 请求类型，将处理结果编码为 JSON。网关取出响应负载，以 `application/json` 返回给 HTTP 调用方。

对外 JSON 字段由下游方法的 JSON 契约定义。请求格式错误、无可用节点和下游调用失败均返回 JSON 错误，限流返回 HTTP 429 与 gateway PB 错误码，依赖不可用返回 503。只有 PB 标注 biz/external 且具有有效节点登记的方法进入路由，未登录访问还需显式声明 `allow_anonymous`，否则返回 HTTP 401；环境方法白名单只可进一步收紧。infra 与 internal 方法不能由配置开放。网关自身的服务发现与专用元数据存储属于内部控制面调用。

## 服务配置

每个服务提供包级 `ServiceName`，声明值取自 proto 的 service name，供 RPC 注册、MQ 和配置等调用方复用。HTTP gateway 单独定义名称。service-gen 会生成该变量及 `config/config.toml`，保留已有的 TOML 内容。

服务通过 `NewTomlConfig` 指定文件路径，或向 `NewJsonConfig` 分别传入服务名和配置名。配置库使用固定的 `config` 桶，通过 `atomic.Value` 发布内存快照。外部工具 `configctl` 使用 `服务名/配置名`，提供读取、版本校验写入和删除。用法见[服务配置说明](config/README.md)。

## RBAC 权限服务

permission 使用 PostgreSQL 保存角色权限及 `key → role_id` 绑定。key 为通用主体标识，每个 key 只绑定一个角色；内置用户、运营、运维、管理员、超管五种角色，普通角色显式配置权限，超管拥有全部权限。支持自定义角色、版本校验的绑定/撤权、批量权限检查和分页管理查询，所有 RPC 始终拒绝 gateway 直调。业务在认证主体后使用 Go 客户端 `Allowed` / `Require` 接入。接口、管理边界与部署见 [permission 服务说明](service/permission/README.md)。

## 指标监控

RPC 服务在现有监听器注册 `prometheus.Metrics`，集中采集器按 `rpc.Discover` 发现的节点抓取，Prometheus 持久化历史时序。通过管理台「监控中心」访问 Grafana。[部署和登录](deploy/MONITORING.md) · [指标口径](metrics/README.md)

## 日志

基础设施服务和业务服务统一向 stdout 输出单行 JSON 日志，由 Vector 采集并写入 VictoriaLogs，替代标准库与 littlerpc 默认的文本日志。日志字段、RPC 公共头的关联方式、查询示例与保留策略见[日志基础设施设计](logging.md)。

Swarm stack 默认部署 Vector 和 VictoriaLogs。[单机联调清单](deploy/stack.local.yaml) 缩短日志保留时间。综合管理平台后端使用 `infra/logquery` 按 `req_id` 查询请求，再通过 `call_from_id` 连接各跳调用。

网关的 PB 可见性、启动注册、共享限流与管理员覆盖配置见 [网关路由与限流](../docs/GATEWAY.md)。
