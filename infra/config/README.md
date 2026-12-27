# 服务配置

使用 `github.com/nyan233/airim/infra/config` 加载 TOML 文件或 metakv 中的 JSON 文档。构造函数先读取数据，然后使用传入的服务 context 启动监听。每次更新解析成新的 Go 值，校验通过后，用 `atomic.Value` 一次发布整份快照。一次业务操作调用一次 `Load()`，并在整个操作中使用同一份快照。快照中的 map、slice 和指针都按只读使用。取消 context 即停止监听。

```go
type Settings struct {
    BatchSize int `toml:"batch_size" json:"batch_size"`
}

local, err := config.NewTomlConfig[Settings](ctx, "config/config.toml")

// ServiceName 来自 proto 的服务声明。
remote, err := config.NewJsonConfig[Settings](ctx, ServiceName, "limits")
```

两种构造函数任选其一，并在启动时处理返回的错误。存储格式分别为 `batch_size = 100` 和 `{"batch_size":100}`。可通过 `Options.Validate` 检查范围和必填字段，通过 `Options.OnError` 收到更新错误。未指定回调时记录警告。

| 来源 | 更新和失败行为 |
| --- | --- |
| TOML 文件 | 每秒检查内容，支持编辑器整文件替换。首次读取失败返回错误。运行中读取失败、文件被移除、TOML 格式错误、未知字段或业务校验失败时保留最近有效快照。 |
| metakv | 先 `Get`，再从快照版本通过 [WatchStream](../README.md#通过-watchstream-订阅变更) 持续接收完整文档。短暂断线时按版本续订，历史截断后重新 `Get` 并立即续订。格式或校验错误保留最近有效快照，继续处理后续版本。key 尚未创建或被删除时，`Load().Present` 为 false，`Value` 为零值。服务可以据此使用自己的默认值。 |

文件配置默认放在各服务的 `config/config.toml`。生成器补齐缺失文件，重复生成保留已有内容。各服务可以选择启用哪种来源及配置类型。这两个来源独立加载，由调用方决定是否组合。文档大小上限为 1 MiB。

JSON 配置统一放在固定的 `config` 桶。库使用服务环境配置中的 metakv 地址，将传入的服务名和配置名组成桶内 key，例如 `user/limits`。metakv 实际存储为 `config/user/limits`。服务名和配置名各使用 1–128 个 ASCII 字母、数字、点、下划线或连字符，首字符为字母、数字或下划线。每个 key 对应一份完整的 JSON 对象，业务代码可以分别订阅多个 key。

## configctl

从仓库根目录安装工具，或在 metakv 容器中使用镜像自带的命令。addr 省略时沿用 metakv 的 RPC 引导配置。

```sh
go -C infra install ./cmd/configctl
configctl -addr 127.0.0.1:6469 get user/limits
configctl -addr 127.0.0.1:6469 put -expected-version 0 user/limits limits.json
configctl -addr 127.0.0.1:6469 delete -expected-version 1 user/limits
```

`put` 用整份 JSON 覆盖旧值，文件名用 `-` 时从标准输入读取。`get` 返回 key、是否存在、版本及 JSON 值。修改或删除前可以先读取版本，随后用 `-expected-version` 携带该版本。省略时，工具会读取当前版本并提交条件写入。冲突时工具返回错误，由操作者重新读取并确认变更。删除后版本仍保留，重建时沿用该版本进行条件写入。
