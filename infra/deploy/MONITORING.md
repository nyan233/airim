# Grafana 监控

管理员登录后，从「可观测性 → Metrics」选择看板。也可以在「服务节点」选择实例，点「历史监控」查看最近一小时。Grafana 每 30 秒刷新，Prometheus 每 15 秒采集。尚无请求的接口不会产生延迟分布。看板中的采集状态只覆盖已经发现的实例，需同时核对编排系统的副本数。

| 看板 | 重点 |
| --- | --- |
| 集群总览、容器资源 | 采集状态、HTTP 和 RPC 流量、CPU 核数、内存工作集、网络与磁盘吞吐 |
| RPC 服务、Gateway | 按服务、实例、方法或路由筛选，查看延迟分位、错误、限流和在途请求 |
| 文件存储 | 并发、吞吐、鉴权拒绝、S3 状态和 P95 耗时、任务确认与清理、通知积压、配置版本 |
| MQ、MQTT | 游标积压、阻塞、在途、载荷、在线设备、认证拒绝和通知丢弃 |
| PostgreSQL | 实例连接、分库事务、共享缓冲命中、死锁、临时文件和库大小 |
| 消息投递、群组 | 提示发布、合并、重试、丢失、群投递方式与直投人数 |
| 用户与会话、联系人 | 登录拒绝、会话签发、好友申请和关系状态变更 |

文件存储看板 UID 为 `airim-storage`。定位上传慢时可对照文件入口的完整耗时和 S3 返回响应头的耗时。排查文件已上传但迟迟不可用时，先检查待发 MQ 通知和后台任务错误，再对照 `media.PreUpload`、`media.CompleteUpload` 和 `media.HandleStorage` 的调用量。到期任务每 6 小时扫描，积压曲线每分钟采样。指标定义见[文件存储指标](../metrics/README.md#文件存储指标)。

## 存储和账号

Prometheus 将时序保存在 `prometheus-data`，默认保留 15 天，目标容量 2 GB。Grafana OSS 复用已有 PostgreSQL 实例，使用独立的 `grafana` 角色及同名数据库。登录映射、组织、个人设置和自行创建的看板需要随该库备份。内置看板与数据源由镜像预置，定制时另存副本。保留相同的 Grafana 加密密钥以便恢复数据源配置。

`airim_exporter` 仅用于 postgres_exporter，通过 `pg_monitor` 读取统计信息。Grafana 不持有业务库登录凭据。Prometheus 从 exporter 保留看板使用的指标族。消息推送提示、MQ 消费批次和设备收到通知分别计量，不能用前两者推算客户端收到率。更多口径见 [服务指标](../metrics/README.md)。

## 本地 Compose

需要 Linux Docker、Compose v2、宿主机的 Docker 和 containerd 套接字。先完成 [基础配置](README.md)，包括 `AIRIM_PG_PASSWORD` 和 `AIRIM_RPC_IDENTITY_KEY`。另外从本机凭据存储加载三个独立的随机值。建议首次分别生成 32 字节随机数并编码为十六进制，后续复用。

| 环境变量 | 作用 |
| --- | --- |
| `AIRIM_GRAFANA_PG_PASSWORD` | Grafana 数据库密码 |
| `AIRIM_EXPORTER_PG_PASSWORD` | 统计账号密码 |
| `AIRIM_GRAFANA_SECRET_KEY` | Grafana 加密密钥 |

从仓库根目录执行。默认入口为 [本地管理台](http://127.0.0.1:8082/admin/)，仅本机可访问 [Prometheus](http://127.0.0.1:9090/targets)。沿用默认项目名 `airim`。如果使用其他项目名，同步修改 `prometheus.yml` 中容器项目标签的匹配值。

```sh
docker compose -f infra/deploy/compose.yaml -f infra/deploy/compose.metrics.yaml up -d --build
```

空 PostgreSQL 数据卷启动时自动初始化两个角色和监控库。**已有数据卷**不会重跑初始化。首次加装监控时先用这两份清单启动 postgres，等待健康后执行下列命令，再启动完整清单。保留原有卷。

```sh
docker compose -f infra/deploy/compose.yaml -f infra/deploy/compose.metrics.yaml up -d postgres
docker compose -f infra/deploy/compose.yaml -f infra/deploy/compose.metrics.yaml exec -T -u postgres postgres \
  sh /docker-entrypoint-initdb.d/20-monitor.sh
```

## 开发机局域网直连

默认只有回环地址可用 HTTP 打开监控。受信开发网需要直连时，在 adminweb 容器中显式设置 `AIRIM_ADMIN_LAN_CIDR` 为一个私有 IPv4 网段。将 8082 只绑定到该网段的开发机地址，并将 adminweb 的 `AIRIM_GRAFANA_PUBLIC_URL` 和 Grafana 的 `GF_SERVER_ROOT_URL` 同时设为 `http://<开发机内网 IP>:8082/grafana/`。Grafana、Prometheus 和 exporter 无需发布端口。

启用后，adminweb 按 TCP 对端地址限制整个后台，只接受指定网段和本机回环，忽略客户端填写的转发头。此模式用于直接连接，不能接在共享反向代理后。HTTP 不加密登录凭据和会话，请仅用于受信的开发网。正式部署保持该变量未设置并使用 HTTPS。

## Swarm 部署与升级

1. 在外部 PG 上由 DBA 创建上述两个登录角色、`grafana` 库并授予 `airim_exporter` 角色 `pg_monitor`。可以用 [monitor-postgres.sh](monitor-postgres.sh) 通过本地维护连接执行。用 `GRAFANA_PASSWORD_FILE` 和 `EXPORTER_PASSWORD_FILE` 指向密码文件，使用无终端的 shell 运行，以便 psql 从管道读取密码。已有同名角色时先确认用途，脚本保留原密码。Grafana 连接 `grafana`，exporter 连接 `postgres`。两者沿用 `PGHOST`、`PGPORT`、`PGSSLMODE`，数据库访问策略和证书需覆盖相应连接。
2. 在 manager 上按 [部署说明](README.md#发布与启动) 指定四个独立的 secret 文件。前两份与数据库密码一致。第三份保存固定的 Grafana 加密密钥。第四份 `AIRIM_MONITOR_KEY_FILE` 是 adminweb 各副本共用的独立密钥，内容为 64 个十六进制字符。轮换后需重新打开看板。本地单实例 Compose 使用进程随机密钥，重启后同样需要从后台重新打开。
3. 设置 `AIRIM_GRAFANA_PUBLIC_URL` 为管理台同源的完整 `https://管理域名/grafana/` 地址，保留末尾斜杠。入口代理把 `/admin/`、`/api/admin/`、`/grafana/` 原样转发到 `adminweb:8080`，保留 Host、Origin、`ADMIN_SESSION_ID` 和 Cookie。只允许回环地址使用明文 HTTP。单机 Swarm 同样需要设置以上文件和地址。
4. 构建 Grafana 镜像和本次改动的 admin、adminweb、group、contact 镜像，递增 `AIRIM_CONFIG_REVISION`。先部署 admin 再启用新版 adminweb，确保网关能路由 `admin/GetMonitorAccess`。如使用网关方法白名单，加入该方法。若 stack 名称不是 `airim`，调整 `prometheus.swarm.yml` 的容器标签匹配值。按 [发布流程](README.md) 检查并部署。
5. cAdvisor 每个 Linux 节点一份，需挂载宿主机文件系统和运行时套接字。挂载只读不会限制套接字 API 权限，只使用受信镜像并隔离采集网络。不要对外发布采集端口、数据库或 Grafana 的 3000 端口。Gateway 走统一 RPC 采集，移除旧的 `airim-gateway` 任务以避免重复。

## 登录与权限

adminweb 仅在配置 `AIRIM_GRAFANA_URL` 后开放监控入口。浏览器以已有管理员请求头调用同源 `POST /grafana/session`，校验通过后得到一小时有效的加密 Cookie，仅限 `/grafana/`，使用 HttpOnly、SameSite=Strict，HTTPS 启用 Secure。监控 Cookie 不可用于调用管理 API。每次代理请求都由 gateway 和 admin 重新校验原会话与实时权限，失败时拒绝访问。登录过期、改密、注销、禁用或收回权限后，已打开的页面无法继续读取数据。

| 管理员权限 | Grafana 组织角色 |
| --- | --- |
| 无 `admin.infra.read` | 无权访问 |
| `admin.infra.read` | Viewer |
| 另有 `admin.monitor.edit` | Editor |
| 另有 `admin.monitor.admin` 或已改密的 root | Admin |

代理仅将 `airim-admin-<账号 ID>` 与组织角色注入 [Auth Proxy](https://grafana.com/docs/grafana/latest/setup-grafana/configure-access/configure-authentication/auth-proxy/) 请求头。Grafana 所在网络只接入受信组件。可通过 `AIRIM_GRAFANA_PROXY_CIDRS` 进一步限制 Swarm 的代理来源，填写 Grafana 实际看到的 IP 或网段。不要把此网络作为通用接入网络。Viewer 可对可见数据源执行查询，默认只预置 Prometheus。Traces 和 Logs 独立使用 [VictoriaLogs](../logging.md#63-管理平台查询)，admin 分别校验 `admin.infra.traces.read` 和 `admin.infra.logs.read`。

## 验收

- 运行 `node infra/deploy/grafana/check.mjs` 检查菜单和生成物。对可访问的测试 Prometheus 设置 `PROMETHEUS_URL` 后重跑，脚本会实际执行各看板查询。等两次采集并先访问一次网关。
- Prometheus Targets 中检查 `airim-rpc`、`postgres` 和 `containers`。核对 `pg_up`、`airim_gateway_requests_total` 与 `container_memory_working_set_bytes`。采集器本身正常但无容器数据时，检查项目标签、容器运行时套接字和 cAdvisor 的 Docker 注册日志。
- 使用具有运维读取权限的账号打开看板，核对 URL 中的服务和实例筛选。注销管理台后再次刷新看板应被拒绝。错误 403 时核对权限及入口 Host、Origin，502 时检查 Grafana 和 PG，503 时检查 gateway 与 admin 的路由及健康状态。
