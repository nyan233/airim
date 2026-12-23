---
name: airim-infra
description: 在 AirIM 仓库开发、接入或排查 Go 基础设施。用于 RPC 和 PB 生成、数据库与配置、身份和权限、MQ 与 MQTT、定时调度、存储签名、Traefik 和 Swarm。涉及业务规则时从对应服务的契约与测试入手。
---

# AirIM 基础设施

从包含 `services.json`、`pb/`、`infra/go.mod` 的仓库根目录执行命令。先看[仓库约定](../../../AGENTS.md)，按任务查相关章节。

| 要确认的行为 | 按需阅读 |
| --- | --- |
| 服务注册、生成 Go / Dart / Web 绑定、错误透传、Raw HTTP 方法 | [契约、生成与注册](references/rpc.md) |
| PostgreSQL 选库分表、事务、metakv、配置、权限、S3 签名 | [数据与授权](references/components.md) |
| MQ 确认与重投、MQTT 定向投递、cronjob 选主和执行 | [异步投递与定时任务](references/delivery.md) |
| 入口分流、网关目录与限流、会话、Grafana、部署验证 | [入口与运行排查](references/gateway-ops.md) |

## 跟一条真实调用

- 从调用方和 PB 方法开始，核对生成的元数据、手写实现与下游。比如 `git grep -n -E 'GrafanaAuth|raw_http' -- pb infra/service/gateway service/admin/monitor.go`。区分当前代码、部署覆盖值与设计目标。
- [infra/service](../../../infra/service) 共用 `infra/go.mod`。[service](../../../service) 下的业务服务各有 Go 模块。业务数据归属、消息可见性、附件上下文和回调规则见 [airim-biz](../airim-biz/SKILL.md)。接入时复用目标服务的 `client`，沿用请求 context 和原业务幂等标识。
- [服务表](../../../services.json) 描述服务端口。Web 静态站、Traefik、数据库等进程还要检查[部署清单](../../../infra/deploy/stack.yaml)。加端口、开放 RPC、发布公网入口是三个独立决策。

## 按实际影响验证

根目录没有聚合 Go 模块。改接口时先跑目标包和直接调用方，再按影响扩展。例如改会话或入口时可选用下列命令。

```sh
go -C infra test -count=1 ./rpc ./session ./service/gateway ./cmd/webserver
go -C service/admin test -count=1 ./...
go -C client test -count=1 ./core
```

共用包可跑 `go -C infra test ./...`。用 `-v -count=1` 区分通过和跳过。涉及并发时可在支持 race 的工具链上加 `-race`。部署验证与本地测试分别报告。
