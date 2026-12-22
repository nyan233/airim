# airim

airim 是使用 Go 和 littlerpc 的即时通讯项目。当前业务服务包括账号与设备会话 `user`、联系人 `contact`、私聊与群聊 `message`、语音与视频通话 `call`、群组 `group`、媒体 `media`、设备公开密钥 `key`、朋友圈 `timeline`、机器人 `bot` 和管理服务 `admin`。

[IM 业务架构](docs/IM_ARCHITECTURE.md) · [SeaweedFS 与 S3 存储设计](docs/STORAGE.md) · [Timeline 朋友圈](docs/TIMELINE.md) · [机器人接入](service/bot/README.md) · [机器人框架设计](docs/BOT_PLATFORM.md)

[cronjob 定时任务](infra/cronjob.md) · [master 多副本选主](infra/master.md)

[10 万设备在线私聊压测](docs/IM_DM_100K_35.md) · [直连 PostgreSQL 复测](docs/IM_DIRECT_PG_35.md) · [历史压测](docs/IM_LOAD_TEST.md)

## 本地开发启动

Go TUI 可连接本地网关，在两个终端中注册、添加联系人和聊天。Go、原生应用和浏览器共用客户端核心库。[客户端使用与构建](client/README.md)

本地联调使用单节点 Docker Swarm。先按 [Swarm 部署说明](infra/deploy/README.md#发布与启动) 准备镜像、外部 PostgreSQL、密钥和节点标签，单机同时设置 infra 和 business 标签。将 `AIRIM_DATA_NODE` 设为该节点 ID，`AIRIM_STORAGE_PUBLIC_URL` 设为客户端可达的文件入口（例如 `http://localhost:8081`）。在 Swarm manager 上加载部署环境变量后，从仓库根目录执行以下命令。

```sh
docker stack deploy --with-registry-auth \
  -c infra/deploy/stack.yaml -c infra/deploy/stack.local.yaml "$AIRIM_STACK_NAME"
docker stack services "$AIRIM_STACK_NAME"
docker stack ps "$AIRIM_STACK_NAME" --no-trunc
```

网关和全部业务服务需配置相同的 `AIRIM_RPC_IDENTITY_KEY`，长度至少 32 字节。升级旧环境前请阅读[会话切换说明](infra/deploy/README.md)。

本机网关在 `127.0.0.1:8080`，storage 在 `127.0.0.1:8081`，MQTT WebSocket 在 `localhost:17748/mqtt`。业务 API 通过网关提供，内部 RPC 走 Swarm overlay 网络。新账号注册需要一次性邀请码，请先在[管理台](http://localhost:8082/admin/)的「邀请码」页生成。邀请码为 64 位加密随机数编码成的 16 位十六进制字符串，每个码只可成功注册一次，可在使用前禁用。下面将 `<invitation_code>` 替换为实际邀请码，设备标识用于启用 MQTT 和消息补拉。

```sh
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/Register \
  -d '{"account":"alice_1","password":"password123","name":"Alice","device_instance_id":"alice-demo-terminal","invitation_code":"<invitation_code>"}'
```

单节点任务就绪后，可按 [Swarm 服务标签](https://docs.docker.com/reference/cli/docker/container/ls/#label)找到本机的 metakv 容器，使用 CLI 验证写入和读取。

```sh
metakv_id=$(docker ps --quiet --filter "label=com.docker.swarm.service.name=${AIRIM_STACK_NAME}_metakv")
docker exec "$metakv_id" metakvctl put greeting hello
docker exec "$metakv_id" metakvctl get greeting
```

## 开发与部署

管理台页面由独立 adminweb HTTP provider 提供，API 统一转发到 gateway。单节点 Swarm 部署后可访问[本地管理台](http://127.0.0.1:8082/admin/)。[adminweb 前端与发布说明](service/adminweb/README.md)。管理 API 通过业务网关访问，使用 ADMIN_SESSION_ID Header。IM 使用 IM_SESSION_ID Header。接口可见性和默认限流由 PB 声明，多网关通过 Valkey 共享额度，后台「接口限流」可修改或恢复配置。[网关设计](docs/GATEWAY.md)

### 服务端集成测试

GitHub Actions 在 Linux 上跑各 Go 模块的测试，然后构建镜像并启动独立的 Docker Compose 环境。集成测试从 HTTP 网关、MQTT WebSocket、storage HTTP 和独立 adminweb 页面服务验证私聊、群聊、附件授权、设备密钥、头像上传及管理操作。邀请码集成测试覆盖生成、权限、停用和重复使用；消息与客户端测试通过管理 API 自动领取独立邀请码。测试失败时输出容器状态和日志。

在装有 Go、Docker Compose、OpenSSL、curl 和 jq 的 Linux 环境下，从仓库根目录运行。

```sh
bash infra/deploy/test-compose.sh
```

测试脚本为每次运行创建独立的 Compose 项目，退出时清理测试容器、卷和镜像。默认网关、storage、MQTT 和 adminweb 页面端口分别为 18080、18081、17749 和 18082，可用 `AIRIM_CI_GATEWAY_PORT`、`AIRIM_CI_STORAGE_PORT`、`AIRIM_CI_MQTT_PORT` 和 `AIRIM_CI_ADMIN_PORT` 覆盖。

CI 额外在回环地址开放 PostgreSQL 端口 18522（`AIRIM_CI_PG_PORT` 可覆盖），执行邀请码真实事务的并发与回滚测试。CI 也会在回环地址开放 Valkey 端口 18679（`AIRIM_CI_VALKEY_PORT` 可覆盖），验证原子共享限流。Swarm 不发布这两个测试端口。

sokv 在 Linux 使用 `io_uring`。测试环境以固定版本的 Moby 默认 seccomp 配置为基础，仅为 `metakv` 容器开放三个所需的队列调用。运行测试的 Linux 内核需要支持 `io_uring`。[Docker seccomp 文档](https://docs.docker.com/engine/security/seccomp/)

### 构建与发布

- 在仓库根目录运行 `go -C infra test ./...` 执行基础设施 Go 测试；业务服务（如 user）运行 `go -C service/<服务名> test ./...`。编译服务可直接使用仓库中的 PB 生成物。修改 proto 并重新生成时需要 `protoc` 和 `protoc-gen-go`。
- 本地联调和正式部署统一使用 Docker Swarm。镜像发布、日志指标、持久卷配置及扩容边界见 [Swarm 部署说明](infra/deploy/README.md)。
- [对象存储方案](docs/STORAGE.md#docker-swarm-部署架构)选用 SeaweedFS 作为本地和自建后端，云上可接 COS、OSS 或 Amazon S3。`storage` 经 S3 API 访问私有桶，文件内容不进入 PostgreSQL。部署前请准备[密钥与桶](infra/deploy/README.md#seaweedfs-与-s3-部署)。
- 管理员通过「系统运维 → 对象存储」设置 IM 和后台资源各自的写入目标。`media` 负责头像、聊天附件和动态，客户端上传前加密。`AIRIM_STORAGE_PUBLIC_URL` 需指向客户端可访问的 HTTPS 文件入口。

目录约定、RPC 契约、代码生成及服务运维见 [infra 文档](infra/README.md)。各服务的接口和端口见 [user](service/user/README.md)、[contact](service/contact/README.md)、[message](service/message/README.md)、[call](service/call/README.md)、[group](service/group/README.md)、[media](service/media/README.md)、[key](service/key/README.md)、[admin](service/admin/README.md) 和 [services.json](services.json)。
