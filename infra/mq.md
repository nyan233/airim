# MQ 服务设计

MQ 服务通过 littlerpc 接收消息，持久化后按 topic 配置调用目标业务服务的 RPC。Go 客户端、CLI 和综合管理平台共用 MQ 的 RPC 接口。首版基于 NSQ v1.3.0 的 nsqd 服务端代码裁剪改造 Topic/Channel/Message 及磁盘队列，在同一进程内管理消息和消费状态，实现单节点发布、投递、管理 RPC、客户端、CLI 及 Compose 配置。本文保留目标设计；已实现行为、启动示例和当前边界见 [MQ 服务说明](service/mq/README.md)。多节点副本、迁移和历史清理尚未实现。

## 目录与职责

服务放在 `infra/service/mq/`，入口为 `main.go`，客户端放在 `client/`，共用 `infra/go.mod`。服务协议放在 `pb/infra/mq/`，工具放在 `infra/cmd/mqctl/`。通过 service-gen 生成骨架和 RPC 端口记录，通过 Docker Compose 部署并使用专用数据卷。

| 模块 | 职责 |
| --- | --- |
| MQ RPC 层 | 发布、配置管理、状态查询、投递控制、运维任务 |
| 消息引擎 | 裁剪改造 nsqd Topic/Channel 和 go-diskqueue；分片保留日志保存消息，PB 状态日志原子保存完成记录及 Channel 进度 |
| 投递调度层 | 根据 topic 模式调度，发现业务节点，发起 littlerpc 调用，记录确认与重试 |
| metakv | topic、订阅配置及配置版本 |
| nameserver | MQ 自身节点注册、发现与正常下线，以及 MQ 查找目标业务服务实例 |
| 业务服务 | 校验事件、处理业务、按 event_id 去重，在成功提交后响应 |
| CLI、综合管理平台 | 调用同一套管理 RPC，展示配置、状态与操作进度 |

业务调用方统一使用 littlerpc。队列核心位于 `infra/internal/nsqd/`，源自 nsqd 的 Topic、Channel、Message 和 go-diskqueue 的分段写入、长度帧与元数据提交机制；不启动 NSQ 的 TCP/HTTP、lookupd 或 admin 服务。它是项目自己的服务端改造版，外部协议和持久化语义均有扩展。上游版本、许可证及改造范围见 [UPSTREAM.md](internal/nsqd/UPSTREAM.md)。运行日志接入现有日志模块。

业务消息按 topic 和 partition 保留在磁盘。Channel 表示某个订阅在某个分片上的消费视图，显式跟踪在途消息归属；顺序模式校验消息必须位于当前头部，失败后仍保留头部位置，不通过重新入队改变次序。并发模式允许其他消息完成，但连续进度不能跨过尚未完成的消息。

投递尝试、逐条完成状态、下一条待处理 offset 和运行操作写入 `engine/runtime/` 的 PB 状态日志。一次成功确认将完成状态和连续进度写入同一条记录，fsync 并提交磁盘尾部后才释放在途归属。重启重放日志恢复状态，不使用 KV 数据库保存进度。磁盘后端保留已确认历史以支持查询与独立重放，不执行原版队列的读后删除和坏文件跳过行为。

```mermaid
flowchart TB
    P["发布业务 / Outbox"] -->|littlerpc| API["MQ 发布及管理 RPC"]
    A["mqctl / 综合管理平台"] -->|littlerpc| API
    subgraph MQ["单个 MQ 进程"]
        API --> E["nsqd Topic / Channel 改造核心"]
        D["有序 / 并发投递调度器"] --> E
        E --> Q["保留历史的磁盘队列"]
        E --> J["PB 状态日志：完成记录与进度原子提交"]
    end
    API <-->|配置 CAS / 长轮询| MK["metakv"]
    API -.->|注册与摘除| NS["nameserver"]
    D -.->|发现消费者| NS
    D -->|littlerpc / headers 透传| C["业务消费者"]
    Q --> V[("MQ 数据卷")]
    J --> V
```

## 服务注册、发现与生命周期

MQ 是普通的 infra 服务，以 `mq` 为服务名接入现有 nameserver。生产者、Go 客户端、mqctl 和综合管理平台均通过服务发现调用 MQ 的发布及管理接口；MQ 向消费者投递时也通过服务发现查找目标业务服务。这两个方向都必须实现。

### 启动与注册

1. `service-gen` 为 mq 生成服务骨架，并在 services.json 中登记全局唯一的 RPC 端口。服务入口使用 `rpc.Main("mq", ...)` 设置日志与直接调用方身份，并复用 `rpc.Serve(ctx, "mq", ...)` 接入标准监听、注册和下线流程。
2. MQ 启动时连接 metakv 读取配置，恢复消息引擎、消费进度和未完成操作，初始化投递器。恢复和必要配置加载完成后才开放业务处理并进入注册流程，不能仅因 TCP 已监听就将尚不可用的节点视为就绪。
3. 注册调用 nameserver.Register，携带 `service=mq`、唯一的 node_id 和其他服务可达的 RPC address。复用 AIRIM_NODE_ID、AIRIM_ADVERTISE_HOST 和 nameserver 引导地址配置，不能将容器内 loopback 或监听通配地址作为对外公布地址。
4. 注册失败时退避重试，节点保持未注册、未就绪状态，恢复后重新注册。Compose 等待 metakv、nameserver 健康后启动 mq；MQ 就绪不依赖消费者已经在线，避免启动依赖成环。

MQ 使用 rpc.ServeWithLifecycle 衔接注册成功回调和排空流程。恢复完成后启动监听，注册成功后标记就绪；Compose 通过 mqctl ready 查询真实就绪状态，而不只检查 TCP 监听。

### 客户端发现和投递发现

生成的 MQ 客户端沿用 `NewClient("")` 约定，空地址时通过 nameserver.Discover(service="mq") 获取节点。显式地址用于调试或引导，正常部署不要求生产者和管理平台配置 MQ 固定地址。发布、查询和管理操作共用这条调用路径。

MQ 按订阅配置中的 target_service 查询 nameserver，再调用该服务的 target_method。配置只保存服务名和方法，不固化实例 IP。MQ 或消费者不存在可用节点时，返回明确的无可用节点错误或保留投递等待状态。发布者通过 outbox 重试同一 event_id；投递器重新发现目标，保留原消息、header、顺序及重试状态。

nameserver 负责节点可达地址发现，消息引擎负责分片和日志归属，投递协调负责有效处理者及归属代次。不能用 nameserver 返回的节点列表代替分片所有权，也不能把持有不同本地队列的独立实例直接随机负载均衡。首版可只注册单个 MQ 节点；多节点对外接受同一 topic 的请求前，必须完成共享的日志与消费状态、归属路由或转发机制。节点级管理通过 node_id 标识目标，服务端解析或路由，工具不依赖手工填写节点地址。

### 排空与下线

正常停机或 DrainNode 首先将节点标记为排空，拒绝新发布等新增工作，并从 nameserver 摘除节点；随后停止领取新投递，等待已接受的发布及在途消费达到可恢复状态，持久化进度，完成归属交接后关闭引擎和监听。现有客户端可能仍持有地址，因此排空状态必须在服务端生效，不能只靠 Unregister 阻止新工作。节点级排空不修改整个 topic 的暂停配置。

异常退出后不能假定一定执行了 Unregister。当前 nameserver 尚无自动租约过期清理，客户端必须处理发现到不可达节点的情况，并在重试前重新发现；失效注册清理和健康剔除作为服务发现层的后续能力明确对接。MQ 消息恢复依赖持久化与归属机制，不能依赖注册记录是否存在来判断消息已经完成或可以跳过。

## Topic 和订阅配置

Topic 决定分片及投递模式；订阅决定该 topic 投递到哪个服务和方法。一个 topic 可以有多个订阅，每个订阅拥有独立的消费进度，同一订阅的业务节点共同分担投递。首版订阅不能覆盖 topic 的顺序要求。

| 配置 | 字段与含义 |
| --- | --- |
| Topic | `name`、`partitions`、投递模式、分片在途上限和容量；实际字段见服务 PB，分片 key 由每个 Message 提供，历史保留策略后续补齐 |
| Subscription | `subscription_id`、`topic`、`target_service`、`target_method`、`timeout_ms`、重试退避、启用状态 |
| 配置状态 | `desired_version`、各节点 `applied_version`、应用状态和失败原因 |

配置通过 MQ 管理 RPC 写入 metakv，工具和管理平台不直接修改底层 key。首版将 topic、订阅、配置审计和操作幂等记录保存在同一个 `/airim/mq/catalog` key，使用单 key CAS 和长轮询，避免依赖前缀 watch 或跨 key 事务。以后若按资源拆成多个 key，需要设计配置目录及可恢复协调流程。名称规范化并拒绝路径分隔符注入。

更新和删除携带 `expected_version`，由 MQ 按 metakv 的下一版本规则执行条件写，冲突返回当前版本。配置持久化成功表示期望配置已保存，响应与查询分别给出应用进度，不能把保存成功等同于所有投递节点已应用。重启重新读取配置；watch 历史截断后重新读取快照。

### 可配置的投递模式

| 模式 | 并发和失败行为 | 示例 |
| --- | --- | --- |
| `ordered` | 每个订阅每个分片最多一个有效在途消息；A 成功并保存进度后才处理 B。A 未成功时该分片后续消息全部等待 | MQTT 设备上线与下线 |
| `concurrent` | 每个订阅每个分片允许多个在途消息；失败消息独立等待重试，其他消息继续执行 | 独立图片审核任务 |

`max_inflight_per_partition` 是同一订阅同一分片在所有投递节点间共享的上限。`ordered` 固定为 1，`concurrent` 必须为正数。按 key 分片只能固定归属，本身不提供串行处理保证。

```json
{
  "name": "airim.mqtt.device.presence.v1",
  "partitions": 16,
  "partition_key": "device_id",
  "delivery": {"mode": "ordered", "max_inflight_per_partition": 1}
}
```

```json
{
  "name": "airim.image.review.v1",
  "partitions": 16,
  "partition_key": "image_id",
  "delivery": {"mode": "concurrent", "max_inflight_per_partition": 8}
}
```

并发模式需要持久化每条消息的完成和待重试状态，连续完成的位置才能推进游标。B、C 先完成不能覆盖尚未完成的 A；重启后只恢复未完成工作，已完成消息仍由业务幂等兜底。该状态机制必须在选定引擎上验证，普通分区游标不足以直接实现。

模式、分片数量和分片规则首版创建后不可直接修改。后续需要变更时设计停发、排空和迁移流程。并发上限可动态调整，降低时等待在途数量自然下降。修改目标服务或方法前暂停并排空受影响的投递；未完成消息不得在重试中无声切换处理接口。

## 发布和 RPC 投递

业务数据与 outbox 同事务提交，再调用 `Publish`。消息统一使用下文的 `Message`，包含事件标识、topic、分片 key、类型和版本、PB payload，以及可持久化的 RPC 上下文。发布重试沿用 event_id；去重范围和保留期须明确，业务端仍承担幂等处理。成功响应包含消息位置，表示达到约定的持久化接收条件，不表示目标业务已经处理成功。批量发布逐条报告结果，不能让调用方误认为全批原子提交。

建议目标 RPC 采用统一的 PB 投递请求 `DeliveryRequest`，包含 `Message`、`subscription_id`、partition、offset、attempt 和投递归属代次；业务自行解码对应事件的 PB payload。原始消息内容与每个订阅、每次尝试的投递状态分开保存。方法路径来自经过校验的订阅配置，节点地址通过 nameserver 解析。业务返回明确成功才确认消息；异步启动任务后立即返回意味着业务已经自行承担后续可靠性。

投递从 Message 的 RPC 上下文恢复调用及日志关联信息，具体传播规则见下节。日志记录 topic、订阅、分片、位置、event_id、尝试次数、耗时和结果；payload 查询及 req/rsp 日志遵循权限、脱敏和大小限制。

响应丢失可能造成重复投递，业务去重记录和业务修改需要同事务提交。分片接管须携带归属代次并阻止旧投递者继续推进；对会改变顺序状态的业务，接收端也需要校验代次或连续业务序号，处理超时后旧调用仍在执行的情况。只有发送端串行不足以保证故障下的业务执行顺序。

业务确认、重试状态及消费进度必须持久化。系统错误 `-1` 和不可重试的业务错误记录为需人工处理；临时故障按策略退避。`ordered` 在任一未成功结果上保留分片阻塞；`concurrent` 保留该消息的未完成状态并允许其他消息继续。达到自动重试阈值只停止自动尝试并告警，不能自动当成成功或删除消息。

## 通用 Message 与 RPC 上下文

`Message` 是所有 topic 共用的 PB envelope，定义在 `pb/infra/mq/`，业务事件 PB 编码后存入 payload。消息中的 RPC header 使用通用的 `repeated HeaderKeyValue` 保存，从 littlerpc context 遍历提取，投递时遍历恢复。新增普通 header 无须修改 Message 的 PB、存储结构、逐字段映射或 MQ 投递代码，也不需要为新增 key 更新白名单。各业务事件无需重复定义公共头。

结构已定义在 `pb/infra/mq/api.proto`，并生成 Go 客户端；以下摘录公共消息部分。

```proto
message HeaderKeyValue {
  string key = 1;
  string value = 2;
}

message Message {
  string event_id = 1;
  string topic = 2;
  string partition_key = 3;
  string event_type = 4;
  uint32 schema_version = 5;
  bytes payload = 6;
  int64 created_at_ms = 7;
  repeated HeaderKeyValue headers = 8;
}
```

`headers` 保存发布调用的 header 快照，包含当前和以后增加的普通 header。littlerpc 当前版本的 Context.Header 是 SliceMap[string, string]，支持 Header.Range(func(key, value string) bool) 和 Header.Store(key, value)。在接收处理阶段遍历复制成独立的键值列表，不能把非线程安全的 context 或其 Header 容器直接交给后台任务。列表遵循原容器单 key 单 value 的语义，拒绝重复 key，列表顺序不具有业务含义。

整个 Message 和 header 快照随消息一起持久化，在进程重启、分片迁移、延迟投递和重试后继续可用。无需另设 RPCHeaders 固定字段或 metadata 字段。Go 的 context.Context、连接、任意 context value 及取消状态不参与序列化；仅本次调用有效的传输控制 header 按下文规则处理。

### 从发布调用恢复消费调用

1. 业务创建 outbox 时，在保存事件的同一事务中保存当时的可传播上下文。后台发布器从 outbox 恢复该快照，再通过 littlerpc 调用 MQ.Publish；不能换用没有原始公共头的后台 context，导致链路在发布之前断开。
2. MQ 的 RPC 接收层按现有规则生成本次 Publish 的 call_id。MQ 首次接受消息时，从处理 Publish 的 littlerpc context 遍历全部 header，复制到内部 Message.headers。消息体提供的 header 不能覆盖实际收到的上下文；outbox 保存的快照先在发布器中恢复到本次发布调用。这样既保存当前的发布者身份与调用 ID，也自动保留未来扩展的普通 header。
3. 投递器以自身的任务生命周期 context 为基底，将 Message.headers 逐项恢复到新建的 littlerpc context，再按本次调用规则更新控制字段，调用订阅指定的业务 RPC。日志关联字段从恢复后的 header 读取并绑定。当前 airim 的 rpc.WithHeaders/writeHeaders 只处理四个字段，实现时需要补充通用的 header 快照、恢复及发送路径，不能只恢复到该固定结构中导致其他 header 丢失。通用逻辑放在 RPC 基础包，转换为 MQ PB 键值列表放在 MQ 层。
4. 发送时沿用 req_id 和快照中的 call_id，现有客户端将 from_service 设置为当前直接调用者 mq。消费者接收时设置 call_from_id 为这个快照 call_id，并生成本次消费调用的新 call_id。消费者继续调用下游时传递收到的 ctx，沿用正常 RPC 传播规则。

普通 header 默认原样恢复；RPC 基础层统一处理具有调用语义的保留 key，MQ 不自行维护一套字段映射。req_id 保持不变，from_service 在发送时设置为 mq；消费者接收时将传入 call_id 设为 call_from_id，再生成新的非零随机 uint64 call_id。当前约定是在接收端生成 call_id，投递端不能额外生成一遍。原发布者身份仍保存在 Message 的不可变快照中。

例如原业务、MQ.Publish 和第一次消费调用分别获得 101、201、301，公共头关系如下。

| 处理位置 | req_id | from_service | call_from_id | call_id |
| --- | --- | --- | --- | --- |
| 发布业务正在处理的请求 | req-1 | 上游调用服务 | 上游 call_id，初始为 0 | 101 |
| MQ 接收 Publish，保存的上下文快照 | req-1 | 发布业务服务 | 101 | 201 |
| 消费者第一次收到投递 | req-1 | mq | 201 | 301 |
| 消费者收到同一消息的重试 | req-1 | mq | 201 | 302 |

一个消息的多个订阅和重试均从不可变的 201 快照恢复，形成同一发布调用下的不同消费分支；不能用上次失败消费者的 call_id 覆盖快照。日志通过 req_id 关联整条业务链，通过 call_from_id/call_id 还原调用关系，再通过 event_id、subscription_id 和 attempt 区分消息与投递尝试。

去重命中已有消息时保留首次接受的上下文和内容，不能因为 Publish 响应丢失后的重试换成新快照；同 event_id 不同业务内容返回冲突。主动历史重放仍保留原始 Message 和链路快照，发起重放的管理请求通过 operation_id 及单独的操作调用关联字段记录，不能覆盖事件的原始 req_id。

### 生命周期与大小边界

发布请求的 deadline 和取消信号只约束本次发布。消息达到持久化接收条件后，即使发布请求结束、超时或调用方断开，已接受消息仍按配置投递。消费尝试使用投递器自己的生命周期及本次 timeout_ms，不恢复发布时的绝对 deadline 或取消状态。业务消息有效期如有需要，应通过独立的消息语义定义，不能使用 RPC 超时隐式丢弃消息。

没有上游 RPC 的自主事件由入口建立 req_id，并以 call_id=0 发起 Publish，MQ 接收时正常生成首个调用 ID。header 的 value 沿用 littlerpc 的 string 表示，调用 ID 按既有规则以十进制字符串解析和写回。限制 header 条数、单项和总字节数，并遵守日志脱敏和正文访问权限。

例如 airim-deadline 属于本次调用的传输控制字段，不能沿用发布时的旧值；通用恢复后由 RPC 基础层清除或覆盖为本次调用的有效 deadline。未来新增普通 header 自动透传；只有引入新的调用控制语义时，才需要在 RPC 基础层补充其规则，不修改 Message PB 或 MQ 的通用存储与恢复逻辑。

## 管理与运维 RPC

以下是拟定的服务方法，最终请求响应通过 MQ 服务 PB 定义。CLI 和综合管理平台调用这些接口，不分别实现投递状态修改逻辑。

| 分类 | 方法 | 语义 |
| --- | --- | --- |
| 发布 | `Publish`、`PublishBatch` | 持久化接收，返回消息位置与逐条结果 |
| Topic 管理 | `CreateTopic`、`GetTopic`、`ListTopics`、`UpdateTopic`、`DeleteTopic` | 配置、模式、并发、容量和保留策略；修改带版本校验 |
| 订阅管理 | `CreateSubscription`、`GetSubscription`、`ListSubscriptions`、`UpdateSubscription`、`DeleteSubscription` | 维护目标服务和 RPC 方法、超时与重试策略，展示配置应用状态 |
| Topic 状态 | `GetTopicStats`、`ListPartitions` | 消息范围、占用容量、写入及处理速率、各订阅积压、最老未完成消息年龄 |
| 投递状态 | `GetSubscriptionStats`、`ListDeliveries`、`GetDelivery` | 连续完成位置、完成但未连续的数量、在途及重试数量、阻塞位置、最近错误与下次重试时间 |
| 消息检查 | `GetMessage`、`ListMessages` | 按 topic 和分片位置有界读取，查看 envelope 与经过授权、脱敏、截断的 payload，不改变消费进度 |
| 运行控制 | `PausePublish`、`ResumePublish` | 对 topic 暂停或恢复新发布；暂停后发布返回明确的业务错误，已接收消息保留 |
| 运行控制 | `PauseDelivery`、`ResumeDelivery` | 对指定订阅的全部或部分分片暂停或恢复；不影响其他订阅 |
| 故障恢复 | `RetryDelivery` | 对失败或等待重试的消息提前重试；有序模式只允许当前未完成的头部消息 |
| 历史重放 | `CreateReplay` | 以独立重放订阅和明确的分片位置范围重放，保持原订阅游标与原 event_id |
| 运维任务 | `GetOperation`、`ListOperations` | 查询排空、删除和重放等操作的状态、范围、进度与错误 |
| 节点运维 | `ListNodes`、`GetNodeStatus`、`DrainNode` | 查看健康、磁盘、分片归属及投递负载；停止节点接收新工作并等待在途处理及安全交接 |
| 审计查询 | `ListAdminOperations` | 查询配置和运维操作记录、操作者、原因及结果 |

状态按 `(topic, subscription_id, partition)` 展示。并发模式不能仅用日志尾位置减去连续游标作为精确的未完成消息数；统计应计入分别保存的完成状态。缺少数据时返回未知或估算标志。跨节点汇总返回采集时间、不可达节点和是否完整，避免将旧数据或部分数据展示为实时全量结果。

列表支持分页、有界 page_size 和过滤条件；消息范围查询限制条数及总字节数。消费状态、消息正文和运维操作记录采用各自稳定的查询标识，不能通过查询接口推进游标。

### 暂停、恢复与重试

暂停配置持久化后阻止受影响范围的新投递；已有 RPC 可能继续执行。响应提供 `PAUSING` 和 `PAUSED` 等运行状态，只有所有有效投递者应用暂停、在途调用完成且进度持久化后才报告已暂停。调用取消不代表目标业务已停止执行，超时未排空时持续显示未完成状态。

恢复从未完成位置继续，不重置进度。重试保留 event_id；同一消息已有有效在途调用时返回状态冲突。修改重试策略不清除原有失败记录。有序模式不能通过重试 B、清除错误或达到超时来绕过 A。

### 重放、删除与保留

重放必须提供范围、目标订阅及配置快照，返回可查询的 operation_id。沿用 event_id 时，已经处理过该事件的业务可能通过幂等记录返回成功；需要重新计算业务结果时，应使用业务明确提供的重建接口，不能伪造新的事件 ID 绕过去重。普通重放目标受服务调用授权约束。

首版不提供 `SkipMessage`、强制推进游标或直接清空队列接口。删除 topic 必须先暂停发布和投递、完成排空，并确认不存在有效订阅；删除订阅也必须确认不存在未完成投递。条件不满足返回冲突及阻塞详情。停用订阅不等于删除其积压。

保留策略不能静默清除仍需投递的消息。容量接近上限时告警，达到上限时拒绝新发布并保留已有工作；底层引擎如果发生历史截断或丢失，受影响订阅进入 `HISTORY_LOST` 并停止推进，返回缺失范围，等待显式恢复，不自动跳到最新位置。不能开启会合并掉上下线事件的按 key 日志压缩。

## 操作一致性、权限与审计

管理写请求携带 `operation_id`、操作原因及期望配置版本。operation_id 是幂等标识，同 ID 同参数重试返回同一操作，不同参数返回冲突。操作记录和执行步骤持久化，进程重启后可恢复协调；不假定消息引擎与 metakv 之间存在跨系统事务。耗时操作返回已受理及 operation_id，CLI 和平台轮询查询完成状态。

MQ 所有 RPC 统一使用 infra 公共 RPC perm 插件，根据 `from_service` 拒绝 gateway 的请求，涵盖发布、查询、管理、重放、节点运维及就绪探针。服务入口默认加入 gateway 拒绝规则，并合并 `AIRIM_RPC_DENY_FROM_SERVICE` 配置的其他调用方。内部业务服务、CLI 和综合管理平台后端通过普通 RPC 客户端以各自服务身份调用 MQ。

审计记录操作者、服务身份、operation_id、操作原因、目标范围、配置前后版本、时间及执行结果，关联 req_id 和本次调用字段。配置快照与消息正文按权限脱敏。已受理操作必须可以查到；状态查询与审计区分“已受理”“正在执行”“成功”“失败”，未完成操作不能记录为成功。

MQ 错误码在自己的 PB enum 中定义，遵循仓库约定。至少区分配置版本冲突、资源不存在、配置非法、资源忙、发布已暂停、容量不足、顺序约束冲突、历史缺失和权限不足；工具和平台根据类型化错误展示可采取的操作。

## 运维接入与验收

`mqctl` 提供 topic、subscription、stats、message、pause、resume、retry、replay、operation 和 node 等命令，复用 Go 客户端。综合管理平台提供对应配置页、积压与阻塞视图、消息检查、操作进度和审计记录。两者遵守服务端相同的版本校验、授权与顺序约束。

- MQ 完成恢复、监听并注册后可通过 Discover("mq") 找到；生产者、mqctl 和管理平台无 MQ 固定地址时可以调用发布和管理接口。
- nameserver 不可用时注册重试且就绪状态不误报；消费者后启动、正常下线或换地址时，MQ 重新发现并保持原消息的顺序及重试状态。
- MQ 排空先生效再摘除注册，在途工作安全完成或保留恢复状态；重启重新注册并恢复未完成消息，异常退出遗留的注册不造成消息被错误确认。
- topic 和订阅的增删改查、并发更新冲突、重复 operation_id 和进程重启恢复行为一致。
- metakv 配置保存成功但节点应用失败时可查询到差异；断线和 watch 历史截断后重新同步配置。
- MQTT 上下线 topic 使用 ordered，A 失败时 B 等待，重启、超时及接管后仍遵守业务顺序。
- 图片审核 topic 使用 concurrent，可以观测到有界并发；A 失败时 B、C 继续，重启不遗失 A。
- 发布业务、outbox 发布器、MQ、消费者及消费者下游的日志保持原 req_id，call_from_id/call_id 可还原跨队列调用；发布请求结束后仍能正常投递。
- 多订阅、重试、重启和重放保持不可变的消息上下文，每次消费调用生成新的 call_id；重复发布不覆盖首次快照，header 越界或重复 key 被拒绝。
- 新增一个普通 header，不修改 Message PB 或 MQ 逐字段代码，经 outbox、消息持久化、重启和消费调用后值仍一致；from_service、call_from_id、call_id 和本次 deadline 继续符合 RPC 规则。
- 暂停覆盖全部有效投递者，在途调用结束前显示排空进度；恢复及手动重试不改变 event_id 或越过未完成事件。
- 重放范围和进度可查询，原订阅进度保持；权限不足或顺序冲突的操作明确失败。
- 删除有积压资源、清除未消费历史或绕过有序头部的操作被拒绝；历史已经缺失时停在缺口并报告。
- 同一套客户端驱动 CLI 和平台所需操作；消息正文访问受控，运维操作可追溯，部分节点不可达时统计显示不完整。
- Compose 停机、重启、磁盘满和目标业务不可达时，已接收消息及已完成进度符合选定的持久化策略。
