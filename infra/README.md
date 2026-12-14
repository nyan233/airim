# airim 后端基础设施设计

本文约定基础设施服务、开发工具，以及 airim 所有服务的部署和运维方式。下文标为「建议」的内容是首版实现提案，示例中的字段名和端口号用于说明约定。

Agent 开发与排查可使用 [`$airim-infra`](../.agents/skills/airim-infra/SKILL.md)。例如「用 $airim-infra 排查服务已在 nameserver 注册，但新增接口仍返回 404 的原因」。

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
  service/
    database/
      client/                  Go ORM 客户端
      main.go                  database 进程入口
    metakv/
      client/                  Go KV 客户端
      main.go                  metakv 进程入口
    nameserver/
      main.go                  nameserver 进程入口
    gateway/
      main.go                  gateway 进程入口
    storage/
      client/                  上传通道 RPC 客户端
      main.go                  storage 进程入口
    mqtt/                      设备准入、WebSocket 通知与 MQ 上下线事件服务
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
    permissioncheck/           权限服务及 database 就绪检查
    orm-model-gen/             从 PB 表模型生成 Go 代码
    service-gen/               从服务 proto 生成或补齐 Go 服务骨架
  deploy/
    README.md                  Swarm 正式部署目标、扩容边界与迁移验收
    compose.yaml               本地开发和单机联调入口，覆盖 infra 与业务服务
```

## 公共资源

**PB 文件库。** 服务的 RPC 方法及其请求、响应类型，业务表的 `Model*` 消息，以及定义 ORM 属性的公共 options 都放在 `pb/`。服务端、类型化 Go 客户端和模型生成器使用同一份定义。建议把生成的公共 Go 类型放在各 Go module 均可导入的包中，以便业务服务直接使用 infra 客户端。

**服务描述文件。** 仓库根目录的 `services.json` 由 `service-gen` 在生成服务时更新，顶层是数组。建议每项描述一个服务，`ports` 中每项记录端口用途和端口号。例如，一个服务可以同时申请 RPC 和 WebSocket 监听端口。

```json
[
  {"service": "database", "ports": [{"kind": "rpc", "port": 7101}]},
  {"service": "example", "ports": [{"kind": "rpc", "port": 7102}, {"kind": "websocket", "port": 7103}]}
]
```

端口号在整个数组中唯一，包括同一服务的不同用途。加载时检查服务名、端口用途、端口范围和重复分配；冲突应指出两处申请者。服务启动时按服务名和用途读取端口，成功监听后才向 nameserver 注册可达地址。端口文件描述静态分配，nameserver 记录运行中的节点；同一服务部署到不同主机时可以沿用它申请的端口。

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

服务可以设置 `AIRIM_RPC_DENY_FROM_SERVICE`（逗号分隔）拒绝指定调用方。Compose 默认给 metakv、database、storage 设置 `gateway`，这样经网关转发的外部调用会被拒绝；metakv 仅对 gateway 自身控制面放行 Get/Put 专用 key `gateway/route-catalog/v1`，其余 key 和 Delete/Watch 仍拒绝。nameserver 需要被网关用于服务发现，不设置该变量。`from_service` 不是认证信息，该策略只作为内网边界和误配置防护，不能阻止内网调用方伪造头。

```go
// from_service 由客户端自动附带；调用方只需要提供入口生成的 req_id。
ctx = rpc.WithHeaders(ctx, rpc.Headers{
    ReqID: "req-789",
})
reply, err := client.GetUser(ctx, request)
```

## service-gen

`service-gen` 按 proto 声明的服务名定位目录、注册 RPC 和构造客户端。一个 proto 最多声明一个服务，可包含多个一元 RPC。导入 `options/method.proto` 后，服务须显式声明 `airim.service_kind`，每个方法须显式声明 `airim.visibility`。infra 的方法只能标为 internal。参见[接口声明示例](../docs/GATEWAY.md#pb-定义)。

从仓库根目录可直接执行 `go -C infra run ./cmd/service-gen ../pb/infra/gateway` 生成指定服务，或执行 `go -C infra install ./cmd/service-gen ./cmd/orm-model-gen ./cmd/metakvctl` 安装命令。代码生成需要在 PATH 中提供 `protoc` 和 `protoc-gen-go`。仓库中已有生成物使用的版本不完全相同，生成前检查目标 `*.pb.go` 的版本头，避免无关的工具链差异。

### 从哪里运行

| 调用示例 | 处理范围 |
| --- | --- |
| `service-gen pb/profile/api.proto` | 处理指定文件，并按公共 `pb/` 导入路径解析依赖 |
| `service-gen pb` | 递归处理整个 PB 文件库 |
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

建议生成类型化的 `NewClient`。例如，调用方以 `profileclient` 导入 `service/profile/client`，用 `profileclient.NewClient(...)` 获取可复用的客户端，然后直接调用 `c.GetUser(ctx, req)`，得到对应的 PB 响应和 Go 错误。airim 的 RPC 客户端默认使用 PB 编解码，可通过客户端参数覆盖。构造函数封装服务名和 littlerpc 方法绑定，并接受服务发现配置。metakv、nameserver 等启动阶段还需要支持显式节点地址。PB 的 `go_package` 应指向唯一的 Go 包，跨服务引用同一个公共消息时复用其包，避免生成多份 Go 类型。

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

基础设施和业务服务统一通过 [Swarm stack](deploy/stack.yaml) 正式部署，清单包含 Prometheus、Vector 和 VictoriaLogs。Compose 用于本地开发和单机联调。发布、扩容边界和迁移验收见 [Swarm 部署说明](deploy/README.md)。

### 本地开发与单机联调

在 `infra/deploy/` 执行以下命令，核对服务后拉取已发布镜像并启动。本地源码构建可用 `docker compose build` 代替拉取；镜像名由 `AIRIM_IMAGE_PREFIX`、服务名和 `AIRIM_VERSION` 组成。[Compose 镜像拉取](https://docs.docker.com/reference/cli/docker/compose/pull/) · [Compose 启动命令](https://docs.docker.com/reference/cli/docker/compose/up/)

```sh
docker compose config --services
docker compose pull
docker compose up -d --wait
docker compose ps
```

本地 Compose 挂载同一版本的 `services.json`，通过 `healthcheck` 和 `depends_on.condition: service_healthy` 表达启动依赖。metakv 监听后，nameserver 通过 `metakv` 和登记的 RPC 端口访问它，其余服务通过 `nameserver` 注册。Swarm 不沿用此启动依赖机制，需通过重试和重启策略恢复，内部引导地址与具体实例地址分开维护。[Compose 启动顺序](https://docs.docker.com/compose/how-tos/startup-order/)

### 正式部署与扩容约定

- 镜像预先构建并推送至所有节点可访问的仓库；Swarm 清单使用版本化 config 挂载 `services.json`，敏感文件使用 secrets。Swarm 不负责构建镜像。
- gateway 和无状态业务服务优先开放多副本；nameserver 的多副本共享 metakv。每个 RPC 实例登记自身可达地址，补齐租约及异常失效清理后再验收扩容。
- database、metakv、mq、当前 mqtt 和 storage 保持一个副本。MQTT 多实例需先实现共享设备路由与指定实例投递。Swarm 的任务副本不会替代服务自己的状态协调与数据复制。
- 持久化服务使用独立数据卷并固定数据节点，默认 local volume 不会随任务跨节点迁移。更新采用 `stop-first`；存储格式变更前正常停机并备份，恢复时使用与备份格式兼容的镜像。

正式运维使用 `docker stack services`、`docker stack ps`、`docker service logs`、`docker service scale` 和 `docker service rollback`；清单、镜像及配置版本保持一致。具体命令与迁移验收见 [Swarm 部署设计](deploy/README.md)。

| 配置 | 用途 |
| --- | --- |
| `AIRIM_STORAGE_APPLY_TOKEN` | 可信调用方申请上传通道时在 `apply_token` 字段提供此凭证。终端上传文件只需要业务后端转交的临时上传地址。 |
| `AIRIM_STORAGE_PUBLIC_URL` | 上传地址和资源 URL 的外部基址。Compose 本地默认值为 `http://localhost:8081`，对外部署时指向 HTTPS 入口。 |
| `AIRIM_GATEWAY_METHODS` | 逗号分隔的 `服务/方法` 列表。默认空，按已注册的 biz/external 路由转发。设置后只能进一步收窄范围。 |
| `AIRIM_RPC_DENY_FROM_SERVICE` | 服务级调用方黑名单，逗号分隔并匹配 `from_service`。Compose 对 metakv、database、storage 设置 `gateway`，拒绝经网关转发的外部调用；nameserver 因网关服务发现需要而不设置。 |
| `AIRIM_SESSION_TTL` | user 服务会话有效期，默认 `720h`。 |

源码运行时，`AIRIM_SERVICES_FILE` 可显式指向端口文件。Compose 会挂载该文件，并为每个有状态服务挂载独立数据卷。开发者在本机直接启动多个进程时，可将 `AIRIM_METAKV_HOST`、`AIRIM_NAMESERVER_HOST` 和 `AIRIM_ADVERTISE_HOST` 设为 `127.0.0.1`。

## database

database 是单实例 SQL 服务。它持有 sokv 数据，通过 `sokv/sql` 执行 SQL，对内提供 littlerpc 接口。所有应用实例访问同一个 database 节点。

| RPC 方法 | 调用方 | 请求与结果 |
| --- | --- | --- |
| `Insert` | 应用 | 指定表、列和值，返回写入行数 |
| `Update` | 应用 | 指定表、待修改字段和筛选条件，返回影响行数 |
| `Delete` | 应用 | 指定表和筛选条件，返回影响行数 |
| `Select` | 应用 | 指定表、投影列和筛选条件，可指定排序及数量限制，返回行集 |
| `Begin`、`Commit`、`Rollback` | 应用 | 开启、提交或回滚一个显式事务 |
| `Raw` | 维护 | 执行内网维护 SQL；建表、改表、建索引是约定用法，服务端不限制语句类型 |

四个应用方法使用结构化 PB 请求，一次操作一张表。条件由列、比较运算和值组成，多个条件按 AND 组合。`Update` 和 `Delete` 至少需要一个条件。服务端校验标识符，使用绑定参数传值，并拒绝 JOIN、子查询和原始 SQL 片段。这条约束对直接发起 RPC 的调用方同样有效。`Raw` 在内网执行维护 SQL，不校验语句类型；用 Raw 建表、改表和建索引是调用方的约定，服务端不做强制。[database 契约](../pb/infra/database/database.proto)

默认一次应用调用完成一次操作。需要让多次操作一起提交时，`Begin` 返回事务标识，后续请求携带该标识。服务端将它关联到同一个底层 SQL 事务，`Commit` 或 `Rollback` 后释放。建议事务绑定调用方并设置空闲超时；底层回滚、超时或服务重启后，再使用旧标识应返回事务已失效。客户端不得将这类操作自动重放到新事务。

### Go 客户端与 orm-model-gen

业务代码通过 database 客户端对生成的 Go 模型执行增删改查。客户端负责把模型、字段和条件转换成应用 RPC 请求，并将查询结果还原为模型。显式事务返回一个事务对象，它提供同样的操作并自动携带事务标识。部分更新需要区分「没有修改这一列」「写入零值」和「写入 SQL NULL」。

`orm-model-gen` 读取名称以 `Model` 开头的消息。例如，`ModelUser` 生成 `client/model` 下的 `User` 和表、列、索引元数据。导入 `orm/options.proto` 后，使用 `(airim.orm.table)` 描述表和复合索引，使用 `(airim.orm.column)` 描述列、主键、可空性、常量默认值和单列索引。业务侧通过 database 的 `client.NewORM("")` 使用服务发现，也可传入显式地址。通过 `Begin(ctx)` 得到的事务对象可直接调用相同的模型操作。[ORM options 定义](../pb/orm/options.proto)

字段规则以所选 `sokv/sql` 版本为准。在提交 `a7c3465` 中，支持的列类型包括 `INTEGER`、`REAL`、`TEXT`、`BOOLEAN`、`BLOB`、`TIMESTAMP`、`DATETIME` 和 `DATE`。表可声明单列主键、二级索引、唯一约束、非空约束和常量默认值。例如，`ModelUser` 可以将 `int64 id` 声明为 `INTEGER PRIMARY KEY AUTO_INCREMENT`，为 `string name` 声明 `TEXT` 列和二级索引。生成器只应接受整数主键上的自增选项。可空列需要能表达缺值的 Go 类型。具体 option 名称、编号和完整类型映射在定义 PB 时确定。[sokv/sql 方言说明](https://github.com/nyan233/sokv/blob/a7c3465061d676d108807953d9fa31865b1a6133/sql/README.md)

运维通过 `Raw` 建表、改表和删表时，可分别使用 `CREATE TABLE`、`ALTER TABLE` 和 `DROP TABLE`（Raw 本身不强制语句类型）。例如，为用户表添加状态列可执行 `ALTER TABLE users ADD COLUMN state TEXT NOT NULL DEFAULT 'active'`。该版本也实现了删除列、重命名列、修改列定义、调整默认值、重命名表，以及增删和重命名索引。具体操作遵循底层约束。[sokv/sql 改表实现](https://github.com/nyan233/sokv/blob/a7c3465061d676d108807953d9fa31865b1a6133/sql/alter.go)

## metakv

metakv 直接使用 sokv 保存 key、value 和该 key 的版本，通过 littlerpc 提供读、写、删及按 key 订阅变更的能力。Go 客户端覆盖全部接口，`metakvctl` 复用客户端，分别提供 `get`、`put`、`delete`、`watch` 操作。读取返回值和版本，命令行写入可以指定新版本。

版本校验按 key 进行。携带版本的写请求只有在新版本等于当前版本加一时才能成功。例如，当前版本为 10，只接受版本 11。校验与写入在同一个 sokv 写事务中完成；两个并发的版本 11 请求最多成功一个。冲突时返回版本冲突，保留已提交的数据。建议新 key 从版本 1 开始，未携带版本的普通写入由服务端原子分配下一版本。

### Watch 如何通过 littlerpc 通知客户端

现阶段，metakv Watch 采用客户端长轮询。客户端调用一次 `Watch(key, after_version, max_wait)`，服务端可以延迟应答，每次调用只返回一个 PB 响应。例如，`Get(k)` 读到版本 10 后，客户端立即调用 `Watch(k, 10, …)`。如果版本 11 已提交，就立即返回事件；如果版本仍为 10，就等写入提交后用这次调用的响应返回事件。客户端处理到版本 11 后发起下一次 `Watch(k, 11, …)`。所有网络调用都由客户端发起。

| 服务端看到的状态 | 本次响应 | 客户端下一步 |
| --- | --- | --- |
| 游标之后有连续的已提交事件 | 按版本升序返回一批事件，批量大小有上限 | 按序处理，从最后处理成功的版本继续 |
| 等到本轮等待期限仍无变更 | 成功返回空批次 | 沿用原游标发起下一轮 |
| 所需的下一版已超出历史保留范围 | 返回历史已截断（建议错误码 `Compacted`） | 向订阅方报告缺口。只关心最新状态的订阅方可重新 `Get`，再从快照版本继续 |

**保存事件。** 在同一个 sokv 写事务内更新 key 的状态、递增版本并追加事件。Put 事件携带新值，Delete 事件携带删除后的版本。删除保留版本记录，例如版本 10 的 key 删除后为 11，重建后为 12。`Get` 一次读取存在标志、值和版本，从未写入的 key 返回不存在和版本 0。首版每个 key 保留最近 128 个事件，每次 Watch 最多返回 32 个事件，单轮最长等待 15 秒。若历史已截断，响应中的 `compacted_before` 给出最早可补读的版本，Go 订阅方可用 `errors.Is(err, client.ErrCompacted)` 识别。

**等待与唤醒。** 服务端先取得该 key 当前的进程内唤醒信号，再用新的读快照查询事件。若没有新事件，结束读事务后等待该信号。写事务提交成功后，在同一把通知锁下广播并换用下一轮信号，例如关闭旧的 Go channel 并创建新 channel。这样，即使写入发生在「查完」和「开始等待」之间，旧信号也已就绪。等待者醒来后重新读取已提交的事件。RPC 取消或等待期限到达时释放等待资源，并为写请求预留处理能力，避免等待中的 Watch 占满服务端。

**客户端与 CLI。** Go 客户端封装上述循环，`metakvctl watch` 复用它。RPC deadline 应长于本轮服务端等待上限；临时断线后退避重试，沿用最后处理成功的版本。重复收到的事件可按 key 和版本识别。取消 context 或退出 CLI 即停止续发请求，服务端等待最迟在本轮上限到达时结束。

## nameserver

nameserver 通过 metakv 客户端持久化服务节点，提供注册、发现和下架接口。注册记录至少包含服务名、节点标识和可达 RPC 地址；一个服务可以注册多个节点，database 只有一个。建议以一个服务名对应一个节点集合，增删节点时使用 metakv 的版本校验，冲突后重新读取并合并，避免并发注册相互覆盖。

1. 服务绑定所分配的端口并就绪后注册本节点。重复注册同一节点应更新原记录。
2. 调用方按服务名发现可用节点，再通过 littlerpc 连接其中一个。服务存在但没有节点时，返回无可用节点。
3. 正常停机时先摘除本节点，再完成在途调用并关闭监听。异常退出后的清理机制（如租约到期）待定。

启动时需要打破发现依赖。建议 metakv 先监听，通过部署配置提供其初始主机地址；nameserver 按该地址和端口描述连接 metakv，启动后提供发现。其余服务通过配置的 nameserver 初始地址注册和发现，metakv 也可在 nameserver 就绪后补注册。

## storage

storage 为消息附件、头像和业务产生的二进制数据提供上传服务。客户端先通过 littlerpc 申请上传通道，再向通道发送内容，上传成功后取得可用于引用该文件或数据的资源 URL。RPC 定义放在 `pb/infra/storage/`，服务骨架和类型化客户端由 `service-gen` 生成。

建议首版使用 HTTPS 上传通道。以发送一张图片为例，调用过程如下。

1. **申请通道。** 调用方提交内容长度和媒体类型，调用 `storage.ApplyUpload`。storage 仅在内网可达，外部客户端不直接调用；业务服务（例如 user 的头像上传）在自己的 RPC 中用服务端持有 `AIRIM_STORAGE_APPLY_TOKEN` 代申请，再把临时上传地址交给客户端。storage 校验上传权限和大小限制，返回临时上传地址 `upload_url` 和到期时间 `expires_at`。
2. **直传内容。** 客户端对 `upload_url` 发起 `POST`，请求体为原始字节。上传地址携带仅对本次上传有效的凭据。storage 验证凭据，流式写入并核对实际字节数。文件和任意二进制数据使用同一流程。
3. **取得资源 URL。** 内容完整写入并持久化后，上传响应以 JSON 返回 `url`。例如，消息服务在附件字段中保存这个 URL。上传中断时，未完成的内容不可读取；通道过期后可重新申请。若内容已提交但成功响应丢失，建议在通道有效期内重试时返回同一个资源 URL，避免重复创建文件。

**部署。** storage 与其他服务一并通过 Docker Compose 拉取和启动。内网 RPC 和上传 HTTP 监听端口分别登记在 `services.json`。首版使用专用命名卷保存文件和上传通道元数据，支持单实例运行。通道有效期为 15 分钟，每次申请最多 100 MiB。上传成功后，持有资源 URL 的调用方可以读取该文件，资源 URL 不随上传通道过期。部署配置为客户端提供可达的外部基址。

Compose 默认对 storage 设置 `AIRIM_RPC_DENY_FROM_SERVICE=gateway`，因此不能经网关直接申请上传通道；头像等外部上传流程由业务服务代理（见 [user 服务文档](../service/user/README.md)）。本地若需要直接联调 storage，应使用受信内网中的 Go RPC 客户端；HTTP 网关不能通过配置开放 infra 方法。上传地址本身仍然是客户端可访问的 HTTP URL。

## MQTT

新增 MQTT 基础设施服务，目录为 `infra/service/mqtt/`，负责设备上线与下线、准入认证、订阅权限和业务事件推送。服务的内部管理与发布接口使用 littlerpc，所有客户端统一通过 MQTT over WebSocket 接收通知，加密部署使用 WSS。设备同步游标、账号级已读和消息权限由对应业务服务维护，通知提交后发布，设备通过接口补拉正文与状态。

MQTT 采用 Mochi MQTT Go 库。内部 `Register` 登记 `device_id + device_key`，`Unregister` 注销设备并使凭证失效。终端通过密钥、nonce 和 timestamp 的 SHA-256 系列签名申请连接。设备凭证和状态保存在 database 服务的表中，未登记设备或签名错误均拒绝接入。完整接入契约、HMAC-SHA256 提案和验收场景见 [MQTT 设计](mqtt.md)，消息业务约束见[消息架构参考](../docs/im-message-architecture.md)。本节记录规划，协议参数待实现时确定。

设备上线和下线通过逻辑 MQ topic `airim.mqtt.device.presence.v1` 通知业务服务，按 `device_id` 固定分片，分片内严格按序处理。前一事件失败时持续阻塞该分片，允许其他设备一起等待；重启后从持久化进度恢复。状态、分片序号与待发布事件通过 database 同事务提交。MQ 接入及消费 API 待基础设施加入后落实。

## MQTT

MQTT 服务使用 Mochi 提供统一 WebSocket 接入，设备注册、注销、吊销、HMAC 签名校验和 nonce 防重放由 database 持久化。设备上下线与 MQ outbox 同事务提交，通过有序 topic 按 device_id 分片通知业务服务。内部 RPC 接入 nameserver 和公共 perm，Compose 开放 WebSocket 入口。启动、WSS 和协议限制见 [MQTT 服务说明](service/mqtt/README.md)。

## MQ

MQ 服务基于 nsqd 服务端代码裁剪改造的 Topic/Channel 和磁盘队列，通过 littlerpc 接收消息，并按 topic 和订阅配置调用业务服务。topic 配置保存在 metakv，支持 `ordered` 分片内串行和 `concurrent` 分片内并发两种投递模式。设备上下线使用有序模式，前序失败保留分片阻塞；图片审核等独立任务允许并发及独立重试。首版为单节点嵌入式核心，业务消息保留在分片日志中，完成状态与消费进度通过 PB 状态日志原子提交。

MQ 自身以 `mq` 服务名注册到 nameserver，恢复就绪并监听后注册，正常下线先排空并摘除节点，再保存进度和关闭引擎。生产者、Go 客户端、mqctl 和综合管理平台通过服务发现调用 MQ；MQ 投递时按订阅中的服务名发现消费者实例。配置服务名和方法即可，无需固定 MQ 或消费者的实例地址。多节点消息归属与异常节点清理的边界见 [MQ 服务生命周期](mq.md#服务注册发现与生命周期)。

所有 topic 共用 PB `Message`，使用 header 键值列表遍历保存和恢复 littlerpc 的公共头，新增普通 header 无须修改消息 PB 或 MQ 的逐字段代码。投递器从快照恢复 ctx 及日志字段，沿用 req_id，发送时设置 from_service=mq；消费者按现有规则将传入 call_id 作为 call_from_id 并生成新的 call_id。outbox 同样保存业务上下文，重试、重启和多订阅均可关联原始链路。消费尝试使用自己的超时与取消生命周期，旧的传输控制字段由 RPC 层覆盖。

管理与运维接口同样通过 littlerpc 提供，供 Go 客户端、`mqctl` 和综合管理平台共用，覆盖 topic/订阅配置、积压和失败查询、消息检查、暂停恢复、重试、历史重放、节点排空与操作审计。所有 MQ RPC 统一使用公共 perm 插件拒绝 `from_service=gateway`，内部服务和工具直接调用。配置更新使用版本校验，耗时操作返回可查询的操作 ID；运维不能绕过有序消息的未完成位置。启动、调用方权限、CLI 和消费接口示例见 [MQ 服务说明](service/mq/README.md)，目标设计见 [MQ 设计](mq.md)。

## HTTP gateway

外部接口统一使用 `POST /api/{service}/{method}`，支持 HTTP/2（TLS / h2c）和 HTTP/1.1。IM 会话使用 `IM_SESSION_ID` Header，admin 使用 `ADMIN_SESSION_ID`；网关将 Header 凭据映射为内部 RPC session_token，不接受请求体作为 HTTP 会话来源。adminweb 页面由独立 HTTP provider 托管，其 API 仍统一转发到 gateway。gateway 创建专用于转发 HTTP 请求的 littlerpc 客户端时，传入 `client.WithCodec("json")`。gateway 和接收这些调用的服务在启动时为 `json` 注册基于 `jjs-go` 的编解码器。下游在同一 RPC 端口上按请求的 codec 解码参数，并用该 codec 编码响应。服务间的普通 RPC 调用默认使用 PB。

以 `POST /api/profile/GetUser` 为例：

1. 网关检查 HTTP 方法、对外开放的路由和请求体的 JSON 语法，通过 nameserver 取得 `profile` 的节点地址。
2. 网关将请求体作为一个已编码的 JSON 参数调用 `GetUser`。例如，HTTP 请求体 `{"id":42}` 在 RPC 负载中仍是 JSON 对象。转发时须保留数值精度，并避免将整个对象再次编码为字符串或 Base64。
3. 下游 JSON 编解码器将请求读入方法声明的 Go 请求类型，将处理结果编码为 JSON。网关取出响应负载，以 `application/json` 返回给 HTTP 调用方。

对外 JSON 字段由下游方法的 JSON 契约定义。请求格式错误、无可用节点和下游调用失败均返回 JSON 错误，限流返回 HTTP 429 与 gateway PB 错误码，依赖不可用返回 503。只有 PB 标注 biz/external 且具有有效节点登记的方法进入路由；环境方法白名单只可进一步收紧。infra 与 internal 方法不能由配置开放，database 的运维 `Raw` 留在内网。网关自身的服务发现与专用元数据存储属于内部控制面调用。

## 服务配置

每个服务提供包级 `ServiceName`，声明值取自 proto 的 service name，供 RPC 注册、MQ 和配置等调用方复用。HTTP gateway 单独定义名称。service-gen 会生成该变量及 `config/config.toml`，保留已有的 TOML 内容。

服务通过 `NewTomlConfig` 指定文件路径，或向 `NewJsonConfig` 分别传入服务名和配置名。配置库使用固定的 `config` 桶，通过 `atomic.Value` 发布内存快照。外部工具 `configctl` 使用 `服务名/配置名`，提供读取、版本校验写入和删除。用法见[服务配置说明](config/README.md)。

## RBAC 权限服务

permission 使用 database 保存角色权限及 `key → role_id` 绑定。key 为通用主体标识，每个 key 只绑定一个角色；内置用户、运营、运维、管理员、超管五种角色，普通角色显式配置权限，超管拥有全部权限。支持自定义角色、版本校验的绑定/撤权、批量权限检查和分页管理查询，所有 RPC 始终拒绝 gateway 直调。业务在认证主体后使用 Go 客户端 `Allowed` / `Require` 接入。接口、管理边界与部署见 [permission 服务说明](service/permission/README.md)。

## 指标监控

RPC 服务在现有监听器注册 `prometheus.Metrics`，集中采集器按 nameserver 发现的节点抓取，Prometheus 持久化历史时序供综合管理平台查询。公共 RPC 指标和各服务专属指标见 [服务监控说明](metrics/README.md)。

## 日志

基础设施服务和业务服务统一向 stdout 输出单行 JSON 日志，由 Vector 采集并写入 VictoriaLogs，替代标准库与 littlerpc 默认的文本日志。日志字段、RPC 公共头的关联方式、Compose 集成、查询示例与保留策略见[日志基础设施设计](logging.md)。

Swarm stack 默认部署 Vector 和 VictoriaLogs。本地联调可以用 [日志 Compose 清单](deploy/compose.logs.yaml) 启用。综合管理平台后端使用 `infra/logquery` 按 `req_id` 查询请求，再通过 `call_from_id` 连接各跳调用。

网关的 PB 可见性、启动注册、共享限流与管理员覆盖配置见 [网关路由与限流](../docs/GATEWAY.md)。
