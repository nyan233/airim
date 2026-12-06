# airim

airim 是使用 Go 和 littlerpc 的即时通讯项目。当前基础设施包含 database、metakv、nameserver、gateway 和 storage。

## 从源码启动

在已安装 Docker Engine 和 Docker Compose 的主机上，从仓库根目录执行：

```sh
cd infra/deploy
docker compose build
docker compose up -d --pull never --wait
docker compose ps
```

默认网关在 `127.0.0.1:8080`，storage 在 `127.0.0.1:8081`，内部 RPC 仅在 Compose 网络内监听。可在同一目录使用 CLI 验证写入和读取：

```sh
docker compose exec metakv metakvctl put greeting hello
docker compose exec metakv metakvctl get greeting
```

## 开发与部署

- 在仓库根目录运行 `go -C infra test ./...` 执行 Go 测试。编译服务可直接使用仓库中的 PB 生成物。修改 proto 并重新生成时需要 `protoc` 和 `protoc-gen-go`。
- 使用已发布镜像部署时，设置 `AIRIM_IMAGE_PREFIX`（含末尾的斜线）和 `AIRIM_VERSION`，在 `infra/deploy/` 执行 `docker compose pull` 和 `docker compose up -d --wait`。本地构建的默认标签为 `airim/<服务名>:dev`。
- 运维 SQL 和申请上传通道分别通过 `AIRIM_DATABASE_RAW_TOKEN`、`AIRIM_STORAGE_APPLY_TOKEN` 配置凭证。对外部署 storage 时将 `AIRIM_STORAGE_PUBLIC_URL` 设为客户端能访问的 HTTPS 地址，并配置相应的反向代理。

目录约定、RPC 契约、代码生成及服务运维见 [infra 文档](infra/README.md)。各服务的监听端口见 [services.json](services.json)。
