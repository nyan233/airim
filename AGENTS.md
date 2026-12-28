# airim 仓库约定

airim 是一个开源即时通讯（IM）项目，采用单仓库（monorepo）管理。项目所有微服务和所有客户端的源码都应放在本仓库中开发和维护。

## 按任务选择项目技能

| 工作范围 | 指引 |
| --- | --- |
| 账号、关系、消息与同步、群组、动态、密钥与附件、机器人、通话、管理业务 | [`$airim-biz`](.agents/skills/airim-biz/SKILL.md) 按业务动作查数据归属、授权、幂等和恢复路径 |
| RPC 与 PB 生成、数据与配置、事件投递、定时调度、网关和部署 | [`$airim-infra`](.agents/skills/airim-infra/SKILL.md) 查组件接入、故障定位和验证方法 |
| Flutter、浏览器 IM 和管理台界面与交互 | [`$airim-ux`](.agents/skills/airim-ux/SKILL.md) 查平台实现、状态反馈和交互验证 |

按改动涉及的层次选读。跨服务排查时，从实际调用方、PB 和手写实现核实当前行为。

## 本地开发环境

- 配置项目开发环境前，先查看本机的 `env/README.md`（如有）。新增的机器专用配置、SSH 连接信息和本地脚本统一放在仓库根目录的 `env/` 下，使用说明也写在该目录内。
- `env/` 仅供本机使用。写入前用 `git check-ignore -v -- env/<文件路径>` 确认已忽略，提交前用 `git ls-files -- env/` 确认没有跟踪文件。不要强制添加、推送或随部署包上传该目录。
- 移动端和桌面端的 [DNS 打包配置](client/README.md#原生客户端-dns-配置)单独放在仓库根目录 `.env/airim-native.json`。在 `client/desktop/` 下构建时用 `--dart-define-from-file=../../.env/airim-native.json`。目标部署的网关和对象存储地址按本机 `env/README.md` 中的打包说明设置。未指定解析配置时默认使用系统 DNS。
- 写入前用 `git check-ignore -v -- .env/airim-native.json` 确认已忽略，提交前用 `git ls-files -- .env/ env/` 确认无跟踪文件。不得输出配置内容、提交或上传 `.env/`。安装包中可提取解析凭据，含凭据的构建产物仅限本地使用，不得上传到云端。
- 凭据优先使用系统凭据存储或本机加密。不要把密码、私钥、令牌写入受版本控制的文件、命令行参数或日志。

## 后端

[infra](infra/) 共用一个 Go 模块，[业务服务](service/) 与 [Go 客户端](client/) 各有自己的模块。从仓库根目录按影响选择 `go -C infra test ./...`、`go -C service/<name> test ./...` 和 `go -C client test ./core`。检查依赖外部服务或构建标签的测试是否实际运行。

- 使用 Go 编写微服务，使用 `littlerpc` 进行 RPC 通信。
- 当前服务通过 [infra/database](infra/database/README.md) 在进程内直连 PostgreSQL，分库分表见 [routes.toml](infra/database/config/routes.toml)。项目计划自研数据库中间件。关系数据库的 ORM 可按需自行实现，选型时应考虑与该中间件的兼容性。
- B-tree KV 存储使用 `sokv`。
- 通用 KV 缓存使用进程内 LRU 缓存。gateway 的跨实例限流使用 Valkey 共享令牌桶，接口目录与管理员覆盖配置保存在 metakv。登录会话、MQTT 防重放与设备路由等共享状态按对应组件的约定使用 Valkey。
- JSON 编解码使用 `jjs-go`。

### 服务数据归属与访问

本节仅为开发约定，在编码和代码评审时遵守。不要为执行这项约定新增权限校验或其他运行时拦截逻辑。

- 每个服务负责管理自己的数据。数据库表名必须以所属服务名加下划线为前缀，例如 `mqtt_devices` 由 `mqtt` 服务管理。
- 除 `admin` 等管理服务外，跨服务读写数据必须调用数据所属服务提供的 RPC 接口。不得通过直接访问数据库、缓存或封装存储操作的共享包绕过 RPC。
- 现有接口无法满足需求时，由数据所属服务新增或扩展 RPC。例如，`message` 需要批量查询设备路由时，由 `mqtt` 提供批量查询接口，`message` 根据返回结果调度推送。

### 接口元数据

- PB 服务显式声明 `airim.service_kind`（infra / biz），每个 RPC 显式声明 `airim.visibility`（internal / external）；未指定的定义由生成器拒绝。
- gateway 仅转发 biz 服务的 external 接口，admin 也是 biz，使用独立管理员鉴权。基础设施与内部接口不允许经 HTTP 转发。
- 普通 JSON 请求由 gateway 解析凭据并传递签名身份。外部系统的原始 HTTP 适配使用 [RawReq 与 RawRsp](pb/common/http.proto)、`airim.raw_http` 和显式绑定，同样受服务种类、方法可见性和鉴权约束。
- 默认限流由 PB 服务和方法 options 定义；管理员覆盖与 PB 默认分离，不得通过限流配置改变接口可见性。见 [网关路由与限流](docs/GATEWAY.md)。

### 服务错误码

- [公共协议](pb/common/error.proto) 统一定义 `airim.common.ErrorCode`，其中 `SUCCESS = 0` 表示成功，`SYSTEM_ERROR = -1` 表示系统错误，通常不可重试。各服务直接复用这两个值。
- 服务只在自己的 `pb/` 中定义业务错误枚举，业务码范围为 `[10000, 20000]`（包含端点）。proto3 所需的 `*_ERROR_CODE_UNSPECIFIED = 0` 仅作占位。服务端和调用方共用生成的类型与常量。
- 新 RPC 使用 `airim.common.Status`，`code` 用 `int32` 承载公共码或来源服务的业务码。不同服务可以复用业务码数值。RPC 转发及客户端封装须保留原始 `source/code/message`。
- 调用方先识别公共码，再根据源服务和对应 PB enum 判断业务错误。Go 客户端提供可通过 `errors.As` 提取的类型化错误。错误说明用于日志和展示，业务分支使用错误码。
- 重试策略结合错误码的语义和操作幂等性制定。对允许重试的操作沿用该次业务请求的幂等标识。
- 已发布的错误码保持名称与数值稳定，删除项使用 `reserved` 保留。
- 新增或调整错误处理时，同步维护服务 PB、服务端映射和客户端识别逻辑，覆盖跨服务调用后的错误码识别。

## Web 与客户端

[Web 入口](docs/WEB_INGRESS.md) 由 Traefik 分流，`ddio/http` 托管 [IM Web](client/web/) 与 [adminweb](service/adminweb/)。网关处理业务请求，storage 通过内部 RPC 管理文件，终端按授权直接访问 S3。

Windows、macOS 和 Linux 图形客户端使用 Flutter。桌面端、移动端和 Go TUI 共用 Go 通信核心，浏览器使用 [TypeScript 核心](client/web/src/core/core.ts)，各端共用 PB 契约，接口及事件边界见 [客户端核心库设计](docs/CLIENT_CORE.md)。
