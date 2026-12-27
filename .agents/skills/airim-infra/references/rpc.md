# 新增或修改服务与 RPC

## 先判断改哪一层

| 情况 | 契约入口 | 实现与调用方 |
| --- | --- | --- |
| 基础设施服务 | `pb/infra/<name>/` | `infra/service/<name>/` 下的 `package main`，共用 infra 模块 |
| 业务服务 | `pb/<name>/` | `service/<name>/` 下的服务包及 `cmd/main.go`，独立模块 |
| 跨服务共用类型 | 已有定义的 `.proto` 与 `go_package` | 导入原类型。修改公共 options 时找出所有使用方重新生成 |

用 `git grep -n -E '^service |^import |^option go_package' -- 'pb/*.proto'` 确认归属。生成器按 proto 中的服务名落盘，一个文件最多一个服务，支持一元 RPC 和内部服务端流。不要把业务包反向引入 infra 来获取调用方类型。

内部服务端流参考 [WatchStream 契约](../../../../pb/infra/metakv/api.proto) 和 [手写实现](../../../../infra/service/metakv/watch.go)。服务方法接收 `ctx, req, send`，检查取消和每次发送的错误。生成的客户端返回 Receiver，打开成功后用 `defer receiver.Close()` 释放，按调用方 context 控制寿命。LittleRPC v0.6.0 的 DATA 帧上限为 32 KiB，按编码后的大小设计分片。当前不支持流经 HTTP 网关、客户端流、双向流或一元 `map_status_errors` 应用于流。

## 定义与生成

在 [method.proto](../../../../pb/options/method.proto) 查 option 名。下例是已有 infra 服务中新增方法的片段，消息和错误契约另行定义。

```proto
import "options/method.proto";

service example {
  option (airim.service_kind) = SERVICE_KIND_INFRA;
  rpc GetState(GetStateRequest) returns (GetStateResponse) {
    option (airim.visibility) = METHOD_VISIBILITY_INTERNAL;
    option (airim.impl_file) = "state.go";
  }
}
```

业务服务用 `SERVICE_KIND_BIZ`，逐个区分内部与 `METHOD_VISIBILITY_EXTERNAL`。生成器拒绝省略、未指定及 infra + external。已有 PB 字段保留编号和语义。新增可选值若需区分缺省与零值，选用 `optional` 并在实现中检查是否提供。

从根目录选择一条窄范围命令。`go -C infra` 会先切换目录，因此输入以 `../pb/` 开头。

```sh
# 修改基础设施 RPC
go -C infra run ./cmd/service-gen ../pb/infra/gateway
# 修改业务 RPC 或同时改模型
go -C infra run ./cmd/service-gen ../pb/message
# 只需要刷新 ORM 模型时
go -C infra run ./cmd/orm-model-gen ../pb/infra/permission
```

- `service-gen` 依赖 PATH 中的 `protoc` 和 `protoc-gen-go`。先核对目标 `*.pb.go` 文件头与工具版本。部分旧版插件不支持 `--version`，可用 `go version -m` 检查插件二进制的模块依赖。出现大段无关 diff 时检查工具链和导入的 proto。不要为单个 RPC 全量重刷。
- 选择整个服务的 proto 目录可同时更新服务绑定和同目录模型。单独选择纯模型文件不会触发该服务的注册绑定生成。`orm-model-gen` 只写 ORM 产物。
- 生成器会连带刷新依赖的 PB，先核对生成器版本带来的无关变化。对照 `git status --short` 与 `git diff --stat` 检查新增和变更。服务目录下的 `client/pb/*.pb.go`、`client/client_gen.go`、`registration_gen.go`、`client/model/model_gen.go` 由工具维护。生成器可能移除源文件已不存在的 PB 产物，或在最后一个模型消失时移除 ORM 产物。遇到这种情况先在隔离副本核对删除范围，遵守当前工作区的删除约定。
- `impl_file` 只决定新方法桩的位置，必须是同包 Go 文件名。已有方法、配置、入口由开发者维护。实现 `Server` 方法，替换新增的 `ErrUnimplemented`。签名冲突先对照声明修正。移除 RPC 后生成绑定消失，原方法体会保留。
- 新服务会补充 `services.json` 的 RPC 端口。检查全局端口唯一性，额外 HTTP/WS 监听、部署清单、镜像构建和健康检查需单独接入。已有业务模块新增本地依赖时检查 `go.mod` 的 `require`、`replace` 和 `go.sum`，生成器不会重写已有模块。

## 选择对外契约

- `biz/external` 是进入网关的必要条件。普通 JSON 接口核对 `allow_anonymous`、`credential` 和 PB 默认限流。部署时还要确认所有活跃副本上报一致。admin 使用独立管理员身份。面向 MQ 的回调及 `ExecuteCronJob` 保持内部可见性。
- 外部系统需要原始 HTTP 时，使用 [RawReq 与 RawRsp](../../../../pb/common/http.proto) 并显式设 `option (airim.raw_http) = true;`。生成器检查服务类型、方法可见性和成对的消息类型。保留 `RawRsp.status` 和[状态适配](../../../../infra/rpc/rawhttp/status.go)，区分 HTTP 状态码和 RPC 错误来源。
- gateway 的 [raw.go](../../../../infra/service/gateway/raw.go) 从 `AIRIM_GATEWAY_RAW_FILE` 读取 TOML `[[bindings]]`，精确匹配 Host、方法与路径。每个路径只绑定一次，不能占用 `/api/` 或 `/internal/`。请求和响应头分别列出允许项，保持原始字节。若要外部可达，还需在 Traefik 显式添加相应入口。内建 Grafana 回调不通过通用绑定配置。
- 对照 [Raw 测试](../../../../infra/service/gateway/raw_test.go) 验证错域、错方法、未配置绑定、JSON 旁路、重复头、下游非法响应和滚动版本混用。同步检查 [RPC 访问日志](../../../../infra/rpc/access_log.go) 对敏感载荷的省略。

## 启动与调用

沿用 `rpc.Main(ServiceName, ...)` 和生成的 `serve` 或 `Serve`。有恢复和就绪要求时，参考 [permission 入口](../../../../infra/service/permission/main.go) 的 `ServeWithLifecycle`。监听前完成迁移，`Ready` 回调不可阻塞，排空前停止接收新工作。保留生成的 `rpcMethods` 包装层，运行时只把 `RPCHandler()` 返回的协议方法暴露给 littlerpc，`GatewayMetadata()` 用于上报。

优先复用生成的 `client.NewClient("")`。空地址通过 `infra/rpc` 的 DNS 快照随机选址。显式地址会跳过发现。使用传入的 `ctx` 或其派生 context，保留请求 ID、调用关系、超时与取消。`from_service` 表示直接调用方，业务身份仍需认证。

## 保留服务错误归属

1. 导入 [common/error.proto](../../../../pb/common/error.proto)，响应使用 `airim.common.Status`。`SUCCESS = 0` 和 `SYSTEM_ERROR = -1` 只在公共枚举中定义。服务的 `ErrorCode` 只保留 proto3 的 `*_ERROR_CODE_UNSPECIFIED = 0` 占位和 10000–20000 的业务码。遵循[仓库约定](../../../../AGENTS.md)，已发布的名称与数值不重用，删除项用 `reserved`。
2. 先检查本服务的错误传输方式。`map_status_errors = true` 的服务需要手写 `rpcResult` 和响应类型的 `SetStatus`、`RPCError() error`。参照 [message 服务端](../../../../service/message/errors.go) 与 [响应适配](../../../../service/message/client/pb/errors.go)。`rpc.PublicError(ctx, ServiceName, err).Status()` 保留已有远程错误并隐藏内部原因。gateway 的历史字段编号与公共状态不同，必须保留。permission 在方法内设置 Status。
3. `rpc.CallWithCodec` 仅对实现了 `RPCError()` 的响应解码业务错误。漏写可能导致调用方拿到 nil 错误。用 `errors.As` 提取 `*rpc.RemoteError`。`code` 为 `int32`，先识别 `rpcerror.Success` 和 `rpcerror.SystemError`，业务码再按 `source` 匹配对应的 PB 常量。覆盖“下游拒绝 → 中间服务转发 → 上游仍识别原码”。可重试写操作沿用原幂等 ID。
4. 新增面向终端的接口时检查 `client/core/protocol.go` 中的 `publicRoutes`、错误映射和相关调用方。影响 Flutter 使用的 PB 时检查 [Dart 生成脚本](../../../../client/desktop/tool/generate.sh) 的输入范围并重新生成。浏览器类型由 [build-core.mjs](../../../../client/web/scripts/build-core.mjs) 构建，检查直接入口与传递依赖。后台接口同时检查 admin 鉴权和 adminweb 请求封装。

验证生成器用 `go -C infra test -count=1 -v ./cmd/service-gen ./cmd/orm-model-gen`。确认 `TestRegenerateSelectedService` 实际执行。改生成器时检查重跑无额外差异、已写业务逻辑保留、错误签名不留下部分产物。

macOS 上若测试报告 `proto input … must be within …/pb`，先对照两条路径。仅当同一临时目录分别显示为 `/var/…` 和 `/private/var/…` 时，用解析符号链接后的绝对路径作为该次测试的 `TMPDIR`，保留生成器的输入边界检查。
