# airim 日志基础设施设计

本文约定 airim 的日志格式、Go 侧接入、采集与存储方案。版本号、镜像标签和配置片段以 2026-12-07 为准；部署部分实施时以 `vector validate`、`docker compose config` 和实际冒烟结果为准。

## 当前实现状态

仓库已实现结构化 JSON 日志、RPC 访问日志及报文脱敏、gateway 请求关联。Vector 和 VictoriaLogs 随 [Swarm stack](deploy/stack.yaml) 部署。综合管理平台后端可使用 [infra/logquery](logquery/client.go) 按请求和父调用查询。

## 结论先行

- **统一格式**：所有服务向 stdout 输出单行 JSON（JSON Lines），字段约定见[日志格式](#3-日志格式)。应用不写日志文件、不直接连接日志后端。
- **采集**：`infra/deploy` 新增 Vector，通过 Docker API 订阅容器 stdout/stderr，解析应用 JSON 后写入 VictoriaLogs 的 `/insert/jsonline`。
- **存储与查询**：新增单节点 VictoriaLogs 容器，数据落命名卷；Web UI / HTTP API 用于排障，后续再接 Grafana 看板与 vmalert 告警。
- **调用关联**：复用已有的 RPC 公共头（`from_service`、`call_id`、`call_from_id`、`req_id`），日志中平铺输出；入口服务（gateway）生成 `req_id`，一次用户请求的整条调用链可按 `req_id` 查出。
- **不改变现有运维方式**：`docker compose logs` 仍可用（json-file driver + 轮转上限），本地 `go run` 不依赖日志后端；日志不是审计数据，首版允许在采集/存储故障窗口丢失。

## 1. 目标与边界

### 1.1 目标

1. 所有基础设施服务和后续业务服务使用同一套结构化 JSON 日志字段，不再出现标准库 `log` 文本、littlerpc 内部 bilog 文本混写 stdout 的情况。
2. 在 Swarm 部署中提供集中式日志存储和查询。本地 Compose 可以启用同一套采集配置。
3. 能按服务、级别、时间、调用链路字段过滤、聚合和 live tail，支持排障和基础趋势分析。
4. Vector 使用各节点自己的缓冲卷，VictoriaLogs 保存集中历史，默认保留期和磁盘阈值可配置。

### 1.2 首版不做

- 告警规则（vmalert）、Grafana 看板属于后续阶段。
- 多租户、集群版 VictoriaLogs、冷热分层、S3 归档。
- OpenTelemetry trace/span 全链路追踪（先用 RPC 公共头做最小关联）。
- 审计级日志（不可篡改、精确一次投递）与合规导出。
- 日志内容采样、脱敏审计流程之外的复杂治理。

## 2. 链路边界

gateway 接收 HTTP 请求时创建根调用，响应通过 `X-Request-ID` 返回查询所需的请求 ID。每个接收 RPC 的服务各自创建本跳调用 ID。查询按 `req_id` 归集日志，再用 `call_from_id` 指向父调用的 `call_id`，不依赖日志到达顺序。MQ 等异步调用沿用已经保存的请求上下文。

## 3. 日志格式

### 3.1 输出约定

每条日志是 stdout 上的**一行 UTF-8 JSON**，以 `\n` 结尾；不输出多行日志、ANSI 颜色或 BOM。

- 时间统一 UTC、RFC3339Nano，例如 `2026-12-07T01:55:09.3529751Z`。
- `level` 只用小写枚举：`debug`、`info`、`warn`、`error`。
- `msg` 是稳定、低基数的事件名或短句（例如 `rpc`、`http`、`register node`），不要把动态数据拼进 `msg`，动态信息放独立字段。
- 堆栈、SQL、URL 等可能多行的内容作为 JSON 字符串转义，禁止让原始换行出现在行尾之外。
- 单条日志建议小于 16 KiB（Docker 单条日志的常见分片阈值）；`msg`/`stack` 的超长内容由业务接入时负责截断。RPC 的 req/rsp 快照按 4.2 的字节上限截断。
- 不大于 64 位的调用 ID（`call_id`、`call_from_id`）用**十进制字符串**输出，不用 JSON number。原因：采集链路（Vector/VRL）与部分消费者把 JSON 数字当 float64/i64，`uint64` 随机值会丢精度。
- 业务日志默认不记录请求/响应体、密码、token、Cookie、Authorization 等敏感内容；RPC 访问日志按 [4.2](#42-与-rpc-公共头的衔接) 在字节上限内记录 req/rsp 快照，并把命中脱敏名单的 JSON 字段替换为 `[REDACTED]`。

### 3.2 字段约定（v1）

字段命名使用 snake_case、单层平铺；`_` 前缀保留给 VictoriaLogs 内置字段（`_msg`、`_time`、`_stream` 等），应用不使用。

| 字段 | 类型 | 必选 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `time` | string | 是 | UTC RFC3339Nano 时间 | `2026-12-07T01:55:09.3529751Z` |
| `level` | string | 是 | `debug`/`info`/`warn`/`error` | `info` |
| `msg` | string | 是 | 稳定事件名/短句 | `rpc` |
| `service` | string | 是 | `services.json` 中的服务名 | `gateway` |
| `env` | string | 是 | 部署环境，来自 `AIRIM_ENV` | `dev` |
| `instance` | string | 是 | 节点标识（`AIRIM_NODE_ID` 或 hostname） | `gateway` |
| `module` | string | 否 | 子系统/文件级分类 | `rpc`、`storage.upload` |
| `from_service` | string | 否 | 调用方服务名（RPC 公共头） | `gateway` |
| `call_id` | string(数字) | 否 | 当前调用 ID（RPC 公共头） | `"14325678901234567890"` |
| `call_from_id` | string(数字) | 否 | 父调用 ID（RPC 公共头） | `"0"` |
| `req_id` | string | 否 | 请求标识，入口服务生成并透传 | `7f3c9a2e5b1d4c60` |
| `rpc_method` | string | 否 | RPC 方法名 | `storage.ApplyUpload` |
| `req` | string | 否 | RPC 请求的 JSON 快照（受字节上限约束） | `{"size":5,...}` |
| `rsp` | string | 否 | RPC 响应的 JSON 快照（受字节上限约束） | `{"upload_url":"..."}` |
| `req_bytes` | number | 否 | 快照截断前的字节数 | `128` |
| `rsp_bytes` | number | 否 | 响应快照截断前的字节数 | `256` |
| `req_truncated` | boolean | 否 | 请求快照被截断 | `true` |
| `rsp_truncated` | boolean | 否 | 响应快照被截断 | `true` |
| `status` | string | 否 | RPC 结果 `ok`/`error` | `ok` |
| `start_time` | string | 否 | HTTP 或 RPC 调用开始时间，UTC RFC3339Nano | `2026-12-07T01:55:09.3404751Z` |
| `error_source` | string | 否 | 状态所属服务 | `permission` |
| `error_code` | number | 否 | 非零公共或业务错误码 | `10006` |
| `duration_ms` | number | 否 | 耗时（毫秒，允许小数） | `12.5` |
| `http_method` | string | 否 | HTTP 方法（gateway 访问日志） | `POST` |
| `http_path` | string | 否 | HTTP 路由模板或路径 | `/api/storage/ApplyUpload` |
| `http_status` | number | 否 | HTTP 状态码 | `200` |
| `remote_addr` | string | 否 | 调用方地址（含端口） | `10.0.0.8:54321` |
| `downstream_service` | string | 否 | gateway 选中的下游服务 | `storage` |
| `error` | string | 否 | 错误字符串（`err.Error()`） | `no service node available` |
| `stack` | string | 否 | panic 或错误栈（多行转义） | `goroutine 1 [running]:...` |
| `unparsed` | boolean | 否 | 采集器兜底标记：stdout 行不是合法 JSON | `true` |
| `container` | string | 否 | 采集器补充：容器名 | `airim-gateway-1` |
| `output_stream` | string | 否 | 采集器补充：`stdout`/`stderr` | `stdout` |
| `host` | string | 否 | 采集器补充：Docker 主机名 | `devbox` |

状态约定：

- `error` 字段只在 `level=error`（或需要携带失败原因的 `warn`）时出现；错误对象展开为 `error`，不要额外输出整个错误结构。
- RPC 访问日志统一 `module=rpc`、`msg=rpc`；gateway 访问日志统一 `module=http`、`msg=http`。
- 业务字段（例如 `user_id`、`message_id`）后续按服务追加，但遵守同一命名和脱敏规则；高基数字段不得进入 log stream（见 [3.5](#35-与-victorialogs-的映射)）。

### 3.3 示例

RPC 访问日志（服务端）：

```json
{"time":"2026-12-07T01:55:09.3529751Z","level":"info","msg":"rpc","service":"storage","env":"dev","instance":"storage:5538","module":"rpc","from_service":"gateway","call_from_id":"0","call_id":"14325678901234567890","req_id":"7f3c9a2e5b1d4c60","rpc_method":"storage.ApplyUpload","duration_ms":12.5,"status":"ok","req":"{\"size\":5,\"media_type\":\"text/plain\"}","req_bytes":38,"rsp":"{\"upload_url\":\"...\"}","rsp_bytes":41}
```

错误日志：

```json
{"time":"2026-12-07T01:55:10.001Z","level":"error","msg":"register node","service":"database","env":"dev","error":"metakv unavailable","stack":"main.registerNode\n\tinfra/rpc/server.go:158"}
```

gateway 访问日志：

```json
{"time":"2026-12-07T01:55:10.250Z","level":"info","msg":"http","service":"gateway","env":"dev","module":"http","req_id":"7f3c9a2e5b1d4c60","http_method":"POST","http_path":"/api/storage/ApplyUpload","http_status":200,"downstream_service":"storage","duration_ms":15.2}
```

### 3.4 VictoriaLogs 侧的存储形态

VictoriaLogs 的 JSON 摄入会把嵌套对象扁平化为点号字段，并把数字、布尔、数组转成字符串。查询结果大致如下：

```json
{"_msg":"rpc","_stream":"{env=\"dev\",service=\"storage\"}","_time":"2026-12-07T01:55:09.3529751Z","call_from_id":"0","call_id":"14325678901234567890","duration_ms":"12.5","env":"dev","from_service":"gateway","level":"info","req_id":"7f3c9a2e5b1d4c60","rpc_method":"storage.ApplyUpload","service":"storage"}
```

因此：

- 应用侧保持字段类型，但不要假设入库后还能保留 JSON 类型；数值过滤/聚合（`duration_ms:>500`、`avg(duration_ms)`）由 LogsQL 自动解析。
- 不要用嵌套对象表达结构化信息；如确需保留，采集侧会扁平化，查询时使用点号路径。
- 单行上限：VictoriaLogs `-insert.maxLineSizeBytes` 默认 262144 字节（硬上限 2 MB），`-insert.maxFieldsPerLine` 默认 1000。本方案的字段数量和行长都远低于该限制。

### 3.5 与 VictoriaLogs 的映射

采集器写入 `/insert/jsonline` 时带上以下参数，应用日志不需要直接出现 `_msg`/`_time`：

| 摄入参数 | 取值 | 作用 |
| --- | --- | --- |
| `_time_field` | `time` | 使用应用产生日志的时间（采集侧缺失时回退 Docker 时间/当前时间） |
| `_msg_field` | `msg` | 映射为 VictoriaLogs 的 `_msg` |
| `_stream_fields` | `service,env` | 按服务+环境划分 log stream，便于压缩和过滤 |

stream 字段必须低基数、在实例生命周期内基本不变。`service`、`env` 满足；**不要把 `call_id`、`req_id`、`user_id`、IP 等加入 stream**，否则会造成 high cardinality（VictoriaLogs 文档明确可能导致性能、内存和磁盘问题）。

## 4. Go 侧接入

### 4.1 `infra/logging` 包

`infra/logging` 对外提供 `log/slog` 风格的 API，记录的 JSON 编码使用项目统一的 `jjs-go`：

```go
package logging

// RequestInfo 对应 RPC 公共头，写入日志时平铺为 from_service/call_id 等字段。
type RequestInfo struct {
    FromService string
    CallFromID  uint64
    CallID      uint64
    ReqID       string
}

// Configure 安装进程默认 logger，写 stdout。由 rpc.Main 调用一次。
func Configure(service, level string) error

// New 构造写往 w 的 logger（测试和嵌入场景使用）。
func New(w io.Writer, level slog.Level) *slog.Logger

// WithRequest 把 RPC 公共头写入上下文，供 Handler 在写日志时自动附加字段。
// littlerpc 的上下文通过 SetValue(any, any) 接收；标准 context 走 WithValue。
func WithRequest(ctx context.Context, info RequestInfo) context.Context

// NewLittlerpcLogger 返回 littlerpc logger.LLogger 适配器。
func NewLittlerpcLogger() LittlerpcLogger

// IsSensitiveKey 判断字段名是否属于凭证类，Handler 与 RPC 快照脱敏共用。
func IsSensitiveKey(key string) bool
```

行为约定：

- 实现 `slog.Handler`：固定写 `os.Stdout`，一条记录一行 JSON；编码交给 `jjs-go`，避免为日志再引入一套 JSON 实现。编码前统一处理：
  - `time` → UTC RFC3339Nano 字符串；
  - `level` → 小写字符串；
  - 命中脱敏名单的 key → `[REDACTED]`（见 4.5）。
- Handler 固定附加 `service`、`env`（`AIRIM_ENV`，默认 `dev`）、`instance`（`AIRIM_NODE_ID` 或 hostname）；在 `Handle` 中从上下文读取 `RequestInfo`，追加 `from_service`、`call_id`、`call_from_id`、`req_id`。
- 级别来自 `AIRIM_LOG_LEVEL`（`debug|info|warn|error`，默认 `info`）；生产默认 info，debug 只用于临时排障。
- 应用代码统一使用带 Context 的接口：`logger.InfoContext(ctx, "rpc", "rpc_method", method, ...)`；没有请求上下文的启动/停机日志用 `logger.Info(...)`。
- 日志是本地副作用，不进入 RPC/HTTP 契约；编码用 `jjs-go` 与项目约定一致，若未来需要更换编码实现，只影响 Handler，字段与调用方式不变。

初始化位置：`rpc.Main(service, run)` 中根据服务名初始化一次，`http` 服务（gateway、storage 上传通道）和 metrics/调试输出同理由该 logger 负责，不直接写 stdout。

### 4.2 与 RPC 公共头的衔接

现有实现已经完成公共头语义（见 [RPC 公共头](README.md#rpc-公共头)）：服务端收到请求时生成新的 `call_id`、把传入的 `call_id` 作为 `call_from_id`；继续向下游调用时携带收到的上下文即可形成调用链。

日志侧只需要：

1. `rpc.readHeaders` 在设置 `Headers` 的同时调用 `logging.WithRequest(wire, ...)`，把同一组值写入 littlerpc 上下文。
2. `rpc.writeHeaders` 保持从上下文读取 `Headers`，同时 `logging` 包直接从同一上下文读取 `RequestInfo`，两边共用一份状态，避免日志与 RPC 头不一致。
3. RPC 访问日志通过 littlerpc 的 `Call4S` 和 `AfterCall4S` 钩子实现。进入方法时记录开始时间和请求快照，方法返回后输出一条 `msg=rpc` 日志，包含方法、调用关系、`start_time`、`duration_ms`、`status` 和允许记录的快照。RPC 指标和访问日志共用错误判断。失败时按 error 级别记录，类型化错误保留 `error_source` 和 `error_code`。gateway 保留 HTTP 状态及响应内的业务错误码。
4. gateway 从合法的 `X-Request-ID` 取请求 ID，或生成新的随机 ID，并在响应中返回它。入口的 `call_from_id` 为 `0`。gateway 通过 `rpc.StartRootCall` 生成根 `call_id`，再把上下文传给服务发现和业务 RPC。
5. 未来的业务入口（桌面客户端接入层、WebSocket 网关等）遵循同样规则：入口生成/透传 `req_id` 并设置 `from_service`。

**关于 RPC 报文快照**：默认记录 req/rsp 快照，单条快照上限 4096 字节，可用 `AIRIM_RPC_LOG_REQ_MAX_BYTES`、`AIRIM_RPC_LOG_RSP_MAX_BYTES` 调整，设 0 关闭对应快照。快照使用 protobuf 的 JSON 表示（非 PB 参数用 `jjs-go`），截断在 UTF-8 边界并追加 `...(truncated)`，同时记录 `req_bytes`/`rsp_bytes` 与 `req_truncated`/`rsp_truncated`。序列化后会对 JSON 内命中脱敏名单的字段（如 `password`、`password_hash`、`token_hash`、`upload_url`、`apply_token`、`invitation_code`）替换为 `[REDACTED]`。RPC 负载仍可能包含其他敏感信息，生产环境如不需要排障可把上限设为 0。

邀请码管理 RPC（admin 的 Generate/List/DisableInvitationCode(s) 和 user 对应的 Admin 方法）不记录请求/响应快照，只保留调用链、耗时与状态，并记录 `payload_omitted=invitation_credentials`。注册请求中的 `invitation_code` 字段替换为 `[REDACTED]`。

`admin.ExecuteSQL` 跳过请求和响应快照，标记 `payload_omitted=sql`。SQL 字面量和任意查询结果可能含敏感信息。管理服务另行记录已提交变更的管理员 ID、库名与审计原因。

数据存储类服务的 RPC 负载就是应用数据本身，按字段名脱敏无法覆盖任意行列值，因此 Compose 默认对 `metakv` 设置 `AIRIM_RPC_LOG_REQ_MAX_BYTES=0`、`AIRIM_RPC_LOG_RSP_MAX_BYTES=0`，只保留方法、耗时、调用链等元数据；需要排查具体请求/响应时再临时开启。其他服务（user、storage 等）继续使用默认快照并做字段脱敏。

这样对一次请求可以有两种查法：

- 按 `req_id`：拿到入口全部日志，包括 gateway 和每个下游服务。
- 按 `call_id`/`call_from_id`：还原单跳父子调用关系（`call_from_id` 等于父调用的 `call_id`）。

### 4.3 清理现有的文本日志

- 启动时调用 littlerpc 的 `logger.SetOpenLogger(false)`，关闭其默认 bilog 文本输出（该 logger 固定写 stdout，不能配置成 JSON）。
- 通过 `server.WithLogger(...)` / `client.WithCustomLogger(...)` 传入 `infra/logging` 提供的适配器（实现 littlerpc `logger.LLogger` 的 `Info/Debug/Warn/Error/Panic`），把格式化后的字符串作为 `msg`、`module=littlerpc` 输出；请求上下文无法从该接口拿到，属于无字段的辅助日志。
- 删除 [infra/rpc/server.go](rpc/server.go) 中三处标准库 `log.Print*`，改为结构化错误日志。
- `rpc.Main` 增加 panic 捕获：记录 `error` + `stack` 后以非零码退出，避免 Go runtime 直接向 stderr 打印非 JSON 堆栈。
- 应用代码禁止直接使用标准库 `log`、`fmt.Print*` 写 stdout；测试中增加对明文输出的检查（见第 8 节验收）。

### 4.4 错误与 panic

- 错误只记录一次：底层返回错误时由能看到完整上下文的层记录（通常是最外层 handler 或 RPC 访问日志），避免每层重复堆叠。
- 业务错误（参数校验、未找到）使用 `warn` 或 `info`，系统错误使用 `error`；不在日志中输出用户输入原文。
- panic 通过 recover 记录 `error` + `stack`，进程按现有退出策略退出；容器重启后由 Docker 恢复。

### 4.5 脱敏

Handler 对 key 名称做大小写无关的匹配，命中则替换为 `[REDACTED]`：

| 类别 | key 示例 |
| --- | --- |
| 凭证 | `authorization`、`cookie`、`set-cookie`、`password`、`passwd`、`secret`、`token`、`apply_token`、`operator_token`、`api_key`、`private_key`、`invitation_code` |
| 后缀匹配 | `*_token`、`*_secret`、`*_password`、`*_key`（仅限凭证语境，实现时维护白名单） |
| 内容 | 请求/响应体、SQL 参数值、上传内容、用户消息正文一律不打印；需要时只记录长度/哈希/字段名 |

约定：

- 日志中允许出现 `user_id`、`message_id` 等 ID，但不允许出现手机号、邮箱、IP 之外的个人敏感信息（IP 如需隐藏，后续可在采集侧做替换）。
- 新增业务模块时在 PR 中检查日志字段；`infra/logging` 的脱敏测试覆盖上述 key。

## 5. 采集、存储与部署

### 5.1 架构

```text
应用任务（stdout JSON） → 所在节点的 Vector
                              │
                         Swarm overlay
                              ▼
                        VictoriaLogs + 持久卷
                              ▲
                  综合管理平台后端（HTTP 查询）
```

本地 `go run` / `go test`：日志直接打印到终端；不启动日志后端也能开发。`docker compose logs <service>` 仍然读取 Docker 本地日志，作为采集链路的旁路。

### 5.2 采集器选型

| 方案 | 优点 | 缺点 | 结论 |
| --- | --- | --- | --- |
| **Vector `docker_logs`**（推荐） | 官方支持 VictoriaLogs；自动发现容器、附加容器元数据；内置重试/磁盘缓冲；JSON 解析用 VRL | 需要挂载 Docker socket（root 等价权限）；增加一个容器 | 采用 |
| vlagent（VictoriaMetrics） | 官方组件、磁盘缓冲、复制到多集群；Kubernetes/文件采集成熟 | 不直接采集 Docker 容器 stdout；file collector 在 Docker Desktop 上拿不到容器日志文件 | 不用于本机 Compose；留作未来 Kubernetes/多机方案 |
| Docker syslog driver → VictoriaLogs syslog listener | 无额外容器 | Syslog 消息体里的 JSON 不会被自动解析成字段；改为 syslog 后 `docker logs` 不可用 | 不采用 |
| 应用直推 VictoriaLogs HTTP API | 无采集器 | 应用与日志后端耦合、需要自建缓冲和失败回退、失去 stdout 旁路 | 不采用 |
| Fluent Bit（CNCF，C 实现） | 轻量（镜像约 20–30 MB），边缘/容器场景常见；VictoriaLogs 有接入文档 | Docker Compose 下没有 Vector 那样的 Docker API 日志源：要么把 Docker 日志驱动改成 fluentd/forward，要么读宿主机日志文件；前者会让 `docker logs` 失效；JSON 字段处理依赖 parser/Lua，不如 VRL 直接 | 备选，资源敏感时用；首版不用 |
| Fluentd（CNCF，Ruby 实现） | 老牌采集/聚合器，插件生态最广，文件缓冲与重试成熟；VictoriaLogs 有接入文档 | Ruby 运行时，资源和延迟通常高于 Vector/Fluent Bit；插件式配置，解析和字段转换不如 VRL 直观；同样需要额外容器并改日志驱动或读日志文件 | 团队已有 Fluentd 积累时可选；首版不用 |

Fluentd 与 Fluent Bit 是同一生态下两个不同项目（Fluentd 是 Ruby 的重量级聚合器，Fluent Bit 是 C 写的轻量边缘采集器），插件与配置不通用；两者都能通过 HTTP/forward 等方式接入 VictoriaLogs（见[参考](#10-参考)）。

版本与镜像（提案时）：

- VictoriaLogs `v1.55.0`，镜像 `victoriametrics/victoria-logs:v1.55.0`。
- Vector `0.63.0`，镜像 `timberio/vector:0.63.0-alpine`。
- 两者都固定版本，不使用 `latest`；升级前阅读 changelog。Vector 自 0.57 起默认禁用配置文件中的环境变量插值，采集配置不要依赖 `${VAR}`。

### 5.3 启动日志链路

正式环境通过 [Swarm 部署说明](deploy/README.md) 启动。Vector 以全局模式在每个 Linux 节点读取本地 Docker 日志，VictoriaLogs 固定在数据节点。查询端口位于 stack 的内部网络。

本地联调可从仓库根目录执行以下命令。日志清单也可与 `compose.metrics.yaml` 一起使用。

```sh
docker compose -f infra/deploy/compose.yaml -f infra/deploy/compose.logs.yaml up -d --build --wait
```

使用 [日志 Compose 清单](deploy/compose.logs.yaml)。VictoriaLogs 的内部地址为 `http://victorialogs:9428`，宿主机端口只绑定回环地址。应用容器使用带轮转的 `json-file` 驱动，VictoriaLogs 和 Vector 的缓存分别保存在命名卷。

### 5.4 Vector 采集和字段映射

[Vector 配置](deploy/vector.yaml) 使用 Docker 容器标签开启采集，再校验 Swarm stack 或 Compose 项目，避免采集同一 Docker Engine 上其他部署的日志。Vector 解析应用 JSON，将 `time` 和 `msg` 映射为 VictoriaLogs 的 `_time` 和 `_msg`。`service,env` 是流字段，`req_id`、`call_id` 和 `call_from_id` 保留为普通字符串字段。非 JSON 行保留为 `unparsed` 日志。VictoriaLogs 短时不可用时，Vector 使用磁盘缓冲重试。

### 5.5 VictoriaLogs 配置

单节点版即可满足本阶段需求，关键 flag：

| Flag | 首版建议值 | 说明 |
| --- | --- | --- |
| `-storageDataPath` | `/victoria-logs-data` | 数据卷挂载点 |
| `-retentionPeriod` | `30d` | 默认 7d，显式设置；支持 `1d`~`100y` |
| `-retention.maxDiskUsagePercent` | `80` | 磁盘占用保护；与 `-retention.maxDiskSpaceUsageBytes` 互斥，二选一 |
| `-httpListenAddr` | `:9428` | 默认端口 |
| `-healthcheck` | 用作 Docker healthcheck | v1.54.0+ 提供，适合无 curl 的镜像 |
| `-httpAuth.username/password` | 首版不设 | 仅在内网/回环暴露；需要时再加，密码用 `file://` |
| `-loggerFormat` | `json` | 组件自身日志也 JSON 化 |

设计取舍：

- **保留期**：本地开发 7d 足够；提案默认 30d，按磁盘预算调整。VictoriaLogs 官方称日志压缩通常 10 倍以上，磁盘容量仍要预留 20% 以上空闲空间；进程内存/CPU 也建议留 50% 余量。
- **单节点**：无状态服务使用本地卷；暂不做复制和高可用。后续如需多机，可换 vlagent 复制到多个单节点或集群版。
- **安全**：参考 VictoriaLogs 文档，所有组件应在受信网络内，Internet 流量经 vmauth 授权；Basic Auth 必须走 HTTPS；`-httpAuth.password` 支持 `file://` 读取，避免出现在进程参数里。需要更强的租户/权限控制时上 vmauth（`/select/.*`、`/insert/.*` 分开授权）。
- **备份**：按天分区存储在 `partitions/YYYYMMDD`；可用 `/internal/partition/snapshot/create` + `rsync`/`rclone` 做备份，恢复用 detach/attach 流程；也可以直接停服备份数据卷（需记录镜像版本）。

### 5.6 可靠性与限制

- Vector 的 `docker_logs` 是 best effort：能在采集器运行期间持续转发，带磁盘缓冲应对 VictoriaLogs 短时不可用，但**不保证 exactly-once**；采集器重启、Docker 日志轮转或磁盘缓冲耗尽时可能重复或丢失日志。首版接受该语义，关键审计数据不应只依赖此链路。
- Docker json-file 轮转（`max-size`/`max-file`）限制本地保留量；`docker compose logs` 从轮转文件中读取，采集器则通过 Docker API 获取，两者互不影响。
- VictoriaLogs 有约 1 秒的内存缓冲才可见；冒烟测试可调用 `POST /internal/force_flush`，日常查询不必。
- 应用侧截断 + 采集侧兜底处理非 JSON 行；若应用意外输出多行文本，Vector 会逐行转发并标记 `unparsed=true`，排障时优先修复应用而不是依赖采集器修复。

### 5.7 部署参数

| 变量 | 默认值 | 用途 |
| --- | --- | --- |
| `AIRIM_LOGS_PORT` | `9428` | 本地 Compose 的宿主机回环端口 |
| `AIRIM_LOGS_RETENTION` | `30d` | 日志保留期 |
| `AIRIM_LOGS_MAX_DISK_PERCENT` | `80` | 文件系统使用率达到此值时回收较旧分区 |
| `AIRIM_ENV` | `dev` | 服务日志中的部署环境，用作流字段 |
| `AIRIM_LOG_LEVEL` | `info` | 服务环境中的日志级别 |
| `AIRIM_RPC_LOG_REQ_MAX_BYTES`、`AIRIM_RPC_LOG_RSP_MAX_BYTES` | `4096` | 服务环境中的请求及响应快照上限，0 表示关闭；数据和权限等服务按清单配置 |

## 6. 查询与排障

### 6.1 入口

| 方式 | 地址/命令 | 用途 |
| --- | --- | --- |
| Web UI | `http://127.0.0.1:9428/select/vmui/` | 交互式查询、表格/JSON/流视图 |
| HTTP API | `POST/GET http://127.0.0.1:9428/select/logsql/query` | 脚本、CI、curl |
| Live tail | `/select/logsql/tail` | 实时观察 |
| CLI | `vlogscli`（可选安装） | 交互式命令行 |

### 6.2 常用 LogsQL

| 场景 | 查询 |
| --- | --- |
| 某服务日志 | `{service="gateway"}` |
| 最近 15 分钟错误 | `{level="error"} _time:15m` |
| 某请求全链路（推荐） | `req_id:="7f3c9a2e5b1d4c60" \| sort by (_time)` |
| 某次调用的父子跳 | `call_id:="14325678901234567890" or call_from_id:="14325678901234567890"` |
| 慢 RPC 统计 | `_time:1h module:=rpc duration_ms:>500 \| stats by (rpc_method) count() hits, avg(duration_ms) avg_ms` |
| gateway 5xx | `{service="gateway"} http_status:>=500 \| stats by (http_path) count()` |
| 按服务统计日志量 | `_time:1h \| stats by (service, level) count()` |
| 关键字搜索 | `"no service node available"` |
| 实时跟踪某服务 | `curl -N http://127.0.0.1:9428/select/logsql/tail -d 'query={service="storage"}'` |

说明：LogsQL 的过滤语法和 pipes 以 VictoriaLogs 文档为准；上表中的查询在实施时纳入冒烟脚本。

### 6.3 管理平台查询

管理台通过 [admin 可观测性接口](../service/admin/README.md#可观测性) 查询。Vector 采集的 `module=rpc, _msg=rpc` 和 `module=http, _msg=http` 是调用完成记录。Traces 列表按 `req_id` 聚合这两类记录后分页，详情按同一 ID 读取调用元数据。Logs 默认排除调用完成记录，同一调用内的业务日志仍可检索。查询方法均跳过请求和响应快照，避免将检索内容再次写回日志。

Traces 列表优先从最近的时间段选出候选请求，使用 LogsQL 的 `req_id:in(... | fields req_id)` 在 VictoriaLogs 内传递候选集。外层查询保留游标固定的完整时间窗，先汇总每个请求的入口、匹配调用、Span 数和错误数，再应用筛选条件与分页。只有最后完成时间落入当前批次的请求可以返回，避免跨批次的同一请求重复出现。

首批结果不足一页时，查询会估算剩余时间内符合必要条件的请求数。服务和接口须命中同一调用，根调用耗时和错误可来自其他调用。候选集较小时一次查完，否则逐步扩大时间段。估算时的数量上限仅用于选择查询方式。所有批次共享超时预算，查询失败时整页报错，避免把不完整的结果当作末页。

时间轴采用服务端开始时间和耗时，旧记录以 `_time - duration_ms` 推算开始时间。跨节点时钟偏差可能影响相对位置。正常访问记录需要 info 级别，采集延迟、日志丢失、查询窗口或级别过滤都可能导致链路不全。下方 `ByRequest` 示例供旧版混合接口使用。

管理平台后端在完成自身的访问授权后，使用固定的 VictoriaLogs 内部地址建立客户端。保留调用 ID 的字符串形式，避免浏览器转换为 JavaScript Number 后丢失精度。

```go
logs, err := logquery.NewClient("http://victorialogs:9428")
if err != nil {
    return err
}
trace, err := logs.ByRequest(ctx, reqID, logquery.Options{})
if err != nil {
    return err
}
// trace.Calls 以 call_from_id 连接父调用，EntryIndexes 引用 trace.Entries。
```

`ByRequest` 返回按时间排序的日志和调用节点。默认查最近 24 小时、最多 500 条；可指定开始和结束时间，单次最多 2000 条。超过条数上限时 `truncated` 为 true。采集缺行或时间窗截断时，找不到的父调用由 `parent_missing` 标记；`Children(ctx, reqID, callID, opts)` 可查询该请求下指定调用的直接子调用日志。

也可直接调用 [VictoriaLogs 查询 API](https://docs.victoriametrics.com/victorialogs/querying/)。在 Swarm overlay 内使用 `http://victorialogs:9428`，本地 Compose 使用宿主机回环地址。请求 ID 取自业务响应的 `X-Request-ID`，父调用 ID 取自上一次查询结果。

```sh
LOGS_URL=http://victorialogs:9428
curl -fsS "$LOGS_URL/health"
curl -fsS "$LOGS_URL/select/logsql/query" \
  --data-urlencode 'query=req_id:="example-request-id" | sort by (_time) limit 100' \
  --data-urlencode 'start=1h'
curl -fsS "$LOGS_URL/select/logsql/query" \
  --data-urlencode 'query=req_id:="example-request-id" call_from_id:="14325678901234567890"' \
  --data-urlencode 'start=1h' --data-urlencode 'limit=100'
```

冒烟时通过 gateway 调用 `POST /api/user/GetProfile` 查询已有用户；按响应的请求 ID 查到 gateway 和 user，核对 gateway 为根、user 的父 ID 指向 gateway。重启 VictoriaLogs 后可用同一请求 ID 查询已持久化历史。

### 6.4 后续可视化与告警

- Grafana：VictoriaLogs 数据源插件 + 官方单节点看板（Grafana dashboard id `22084`）。
- 告警：vmalert 消费 VictoriaLogs 指标/查询结果（下一步，非首版）。
- 指标监控：VictoriaLogs 在 `/metrics` 暴露 Prometheus 指标；后续可接入 VictoriaMetrics。
- 排障原则：先用 Web UI 缩小时间范围和服务，再按 `req_id`/`call_id` 追调用链，最后看 `error`/`stack`。

## 7. 安全与合规

- **网络**：VictoriaLogs 的 HTTP 端口只映射到 `127.0.0.1`；Vector 与 VictoriaLogs 在 Compose 内部网络通信；不对外暴露 `/insert/*`。
- **认证**：需要非回环访问时启用 `-httpAuth.username/password`（密码 `file://`），HTTPS 由反向代理/vmauth 终止；跨 Internet 必须经 vmauth 授权，不直接暴露 VictoriaLogs。
- **Docker socket**：Vector 挂载 `/var/run/docker.sock`（只读）。即使只读，socket 仍等价于宿主 root 权限；缓解措施：只挂载给专用采集器、固定镜像版本并审阅升级、Compose 网络内不暴露 Docker API、宿主上限制容器数量。若安全要求更高，生产环境改用宿主机上的 Vector/vlagent 文件或 syslog 采集，不把 socket 放进业务 Compose。
- **脱敏**：见 4.5；上线前用 `grep`/测试用例检查日志中是否出现 secret 字段值。
- **隐私**：日志可包含 user/message ID 和远端 IP，属内部运维数据；按保留期自动清理。VictoriaLogs 的删除 API（`-delete.enable`）默认关闭，仅在需要删除敏感误写内容时临时开启并记录操作。
- **多租户/权限**：当前单租户、单团队；未来用 vmauth 或 `extra_filters`/`hidden_fields_filters` 做查询侧访问控制。

## 8. 验证方式

运行 `go -C infra test ./...` 检查日志与请求关联、查询客户端和脱敏。运行 `vector validate --no-environment --config-yaml infra/deploy/vector.yaml` 校验 Vector 配置。在 Swarm manager 运行 `docker stack config -c infra/deploy/stack.yaml` 检查清单，部署后通过 6.3 的查询确认跨节点采集和调用关联。

## 10. 参考

外部文档（2026-12-07）：

- [VictoriaLogs 文档](https://docs.victoriametrics.com/victorialogs/)
- [VictoriaLogs Key Concepts（_msg/_time/stream 字段）](https://docs.victoriametrics.com/victorialogs/keyconcepts/)
- [VictoriaLogs 数据摄入（JSON line API、HTTP 参数、限制）](https://docs.victoriametrics.com/victorialogs/data-ingestion/)
- [VictoriaLogs Vector 接入](https://docs.victoriametrics.com/victorialogs/data-ingestion/vector/)
- [VictoriaLogs 查询（HTTP API、Web UI、live tail）](https://docs.victoriametrics.com/victorialogs/querying/)
- [VictoriaLogs 保留期、备份、容量规划](https://docs.victoriametrics.com/victorialogs/#retention)
- [VictoriaLogs 安全与负载均衡（Basic Auth/vmauth/TLS）](https://docs.victoriametrics.com/victorialogs/security-and-lb/)
- [VictoriaLogs 快速开始（Docker、healthcheck）](https://docs.victoriametrics.com/victorialogs/quickstart/)
- [vlagent](https://docs.victoriametrics.com/victorialogs/vlagent/)
- [Vector docker_logs source](https://vector.dev/docs/reference/configuration/sources/docker_logs/)
- [Vector HTTP sink](https://vector.dev/docs/reference/configuration/sinks/http/)
- [Vector VRL](https://vector.dev/docs/reference/vrl/)
- [Fluentd 接入 VictoriaLogs](https://docs.victoriametrics.com/victorialogs/data-ingestion/fluentd/)
- [Fluent Bit 接入 VictoriaLogs](https://docs.victoriametrics.com/victorialogs/data-ingestion/fluentbit/)
- [VictoriaLogs Grafana 看板 22084](https://grafana.com/grafana/dashboards/22084)
