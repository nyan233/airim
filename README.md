# airim

airim 是使用 Go 和 littlerpc 的即时通讯项目。当前基础设施包含 database、metakv、nameserver、gateway 和 storage；业务服务目前包含 user（注册/登录、会话、用户资料与头像上传）。

## 从源码启动

在已安装 Docker Engine 和 Docker Compose 的主机上，从仓库根目录执行：

```sh
cd infra/deploy
docker compose build
docker compose up -d --pull never --wait
docker compose ps
```

默认网关在 `127.0.0.1:8080`，storage 在 `127.0.0.1:8081`，内部 RPC 仅在 Compose 网络内监听。网关默认只开放 user 服务的注册/登录/资料/头像接口，storage 等 infra RPC 仅在内网可达；例如：

```sh
curl -fsS -H 'Content-Type: application/json' -X POST http://127.0.0.1:8080/api/user/Register \
  -d '{"account":"alice_1","password":"password123","name":"Alice"}'
```

可在同一目录使用 CLI 验证 metakv 写入和读取：

```sh
docker compose exec metakv metakvctl put greeting hello
docker compose exec metakv metakvctl get greeting
```

## 开发与部署

- 在仓库根目录运行 `go -C infra test ./...` 执行基础设施 Go 测试；业务服务（如 user）运行 `go -C service/<服务名> test ./...`。编译服务可直接使用仓库中的 PB 生成物。修改 proto 并重新生成时需要 `protoc` 和 `protoc-gen-go`。
- 正式部署目标改为 Docker Swarm，扩容边界与迁移安排见 [部署设计](infra/deploy/README.md)；Swarm stack 尚待实现。当前 Compose 用于本地开发和单机联调，使用已发布镜像时设置 `AIRIM_IMAGE_PREFIX`（含末尾的斜线）和 `AIRIM_VERSION`，在 `infra/deploy/` 执行 `docker compose pull` 和 `docker compose up -d --wait`。本地构建的默认标签为 `airim/<服务名>:dev`。
- 维护 SQL 通过内网 `database.Raw` 执行（服务端不限制语句类型，建表/改表是约定用法）；申请上传通道通过 `AIRIM_STORAGE_APPLY_TOKEN` 配置凭证，user 服务启动时会通过 Raw 创建自己的表，代用户申请头像上传通道时复用同一个 `AIRIM_STORAGE_APPLY_TOKEN`。对外部署 storage 时将 `AIRIM_STORAGE_PUBLIC_URL` 设为客户端能访问的 HTTPS 地址，并配置相应的反向代理。

目录约定、RPC 契约、代码生成及服务运维见 [infra 文档](infra/README.md)；user 服务的接口、存储与头像流程见 [user 服务文档](service/user/README.md)。各服务的监听端口见 [services.json](services.json)。
