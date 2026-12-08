# Swarm 部署与扩容设计

正式部署目标改为 Docker Swarm，使用 Docker Engine 内置的 Swarm mode，通过 `docker stack deploy` 管理服务；`compose.yaml` 保留为本地开发和单机联调入口。当前仓库尚未提供经过验证的 Swarm stack 清单，现有 Compose 清单不能直接当作生产 Swarm 清单使用。本文约定迁移时的部署行为和验收条件。

## 编排与服务发现

Swarm 负责节点调度、声明的副本数、故障任务重启、滚动更新、回滚、overlay 网络和外部入口分流。副本数由部署清单或运维命令调整；按负载自动扩缩容需要另行实现。业务 RPC 继续通过 nameserver 发现节点，调用权限、日志及 header 传播仍由 infra 公共 RPC 模块处理。[Swarm mode](https://docs.docker.com/engine/swarm/)

所有服务通过内部 overlay 网络通信，只发布 gateway HTTP、storage HTTP 和 MQTT WebSocket 等客户端入口。统一入口使用 `mode: ingress`，由 routing mesh 将新连接交给一个任务；已建立的 WebSocket 连接由对应任务持有。WSS 接入和跨实例 MQTT 路由见 [MQTT 设计](../mqtt.md#多实例目标统一入口与设备路由)。入口主机名及证书必须统一，入口节点故障后的地址可达性由部署提供。[Routing mesh](https://docs.docker.com/engine/swarm/ingress/)

Swarm 的服务名/VIP 可作为 metakv、nameserver 等引导地址。向 nameserver 登记一个服务的多个实例时，每个实例必须有独立的节点标识和可直达的任务地址；不能让所有实例都登记同一个服务 VIP。MQTT 指定实例投递必须绕开 VIP 的随机分流。`services.json` 继续定义容器内监听端口，同服务各副本复用自己的已登记端口，发布端口的部署映射另行配置。[Swarm 网络与服务发现](https://docs.docker.com/engine/swarm/networking/)

当前 nameserver 在正常停机时下架节点，尚无节点租约和过期摘除。迁移时需补充心跳/租约及异常失效清理，防止任务崩溃、缩容或迁移后残留不可达节点。Swarm 的任务健康状态不会自动清理 nameserver 里的登记。单实例服务使用稳定逻辑节点标识，MQ 的持久化所有者标识在重建任务后保持一致；多实例服务的节点标识需区分各个有效实例，旧实例退出不能下架新实例。

## 各服务的扩容边界

所有服务迁移首版先运行一个副本，逐项验收后再开放扩容。

| 服务 | 副本策略 | 扩容前提 |
| --- | --- | --- |
| gateway | 首批支持多副本 | 无本地业务数据；统一入口分流、停机排空及失败处理验收通过 |
| user 及其他无状态业务服务 | 支持按需扩容 | 共享 database；实例地址、异常节点清理、并发初始化及业务幂等验收通过 |
| permission | 可按无状态服务扩容 | 角色与主体绑定共享 database；无本地授权缓存，需完成实例发现及异常节点清理适配 |
| nameserver | 可演进为多副本 | 共享同一个 metakv，保持现有 CAS 更新；验证并发注册、引导访问和租约清理 |
| database | 固定一个副本 | 自有 sokv 数据和事务，当前没有多节点复制能力 |
| metakv | 固定一个副本 | 自有 sokv 数据，当前没有复制或共识能力 |
| mq | 固定一个副本 | 单节点持久化日志及运行所有权；不能将独立副本作为一个逻辑队列扩容 |
| mqtt | 当前固定一个副本；多实例为后续目标 | 先改造全局运行代次、节点租约、共享设备路由、实例定向投递和分片 outbox 发布所有权 |
| storage | 当前固定一个副本 | 文件及上传通道在本地磁盘，另有进程内上传互斥；扩容前需明确共享存储或对象归属、跨实例上传并发和清理规则 |

Swarm 维持副本数不等于数据复制。有本地持久化数据的服务使用独立数据卷，并固定到拥有该卷的节点。默认 local volume 不会自动迁移数据；不能让持久化服务在另一台机器上创建同名空卷后被当作恢复成功。每个存储服务的放置标签只绑定一个数据节点。数据节点故障时服务等待恢复，或经过备份恢复/数据迁移后再变更放置约束。[Swarm 服务的数据卷](https://docs.docker.com/engine/swarm/services/#data-volumes)

## 镜像、配置与启动

- 构建阶段沿用现有 Dockerfile，先生成各服务镜像并推送至所有节点可访问的镜像仓库，使用明确版本，发布时记录镜像 digest。`docker stack deploy` 不负责构建镜像，使用兼容其格式的独立 stack 清单，移除 Compose 专用的 `build` 和启动依赖配置。[Stack 部署](https://docs.docker.com/engine/swarm/stack-deploy/)
- 同一版本的 `services.json` 作为 Swarm config 挂载，容器内路径仍为 `/etc/airim/services.json`。内容变更时创建新版本的 config 并更新引用；服务镜像、清单和端口文件一起发布。私钥等敏感文件通过 secrets 挂载，服务配置须指向对应文件路径。
- Swarm 不按 Compose 的 `depends_on.condition: service_healthy` 排列启动。启动阶段依靠服务端重试、注册重试及 `deploy.restart_policy` 最终就绪。运行期依赖中断由调用方处理，不能只依赖容器重启。健康检查区分端口监听与业务可用；现有部分检查仅探测端口，需要在迁移验收中补齐。
- 默认采用 `stop-first` 更新和回滚，持久化服务保持一个副本，避免同一数据卷被并发打开。无状态服务满足就绪与排空条件后可采用 `start-first`。配置更新监控窗口及失败回滚策略；涉及存储格式变更时仍需显式备份和恢复流程。
- gateway、storage、MQTT 的发布端口使用长格式明确 `target`、`published`、`protocol: tcp` 和 `mode: ingress`。Swarm ingress 会在各节点提供发布端口，不能照搬 Compose 的 `127.0.0.1:端口` 暴露假设；正式入口和可达范围由部署网络配置。

## 运维约定

初期可用单节点 Swarm 建立部署流程；需要管理平面容错时使用三个 manager，并按容量加入 worker。管理平面可用性与 database、metakv、MQ 的数据可用性分别评估。[Manager 容错与多数派](https://docs.docker.com/engine/swarm/admin_guide/)

以下为目标 stack 交付后的操作方式；`stack.yaml` 尚待迁移实现，命令不适用于当前 `compose.yaml`。

```sh
# 在 manager 上发布已构建并推送的镜像。
docker stack deploy --with-registry-auth -c infra/deploy/stack.yaml airim
docker stack services airim
docker stack ps airim --no-trunc

# 扩容已完成多副本验收的服务，同时将目标副本数写回部署清单。
docker service scale airim_gateway=3
docker service logs --tail 100 -f airim_gateway

# 回滚单个服务，并将部署清单同步到回滚后的镜像及配置版本。
docker service rollback airim_gateway
```

部署命令返回不代表所有业务已就绪。发布验收检查任务收敛、应用健康、nameserver 登记及实际请求。滚动更新需要验证先下架再排空；异常退出需要验证租约失效摘除。备份分别覆盖 database、metakv、MQ 和 storage 的数据，以及配套镜像和配置版本。

## 迁移顺序与验收

1. 准备镜像发布流程、Swarm stack 清单、overlay 网络、版本化 config、持久卷放置约束和重启/更新策略，以一个副本部署所有服务。保留 Compose 开发入口。
2. 补齐实例地址配置、nameserver 租约/异常摘除和业务就绪检查；验证启动依赖暂不可用时能最终恢复，正常退出和强制退出都不会长期残留旧节点。
3. 扩容 gateway 和无状态业务服务，验证请求分流、并发操作、缩容排空、滚动更新及回滚；无状态任务跨节点重建后能继续工作。
4. 按 MQTT 多实例设计实现设备路由，再验证跨实例接管和节点故障补同步。旧节点的延迟断开不能覆盖新连接，新路由必须持续收到通知。
5. 模拟数据节点离线，确认持久化服务不会以空数据卷在其他节点继续运行；通过既定恢复流程恢复原有数据及 MQ 消费进度。
