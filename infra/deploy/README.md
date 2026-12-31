# Swarm 部署与扩容

本地联调和正式部署统一使用 Docker Swarm。[stack.yaml](stack.yaml) 包含业务服务和基础设施，以及 Grafana、Prometheus、cAdvisor、PostgreSQL exporter、Vector 和 VictoriaLogs。单节点联调叠加 [stack.local.yaml](stack.local.yaml)，启动命令见[本地开发启动](../../README.md#本地开发启动)。首次部署和旧栈升级前，先准备 [监控数据库、密钥与入口](MONITORING.md)。

## 发布与启动

在已初始化的 Linux Swarm 上运行以下流程。镜像仓库需要能从所有工作节点访问。构建平台按集群节点架构设置。

```sh
export AIRIM_STACK_NAME=airim
export AIRIM_IMAGE_PREFIX=registry.example.com/airim/
export AIRIM_VERSION=your-release-tag
export AIRIM_DATA_NODE=your-swarm-node-id
export AIRIM_IM_HOST=im.example.com AIRIM_ADMIN_HOST=admin.example.com
export AIRIM_RT_HOST=rt.example.com AIRIM_OBJECTS_HOST=objects.example.com
export AIRIM_OPS_CIDRS=192.0.2.0/24  # 替换为实际运维网段
export AIRIM_EDGE_FULLCHAIN_FILE=/secure/path/to/fullchain.pem AIRIM_EDGE_KEY_FILE=/secure/path/to/key.pem
export AIRIM_STORAGE_S3_READ_FILE=/secure/path/to/read AIRIM_STORAGE_S3_WRITE_FILE=/secure/path/to/write
# 由运维系统提供以下文件的绝对路径。内容不写入仓库。
export AIRIM_STORAGE_KEY_FILE AIRIM_STORAGE_APPLY_TOKEN_FILE AIRIM_STORAGE_ADMIN_TOKEN_FILE
export AIRIM_MEDIA_STORAGE_KEY_FILE AIRIM_MEDIA_INSPECT_TOKEN_FILE
export AIRIM_CONFIG_REVISION=1
export PGHOST=pg.example.com PGUSER=airim PGPASSFILE=/secure/path/to/pgpass
export AIRIM_GRAFANA_PG_PASSWORD_FILE=/secure/path/to/grafana_pg
export AIRIM_EXPORTER_PG_PASSWORD_FILE=/secure/path/to/exporter_pg
export AIRIM_GRAFANA_SECRET_KEY_FILE=/secure/path/to/grafana_key
export AIRIM_MONITOR_KEY_FILE=/secure/path/to/monitor_key
export AIRIM_VALKEY_PASSWORD="$(openssl rand -hex 32)"
export AIRIM_RPC_IDENTITY_KEY="$(openssl rand -hex 32)"

# 给节点打放置标签；同一节点可以同时承载基础设施和业务服务。
docker node update --label-add airim.infra=true <infra-node-id>
docker node update --label-add airim.ingress=true <ingress-node-id>
docker node update --label-add airim.role=business <business-node-id>

# 在镜像构建环境执行。
for service in metakv mq mqtt storage permission cronjob user contact syspush timeline group media key message call bot admin gateway rpc-metrics; do
  docker buildx build --platform linux/amd64 --push \
    --build-arg SERVICE="$service" \
    -f infra/deploy/Dockerfile -t "${AIRIM_IMAGE_PREFIX}${service}:${AIRIM_VERSION}" . || exit
done
docker buildx build --platform linux/amd64 --push \
  -f infra/deploy/web.Dockerfile -t "${AIRIM_IMAGE_PREFIX}web:${AIRIM_VERSION}" .
docker buildx build --platform linux/amd64 --push \
  -t "${AIRIM_IMAGE_PREFIX}grafana:${AIRIM_VERSION}" infra/deploy/grafana

# 多节点先创建下文所述的 airim-file-origin 网络，再部署应用与 SeaweedFS。单节点将 stack.origin.yaml 换为 stack.local.yaml。
docker stack config -c infra/deploy/stack.yaml -c infra/deploy/stack.origin.yaml > /dev/null
docker stack deploy --with-registry-auth -c infra/deploy/stack.yaml -c infra/deploy/stack.origin.yaml "$AIRIM_STACK_NAME"
docker stack services "$AIRIM_STACK_NAME"
docker stack ps "$AIRIM_STACK_NAME" --no-trunc
```

用 `docker node ls` 获取数据节点 ID。当前清单将 metakv、MQ、Prometheus 和 VictoriaLogs 固定在该节点，节点不可用时等待恢复。迁移既有数据时，先停写并备份源卷，再在目标节点恢复到对应的 stack 数据卷，最后启动任务。Vector 缓冲卷由每个节点各自维护。

基础设施服务使用 `airim.infra=true` 标签，业务服务使用 `airim.role=business` 标签；单节点初始部署时可在同一节点同时设置基础设施、业务与入口三个标签。数据服务仍额外受 `AIRIM_DATA_NODE` 约束。

同一次发布使用相同的 stack 名称变量与命令参数。修改 `services.json`、Traefik 规则、TLS 证书、签名密钥、Vector 或 Prometheus 的配置后递增 `AIRIM_CONFIG_REVISION`，以创建新版本的 Swarm config。更新前保留配套版本以供回滚。 [Swarm 配置轮换](https://docs.docker.com/engine/swarm/configs/)

## Web 与 HTTPS 入口

[入口架构](../../docs/WEB_INGRESS.md)默认使用四个独立域名。证书须覆盖四个名字，DNS 指向能保留客户端地址的四层负载均衡。Traefik 仅发布 443，使用 [File Provider](traefik/routes.toml) 与 Swarm VIP。运维网段用逗号分隔。入口不读取 Docker Socket。管理 API 使用 `ADMIN_SESSION_ID`，IM 使用 `IM_SESSION_ID`。

[web](web.Dockerfile) 运行 `ddio/http`，按 [web.toml](web.toml) 区分站点。管理台在 `https://admin.example.com/static/adminweb/`，IM 位于 `https://im.example.com/static/imweb/`。TLS 到 Traefik 结束，集群内按 HTTP 转发。为 `AIRIM_EDGE_API_SUBNET` 和 `AIRIM_EDGE_GRAFANA_SUBNET` 预留独立网段，默认分别为 `10.226.10.0/24` 和 `10.226.11.0/24`。它们同时决定 gateway 和 Grafana 接受的代理来源。不得将其他业务服务加入这两个网络。

镜像构建后可运行 `bash infra/deploy/test-ingress.sh`。脚本按 `AIRIM_IMAGE_PREFIX` 和 `AIRIM_VERSION` 选择 web 镜像，或通过 `AIRIM_WEB_TEST_IMAGE` 指定。它使用独立 Docker 网络、临时证书、回环端口和模拟上游，不连接线上服务。依赖 Bash、Docker、OpenSSL 和 Python 3。

只跑本地 Compose 时，Traefik 将 `http://127.0.0.1:8082/` 交给管理台，将 `http://localhost:8082/` 交给 IM。普通开发配置关闭监控。回环端口仅供开发和集成测试，完整监控链路用 [HTTPS 叠加配置](MONITORING.md)。

### 局域网单 IP 部署

内网没有 DNS 时，给入口节点或内网负载均衡分配固定私有 IPv4。证书的 IP SAN 必须包含这个地址，并让浏览器和原生客户端信任签发机构。单节点在原清单后叠加 [stack.lan.yaml](stack.lan.yaml)。多节点使用独立的文件栈时，将下例的 `stack.local.yaml` 换为 `stack.origin.yaml`。

```sh
export AIRIM_LAN_IP=192.168.10.20
export AIRIM_OPS_CIDRS=192.168.10.0/24
docker stack deploy --with-registry-auth \
  -c infra/deploy/stack.yaml -c infra/deploy/stack.local.yaml \
  -c infra/deploy/stack.lan.yaml "$AIRIM_STACK_NAME"
```

| 入口 | 访问地址 |
| --- | --- |
| IM Web、业务 API | `https://192.168.10.20/`、`https://192.168.10.20/api/` |
| 实时消息 | `wss://192.168.10.20/mqtt` |
| 管理台和 Grafana | `https://192.168.10.20:8443/`、`https://192.168.10.20:8443/grafana/` |
| 预签名对象传输 | `https://192.168.10.20:9443` |

仅向内网开放 TCP 443、8443、9443。8443 上的页面、API 和看板仍由 `AIRIM_OPS_CIDRS` 限制。只给入口发布端口，保留存储和监控的内网隔离。客户端使用 IM 根地址，管理台从自己的根地址跳转。端口变更需要同步签名、CORS、CSP 和代理回调配置。

[局域网入口](traefik/lan.toml)与域名模式共用[七条路由](traefik/routes.toml)。仅静态请求按监听端口将上游 Host 设为 `im.internal` 或 `admin.internal`，由 `ddio/http` 分配站点。这两个名字不用配置 DNS。API、Grafana 和对象请求保留外部 Host 与端口。浏览器的 Cookie 按主机和路径发送，端口无法隔离 Cookie。只在受控主机上使用此模式，避免在同一 IP 的其他 HTTPS 端口托管不受信的服务。

[单机辅助脚本](swarm-local.sh)检测到 `AIRIM_LAN_IP` 时自动叠加此配置。改动域名、IP、证书或入口配置时递增 `AIRIM_CONFIG_REVISION`，同步检查持久化的公开资源 URL。

## 语音与视频通话

`call` 通过现有 gateway 接收请求，经 MQTT 设备订阅下发事件。通话状态使用独立的 `call-valkey`，默认仅尝试直连。跨网络使用时按[通话服务部署说明](../../service/call/README.md#部署)添加 STUN、TURN 和临时凭据配置。

[群语音](../../docs/GROUP_VOICE.md)使用单独的 LiveKit 节点、密钥和媒体端口。按文档准备好节点、网络及密钥后，在已有栈配置上叠加 [stack.voice.yaml](stack.voice.yaml)。

## 网关目录与共享限流

PB 元数据决定 HTTP 路由，不再维护默认业务方法白名单。只有 biz 服务的 external RPC 可转发，admin 的外部 API 同样可经业务网关访问，其管理员会话与 IM 会话独立。`AIRIM_GATEWAY_METHODS` 可选且只能进一步缩小开放范围。

所有 gateway 实例通过内部 RPC 8083 接收服务目录注册，服务每 10 秒续期。`services.json` 新增了该端口，升级时需递增 `AIRIM_CONFIG_REVISION`，并重新生成和部署各服务；尚未上报元数据的旧节点不能接收 HTTP 转发。目录与限流覆盖保存在 metakv，不能通过公共 HTTP 调用 gateway 的配置 RPC。

Swarm 使用固定版本的官方 Valkey 镜像，只供内部网络访问，不发布 6379。默认内存上限 256 MiB，使用 noeviction，限流计数不做持久化。管理员配置不存 Valkey。所有部署都要配置 `AIRIM_VALKEY_PASSWORD`，使用本地脚本时在 `.swarm-local.env` 设置该变量。

网关通过 `AIRIM_GATEWAY_VALKEY_ADDR`（默认 `valkey:6379`）连接共享实例，密码通过 `AIRIM_GATEWAY_VALKEY_PASSWORD` 传入。`AIRIM_GATEWAY_TRUSTED_PROXY_CIDRS` 默认空；只有明确可信的代理来源才允许解析转发 IP。Swarm ingress 或反向代理可能改变来源 IP，应按实际入口拓扑配置，不能信任任意客户端传入的 X-Forwarded-For。

Gateway、User、Admin 和 Bot 使用共享的 [session 包](../session/README.md) 直接读写 Valkey。MQTT 复用同一连接配置保存防重放记录和设备缓存。部署清单为这些服务设置 `AIRIM_SESSION_VALKEY_ADDR`（默认 `valkey:6379`）和 `AIRIM_SESSION_VALKEY_PASSWORD`（取自 `AIRIM_VALKEY_PASSWORD`）。会话与限流的地址、密码相同时，Gateway 复用限流连接。无需为 Session 部署进程或分配端口。

### 会话升级与签名密钥

1. 为每个环境生成独立的 `AIRIM_RPC_IDENTITY_KEY`，至少 32 字节。首次部署可用上面的 OpenSSL 命令，后续从密钥管理系统加载相同值。同一环境的所有网关及业务副本必须使用同一值。缺少有效密钥时网关拒绝启动，业务服务无法验证身份。测试脚本为隔离环境单独生成。
2. 暂停外部流量，部署新版业务服务及网关并核对服务注册。旧版网关转发令牌，新版转发签名身份，不能混用。旧节点退出后等待目录更新，租约最长 45 秒。核对登录可以匿名调用，未登录访问 `user/GetMyProfile` 返回 401，登录后返回 200，再恢复流量。
3. 新版只读取 `airim:session:v2:`。v1 限流记录可能包含已注销的会话，不可直接复制。IM 用户、管理员和商户需要重新登录，商户需要轮换机器人程序令牌。v1 的短期记录自然到期，长期令牌的旧键可在确认不回滚后另行清理。

当前清单的 Valkey 为单实例，未开启持久化。重启会丢失会话映射、短期额度、MQTT 设备缓存和防重放记录。上线前应评估持久化、容量和恢复策略。运行中监测 Valkey 总内存，noeviction 下写入失败会导致会话签发、限流或 MQTT 新连接失败。限流协议详情见[网关设计](../../docs/GATEWAY.md)。

## Message 分库升级

### PostgreSQL

业务服务、permission、cronjob 和 MQTT 直接访问 PG。Swarm 使用外部 PostgreSQL，提前创建 `database` 和 `message` 并授予普通应用账号建表、建索引、序列和读写权限。设置 `PGHOST`、`PGUSER`、`PGPASSFILE`，可选 `PGPORT`（5432）、`PGSSLMODE`（verify-full）。pgpass 文件需同时匹配两个库，Swarm 将其挂载为 secret。更新凭据时使用新的 secret 版本。按[连接预算](../database/README.md)设置 `AIRIM_PG_MAX_OPEN`，扩容时注意所有副本的连接数之和。

单节点 Swarm 也连接外部 PostgreSQL。[CI 集成测试](test-compose.sh)单独创建隔离的 PostgreSQL 容器和测试库，测试端口仅绑定宿主回环地址。

手动预建表或恢复备份时，用服务的 `PGUSER` 执行迁移，或在迁移后核对新表的所有者和实际权限。`CREATE TABLE IF NOT EXISTS` 会跳过已有表，即使服务账号无法查询它。升级[私聊默认设置](../../service/user/preferences.go)后，在主库用应用账号执行以下查询，三项都应为 `true`。

```sql
SELECT current_user,
       has_table_privilege('public.user_chat_defaults', 'SELECT') AS can_read,
       has_table_privilege('public.user_chat_defaults', 'INSERT') AS can_insert,
       has_table_privilege('public.user_chat_defaults', 'UPDATE') AS can_update;
```

用已有测试会话分别调用私聊的 `message/GetReadState` 和 `user/GetConversationPreferences`，核对业务状态。即使 HTTP 返回 200，`user/-1` 仍表示失败。此时按请求 ID 查用户服务的 `GetChatPolicy` 或偏好查询日志，若出现 `SQLSTATE 42501`，先核对出错表的权限。

切换前备份原库。旧 PG 已按相同规则分表时直接沿用，主库有未迁移的旧表时按 [Message 迁移步骤](../../service/message/README.md#存量消息迁移) 处理。sokv 数据卷需另行导入 PG。保留旧卷和回滚镜像，停止旧写入，更新所有调用方、注册表和配置版本，验收后移除旧 database 任务。仅重新部署 stack 时注意旧任务可能仍在运行。

## 日志与指标

Vector 以 `global` 模式在每个可调度的 Linux 节点运行，收集当前 stack 标记的容器日志，通过 overlay 发送给 VictoriaLogs。admin 保留独立的日志查询权限。Grafana 通过内部地址 `http://prometheus:9090` 查询指标。gateway 和其他服务共用逐实例 RPC 采集路径。Prometheus 通过 `tasks.cadvisor` 抓取每个节点的容器指标。[日志查询](../logging.md) · [监控部署](MONITORING.md) · [指标说明](../metrics/README.md)

## 编排与服务发现

本版本移除了 nameserver。旧客户端依赖旧服务登记，新客户端依赖 DNS，新网关还会校验任务身份。升级前停流并保留数据卷，递增 `AIRIM_CONFIG_REVISION`，协调升级全部 RPC 进程和采集器。先确认 metakv、PostgreSQL、MQ 就绪，再确认其余任务健康。旧进程在混用期间可能因找不到已切换的依赖而退出。核验监控目标、网关业务响应和 MQTT 路由后，移除旧 nameserver 并恢复流量。

Swarm 负责节点调度、声明的副本数、故障任务重启、滚动更新、回滚、overlay 网络和外部入口分流。副本数由部署清单或运维命令调整；按负载自动扩缩容需要另行实现。业务 RPC 通过 Swarm DNS 发现节点，调用权限、日志及 header 传播仍由 infra 公共 RPC 模块处理。[Swarm mode](https://docs.docker.com/engine/swarm/)

Swarm 仅在带 `airim.ingress=true` 标签的节点上以 host 模式发布 443。内部 RPC 继续使用实例发现，Web 上游通过 VIP 连接。

Swarm 清单设置 `AIRIM_DISCOVERY_MODE=swarm`，进程按需解析 `tasks.<service>`，按 `services.json` 中的 RPC 端口随机直连任务。`AIRIM_<SERVICE>_HOST` 可指定带栈名前缀的服务名。检查时从同一 overlay 网络查询 `getent ahostsv4 tasks.mqtt`，核对任务 IP 与副本数。直接解析 `mqtt` 得到的 VIP 无法标识某个设备所在的任务。

`AIRIM_NODE_ID` 对可扩容服务使用服务名和槽位号，单实例服务保持原有稳定 ID。MQTT、网关和采集器通过任务原有 RPC 端口读取节点身份，避免依赖 DNS 顺序或任务名格式。MQTT 通过节点 ID 和连接 ID 校验设备路由。地址缓存每 3 秒刷新，替换期间可能短暂不可达。详见[服务发现](../README.md#服务发现)。

## 各服务的扩容边界

启用 [cronjob](../service/cronjob/README.md) 时同步发布含 `cronjob/rpc` 端口 `5167` 的 `services.json`，Swarm 需递增 `AIRIM_CONFIG_REVISION`。先确认 PostgreSQL、metakv 和 MQ 可用。先升级 Message、Media、Storage 的执行器，再发布 cronjob、admin 和 adminweb。保留 metakv 租约版本和数据库中的调度任期。首次创建的 `message.expire_streams`、`storage.expire_uploads` 和 `media.recover_uploads` 从下一个计划点开始执行。核对管理台里的时区与下次运行时间，原本按非 UTC 零点执行的环境需调整消息流计划时区。管理员可用 `cronjob.probe` 验证分片与接管。

默认构建保留 MQTT 和本机通知。只有部署 [FCM 可选配置](../../docs/SYSTEM_NOTIFICATIONS.md#部署与验证) 后，Message、Contact 和管理台才会把已确认离线的设备交给 syspush。

User、Contact、Timeline 启动时分别为 `user.notifications.v1`、`contact.notifications.v1`、`timeline.notifications.v1` 注册 MQ 订阅。Storage 和 Media 沿用 `storage.uploads`，Media 负责注册 `media-uploads` 订阅。切换时避免让旧实例和新实例同时消费补发表，确认新订阅已生效并检查积压。

所有服务迁移首版先运行一个副本，逐项验收后再开放扩容。

| 服务 | 副本策略 | 扩容前提 |
| --- | --- | --- |
| gateway | 首批支持多副本 | 无本地业务数据；统一入口分流、停机排空及失败处理验收通过 |
| [cronjob](../service/cronjob/README.md) | `AIRIM_CRONJOB_REPLICAS` 默认 2 | 共用 metakv 和 PostgreSQL，一个副本调度，全部副本接受管理请求和探针执行 |
| user 及其他无状态业务服务 | 支持按需扩容 | 共享 PostgreSQL；实例地址、异常节点清理、并发初始化及业务幂等验收通过 |
| permission | 可按无状态服务扩容 | 角色与主体绑定共享 PostgreSQL；无本地授权缓存，需完成实例发现及异常节点清理适配 |
| PostgreSQL | 外部实例 | 连接、备份与高可用由 PG 独立管理 |
| metakv | 固定一个副本 | 自有 sokv 数据，当前没有复制或共识能力 |
| mq | 固定一个副本 | 单节点持久化日志及运行所有权；不能将独立副本作为一个逻辑队列扩容 |
| mqtt | Swarm 支持多副本，`AIRIM_MQTT_REPLICAS` 默认 1 | 各副本使用独立槽位 ID 和可直达的任务地址，共用 PostgreSQL、Valkey 和 metakv，保持主机时钟同步 |
| storage | 默认一个副本 | 通过 `AIRIM_STORAGE_REPLICAS` 设置数量。任务条件更新和确认由 PostgreSQL 协调 |

Swarm 维持副本数不等于数据复制。有本地持久化数据的服务使用独立数据卷，并固定到拥有该卷的节点。默认 local volume 不会自动迁移数据；不能让持久化服务在另一台机器上创建同名空卷后被当作恢复成功。每个存储服务的放置标签只绑定一个数据节点。数据节点故障时服务等待恢复，或经过备份恢复/数据迁移后再变更放置约束。[Swarm 服务的数据卷](https://docs.docker.com/engine/swarm/services/#data-volumes)

### SeaweedFS 与 S3 部署

隔离的 Compose 联调可在 `compose.yaml` 之后叠加 [compose.s3.yaml](compose.s3.yaml)。需要 TLS 和监控时，再叠加 `compose.metrics.yaml`。设置 `AIRIM_SEAWEED_S3_FILE` 指向下述身份配置，给 storage 提供匹配的 `AIRIM_STORAGE_S3_READ` 和 `AIRIM_STORAGE_S3_WRITE`。默认通过 Traefik 的 `127.0.0.1:8333` 访问对象，浏览器可读取 ETag 和 Content-Range。修改 `AIRIM_OBJECTS_HTTP_PORT` 时同步更新 `AIRIM_STORAGE_S3_PUBLIC_URL`。HTTPS 配置只发布 Traefik 的 443 入口，签名改用对象域。

`storage:5538` 只提供内部 RPC。`AIRIM_OBJECTS_HOST` 决定外部签名 Host、两站 CSP 和对象路由。客户端按预签名请求，不能替换 Host、路径或查询串。媒体服务生成预览和核验文件时使用内网 S3 地址。确认与清理见[文件传输协议](../../docs/STORAGE.md)。

#### 共享密钥

在 Swarm manager 上设置下列变量，值为受保护文件的路径。所有文件分别生成，切勿放入 Git、镜像或日志。对同一用途的所有副本挂载同一个 Swarm secret。

| 路径变量 | 读取方 | 文件内容 |
| --- | --- | --- |
| `AIRIM_STORAGE_KEY_FILE` | storage | 32 随机字节的标准 Base64，封装对象存储凭据 |
| `AIRIM_STORAGE_S3_READ_FILE` | storage | 下载签名身份，单行 `access_id:secret`，只读 IM 私有对象 |
| `AIRIM_STORAGE_S3_WRITE_FILE` | storage | 上传签名身份，格式相同，允许写入两个私有桶 |
| `AIRIM_MEDIA_STORAGE_KEY_FILE` | media | 另外 32 随机字节的标准 Base64，封装每个文件的 AES 密钥 |
| `AIRIM_STORAGE_APPLY_TOKEN_FILE` | storage、media | IM 桶内网授权，独立随机令牌 |
| `AIRIM_STORAGE_ADMIN_TOKEN_FILE` | storage、admin | 管理配置与后台桶内网授权，独立随机令牌 |
| `AIRIM_MEDIA_INSPECT_TOKEN_FILE` | media、admin | 授权审计读取 IM 文件，独立随机令牌 |

封装密钥应随历史数据备份。替换厂商密钥时在管理页创建新的存储目标，保留仍有引用的凭据。在未完成旧数据重新封装前，不能替换已有的封装密钥。

#### 单机与多节点

单机叠加 [stack.local.yaml](stack.local.yaml)，运行一个 `weed server -s3`。`storage` 和 `media` 使用 `file-origin`，Traefik 通过 `edge-objects` 连接 S3。单机和多节点的 `AIRIM_VOLUME_MAX` 默认均为每个卷服务 32 个卷。为元数据、各桶和副本预留可写卷与磁盘空间。新增目标的连接测试失败时，检查 Master 和 Volume Server 日志中是否有 `failed to find writable volumes`，确认容量后再切换。

单机和多节点都要提供以下两个 secret 文件。

- `AIRIM_SEAWEED_FILER_FILE` 指向 `filer.toml`。用当前镜像的 `weed scaffold -config=filer` 模板，仅启用 `[postgres2]`，保留建表模板。指向已有 PostgreSQL 的独立库 `seaweedfs_filer` 和登录角色 `seaweedfs_filer_rw`，只授予该库所需权限。Filer 使用 `saveToFilerLimit=0`，文件内容保存在 Volume Server。[Valkey 临时库](../../docs/STORAGE.md#复用-postgresql-与-valkey)按需启用。
- `AIRIM_SEAWEED_S3_FILE` 指向 [S3 身份配置](https://github.com/seaweedfs/seaweedfs/wiki/S3-Credentials)。预建 `airim-im`、`airim-admin` 私有桶和 `airim-public` 公开桶。内网管理身份需要分片操作、读取、复制至公开桶及删除权限。下载和上传的签名身份须与上述文件分别一致，且和管理身份不同。匿名身份仅允许 `Read:airim-public`，禁止匿名列举、写入及私有读取。公开桶名可通过 `AIRIM_STORAGE_PUBLIC_BUCKET` 设置。测试环境的最小示例见 [test-compose.sh](test-compose.sh)。

多节点自建时使用独立 [SeaweedFS stack](stack.seaweedfs.yaml)。模板按同机架三台主机设计，复制策略为 `002`。把三台主机的 `airim.seaweed` 标签分别设为 `1`、`2`、`3`，至少两台主机设置 `airim.infra=true`。首次部署创建专用 overlay，之后复用。若使用自定义网络名，统一设置 `AIRIM_ORIGIN_NETWORK`。

```sh
docker network create --driver overlay airim-file-origin
export AIRIM_APP_STACK="$AIRIM_STACK_NAME"
docker stack deploy --with-registry-auth -c infra/deploy/stack.yaml -c infra/deploy/stack.origin.yaml "$AIRIM_STACK_NAME"
docker stack deploy -c infra/deploy/stack.seaweedfs.yaml airim-files
```

#### 配置与验收

1. 应用 stack 创建 `<应用 stack 名>_edge-objects`，文件 stack 的 S3 服务加入该网络。`AIRIM_APP_STACK` 必须与应用名称一致。管理端默认连接 `http://seaweedfs:8333`，其他内网地址须列入 `AIRIM_STORAGE_ENDPOINTS`。单对象域部署要求所有使用中的桶均能由同一 S3 网关寻址。单独改变云厂商目标不会自动改变外部入口。
2. 进入「系统运维 → 对象存储」，创建 IM 和后台目标，填写访问凭据、区域和桶，测试连接，填写原因后保存。服务通过 `config.NewJsonConfig` 订阅 `config/storage/object_storage`。观察各副本加载的版本，未配置时新上传不可用。
3. 上传一张头像和一个超过 6 MiB 的附件，检查旧链接和新上传的目标。模拟上传后客户端退出、MQ 暂时不可用和源站回执丢失。核对[自动确认](../../docs/STORAGE.md#自动确认与失败恢复)和[超时清理](../../docs/STORAGE.md#上传超时与清理)。
4. 本版本不兼容旧文件表和传输协议，开发测试使用新建的独立业务库。启动程序不会自动删除数据。

## 镜像、配置与启动

- 构建阶段沿用现有 Dockerfile，先生成各服务镜像并推送至所有节点可访问的镜像仓库，使用明确版本，发布时记录镜像 digest。`docker stack deploy` 不负责构建镜像，使用兼容其格式的独立 stack 清单，移除 Compose 专用的 `build` 和启动依赖配置。[Stack 部署](https://docs.docker.com/engine/swarm/stack-deploy/)
- 同一版本的 `services.json` 作为 Swarm config 挂载，容器内路径仍为 `/etc/airim/services.json`。内容变更时创建新版本的 config 并更新引用；服务镜像、清单和端口文件一起发布。私钥等敏感文件通过 secrets 挂载，服务配置须指向对应文件路径。
- Swarm 不按 Compose 的 `depends_on.condition: service_healthy` 排列启动。启动阶段依靠服务端重试、网关目录续租及 `deploy.restart_policy` 最终就绪。运行期依赖中断由调用方处理，不能只依赖容器重启。健康检查区分端口监听与业务可用；现有部分检查仅探测端口，需要在迁移验收中补齐。
- 默认采用 `stop-first` 更新和回滚，持久化服务保持一个副本，避免同一数据卷被并发打开。无状态服务满足就绪与排空条件后可采用 `start-first`。配置更新监控窗口及失败回滚策略；涉及存储格式变更时仍需显式备份和恢复流程。
- 域名模式仅向负载均衡开放入口节点的 TCP 443。局域网模式按上文放行三个入口端口。确认 `gateway`、`mqtt`、Grafana 和 S3 都没有公开宿主机端口。

### MQTT 扩容与升级

客户端使用 `AIRIM_MQTT_PUBLIC_URL` 指向的统一 WS/WSS 入口。Traefik 经 MQTT VIP 分配新连接。内部定向投递查询 `tasks.mqtt`，用 `AIRIM_NODE_ID` 匹配任务 IP，直接调用持有设备连接的 MQTT 进程。使用 host 端口的 `stack.local.yaml` 保持单副本。

所有 MQTT 副本必须连接同一个 Valkey，并与其保持时钟同步。首次从 PostgreSQL 防重放切换到 Valkey 时，新旧版本没有共享已用凭据。为避免窗口内重放，暂停新 CONNECT，停止旧副本，等最后一次成功验签的凭据全部过期后再开放新版入口。客户端时钟最多快 300 秒，签名再有效 300 秒，预留 601 秒即可。回滚或 Valkey 丢失记录时也应覆盖这段窗口。

新版本只迁移 `mqtt_devices`。在全部旧副本下线且不再需要回退后，可在主库执行 `DROP TABLE IF EXISTS mqtt_nonces;` 一并移除旧表和索引。服务启动时不会自动删表。

从旧版上下线事件方案升级时，先停止旧的 MQTT 发布者，等已有事件处理完，再一起切换 MQTT、user 及使用推送客户端的 message、contact、timeline 等服务。使用 `stop-first`，避免同一槽位有两个活跃实例。旧版投递端依赖已移除的 user 路由接口。确认旧实例退出后可停用旧订阅 `user.mqtt-presence.v1`。升级沿用原设备凭据和 `mqtt_devices`，旧表保留供回退。详见[设备缓存与升级](../service/mqtt/README.md#设备缓存与升级)。

## 运维约定

初期可用单节点 Swarm 建立部署流程；需要管理平面容错时使用三个 manager，并按容量加入 worker。管理平面可用性与 PostgreSQL、metakv、MQ 的数据可用性分别评估。[Manager 容错与多数派](https://docs.docker.com/engine/swarm/admin_guide/)

服务默认各运行一个副本，Vector 在每个可调度 Linux 节点运行一个任务。

```sh
# 扩容已完成多副本验收的服务，同时将目标副本数写回部署清单。
docker service scale airim_gateway=3
docker service logs --tail 100 -f airim_gateway

# 回滚单个服务，并将部署清单同步到回滚后的镜像及配置版本。
docker service rollback airim_gateway
```

发布验收检查任务收敛、应用健康、任务 DNS、监控目标及实际请求。滚动更新时验证排空、旧 IP 移除及新任务接收请求。备份分别覆盖 PostgreSQL、metakv、MQ、SeaweedFS 文件卷和封装密钥，以及配套镜像和配置版本。

## 迁移顺序与验收

1. 发布镜像并部署 stack，验证各任务收敛、HTTP 请求能到达 user、MQTT 能完成接入。用请求 ID 在 VictoriaLogs 查到跨任务日志，并在 Prometheus 核对各 RPC 节点及 gateway 任务的 `up`。
2. 补齐业务就绪检查，验证启动依赖暂不可用时能最终恢复，缩容或强制退出后客户端能更新任务列表。
3. 扩容 gateway 和无状态业务服务，验证请求分流、并发操作、缩容排空、滚动更新及回滚；无状态任务跨节点重建后能继续工作。
4. 验证 MQTT 跨实例接管和节点故障补同步。旧节点的延迟断开不能覆盖新连接，新路由必须持续收到通知。
5. 模拟数据节点离线，确认持久化服务不会以空数据卷在其他节点继续运行；通过既定恢复流程恢复原有数据及 MQ 消费进度。

首次上线时，通过以下命令检查每个 Linux 节点上的 Vector 任务和采集错误。按 [日志查询示例](../logging.md#63-管理平台查询) 验证一次请求的父子调用。

```sh
docker service ps --filter desired-state=running "${AIRIM_STACK_NAME}_vector"
docker service logs --since 10m "${AIRIM_STACK_NAME}_vector"
```

仓库验证使用 Docker CLI 的 `docker stack config` 校验渲染，使用 `vector validate` 和 `promtool check config` 校验采集配置。已用 Docker API 测试替身验证真实 Vector 到 VictoriaLogs 的采集和查询，并验证 Swarm 标签过滤。实际集群中的任务 DNS、跨节点网络、Docker socket 挂载和卷恢复需按上面的上线步骤验收。

## macOS 单节点测试环境

本机测试使用 Colima 的独立 `airim` profile（6 CPU、8 GiB 内存、40 GiB 容器数据盘），Docker context 为 `colima-airim`。容器、Swarm 配置和数据卷保存在这台 Linux VM 中。使用 `stack.local.yaml` 追加本地管理入口及较短的日志保留时间，生产清单保持原状。

本地 Swarm 同样通过 443 入口发布。四个域名均需解析到本机，配套本机信任的证书和运维网段。

本机脚本的 `build` 子命令用 `docker build` 逐个构建镜像，`up` 子命令通过 `docker stack deploy` 部署到 Swarm。安装工具时关闭 Homebrew 的安装后自动清理。

```sh
HOMEBREW_NO_INSTALL_CLEANUP=1 brew install colima docker docker-buildx
colima start airim --cpu 6 --memory 8 --disk 40 --vm-type vz --runtime docker --mount none --ssh-config=false
```

Docker CLI 在 `~/.docker/config.json` 的 `cliPluginsExtraDirs` 中加入 `/opt/homebrew/lib/docker/cli-plugins`，保留文件中其他设置。首次部署前，在专用引擎初始化 Swarm，并配置支持 `io_uring` 的 seccomp 默认规则。当前机器的 `/etc/docker/airim-seccomp.json` 使用与 `test-compose.sh` 相同的固定 Moby profile，只追加 `io_uring_setup`、`io_uring_enter` 和 `io_uring_register`。Colima profile 的 `docker.seccomp-profile` 指向该文件；该设置只影响专用 VM 中的 Docker 引擎。

`infra/deploy/.swarm-local.env` 保存本地镜像版本、访问地址、Swarm secret 的文件路径，权限为 0600，并已加入 Git 忽略。需要保留此文件和数据卷一起使用，不能每次部署重新生成媒体密钥。首次使用 root 管理员登录后立即修改初始密码。

本机通过 `AIRIM_BUILD_PROXY=http://192.168.5.2:7897` 将宿主机代理传给构建步骤，解决容器无法直连 Go 模块源的问题。此值只保存在本地 env 文件中；代理端口变化时同步修改，不需要代理时可去掉此设置。本地 Prometheus 固定为支持 ARM64 的 `v3.5.0`，指标和日志分别限制为 512 MB 和 1 GB，并保留 3 天。

从仓库根目录执行：

```sh
bash infra/deploy/swarm-local.sh build   # 构建本机 ARM64 镜像
bash infra/deploy/swarm-local.sh up      # 部署或更新单节点 stack
bash infra/deploy/swarm-local.sh status  # 查看副本状态
bash infra/deploy/swarm-local.sh logs admin
```

分别从管理域和 IM 域的 `/` 进入。前端热更新可独立运行 `npm run dev --prefix service/adminweb`，用 `ADMIN_API_URL` 设置上游。

暂停测试使用 `colima stop airim`；恢复使用 `colima start airim`。这两条命令保留 Swarm 和数据卷，无须重新构建或重新部署。`swarm-local.sh` 不执行删除 stack、清理镜像或删除数据卷的操作。
