# AirIM Web 入口与文件传输

**Traefik 终止 TLS，按域名和服务前缀分流。** 站点由 `ddio/http` 选择，RPC 方法由 [gateway](GATEWAY.md) 解析，文件权限由 S3 Gateway 执行。入口采用 File Provider + Swarm VIP，默认使用 **4 个域名、7 条路由、5 个上游**。

[局域网模式](../infra/deploy/README.md#局域网单-ip-部署)使用同一私有 IPv4 和三组 HTTPS 入口，沿用七条路由。IM Web、业务 API 与 WSS 使用 443，管理台、管理 API 和 Grafana 使用 8443，文件传输使用 9443。下文以域名模式为例。

[生产清单](../infra/deploy/stack.yaml) · [Traefik 路由与策略](../infra/deploy/traefik/routes.toml) · [静态站点](../infra/deploy/web.toml) · [部署说明](../infra/deploy/README.md)

- **文件传输。** 只保留一个对象域和一个 S3 Gateway 上游。storage 只提供内部 RPC，文件内容直接经 S3 传输。
- **管理会话。** admin 新签发的 Session 有效期为 **24 小时**。登录时写入监控 Cookie，二者使用同一 `expires_at`，访问 Grafana 不续期。
- **入口配置。** 同域增加静态站点、增加普通业务 RPC、增加沿用现有授权方式的对象类型，都无需修改 Traefik。入口保留管理网限制、ForwardAuth、凭据清理和跨域策略。

| 变更 | 需要更新的组件 | 对在线聊天的影响 |
| --- | --- | --- |
| 同域增加静态站点或发布页面 | 更新站点产物和 `web.toml`，滚动发布共用的 `web` 镜像 | 已有 WSS 连接不经过静态服务 |
| 增加后端副本 | Swarm 更新对应服务的 VIP 后端 | 新连接可分配到新副本，已有连接留在原实例 |
| 增加普通 JSON API | PB、生成物和业务服务，按需调整 gateway 的方法白名单 | 无需修改入口 |
| 在现有存储策略下增加对象类型 | 业务服务和 storage，权限变化时同步调整 S3 策略 | 无需修改入口 |
| 增加对接外部系统的 HTTP 回调 | PB、生成物、业务服务和 gateway 路径绑定，按需配置 Traefik | 不改变现有 JSON API 和 WSS |
| 修改域名、路由、入口配置或证书 | 逐台滚动更新 Traefik | 退出的入口实例会断开尚未结束的连接，客户端重连补拉 |

## 域名与局域网 IP 并存

当同一台 gateway 同时服务两个入口时，可用环境变量 `AIRIM_GATEWAY_PUBLIC_ENDPOINTS` 为公网请求指定一组地址。默认关闭。示例配置如下。

```json
{
  "hosts": ["im.example.org", "api.example.org"],
  "lan_mqtt": "wss://192.0.2.1/mqtt",
  "public_mqtt": "wss://mqtt.example.org/mqtt",
  "lan_objects": "https://192.0.2.1:9443",
  "public_objects": "https://objects.example.org"
}
```

Traefik 必须向 gateway 保留原始 Host。只有 `hosts` 中的域名会触发转换。登录响应的 `mqtt_url` 与已知的上传、下载、缩略图和头像字段使用公网地址，消息正文、普通链接和原始 HTTP 适配保持原样。LAN 请求沿用 user 和 storage 生成的地址。

对象域代理转发到 S3 时，要把 Host 恢复为签名用的 `lan_objects` 主机和端口，保留方法、原始路径和查询参数。浏览器还需要对应的 CSP 和 CORS。部署后分别检查两个入口的登录、WSS、分片签名、ETag、Range 和跨入口读取。

## 请求链路

`im` 和 `admin` 两个域名各自有页面和 API 入口。管理域额外提供 Grafana，三个入口都限制来源。对象域和实时消息域各用一条路由。

```mermaid
flowchart LR
    L["客户端经四层负载均衡<br/>HTTPS / WSS"] -->|"透传 TLS"| T["Traefik · 443<br/>File Provider + Swarm VIP"]
    T -->|"IM 和管理域<br/>/ 与 /static/"| W["web · ddio/http · 8080<br/>按 Host 和路径选站点"]
    W -->|"站点目录"| H["IM Web · 管理台<br/>其他静态站点"]
    T -->|"实时域 · /mqtt"| M["mqtt · 17748"]
    T -->|"管理域 · /grafana/<br/>通过鉴权后转发"| F["Grafana · 3000"]
    T -.->|"ForwardAuth 内网回调"| G["gateway · 8080<br/>按 PB 目录选择 RPC"]
    T -->|"管理域 · /api/admin/"| G
    T -->|"IM 域 · /api/<br/>排除 /api/admin/"| G
    G -.->|"登录响应 · Set-Cookie"| T
    G -->|"littlerpc"| B["user、message 等"]
    G -->|"登录与监控鉴权"| A["admin · RPC"]
    G -->|"文件授权"| D["media · RPC"]
    A -->|"内部 RPC"| R["storage · 5538<br/>签名、确认和清理"]
    D -->|"内部 RPC"| R
    T -->|"对象域 · 单条路由"| O["S3 Gateway · 8333<br/>校验签名与桶策略"]
    R -->|"管理对象"| O
```

[七条路由](#七条对外路由) · [文件下载时序](#一次私有下载的两次请求) · [管理台登录](#1-登录时写入-cookie点击看板时直接跳转) · [看板鉴权](#2-加载看板和刷新数据) · [会话变更与退出](#3-会话变更与退出)

Traefik 到各上游的箭头都经过对应的 [Swarm VIP](https://docs.docker.com/engine/swarm/networking/#configure-service-discovery)。以发消息为例，Traefik 将 `POST /api/message/Send` 原样发到 `http://gateway:8080`。Swarm DNS 把 `gateway` 解析到服务 VIP，Swarm 为新 TCP 连接选副本。gateway 根据 PB 目录、会话和 Valkey 共享额度处理请求，再调用 message。HTTP 长连接可复用，不能假设请求会逐个轮流分配。

**入口只启用 [File Provider](https://doc.traefik.io/traefik/reference/install-configuration/providers/others/file/)**。路由和证书引用随配置一起评审、发布和回滚，Traefik 无需读取集群状态或挂载 Docker Socket。每个上游写一个服务名和容器端口，使用 `endpoint_mode: vip`，由 Swarm 跟踪副本变化。代价是 Traefik 只能观察到服务级上游，无法直接按任务做摘流和负载均衡。内部 [RPC 任务发现](../infra/rpc/discovery.go)和 MQTT 定向投递仍按实例工作。

## 七条对外路由

共用 HTTPS 443。Traefik 按 [Host、路径前缀和方法](https://doc.traefik.io/traefik/reference/routing-configuration/http/routing/rules-and-priority/)选择上游，保留[原始 Host](https://doc.traefik.io/traefik/reference/routing-configuration/http/load-balancing/service/)、路径和查询串。未匹配的请求返回 404。管理域三条规则都先执行 `ops` 网段限制。

| 域名 | Traefik 匹配范围 | 上游 | 上游负责 |
| --- | --- | --- | --- |
| `im.example.com` | 根路径 `/` 或 `/static/` 前缀 | `web:8080` | 选择 IM 域内的站点 |
| `im.example.com` | `/api/` 前缀，排除 `/api/admin/` | `gateway:8080` | 查业务 RPC 目录、鉴权和限流 |
| `admin.example.com` | 根路径 `/` 或 `/static/` 前缀 | `web:8080` | 选择管理域内的站点 |
| `admin.example.com` | `/api/admin/` 前缀 | `gateway:8080` | 管理员鉴权、方法可见性和监控 Cookie |
| `admin.example.com` | `/grafana/` 前缀，先经 ForwardAuth | `grafana:3000` | Auth Proxy 接收可信身份，提供看板和查询 |
| `rt.example.com` | 精确匹配 `/mqtt` | `mqtt:17748` | WebSocket 升级与 MQTT 会话 |
| `objects.example.com` | 整个域名，限 GET、HEAD、PUT 和 OPTIONS | `seaweedfs:8333` | 根据签名、对象和桶策略授权，浏览器预检由入口响应 |

**为什么还要排除管理前缀。** [admin](../pb/admin/api.proto) 也有 `biz/external` 方法。若 IM 域放行整个 `/api/`，管理请求就能绕过运维网段限制。入口只隔离这一个命名空间。普通方法由 [gateway](../infra/service/gateway/gateway.go) 检查 HTTP 方法、[PB 目录与可见性](../infra/service/gateway/catalog.go)和凭据。未知、内部、基础设施方法和仅绑定专用路径的 Raw 方法在 gateway 被拒绝。新增普通业务服务无需维护 Traefik 服务名单。

**客户端地址。** [IM Web](../client/web/src/core/client.ts) 以 `location.origin` 为网关根地址，原生端、TUI 和机器人可使用 `https://im.example.com`。[管理台](../service/adminweb/src/api.ts) 访问同源 `/api/admin/` 和 `/grafana/`。Dashboard、内部 RPC 和 Grafana 直连端口均不对外开放。

## 存储管理与文件传输

**文件传输只访问 `objects.example.com`，Traefik 的文件上游只有 `seaweedfs:8333`。** [storage](../pb/infra/storage/storage.proto) 在集群内通过 `5538` 提供 RPC，负责存储配置、对象键、授权签名、分片确认和清理。media 和 admin 负责业务鉴权。文件内容由客户端经 Traefik 直接与 [SeaweedFS S3 Gateway](../infra/deploy/stack.seaweedfs.yaml) 传输。

storage 没有 HTTP 监听或宿主机端口。内部生成缩略图时，media 指定 `internal`，storage 直接签名内网 S3 地址。业务 API 不接受客户端指定该选项。

| 场景 | 谁批准 | 客户端如何传输 |
| --- | --- | --- |
| IM 原件、头像、封面 | media 校验用户及访问上下文，管理员读取另经 admin 鉴权与审计 | 凭短时预签名 URL 发起 `GET`，可带 `Range` |
| 上传文件 | media 或 admin 审核用途和大小，storage 创建上传任务 | 凭每片独立的预签名 URL 发起 `PUT`，完成后通过业务 API 确认 |
| 公开缩略图、后台公开文件 | 服务端确认文件并发布到独立公开桶 | 直接用稳定 URL 发起 `GET` 或 `HEAD`，只读 |

### 一次私有下载的两次请求

客户端先向业务 API 申请下载地址，再向对象域请求文件。两次请求都经过 Traefik，文件内容只经过第二条链路。

```mermaid
sequenceDiagram
    participant C as IM 客户端
    participant T as Traefik
    participant G as gateway
    participant M as media
    participant R as storage
    participant O as S3 Gateway
    C->>T: POST /api/media/Get<br/>会话、文件 ID 和引用上下文
    T->>G: IM 域匹配 /api/
    G->>G: 校验方法可见性、会话和限流
    G->>M: Get RPC
    M->>M: 检查文件可见性
    alt 业务授权通过
        M->>R: 内部 RPC 申请预签名 GET
        R->>R: 核对对象状态并签名
        R-->>M: URL 与截止时间
        M-->>G: 下载信息
        G-->>T: JSON
        T-->>C: 短时预签名 URL
        C->>T: GET 对象地址，可带 Range
        T->>O: 对象域统一转发<br/>保留 Host、路径和查询串
        O->>O: 校验签名、有效期和权限
        O-->>T: 文件流 200 / 206 或拒绝
        T-->>C: 返回对象响应
    else 业务授权失败
        M-->>G: 拒绝申请
        G-->>T: 业务错误
        T-->>C: 不返回下载地址
    end
```

1. 客户端带 IM 会话、文件 ID 和引用上下文调用 `POST /api/media/Get`。[media.readable](../service/media/server.go) 按消息、动态、头像、封面或所有权检查当前可见性。权限不足时不签发地址。
2. media 通过新增的 `infra/internal` RPC 请 storage 为该文件签发下载地址。storage 验证服务调用授权，按已确认、未删除的记录解析存储目标、桶和对象键。调用方不能指定任意桶、键、请求方法或有效期。[storage 的管理接口](../pb/infra/storage/storage.proto)均不经 HTTP 对外开放。
3. [media 的下载授权](../pb/media/api.proto)返回预签名 URL 和过期时间。有效期为 **60 秒**，仅允许对一个已确认的对象发起 `GET`。`Range` 支持续传，链接过期后用原上下文重新调用 `media.Get`，从已校验的分片继续。沿用现有文件加密和客户端完整性校验。
4. 客户端向 `objects.example.com` 发起带签名的请求，不携带 AirIM 会话、Cookie 或 Authorization 头。Traefik 保留[签名所用的 Host、路径和查询参数](https://docs.aws.amazon.com/AmazonS3/latest/developerguide/sigv4-query-string-auth.html)。私有桶关闭匿名读取，S3 Gateway 校验签名、有效期和对象读取权限。签发下载 URL 使用限定范围的只读凭据。

[预签名 URL 是持有者凭据](https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html)。有效期内拿到完整链接的人都可以重复请求。撤权后不再签发新链接，已签发链接仍可能用到过期，已开始的传输也可能继续。如果要求撤权后的下一次读取立即失败，该类文件需要在线鉴权。签名地址仅保存在内存，禁止写入消息、长期文件记录、日志和共享缓存。

### 上传与公开资源

1. **申请。** [IM 上传](../service/media/upload.go)走 media，[后台上传](../service/admin/storage.go)走 admin。业务服务通过内部 RPC 调用 storage。服务端决定用途、大小上限、目标桶和随机对象键。storage 通过内网 S3 创建分片上传，按需签发绑定对象键、`uploadId` 和 `partNumber` 的 [UploadPart](https://docs.aws.amazon.com/AmazonS3/latest/API/API_UploadPart.html) 地址。签名使用客户端实际访问的域名。上传和下载使用独立权限。
2. **传输。** 客户端按片 `PUT` 并记录 ETag。小文件也走分片协议，只需上传一片，大文件按 [S3 分片约束](https://docs.aws.amazon.com/AmazonS3/latest/userguide/qfacts.html)划分，非末片至少 5 MiB。失败或过期后，按原任务重新授权缺失的分片。预签名只允许写入尚未完成的分片，不能覆盖已确认的对象。
3. **确认。** 客户端把任务 ID 和分片回执交还业务服务。storage 从 S3 核对[分片号、大小、ETag 和总长度](https://docs.aws.amazon.com/AmazonS3/latest/userguide/mpuoverview.html)，在内网完成合并与校验，私有文件通过后才标记就绪。重复确认返回同一结果，超时任务由 storage 中止并清理。对外入口不允许创建、合并或删除上传任务。
4. **发布。** IM 和后台上传先写私有桶。仅对已确认的缩略图和后台公开文件，由 storage 复制到独立公开桶，成功后返回稳定 URL。公开性由服务端决定。

[客户端文件传输](../client/core/file_transfer.go)、[头像下载](../client/core/avatar.go)和[后台文件操作](../service/adminweb/src/views/Storage.vue)统一使用上述协议。私有文件只持久化文件 ID 或对象引用，用时申请授权。S3 预签名 URL 中的查询串须原样保留，客户端只访问允许的 HTTPS 对象域。

### 对象域的访问限制

- **Traefik** 用一条规则接收整个对象域。只允许 GET、HEAD、PUT、OPTIONS，清理 Cookie、Authorization 和 AirIM 凭据。共用一套 [CORS 策略](https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/headers/)，由入口直接响应跨域预检，先清除 S3 自带的跨域响应头，再按两个站点的白名单返回允许的来源、ETag 和 Content-Range。预检通过只说明浏览器可以发起请求。
- **storage** 按业务授权签发指定对象的 GET 或指定分片的 PUT。[预签名权限受签发身份限制](https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html)。签名身份和内部管理身份分离。storage 在[创建上传任务](https://docs.aws.amazon.com/AmazonS3/latest/API/API_CreateMultipartUpload.html)时为私有对象设置 `Cache-Control: private, no-store`，公开副本单独指定缓存策略，Traefik 透传。
- **S3 Gateway** 显式开启[身份校验](https://github.com/seaweedfs/seaweedfs/wiki/S3-Credentials)并配置[桶策略](https://github.com/seaweedfs/seaweedfs/wiki/S3-Bucket-Policies)。私有对象拒绝匿名请求，匿名访问仅允许对已发布的公开资源执行 GET 和 HEAD。GET 和 PUT 也可用于桶级操作，必须验证匿名请求和客户端取得的签名均不能列桶、建桶、变更策略或覆盖已确认对象。

## 按 RPC 方法适配外部 HTTP

**gateway 负责 HTTP 与 Protobuf 的转换，业务服务解释内容。** 普通接口继续接收 JSON 对象。外部系统可按自己的协议发送 XML、表单、二进制或需要原文验签的 JSON，也可以像 ForwardAuth 一样只发请求头。两种模式共用现有的服务发现、会话校验、权限边界、限流和追踪。

### 公共契约

公共消息定义见 [http.proto](../pb/common/http.proto)。

```proto
message RawHeader {
  string name = 1;
  string value = 2;
}

message RawReq {
  string content_type = 1;
  bytes body = 2;
  string method = 3;
  string request_uri = 4;
  repeated RawHeader headers = 5;
  string host = 6;
}

message RawRsp {
  int32 http_code = 1;
  repeated RawHeader headers = 2;
  string content_type = 3;
  bytes body = 4;
  airim.common.Status status = 5;
}
```

在 [options/method.proto](../pb/options/method.proto) 的 `MethodOptions` 扩展中新增 `bool raw_http = 51010;`，在 `MethodMetadata` 新增 `bool raw_http = 7;`。默认值 `false` 保持现有 JSON 行为。以下方法位于 [admin](../pb/admin/api.proto)，复用已有的监控权限判断。

```proto
rpc GrafanaAuth(airim.common.RawReq) returns (airim.common.RawRsp) {
  option (airim.visibility) = METHOD_VISIBILITY_EXTERNAL;
  option (airim.raw_http) = true;
  option (airim.rate_per_second) = 500;
}
```

同一套契约也能处理 XML Webhook。例如把 `POST /hooks/orders` 绑定到业务方法。gateway 保留 `application/xml; charset=utf-8`、配置允许的签名头和请求正文的原始字节。业务服务先验签，再解析 XML、按事件 ID 去重，最后返回 `http_code = 200`、`content_type = "application/xml"` 和 `<ack/>` 的字节。对方直接收到 XML，响应中没有 PB 字段或 JSON 包装。

### gateway 的处理顺序

1. **确认路由。** [service-gen](../infra/cmd/service-gen/main.go) 只允许 `biz/external` 一元方法使用该标记，校验请求和响应的完整类型名，并将标记写入 [GatewayMetadata](../infra/cmd/service-gen/bindings.go)。[注册与目录合并](../infra/service/gateway/catalog.go)要求所有活跃副本的模式一致。模式不一致时停止转发，禁止回退到 JSON。
2. **确认入口和身份。** 在 gateway 配置中把 Host、HTTP 方法和精确路径绑定到指定 RPC。Raw 方法只接受显式绑定，禁止通过默认 `/api/<service>/<method>` 路径调用。客户端不能用 Content-Type 选择模式。`raw_http` 不授予匿名访问，仍按 [gateway 鉴权与限流](GATEWAY.md)处理。第三方回调如无 AirIM 会话，须单独声明 `allow_anonymous`，由业务服务验证第三方签名、时效和幂等标识。
3. **组装请求。** [现有 HTTP 入口](../infra/service/gateway/gateway.go)在固定 POST 和 JSON 校验前按目录分流。普通方法沿用 `sessionBody` 和 `rpc.CallJSON`。Raw 方法读取限长字节并用 [rpc.Call](../infra/rpc/client.go) 发送 PB，不解析、不重编码 body。`request_uri` 取 [gateway 收到的 RequestURI](https://pkg.go.dev/net/http#Request)，含原始查询串。需要按 URI 验签时入口须避免重写。仅传递按绑定允许的请求头，已验证身份通过 [rpc.Identity](../infra/rpc/identity.go) 传递。
4. **写回响应。** `status` 保留 RPC 的 `source/code/message`，`http_code` 控制外部 HTTP 响应。为 `RawRsp` 实现 [SetStatus 和 RPCError](../infra/rpc/rawhttp/status.go)。业务服务可显式返回 4xx 与对方协议要求的正文。RPC 失败或业务状态非零时禁止返回 2xx。响应校验通过后，先设置允许的头，再写入状态码和原始字节。仅接受 200–599 的最终状态码，缺失或格式错误返回 502，超时返回 504。

[同名头可能有多个值](https://www.rfc-editor.org/rfc/rfc9110.html#section-5.3)，如多个 `Set-Cookie` 必须分别写回。请求和响应均按绑定配置头白名单，`Content-Type` 只取专用字段。拒绝非法头和重复的单值头，禁传逐跳头，`Content-Length` 由 HTTP 层处理。[204 响应](https://www.rfc-editor.org/rfc/rfc9110.html#section-15.3.5)不得带正文。请求、响应各限 1 MiB，限制头数量与总长度，日志排除原始头、查询串和正文。流式传输、文件下载和 WebSocket 继续使用各自的入口。

## Grafana 鉴权

**管理员登录成功，gateway 在原 JSON 响应上写入监控 Cookie。点击看板时，管理台直接打开 Grafana。** 看板页面和数据请求再由 Traefik 通过 gateway 调用 `admin.GrafanaAuth`，逐次检查原 admin Session 和当前权限。登录只创建一条 admin Session。

**会话有效期。** [admin 登录与改密](../service/admin/auth.go)签发 **24 小时**的会话。Valkey、`admin_sessions`、登录响应和监控 Cookie 使用同一个绝对截止时间。登录 6 小时后打开看板还剩 18 小时。到期或撤销后的下一次请求返回 401。IM 用户会话保持原有期限。

### 1. 登录时写入 Cookie，点击看板时直接跳转

`/static/adminweb/`、`/api/admin/` 和 `/grafana/` 使用同一个 HTTPS 管理域。`Login` 继续走普通 JSON API。管理台使用响应体中的 `session_token`，浏览器处理同一响应中的 `Set-Cookie`。

```mermaid
sequenceDiagram
    participant Tab as 看板标签页
    participant UI as 管理台页面
    participant T as Traefik
    participant G as gateway
    participant A as admin 服务
    UI->>T: POST /api/admin/Login
    T->>G: 管理网校验通过<br/>按 /api/admin/ 转发
    G->>A: 按 PB 目录调用 Login RPC
    A->>A: 校验账号和密码
    alt 登录成功
        A-->>G: session_token 和 expires_at<br/>签发后 24 小时到期
        G->>G: 用同一截止时间封装 Cookie
        G-->>T: 200 + JSON + Set-Cookie
        T-->>UI: 返回原登录结果<br/>浏览器保存 Cookie
        UI->>UI: 保存 session_token
        UI->>Tab: 点击看板时直接打开<br/>/grafana/d/...
    else 登录失败
        A-->>G: 登录错误
        G-->>T: 原错误，不签发 Cookie
        T-->>UI: 显示登录失败
    end
```

- **gateway 写入 Cookie。** 启用监控后，gateway 仅对经可信入口转发、管理域 Host 和同源 Origin 校验通过的浏览器请求设置或清除监控 Cookie。gateway 检查 [Login 的业务结果](../pb/admin/api.proto)，确认成功且 `session_token`、`expires_at` 有效，再加密封装原会话及其截止时间。保留原 JSON、HTTP 状态和 `Cache-Control: no-store`。[HTTP 200 可能携带业务错误](../infra/service/gateway/gateway.go)，失败时不得签发或刷新 Cookie。登录时无需调用 `GrafanaAuth`，持有 Cookie 不代表已有监控权限。
- **浏览器保管凭据。** 使用仅限当前管理主机的 `__Secure-airim_monitor`，省略 `Domain`，设置 [`Path=/grafana/`、`Secure`、`HttpOnly` 和 `SameSite=Strict`](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Set-Cookie)。`Max-Age` 取原 Session 的剩余秒数，Cookie 内封装同一绝对截止时间，不包含角色。没有有效截止时间时不签发。
- **管理台直接跳转。** [管理台](../service/adminweb/src/store.ts) 继续把 `session_token` 存入当前标签页的 `sessionStorage`，[管理 API](../service/adminweb/src/api.ts) 继续使用 `ADMIN_SESSION_ID`。简化 [MonitorLink](../service/adminweb/src/components/MonitorLink.vue)，移除预开空白页和会话交换请求，以 `noopener` 直接打开同源看板。URL 只包含看板路径、时间范围和筛选条件，不携带会话凭据。

### 2. 加载看板和刷新数据

从管理台点击链接或打开已有书签时，浏览器直接请求 `/grafana/d/…`，自动携带匹配的监控 Cookie。Traefik 对 `/grafana/` 下的页面、资源和数据查询统一执行 [ForwardAuth](https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/forwardauth/)。只有 Traefik 发起内网鉴权请求，浏览器不访问回调地址。

```mermaid
sequenceDiagram
    participant Tab as 看板标签页
    participant T as Traefik
    participant G as gateway
    participant A as admin 服务
    participant F as Grafana
    Tab->>T: GET /grafana/d/...<br/>自动携带监控 Cookie
    T->>G: 管理网校验通过后执行 ForwardAuth<br/>GET /internal/grafana/auth<br/>转交监控 Cookie
    G->>G: 解开 Cookie<br/>在 Valkey 校验原 Session
    opt 会话初检通过
        G->>A: GrafanaAuth RPC<br/>签名身份含 SessionHash
        A->>A: 查 admin_sessions 与账号<br/>调用 permission.Check
        A-->>G: 返回用户名和角色或拒绝原因
    end
    alt 会话有效且有监控权限
        G-->>T: 204 + 用户名和角色头
        T->>F: 原请求 + 可信身份头<br/>移除 Cookie 和管理凭据
        F->>F: Auth Proxy 识别用户和角色
        F-->>T: 看板页面或查询结果
        T-->>Tab: 返回内容
    else 会话失效、无权或鉴权失败
        G-->>T: 401、403 或其他错误<br/>不返回身份头
        T-->>Tab: 返回错误，不访问 Grafana
    end
```

**204 仅用于内网回调。** `GET /internal/grafana/auth` 是 `admin.GrafanaAuth` 唯一的 Raw HTTP 绑定。gateway 复用现有 `8080` 端口，通过 littlerpc 调用 [admin 的 RPC 端口](../services.json)。回调成功后，Traefik 从 `204` 响应中取得 `X-WEBAUTH-USER` 和 `X-WEBAUTH-ROLE`。浏览器直接收到看板内容。业务 gateway 不转发 Grafana 的页面或查询正文。

### 3. 会话变更与退出

| 事件 | gateway 和 admin 的处理 | 下一次看板请求 |
| --- | --- | --- |
| [修改密码成功](../service/adminweb/src/components/PasswordForm.vue) | admin 撤销旧 Session，`ChangePassword` 返回新 Session。gateway 在同一响应中覆盖监控 Cookie | 使用新 Session，旧 Cookie 不能再放行 |
| [退出登录成功](../service/adminweb/src/App.vue) | admin 撤销原 Session。gateway 在 `Logout` 响应中用[同名、同主机、同路径及 `Max-Age=0`](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Cookies) 清除 Cookie | 即使保留旧 Cookie 也返回 401 |
| Cookie 缺失、过期或原 Session 失效 | 拒绝转发，不从 URL 取凭据，也不另行换取 Cookie | 返回 401，回管理台重新登录 |
| 普通管理员失去监控读取权限 | admin 按当前授权拒绝访问 | 返回 403 |
| Editor 只保留读取权限 | admin 返回 Viewer | 以只读身份访问 |

Cookie 的路径限定了浏览器自动发送它的范围。改密和退出仍使用管理 API 的 `ADMIN_SESSION_ID`，gateway 可以在响应中直接替换或清除监控 Cookie。关闭标签页不会撤销服务端 Session。成功退出后，已打开的看板会在下一次查询时被拒绝，已显示的内容不会自动清空。

**多账号边界。** 同一浏览器配置下，同一管理域的标签页共享监控 Cookie，而[管理台的 sessionStorage 按标签页隔离](https://developer.mozilla.org/en-US/docs/Web/API/Window/sessionStorage)。若在另一个标签页登录不同账号，所有看板的后续请求都使用最近一次登录或改密成功后写入 Cookie 的身份。任一标签页成功退出都会清除此共享 Cookie。需要并行使用不同监控身份时可使用独立浏览器配置。

### 4. 逐次校验与代理限制

- **gateway 核验会话。** 每次调用 [session.Get](../infra/session/session.go) 确认原管理员会话在 Valkey 中有效，通过[已签名的 RPC 身份](../infra/rpc/identity.go)传递账号 ID、版本和 [SessionHash](../infra/service/gateway/gateway.go)。原始会话头和 Cookie 不进入 `RawReq`。回调 body 为空，通过受信 Traefik 生成的 `X-Forwarded-Method` 和 `X-Forwarded-Uri` 识别原始请求。校验原始管理域和 HTTPS，拒绝跨站请求，写操作要求同源 Origin。
- **admin 核验当前账号。** 复用 [adminSession 和 operator](../service/admin/auth.go)，用 `SessionHash` 查询 `admin_sessions`，核对账号、有效期、版本、禁用及强制改密状态。`Session.Role` 只是登录时的快照。沿用[现有监控权限规则](../service/admin/monitor.go)，按当前账号调用 `permission.Check`。普通管理员须有 `admin.infra.read`，基础角色为 Viewer。另有 `admin.monitor.edit` 或 `admin.monitor.admin` 时分别映射为 Editor 或 Admin，后者优先。已完成改密且会话有效的 root 沿用 Admin。
- **Traefik 传递身份。** 清除客户端提供的身份、组织和 Authorization 头。鉴权通过后只复制回调返回的用户名和角色，移除原始 Cookie 和其他凭据，再将原请求发给 Grafana。[Auth Proxy](https://grafana.com/docs/grafana/latest/setup-grafana/configure-access/configure-authentication/auth-proxy/) 据此识别用户和组织角色。

**失败处理。** Traefik 收到任何 2xx 都会放行。admin 仅在授权成功时生成 `airim-admin-<正整数>` 和合法角色。gateway 在写回调响应前检查业务成功、HTTP 204、两个身份头各有一个有效值。会话无效、无权、限流和依赖故障分别返回 401、403、429、503。缺少身份、解析失败或超时均返回非 2xx，不返回身份头。登录、改密、退出和鉴权回调的响应均设置 `Cache-Control: no-store`。删除独立的 `GetMonitorAccess` JSON 入口，仅保留内网回调。

**入口限制。** [现有 Swarm 清单](../infra/deploy/stack.yaml)仅发布 Traefik 的 443。gateway 按 `edge-api` 专用网络的实际连接来源限制监控绑定，不采信客户端自行填写的转发头。回调没有外部路由。管理域的 `/api/admin/GrafanaAuth` 会命中管理 API 前缀，gateway 按 Raw 方法的绑定规则拒绝，不能通过 JSON 入口调用。网络隔离承担调用方限制，无法提供客户端证书级的身份校验。

**防止绕过代理。** Grafana 的 3000 不发布。Traefik 与 Grafana 使用独立入口网络，`GF_AUTH_PROXY_WHITELIST` 必须限定到 Grafana 实测可唯一识别 Traefik 的来源。若 VIP 或 NAT 使其他服务共用来源，先调整网络再切换。保留 [Grafana 配置](../infra/deploy/grafana/grafana.ini) 的 `sync_ttl = 0` 和 `enable_login_token = false`，继续关闭匿名、基本登录和 Live。

## ddio/http 多站点静态服务

[通用静态服务](../infra/cmd/webserver/main.go)使用 `ddio/http`。Swarm 只部署一个 `web` 服务，每个副本都带完整的站点目录，共用 `web:8080` 这个 VIP 上游。每个站点只在 `web.toml` 中登记一个路径前缀和独立的只读目录。以下为最小示例，部署时使用[完整配置](../infra/deploy/web.toml)。

```toml
[[sites]]
prefix = "/static/imweb/"
root = "/srv/web/imweb"
host = "im.example.com"
redirect_from = ["/"]

[[sites]]
prefix = "/static/adminweb/"
root = "/srv/web/adminweb"
host = "admin.example.com"
redirect_from = ["/"]
```

**路径分发。** Traefik 将域名根路径和 `/static/` 下的请求原样转给 `web`。`web` 先按 Host 限定可用站点，再按完整路径段选择站点，去掉前缀后只在该站点目录内查找。例如 `/static/imweb/index.html` 对应 `/srv/web/imweb/index.html`。站点根路径返回自己的 `index.html`。仅域名根路径和缺少末尾斜杠的站点入口跳转到规范路径，保留查询串，Location 不附带片段，以[保留原有 hash 书签](https://www.rfc-editor.org/rfc/rfc9110.html#section-10.2.2)。

**增加站点。** 例如在 IM 域添加 `/static/docs/`，将产物放到独立目录，在 `web.toml` 追加 `[[sites]]` 并发布 `web`。Traefik 无需改动。每个域名最多指定一个根路径跳转目标。IM 与管理台继续分域，因为[仅路径不同的页面仍然同源](https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Same-origin_policy)。在 IM 域请求 `/static/adminweb/`，`web` 找不到该 Host 下的站点，返回 404。

### 站点构建

两个前端独立构建，按站点设置 [Vite base](https://vite.dev/guide/build.html#public-base-path)。构建上下文使用干净的输出目录，最终将两份产物打包到同一 `web` 镜像。下表是 Vite 构建阶段的参数，IM 在构建前从 PB 生成 TypeScript 类型。

| 项目 | 生产构建参数 | 镜像内目录 |
| --- | --- | --- |
| [IM Web](../client/web/vite.config.ts) | `npm run build -- --base=/static/imweb/` | `client/web/dist/` → `/srv/web/imweb/` |
| [管理台](../service/adminweb/vite.config.ts) | `vite build --base=/static/adminweb/` | `service/adminweb/dist/` → `/srv/web/adminweb/` |

- [IM 通信核心](../client/web/src/core/core.ts) 随登录页加载，通过同源 API 登录后按需加载 MQTT。CSP 允许同源脚本、API、配置的对象存储和 WebSocket 地址以及本地预览所需的图片来源。
- **管理台。** 保留[管理台的安全响应头](../infra/cmd/webserver/main.go)，仅在管理台启用监控时给其首页注入 `airim-monitor` 标记，供[监控菜单](../service/adminweb/src/monitor.ts)读取。按站点配置 CSP，支持[后台文件操作](../service/adminweb/src/views/Storage.vue)。切换后 Grafana 不依赖 Node 代理。
- **静态文件。** 只接受 GET 和 HEAD。配置中重叠的前缀、同域重复入口和缺少首页的站点在启动时拒绝加载。按完整路径段匹配，禁止目录列表和跨目录访问。未登记的站点、错误的 Host 和缺失的资源返回 404，禁止回退到其他站点。内部 `/healthz` 检查各站点首页和关键资源。容器不持有证书、会话密钥或 RPC 凭据。
- **缓存与发布。** 支持 ETag、304、预压缩和 `Vary: Accept-Encoding`。IM 的 JS 和 CSS 提供 Brotli 和 gzip 版本。首页每次重新验证，文件名含内容哈希的资源长缓存。当前镜像仅带当次产物。跨版本滚动时，来自不同副本的首页和资源可能不匹配。要求无中断时需先分发两个版本的资源，或将整批新副本就绪后再切换流量。

## 代理契约与部署

| 链路 | 约定 |
| --- | --- |
| 业务 API | Traefik 对外支持 HTTP/2，内网按 HTTP/1.1 回源。保留 `IM_SESSION_ID`、`ADMIN_SESSION_ID`、`BOT_TOKEN`、`MERCHANT_SESSION_ID` 及[重复凭据拒绝语义](../infra/service/gateway/adminweb.go)。[gateway](../infra/service/gateway/gateway.go) 执行 1 MiB 请求上限和 `biz/external` 校验。透传 HTTP 状态、错误体、`X-Request-ID`、`Retry-After` 和 `Cache-Control`，不启用代理重试、缓存或错误页替换 |
| 静态页面 | [Headers 中间件](https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/headers/) 移除会话头、Authorization 和 Cookie。业务 API 保留所需凭据 |
| 监控 | Traefik 保留管理 API 的 `ADMIN_SESSION_ID` 和登录、改密、退出响应中的 `Set-Cookie`。看板请求先清理外部身份头，鉴权子请求只带必要的 Cookie、来源及 Traefik 生成的请求信息。成功后移除原始 Cookie 和其他凭据再转给 Grafana。按[监控说明](../infra/deploy/MONITORING.md)统一公开地址和 Grafana 根地址，关闭开发网直连开关 `AIRIM_ADMIN_LAN_CIDR` |
| 实时消息 | 使用 [Traefik 的 WebSocket 升级](https://doc.traefik.io/traefik/expose/overview/#exposing-websocket-services)，上游写 `http://mqtt:17748`。当前[客户端](../client/core/realtime.go)心跳为 20 秒，[服务端](../infra/service/mqtt/broker.go)允许最高 300 秒并按 1.5 倍判超时。前置四层负载均衡的空闲超时建议从 600 秒起测 |
| 文件 | 对象域保留签名所需的 Host、路径、查询串和请求头。去掉 AirIM 凭据，按流转发分片与下载。允许浏览器获取 ETag 和 Content-Range，保留 206。缓存策略取自对象响应 |

以下为公开地址示例。storage 的目标配置分别指定外部签名地址 `https://objects.example.com` 和内网 S3 地址 `http://seaweedfs:8333`。两个站点的 CSP 均允许这一对象域。浏览器跨域策略由 Traefik 统一配置。

```dotenv
AIRIM_MQTT_PUBLIC_URL=wss://rt.example.com/mqtt
AIRIM_GRAFANA_PUBLIC_URL=https://admin.example.com/grafana/
```

### Swarm 网络与发布

1. **公网入口。** 生产建议至少两台带入口标签的 Linux 节点。Traefik 以 [global + host 端口](https://docs.docker.com/engine/swarm/ingress/#bypass-the-routing-mesh) 每节点运行一份，首期仅发布 443。前置四层负载均衡透传 TLS 并摘除故障节点。单机联调可直连 Traefik。入口主机端口的发布模式与集群内上游的 VIP 模式相互独立。
2. **来源地址。** 默认要求四层负载均衡保留客户端源 IP。若使用 PROXY protocol，仅信任[指定负载均衡地址](https://doc.traefik.io/traefik/reference/install-configuration/entrypoints/)。禁止信任公网传入的转发头。管理域三条路由均绑定 [IPAllowList](https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/ipallowlist/)。Traefik 和 gateway 共享独立代理网络，`AIRIM_GATEWAY_TRUSTED_PROXY_CIDRS` 按 gateway 实测可信来源设置，验证[匿名限流](../infra/service/gateway/identity.go)能区分不同客户端。
3. **服务网络。** Traefik 按需加入专用入口 overlay。`web` 的所有副本只接入静态网络，8080 不发布到主机。Traefik 与 gateway、Grafana、S3 Gateway 分别通过独立网络互通，不加入业务默认网络、监控数据源网络或 SeaweedFS 后端网络。建议在承载会话和身份头的监控链路启用 [Swarm 加密 overlay](https://docs.docker.com/engine/swarm/networking/#configure-encryption-of-application-data) 并复测性能。
4. **路由与证书。** 启动文件和动态配置按同一版本发布，使用[版本化 Swarm Config](https://docs.docker.com/engine/swarm/configs/)。公网证书和私钥仅交给 Traefik。监控 Cookie 密钥由 gateway 各副本共享，通过 [Swarm Secrets](https://docs.docker.com/engine/swarm/secrets/) 独立分发。首版设 `watch = false`。更新配置或轮换证书时先摘流，再逐节点替换任务并验证全部路由。
5. **观测。** [访问日志](https://doc.traefik.io/traefik/reference/install-configuration/observability/logs-and-accesslogs/)默认关闭。若启用，仅保留路由名、状态、耗时、请求 ID 等必要字段，剔除查询串、文件路径和凭据。监测入口 TLS 握手错误、502/504、单节点连接数、重连速率和消息延迟。

### 10 万在线的容量验证

[已有压测](IM_DM_100K_35.md)通过 16 个临时端口连接同一个 MQTT 实例。新链路中，10 万在线对应入口集群约 20 万条前后端连接，还要为 API、文件传输和重连留余量。

**两台入口节点只是可用性起点，不能据此承诺 10 万在线。** 例如 Linux 的[默认临时端口范围](https://www.kernel.org/doc/html/latest/networking/ip-sysctl.html)为 32768–60999。每个 Traefik 源 IP 连向同一 MQTT VIP 和端口时，理论上有 28,232 个默认源端口可用。若每台入口只有一个独立源 IP，两台合计约 5.6 万个。增加 MQTT 副本不会增加这个目标地址的端口组合。

上线前按实际网络命名空间、可用源 IP、端口占用和 NAT 行为测算，压测覆盖损失一台入口节点的场景。若容量不足，先评估增加入口源 IP。保留独立的 `rt` 域名，方便后续单独评审[四层直通 MQTT 原生 WSS](../infra/service/mqtt/README.md)。

## 实施范围与验收

1. **文件协议。** 一次更新 storage 内部 RPC、media、admin、文件生成方和所有客户端。删除现有文件 HTTP 服务及其端口、固定下载凭据和相关配置。私有对象只按文件 ID 申请访问，公开资源使用独立桶地址。
2. **管理台。** 同步更新 admin、gateway、管理台与 Grafana。移除 Node 页面代理与独立会话交换请求，统一使用登录响应写入的监控 Cookie。回调只在入口网络内开放。
3. **部署。** 只对外发布 Traefik，域名模式使用 443。取消[现有清单](../infra/deploy/stack.yaml)中 gateway、文件服务和 MQTT 的宿主机端口发布。按站点构建静态产物，配套发布 `web` 镜像、站点清单和入口配置。按[路由配置](../infra/deploy/traefik/routes.toml)核对入口。

### 上线验收

- 两站分别登录、刷新和退出。IM 域不能访问管理 API、管理页面和 Grafana。非运维网不能打开管理域。内部 RPC 保持不可达，401、429、503 及请求 ID 原样可见。
- 在不修改 Traefik 配置的情况下，同域增加静态站点、登记一个普通业务 RPC 并读取一种新对象。核对站点由 `web` 选择、方法由 gateway 选择、对象由 S3 Gateway 授权。
- 验证 `/static/imweb`、`/static/adminweb` 和两个站点根路径跳转。检查资源路径、压缩协商、管理台字体及两站 CSP。错误域名、相似前缀、越界路径和缺失资源均不得返回站点内容。
- 对 Raw 方法验证空请求、XML、重复查询参数、含空白的签名 JSON、非 UTF-8 二进制和多值头。校验大小限制、非法响应、混合版本注册和默认 API 路径拒绝。确认普通 JSON 方法保留原有会话校验和错误契约。
- 登录成功的同一响应包含原 JSON 与监控 Cookie。登录失败即使 HTTP 为 200 也不发新 Cookie。跨站请求不能写入或清除 Cookie。检查 Cookie 只发往管理域的 `/grafana/`，改密成功后旧凭据失效，退出登录时清除 Cookie。
- 登录与改密分别验证 24 小时有效期。Cookie 和原 Session 的 `expires_at` 一致，访问看板不延长截止时间，到期后返回 401。
- 点击看板只触发直接导航，URL 不含会话凭据。看板首次加载、资源和数据查询全部先鉴权。验证普通管理 API 不接受监控 Cookie，回调身份头只传给 Grafana。覆盖同一浏览器多标签页换账号的情形。
- 在 IM 域和管理域请求 `/internal/grafana/auth` 均无匹配路由。对象域的任何路径都不能到达 gateway。IM 域的 `/api/admin/` 在入口被排除。管理域的 `/api/admin/GrafanaAuth` 在 gateway 被拒绝，不能触发 RPC。gateway 拒绝非入口网络直接调用回调。外部提交的用户、角色或组织头不能改变身份。非入口容器即使能连到 Grafana，也不能凭这些头登录。
- 看板打开期间退出管理台，下一次查询应返回 401。验证无 Cookie、过期、禁用、撤权、业务失败却返回 HTTP 200、身份缺失、限流和鉴权超时均不放行。将 Editor 降级为 Viewer，下一次请求应只读。管理员可按角色查看看板和日志。IM 冷启动能登录并建立 MQTT 连接，跨版本刷新无资源 404。
- 两账号使用 WSS 收发、断线补拉。持续连接期间滚动更新 `web` 并回滚，原 WSS 连接保持在线，各副本均可提供两个站点。另测入口节点下线后的重连峰值、补拉结果与消息延迟。
- 两站实测 CORS 预检、小文件单片上传与超过 6 MiB 的多片上传。覆盖断点续传、错片、缺片、过期重签、确认后重放上传地址、Range 下载及公开资源只读。核对浏览器能读取 ETag，未确认文件不可公开读取。
- 外部无法直连 5538、8333、8080、17748 或 3000。storage 不监听 8081，gateway 拒绝 `/api/storage/*`。私有对象缺签名、过期或更换对象键均失败，业务撤权后拒绝续签。确认预检成功后匿名 PUT 仍被拒绝，桶级操作与覆盖写入不可用。核对私有响应的 `Cache-Control`，日志不含签名。
- 扩缩容后验证 VIP 能把新连接分配到健康副本。模拟证书轮换和配置回滚，在每个入口节点核对证书、管理网限制和真实来源 IP。


## File Provider 配置

[启动配置](../infra/deploy/traefik/traefik.toml)声明 443、内部健康检查和 File Provider。[动态配置](../infra/deploy/traefik/routes.toml)集中定义七条路由、五个上游、证书和中间件。域名及运维网段由 Traefik 进程环境变量渲染。配置文件与证书的变更通过更新 `AIRIM_CONFIG_REVISION` 发布。

[Web 镜像](../infra/deploy/web.Dockerfile)打包两套页面和配套静态资源。[本地开发](../infra/deploy/traefik/local.toml)在回环地址提供静态页面和 API，叠加 [S3 配置](../infra/deploy/compose.s3.yaml) 后还提供对象入口。域名、证书、监控和对象签名配置见[部署说明](../infra/deploy/README.md)。
