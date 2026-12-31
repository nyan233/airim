<h1 align="center">
  <img src="client/web/src/airim.svg" alt="" width="40" height="40" align="top">
  AirIM
</h1>

<p align="center">
  <strong>用 Go 构建的开源即时通讯系统</strong><br>
  可自部署，支持桌面、手机和浏览器。
</p>

<p align="center">
  <a href="#快速体验">体验</a> ·
  <a href="#本地开发启动">部署</a> ·
  <a href="#消息如何送达">架构</a> ·
  <a href="#压测记录">压测</a> ·
  <a href="#开发与测试">开发</a> ·
  <a href="LICENSE">MPL-2.0</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/airim-web-dark.png">
  <img src="docs/images/airim-web-light.png" width="100%" alt="AirIM 网页版的「周末出逃小队」群聊，成员正在分享照片和徒步路线 PDF">
</picture>

## 快速体验

演示版自带上图中的群聊和附件，无需注册或部署后端。

准备 Node.js 24 或 22.12+、npm 和带标准 Protobuf 头文件的 `protoc`，从仓库根目录运行以下命令。

```sh
npm --prefix client/web ci
npm --prefix client/web run dev
```

打开 [127.0.0.1:5173/?demo=1](http://127.0.0.1:5173/?demo=1)。如果端口不同，在终端显示的地址后加上 `?demo=1`。试着在「周末出逃小队」里下载路线，或给「Air 助手」发消息。刷新页面会还原示例数据。

> [!TIP]
> 运行 `npm --prefix client/web run build:offline` 可以把演示打包成单个文件。将 `client/web/dist/offline/index.html` 复制到另一台电脑，用浏览器就能离线打开。

## 客户端与功能

- 在[网页版](client/web/README.md)用已有账号登录，添加好友、发起群聊，拖入图片或文件即可分享。
- [桌面端](client/desktop/README.md)支持 Windows 和 macOS，可在私聊中发起[一对一音视频通话](service/call/README.md)。发送[私密消息](docs/CLIENT_E2EE.md)时可选择接收设备，逐条启用端到端加密。
- [移动端](client/mobile/README.md)支持 Android 和 iOS，可以从相册分享照片、发布[朋友圈动态](docs/TIMELINE.md)，回到前台时自动补拉消息。
- 在[终端](client/README.md)里用命令注册、聊天、收发附件，或接入[示例机器人](service/bot/README.md#本机演示)体验流式回复。
- 在[管理台](service/adminweb/README.md)里分配角色、生成邀请码、调整接口限流、配置定时任务，按请求 ID 查日志和调用链。

桌面、移动和 Web 端支持[最多 50 人的群语音](docs/GROUP_VOICE.md)。部署时需要启用 LiveKit。

## 本地开发启动

已有 AirIM 服务，可以直接[用两个账号聊天](#用两个账号聊天)。第一次部署可使用单节点 Docker Swarm。如果只想验证后端改动，[集成测试](#开发与测试)会自动创建临时环境。

<details>
<summary><strong>在一台 Linux 主机上部署 AirIM</strong></summary>

1. 在支持 `io_uring` 的 Linux 上初始化 Docker Swarm。按[部署指南](infra/deploy/README.md#发布与启动)准备镜像和环境变量，在同一节点设置基础设施、业务和入口标签，将 `AIRIM_DATA_NODE` 设为该节点 ID。
2. 准备[外部 PostgreSQL](infra/deploy/README.md#postgresql)、[监控数据库和密钥](infra/deploy/MONITORING.md#swarm-部署与升级)以及 [SeaweedFS 存储桶和凭据](infra/deploy/README.md#seaweedfs-与-s3-部署)。所有网关和业务服务共用至少 32 字节的 [`AIRIM_RPC_IDENTITY_KEY`](infra/deploy/README.md#会话升级与签名密钥)。
3. 为 IM、管理台、实时消息和对象存储配置[域名与证书](infra/deploy/README.md#web-与-https-入口)。如果局域网没有 DNS，使用[单 IP 部署命令](infra/deploy/README.md#局域网单-ip-部署)，额外加载 `stack.lan.yaml`。

使用域名时，在 Swarm 管理节点加载部署变量，从仓库根目录运行以下命令。

```sh
docker stack deploy --with-registry-auth \
  -c infra/deploy/stack.yaml \
  -c infra/deploy/stack.local.yaml "$AIRIM_STACK_NAME"
docker stack services "$AIRIM_STACK_NAME"
docker stack ps "$AIRIM_STACK_NAME" --no-trunc
```

等各服务副本就绪，打开管理台（例如 `https://admin.example.com/`），按[首次登录说明](service/admin/README.md#登录与入口)修改管理员密码。上传头像或附件前，在「系统运维 → 对象存储」中[配置并验证写入目标](infra/deploy/README.md#配置与验收)。

</details>

### 用两个账号聊天

请管理员在「账号与权限 → 邀请码」生成两个一次性邀请码。准备好 [Go 工具链](client/go.mod)，把示例网址换成你的 IM 站点根地址，在仓库根目录打开两个终端，各运行一行。

```sh
go -C client run ./cmd/airim-tui -gateway https://im.example.com -state alice.pb
go -C client run ./cmd/airim-tui -gateway https://im.example.com -state bob.pb
```

1. 分别输入 `/register 账号 密码 邀请码 昵称`，昵称用 Alice 和 Bob。已有账号用 `/login 账号 密码`。
2. Alice 输入 `/find Bob`，用 `/profile 序号` 核对资料，再输入 `/apply`。Bob 用 `/requests` 查看申请，按返回的 ID 和版本输入 `/accept 用户ID 版本`。
3. 双方用 `/contacts` 找到对方，输入 `/peer 对方用户ID`，再输入一行文字发送。

要验证**离线同步**，让 Bob 输入 `/quit` 退出，Alice 再发一条消息。Bob 用原命令重启，重新选择 Alice，输入 `/history` 就能看到这条消息。两个 `.pb` 文件分别保存设备会话和消息缓存，请妥善保管。

## 消息如何送达

以通知只携带序号、需要补拉正文的情况为例。假设 Bob 的电脑刚同步到会话中的第 41 条消息。Alice 连发两条，Bob 的电脑只收到一次通知，为什么仍能看到两条消息？

```mermaid
sequenceDiagram
    participant A as Alice
    participant M as 消息服务
    participant B as Bob 的电脑
    A->>M: 发送「周六见」
    M-->>A: 返回序号 42
    A->>M: 发送「八点出发」
    M-->>A: 返回序号 43
    M-->>B: MQTT 通知更新到 43
    B->>M: 拉取序号 41 之后的消息
    M-->>B: 返回消息 42 和 43
```

每条消息都有会话内递增的 `msg_id`。[消息服务](service/message/send.go)把正文和序号一起提交到 PostgreSQL，再向 [MQ](infra/service/mq/README.md) 发布消息事件。两次更新进入同一个消费批次时，服务端可以[合并通知](service/message/push.go)，通过 [MQTT](infra/service/mqtt/README.md) 告诉 Bob 最新序号是 43。

在线通知也可以携带已提交的消息。客户端直接应用连续的消息，遇到缺口时按设备游标补拉。 Bob 的电脑从 41 继续，手机离线后重连也从自己的位置继续。两台设备分别记录[同步进度](client/core/sync.go)，共享账号的[已读状态](service/message/read.go)。

- 如果 Alice 发送超时，客户端用原 `client_msg_id` 和原内容重试。消息已写入时，服务端返回同一个 `msg_id`。
- [群聊](service/message/README.md#群聊推送)也只存一份会话消息。小群按成员查找在线设备，大群完成订阅切换后由各 MQTT 节点通知本机订阅者。
- [图片和文件](docs/STORAGE.md)由客户端取得授权后直传 S3，消息里保存资源引用。

## 压测记录

单台开发机运行服务端，10 万台模拟设备同时在线。下表的发送速率按所有会话合计。点击场景查看测试配置和原始数据。

| 场景 | 条/秒 | 通知数 | P95 (ms) |
| --- | ---: | ---: | ---: |
| [私聊](docs/IM_DM_NO_ECHO_35.md) | 450 | 81,000 | 490.1 |
| [百人群](docs/IM_GROUP_SMALL_100K_35.md) | 75 | 297,000 | 80.8 |
| [五千人群](docs/IM_GROUP_100K_35.md) | 1.5 | 299,940 | 199.3 |

私聊测了 3 轮，每轮 60 秒。两组群聊分别跨群轮发 40 秒。P95 从发起 HTTP 请求算到收到 MQTT 通知，未计入正文补拉和界面渲染。通知数包含停发后收到的部分。

> [!NOTE]
> 五千人群这一档，20 个群合计发送 60 条消息，每条对应 4,999 份通知。提高到每秒 2 条时出现了掉线。这些短测结果仅适用于报告中的环境和负载。

消息投递的后续对照实验包括 [MQTT 正文直推](docs/IM_CONTENT_PUSH_35.md)、[MQ 携带正文](docs/IM_MQ_BODY_35.md)、[峰值与积压](docs/IM_MQ_PEAK_35.md)、[随机发送者](docs/IM_MQ_RANDOM_35.md)和 [ext4 队列写入](docs/IM_MQ_EXT4_35.md)。

## 开发与测试

Flutter 和终端共用 [Go 核心](client/core/)，浏览器使用 [TypeScript 核心](client/web/src/core/core.ts)。各端遵循同一套 [Protobuf 契约](pb/)，服务间通过 LittleRPC 通信。

[基础设施](infra/README.md)、[各业务服务](service/)和 [Go 客户端](client/README.md)分别维护自己的 Go 模块。从仓库根目录按需运行测试。

```sh
go -C infra test ./...
go -C service/message test ./...
go -C client test ./core
```

部分用例需要外部服务，缺少配置时会跳过。在支持 `io_uring` 的 Linux 上准备 Go、Docker Compose、OpenSSL、curl、jq 和 Python 3 后，运行与 [Server CI](.github/workflows/server.yml) 相同的集成测试。

```sh
bash infra/deploy/test-compose.sh
```

[测试脚本](infra/deploy/test-compose.sh)创建独立的 Compose 环境，验证注册、私聊、群聊、附件权限、MQTT 重连和管理操作，退出时清理测试容器、卷和镜像。

## 深入阅读

- **开发客户端**　[核心库与事件](docs/CLIENT_CORE.md) · [注册与登录](service/user/README.md#gateway-调用示例) · [设备标识](service/user/README.md#设备登录与会话偏好) · [机器人接口](service/bot/README.md)
- **扩展服务端**　[业务架构](docs/IM_ARCHITECTURE.md) · [协议生成](infra/README.md#service-gen) · [数据库路由](infra/database/README.md) · [消息与同步](service/message/README.md#消息和同步) · [机器人框架](docs/BOT_PLATFORM.md)
- **部署与运维**　[Web 入口](docs/WEB_INGRESS.md) · [网关与限流](docs/GATEWAY.md) · [服务端口](services.json) · [定时任务](infra/cronjob.md) · [监控](infra/deploy/MONITORING.md) · [网关压测](docs/GATEWAY_BENCH_DDIO.md)
- **版本与发布**　[更新日志](CHANGELOG.md) · [版本与发布流程](docs/RELEASE.md)

- **设计与原型**　[发送体验](docs/IM_SEND_UX_V2.md) · [个人资料](docs/ux-v2-01.prototype.html) · [群语音产品调研](docs/GROUP_VOICE_CALLS.md) · [SFU 选型](docs/GROUP_VOICE_SFU.md) · [通话恢复](docs/CALL_RECOVERY.md)
