---
name: airim-infra
description: 在 airim 仓库开发、接入或排查 Go 基础设施。适用于新增服务或 littlerpc 接口、生成 Protobuf 和 ORM、接入 database、metakv、MQ、MQTT、storage、permission，以及定位 gateway、服务发现、限流和部署问题。业务服务调用这些组件时也适用。纯前端布局和通用 Docker 管理无需加载。
---

# AirIM 基础设施

从包含 `services.json`、`pb/` 和 `infra/go.mod` 的仓库根目录执行命令。先读 [仓库约定](../../../AGENTS.md)，再按任务选择下方资料。路径除 Markdown 链接外均相对仓库根目录。

| 要解决的问题 | 从哪里开始 |
| --- | --- |
| 新增服务、RPC、错误码，或更改 PB 生成物 | [契约、生成与注册](references/rpc.md) |
| 业务写入、事务重试、配置热更新、授权、文件和事件投递 | [接入已有基础设施](references/components.md) |
| 接口不通、会话失效、限流异常、追踪请求、发布与联调 | [网关与运行排查](references/gateway-ops.md) |

## 找到改动边界

- 从一个实际方法或失败请求出发，沿调用方 → PB → 服务实现 → 下游查找。例如 `rg -n 'UpdateGatewayRateLimit|UpdateRateLimit' pb service/admin infra/service/gateway -g '*.proto' -g '*.go' -g '!*gen.go' -g '!*.pb.go'`。先读手写逻辑，需要确认注册或字段映射时再看生成物。
- `infra/service/<name>` 是共用 `infra/go.mod` 的可执行包。业务服务在 `service/<name>`，各有自己的 Go 模块。跨服务依赖使用对应的 `client`、`client/pb` 或 `client/model`，传递调用方的 context。服务间默认走 littlerpc + PB，后端 JSON 编解码用 `jjs-go`。
- 业务接口对外开放须同时具备 `BIZ` 和 `EXTERNAL`。需要从后台管理基础设施时，沿用 `adminweb → gateway → admin → 内部 RPC`，在 admin 校验管理员权限。参照 `service/admin/gateway.go`。
- 先看对应 PB、当前实现和测试。设计文档中标为「建议」或「目标」的行为可能还未实现，尤其是多实例部署。

## 选取验证范围

从改动包和实际调用方开始。根目录没有聚合 Go 模块，`infra` 的测试也不会覆盖业务模块。

```sh
# 例：改动路由注册和 HTTP 转发
go -C infra test -race ./rpc ./service/gateway
# 若改动跨模块错误传递或会话协议，再验证相应消费者
go -C service/admin test ./...
go -C client test ./core
# 共享基础库或多服务变更
go -C infra test ./...
```

按变更选择正向和失败用例。例如，新增内部 RPC 要验证内部调用成功、经 HTTP 不可达。测试若依赖工具或外部服务，用 `-v -count=1` 确认是否跳过。交付时区分已验证的行为、未跑的集成场景和实际部署状态。涉及兼容性时说明客户端、服务及配置的升级顺序。
