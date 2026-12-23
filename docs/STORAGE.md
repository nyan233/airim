# IM 文件上传、下载与对象存储设计

**已接入代码，尚未在开发机部署。** 本地开发和自建集群统一选用 **SeaweedFS**，airim 服务和自建存储组件统一用 **Docker Swarm** 部署。云上也可直接使用腾讯云 COS、阿里云 OSS 或 Amazon S3。四种后端均由 `storage` 通过 S3 API 访问，客户端和业务服务只使用 airim 文件域名。

**消息只用 `file_id` 引用附件。** `media` 以 `file_id` 为主键保存文件对象，`storage` 按文件路径找到上传时绑定的物理对象。管理员通过 `admin → storage` 更新 metakv 中的 JSON 配置，`storage` 用 `config.NewJsonConfig` 订阅。切换后端只影响新申请的上传，已有消息和文件记录保持不变。

## 部署环境与对象存储

| 环境 | `provider` | 服务端连接方式 | 需要核对的差异 |
| --- | --- | --- | --- |
| 本地开发、自建集群 | `seaweedfs` | [SeaweedFS S3 网关](https://github.com/seaweedfs/seaweedfs/wiki/Amazon-S3-API)，单机示例为 `http://seaweedfs:8333` | 在 Swarm 专用 overlay 网络内使用[路径寻址](https://github.com/seaweedfs/seaweedfs/blob/master/test/s3/s3client/s3client.go)，无需为每个桶配置 DNS |
| 腾讯云 | `cos` | [COS 的 S3 兼容接口](https://cloud.tencent.com/document/product/436/41284)，例如 `https://cos.ap-guangzhou.myqcloud.com` | 使用虚拟主机寻址，桶名包含 APPID 后缀，如 `airim-im-<APPID>`。配置与桶匹配的地域 |
| 阿里云 | `oss` | [OSS 的 S3 兼容接口](https://help.aliyun.com/zh/oss/developer-reference/use-aws-sdks-to-access-oss)，例如 `https://s3.oss-cn-hangzhou.aliyuncs.com` | 通用桶使用[虚拟主机寻址](https://help.aliyun.com/zh/oss/developer-reference/compatibility-with-amazon-s3)。使用已知长度的请求体，避免 `aws-chunked` 编码 |
| AWS | `s3` | Amazon S3，按桶所在 Region 交给 [AWS SDK for Go v2](https://docs.aws.amazon.com/sdk-for-go/v2/developer-guide/configure-endpoints.html) 解析服务端点 | 使用 SDK 默认寻址规则，通常无需覆盖 endpoint |

四种配置共用 AWS SDK for Go v2 的 S3 客户端与 SigV4 请求头。COS 和 OSS 走各自的 S3 兼容端点。`storage` 按配置分别构建客户端，处理寻址、请求体编码、校验和及错误差异。更换后端不改变 `PreUpload`、`CompleteUpload`、`media.Get` 的参数，也不改变 AES 文件格式或 `Authorization: Bearer` 鉴权方式。

## 服务边界

| 参与方 | 负责的内容 |
| --- | --- |
| `media` | 管理 IM 原件、封面和缩略图，保存[文件对象](#media-文件对象)。领取 `File` 时检查业务可见性，一并返回固定下载头和允许交付的解密参数 |
| `storage` | 维护配置和资源路径索引，分配上传位置和限时凭证。文件入口收到完整内容后主动确认对象，生成固定只读凭证并发布完成事件。按原记录读取或清理对象 |
| `user`、`message`、`timeline`、`bot` | 用 `file_id` 引用 IM 文件，通过 `media` 核验归属、用途和就绪状态。消息保留说明文字等业务内容，附件只保存 ID。各服务决定资料、消息和动态对谁可见 |
| 客户端和服务端文件生成方 | 普通 IM 原件和封面在上传前加密。下载时复用文件对象里的鉴权头并在本地解密。公开缩略图直接使用 URL |
| `admin` | 直接调用 `storage` 管理存储后端、密钥、业务写入目标和后台公开文件。管理员特权读取 IM 文件时校验管理会话与权限并审计 |

```mermaid
flowchart LR
    C[IM 客户端] -->|PreUpload / CompleteUpload / Get| G[gateway]
    G --> M[media]
    J[服务端生成方] -->|内部申请与确认| M
    M -->|检查引用和可见性| B[user / message / timeline / bot]
    M -->|申请上传、确认文件、清理| S[storage]
    A[admin] -->|配置存储、管理公开文件| S
    A -->|审计读取 IM 文件元数据| M
    S -->|按版本保存 JSON| K[(metakv)]
    K -->|JsonConfig 订阅| S
    M --> D[(media_files 文件对象)]
    B -->|只保存文件引用| I[(file_id)]
    C -->|原件和封面带固定下载头，缩略图直接访问| F[文件入口 / CDN]
    J -->|上传密文或公开缩略图| F
    W[adminweb] -->|管理存储和文件| G
    G --> A
    W -->|传输公开文件或下载获准的 IM 密文| F
    F -->|按对象状态和访问方式读写| R[storage 对象存储适配层]
    S -->|确认与清理| R
    R -->|S3 API · SigV4| O[(SeaweedFS / COS / OSS / Amazon S3)]
```

业务网关传递参数和结果。文件入口由 `storage` 提供，使用独立 HTTPS 域名，下载路径可以接 CDN。四种后端都使用私有源站，只有受控服务持有源站凭据。缩略图和 admin 公开文件通过文件入口匿名读取。文件请求不携带 IM 或管理员会话令牌。

## 业务分桶与文件引用

按文件用途隔离 `im` 和 `admin` 两类资源。配置中只维护业务到存储目标的映射，不维护调用服务权限表。`message`、`timeline`、`bot` 等业务新增文件引用时无需修改存储配置。

| 资源 | 新上传的业务入口 | 文件入口的读取规则 |
| --- | --- | --- |
| IM 原件、头像、视频封面和转码文件 | `media.PreUpload` 或等价的内部申请，固定使用 `im` | 每个文件独立加密，直接使用 `File` 中的固定 `Authorization` 头读取。E2EE 密钥留在客户端 |
| 普通 IM 文件的缩略图 | `media` 关联原文件生成，使用 `im` 桶的专用缩略图路径 | 只保存 `thumbnail_url`。明文图片，持有 URL 即可读取，无需请求头 |
| 后台公开资源 | 管理员通过 `admin` 直接申请，固定使用 `admin` | 已确认的公开 URL 可匿名读取。默认不做应用层加密 |

IM 与 admin 使用不同的物理桶，源站均为私有。文件用途由服务端确定，客户端不能选择桶、对象键或公开状态。匿名读取只对明确标记为公开的已确认对象生效，改 URL 前缀不能把原件或封面变为公开文件。

以视频消息为例，`message` 只保存视频的 `file_id`。接收端用该 ID 和消息上下文调用 `media.Get` 取得视频的 `File`。有 `thumbnail_url` 时可直接显示小图。需要完整封面时用 `cover_file_id` 获取封面自己的 `File`。播放、暂停后续传和重复播放复用视频自己的下载头。

## media 文件对象

`media` 维护一份以 `file_id` 标识的 `File`。同一私有文件只有一个固定的 `download_key`。`media.Get` 在业务鉴权通过后直接返回完整文件对象，客户端拿到后可反复下载，无需另行申请或续期。

| 字段 | 类型和含义 | 保存与返回 |
| --- | --- | --- |
| `file_id` | 字符串，预上传时分配的唯一文件 ID | `media_files` 主键，消息中唯一的附件引用 |
| `file_url` | 字符串，确认上传后由 `storage` 返回的稳定地址 | `media` 保存，不含临时签名或云端存储地址 |
| `file_name` | 原始文件名，用于展示与另存 | 普通文件保存，不能作为对象路径 |
| `file_content_type` | 原始文件的 [MIME 类型](https://www.iana.org/assignments/media-types)，如 `image/jpeg`、`image/png`、`video/mp4`、`application/pdf` | 普通文件保存规范化的小写类型，供预览、播放器和另存使用 |
| `file_size` | `int64`，原文件字节数 | 普通文件按加密前的内容统计，`storage.expected_bytes` 记录实际上传的密文字节数 |
| `file_sha256` | 原文件 SHA-256，接口使用 64 位小写十六进制字符串 | 普通文件在确认时核验并保存，供客户端解密后校验完整文件。与对象 ETag、密文校验和分开 |
| `duration` | 可选 `int64`，音频或视频时长，单位为毫秒 | 与 [timeline 的 `duration_ms`](../pb/timeline/api.proto) 单位一致。图片、PDF 等无此字段 |
| `width`、`height` | 可选，图片或视频的像素尺寸 | 按文件类型保存 |
| `thumbnail_url` | 可选，普通文件的公开缩略图 URL | 只在所属 `File` 上保存 URL，无独立 `file_id`、AES 密钥或下载凭证。知道链接即可查看 |
| `cover_file_id` | 可选，完整视频封面的文件 ID | 封面是独立的私有 `File`，有自己的 URL、固定下载头和 AES 密钥。获取封面对象时检查原视频的可见性 |
| `download_auth.headers.Authorization` | 固定的 `Bearer <download_key>` | 每个私有文件确认时生成一次，随 `File` 返回。没有过期时间，清理后失效 |
| `decrypt_key`、`encryption` | 普通文件的 AES 密钥和分片解密参数 | 持久化封装后的密钥、密钥版本与加密参数。返回给获准领取 `File` 的客户端，`decrypt_key` 对应上传时的 `aes_key` |

`file_content_type` 描述解密后的内容。扩展名、客户端声明与 HTTP 请求头只作提示，普通文件需要[校验实际格式](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html#content-type-validation)。例如 MP4 视频用 `video/mp4`，纯音频 MP4 用 `audio/mp4`。原件与封面的密文上传和回源统一使用 `application/octet-stream`，不据此覆盖文件对象中的原始类型。 公开缩略图使用实际图片类型。

[端到端加密附件](CLIENT_E2EE.md)沿用客户端持钥模式。服务端仅保存文件 ID、密文地址、封装的下载凭证、密文长度、不透明类型及必要的授权信息。原始文件名、真实类型、明文大小、明文摘要、时长等私有属性随端到端加密内容交付，接收端解密后组装本地文件对象。服务端不返回 `decrypt_key`。 E2EE 附件默认不生成公开缩略图，避免通过明文预览泄露加密内容。

### 消息引用与文件对象示例

以下展示目标逻辑字段。消息的附件部分只携带文件 ID，说明文字仍属于消息。

```json
{
  "media": {
    "file_id": "file_v_7aa8",
    "caption": "会议录像"
  }
}
```

同一普通视频经 `media.Get(file_id, context)` 返回的 `File` 示例。密钥、摘要和鉴权值仅为示意。

```json
{
  "file_id": "file_v_7aa8",
  "file_url": "https://files.example.com/im/7aa8.file",
  "file_name": "meeting.mp4",
  "file_content_type": "video/mp4",
  "file_size": 12582912,
  "file_sha256": "4b79bca314129de9f5479985266d97f6c12be357c8fc49f1c48058cc45df1f73",
  "duration": 18340,
  "width": 1920,
  "height": 1080,
  "thumbnail_url": "https://files.example.com/thumb/3ac9c29d9a4b49db9084bae44384dcc1.jpg",
  "cover_file_id": "file_img_90c2",
  "download_auth": {
    "headers": { "Authorization": "Bearer <download_key>" }
  },
  "decrypt_key": "<base64-aes-key>",
  "encryption": {
    "algorithm": "AES-256-GCM",
    "version": 1,
    "context_id": "<base64-context-id>",
    "nonce_prefix": "<base64-nonce-prefix>",
    "plaintext_chunk_size": 196592
  }
}
```

### 文件凭证只通过 Authorization 请求头传递

客户端到文件入口统一使用 [`Authorization: Bearer`](https://www.rfc-editor.org/rfc/rfc6750.html#section-2.1)。上传与下载的凭证各自限定操作和目标，不能互换。入口拒绝从 URL 路径、查询参数、Cookie 或其他请求头接收凭证。

- **上传。** `storage` 分配独立的 `upload_id` 和目标路径，返回 `upload_url`、方法、`Authorization: Bearer <upload_token>` 和有效期。写入凭证限时、限对象，完成上传后关闭写权限。
- **原件与封面。** 客户端对 `file_url` 发送 `File.download_auth.headers`，同一文件的 GET、HEAD 和 Range 复用同一个值。凭证只读且只对该对象有效，不能换成封面或其他文件的地址。
- **缩略图与后台公开文件。** 直接使用公开 URL，不附加下载头、Cookie 或会话令牌。

入口校验凭证后移除客户端的 `Authorization`，用服务端的 S3 SDK 为回源请求生成独立的 [SigV4 请求头](https://docs.aws.amazon.com/AmazonS3/latest/developerguide/sig-v4-header-based-auth.html)，格式为 `Authorization: AWS4-HMAC-SHA256 Credential=…, SignedHeaders=…, Signature=…`。S3 凭据仅由服务端使用。`media` 单独交付 AES 密钥和加密参数，客户端只在本地使用，文件请求中不携带解密密钥。

### 建议的数据模型

- `media_files` 持久化文件属性、所有者、幂等标识、用途、原文件 ID、`upload_id`、加密模式、状态、`thumbnail_url` 和 `cover_file_id`。确认前 `file_url` 为空。普通文件的 AES 密钥和固定下载凭证分别封装保存。缩略图不建立单独的 `media_files` 行。
- `storage_uploads` 保存 `scope`、用途、幂等标识、`upload_id`、路径、`config_version`、不可变的 `target_id`、物理桶、对象键、校验结果和状态。任务进度包括 `created_at`、`upload_deadline`、`expected_bytes` 和 `uploaded_bytes`。私有对象保存下载凭证的校验摘要和用于幂等确认的封装值。缩略图只需内部对象记录和原件关联。
- `storage` 在发起 S3 请求前持久化本次尝试的对象键，记录完整请求体的接收时间。分段上传另记源站上传 ID、分段计划和各段的编号、长度、接收时间、ETag 及校验信息。`storage_upload_outbox` 仅暂存未获 MQ 确认的上传事件。
- 每个文件最终对应一个完整对象。PostgreSQL 只保存元数据和任务状态，不保存文件分块内容、明文 AES 密钥或可直接使用的文件凭证。服务间通过内部 RPC 和事件通信。

## 上传与发送

**客户端可以不调用 `media.CompleteUpload`。** 文件字节都经过 `storage` 文件入口。内容齐全后，`storage` 主动完成对象写入，`media` 自动校验并保存文件对象。客户端主动确认可以加快获取结果。上传完成不会自动发送消息或修改头像。

```mermaid
sequenceDiagram
    participant C as 发送端
    participant M as media
    participant S as storage
    participant O as S3 对象存储
    participant Q as MQ
    participant B as message
    C->>M: PreUpload(request_id, purpose, file_size, file_content_type, mode)
    M->>M: 持久化预留的 file_id、用途和封装密钥
    M->>S: ApplyUpload(IM 文件, 幂等标识, expected_bytes)
    S-->>M: upload_id, upload_deadline, 上传参数
    M->>M: 保存 file_id 与 upload_id 的关联
    M-->>C: file_id, upload_id, upload_deadline, 上传参数, 普通文件的 aes_key 和加密参数
    C->>C: 在本地加密文件
    C->>S: PUT 密文或分段至文件入口
    S->>O: 写入原目标，分段齐全时完成合并
    S->>S: 核实完整对象，提交 confirmed
    S->>Q: storage.uploaded
    S-->>C: 返回写入结果，断线不影响后续处理
    Q-->>M: 按 upload_id 唤醒验证
    opt 客户端主动确认，可与事件并发
        C->>M: CompleteUpload(file_id, upload_id)
    end
    M->>S: ConfirmUpload(upload_id)
    S-->>M: 原确认结果、file_url、固定 download_key
    M->>M: 校验内容与属性，原子保存 File 并置 ready
    C->>B: 发送消息，附件引用 file_id
    B->>M: CheckAttachment(发送者, file_id)
    M-->>B: 校验归属、用途和就绪状态
    B->>B: 保存 file_id 和消息内容
```

### PreUpload 与单文件写入权限

1. 普通文件在 `media.PreUpload` 中填写原始字节数 `file_size`。`media` 从会话取得上传者，检查用途、大小、`file_content_type` 和加密模式。按[加密格式](#im-文件的-aes-密钥)计算实际要传的字节数 `expected_bytes = file_size + 16 × 分片数`。E2EE 直接申报密文长度和不透明类型。公开缩略图和后台公开文件按原始字节数申请。
2. `media` 按生成方和 `request_id` 预留 `file_id`，持久化普通文件的封装密钥、加密参数和可选的原文件摘要。以 `file_id` 为幂等标识调用 `storage.ApplyUpload`，传入 `expected_bytes`。`storage` 首次创建任务时读取 `routes.im`，固定目标并分配随机路径。`media` 保存关联后向客户端返回 `file_id`、`upload_id`、`upload_deadline` 和上传参数。重复申请返回原任务，参数冲突拒绝复用。后台公开文件由 `admin` 直接申请，`storage` 使用 `routes.admin`，客户端不能指定路由。
3. 客户端向 `upload_url` 发起 PUT，通过 `Authorization` 提交 `upload_token`。文件入口核对上传任务、文件用途、方法、目标主机、完整路径、长度和有效期。物理桶和对象键从授权记录确定。客户端不能换路径、列桶、读取或删除。入口按授权长度限制请求体，`storage` 在确认时再次检查实际长度。
4. 每次上传尝试使用独立的私有对象键。文件入口校验长度和上传任务状态，按 `upload_id` 和当前尝试 ID 条件提交唯一结果。过期尝试不能覆盖已选对象，失败或并发落选的对象由 `storage` 清理。上传成功后关闭写入授权，重试时查询原结果。
5. 大文件由 `storage` 按 `expected_bytes` 确定段数和每段长度，签发绑定任务、目标路径和段号的凭证。加密分片和对象分段独立。例如 32 个 192 KiB 密文片合为 6 MiB 一段，满足 [COS](https://cloud.tencent.com/document/product/436/7750)、[OSS](https://help.aliyun.com/zh/oss/user-guide/multipart-upload/) 与 [Amazon S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/qfacts.html) 的非末段大小要求。

### 客户端未调用 CompleteUpload

`storage` 判断字节是否完整，`media` 判断文件能否供业务引用。两者各自保存处理进度。`media.CompleteUpload` 可以省略，S3 的 [`CompleteMultipartUpload`](https://docs.aws.amazon.com/AmazonS3/latest/API/API_CompleteMultipartUpload.html) 仍由 `storage` 在分段齐全后执行。

| 客户端停止时的情况 | 服务端处理 |
| --- | --- |
| 只调用了 `PreUpload`，或只传了一部分 | 自首次创建起 24 小时内可继续上传。到期仍缺字节的任务失败，由 `storage` [每 6 小时批量清理](#上传超时与清理) |
| 单次 PUT 成功，但客户端断线 | 文件入口按本次尝试的对象键核实密文长度和校验结果，主动确认。客户端是否收到 HTTP 响应不影响处理 |
| 所有段已上传，最后到达的段可能不是尾段 | `storage` 检查同一次尝试的段号完整、逐段长度与总长度正确，按顺序提交已记录的 ETag，合并后核实最终对象。缺段不合并 |
| 完整对象已写入，响应丢失或进程重启 | 按原目标和对象键执行 HEAD。若最终对象尚未生成，再核对原分段上传。超时、权限错误或源站故障进入重试，不能按未上传删除 |
| 文件已就绪，客户端没有发送消息 | 保留原 `file_id` 供重连后使用。按业务的未引用文件保留策略回收，上传凭证过期不会删除已完成文件 |

### 自动确认与失败恢复

1. **确认对象。** 文件入口、`storage.ConfirmUpload` 和后台恢复任务共用一套确认逻辑。`storage` 按 `upload_id` 和尝试 ID 条件更新，只有一个完整对象可成为结果。确认时校验目标、长度和支持的[对象校验和](https://docs.aws.amazon.com/AmazonS3/latest/userguide/checking-object-integrity-upload.html)。分段合并以 SDK 的完整结果为准，ETag 只作为分段标识。
2. **通知业务。** 首次确认私有对象时生成一次独立的 32 字节随机 `download_key`。保存确认结果和封装后的凭证，提交成功后直接向 [MQ](../infra/service/mq/README.md) 的 `storage.uploads` 发布 `storage.uploaded`。未收到确认时落库补发，启动时同时处理旧版本留下的记录。事件用 `upload_id` 构造稳定的 `event_id`，只携带任务标识和业务类型，不带下载头、密钥或文件内容。重复确认返回相同路径和凭证。
3. **完成文件。** `media` 按 `upload_id` 查自己的预留记录，先登记恢复时间并交给本机验证队列，再确认消费。队列满时请求 MQ 重投。验证线程按上传 ID 直接处理，不等待周期扫描。客户端主动调用时先核对上传者、`file_id` 与 `upload_id`。两条路径都调用同一幂等处理逻辑，经 `storage.ConfirmUpload` 读取可信结果。普通文件由 `media` 流式解密，校验认证标签、实际类型、明文大小及可选预报摘要，计算 `file_sha256`、提取时长和尺寸。E2EE 只核验密文和可见属性，明文由接收端验证。
4. **发布文件。** `media` 用一次条件提交写入文件属性、稳定 URL 和封装的下载凭证，将状态从 `verifying` 改为 `ready`。重复事件、补偿和迟到的客户端确认均返回原结果。确定校验失败时标为 `rejected`，禁止引用并安排清理。后端暂不可用时保留待处理状态。
5. **故障恢复。** `storage` 和 `media` 按 `next_check_at` 索引分批领取需要重试的任务，使用有期限的处理租约和退避重试。`storage` 核对未决写入。`media` 在关联上传 ID 时就记录恢复时间，即使 Storage 在提交后、发布前退出，仍可补查。`cronjob` 按 `*/5 * * * *` 派发 `media.recover_uploads`，一个 Media 副本分批复核到期上传、接管租约已失效的验证并清理被拒绝的文件。S3、MQ 和跨服务 RPC 均放在[可重放事务](../infra/database/transaction.go)之外。

### 上传超时与清理

**上传限时 24 小时，`storage` 每 6 小时清理一次。** 首次创建任务时按服务端时间固定 `upload_deadline = created_at + 24h`。重复申请、续传、换发短期 `upload_token` 和切换后端都不延长时限。写凭证最晚在任务截止时失效。

- **进度统计。** `uploaded_bytes` 从 0 开始，只计当前尝试中已核实写入源站的字节。单次 PUT 成功后一次记账。分段按 `(upload_id, attempt_id, part_no)` 去重，在同一事务内保存分段结果并更新总数。超出授权长度立即拒绝。分段齐全、逐段长度正确且总数等于 `expected_bytes` 时，同一事务将任务转入待合并状态，由 `storage` 立即推进确认。
- **到期判定。** 以 `storage` 收齐最后一个请求体的时间为准。到达 `upload_deadline` 即停止接收新数据，中止尚未收齐的请求。已确定缺字节的任务立即对外返回 `expired`，重新上传需使用新的 `request_id`。截止前收齐的内容允许在截止后完成源站写入确认、合并和业务校验。写入结果不明时先返回处理中，按原任务核实。
- **批量扫描。** `cronjob` 默认按 UTC 每 6 小时派发一次 `storage.expire_uploads`，由一个 `storage` 副本扫描 `storage_uploads`，条件为 `status = 'uploading' AND upload_deadline <= now() AND uploaded_bytes < expected_bytes`，包括从未开始上传的任务。为未传齐的上传任务建立 `(upload_deadline, upload_id)` 部分索引，执行器使用记录级租约推进状态，后续清理由修复线程完成，无需列举桶内对象。正常调度下，到期后最多再等 6 小时进入清理批次，期间不能补传。
- **复核结果。** 清理前复查当前尝试和在途请求。若源站回执丢失，按原目标用 HEAD 或列举分段核对接收记录。已按时传齐的任务补记进度并继续确认。结果不明时保留对象并重试。
- **回收残留。** 确定未传完后，按尝试 ID、状态和进度做条件更新，将任务置为 `expired` 并登记清理任务，提交后发布 `storage.upload_expired` 事件。`media` 收到事件或通过 `ConfirmUpload` 查到过期后，将预留文件标为上传失败。`storage` 仅对该次尝试[中止分段上传](https://docs.aws.amazon.com/AmazonS3/latest/API/API_AbortMultipartUpload.html)、删除临时对象并复查迟到写入。清理失败可幂等重试。

例如周一 10:20 创建的任务，周二 10:20 仍差 1 字节就已失败。若按每天 00:00、06:00、12:00、18:00 扫描，周二 12:00 才处理残留数据。若周二 10:19 已传齐，即使 10:25 才合并完成，也按正常流程确认。

### 就绪前的引用与清理

- 若消息先于完成事件到达，`media.CheckAttachment` 核对归属后可触发一次相同的确认流程。仍在上传或校验时返回可重试的“文件处理中”状态，`message` 不落消息、不推送。客户端沿用原 `file_id` 和 `client_msg_id` 重试。已就绪时无需先调用 `CompleteUpload`。
- 已过期的任务返回上传失败，迟到的 `CompleteUpload` 不能恢复写入或引用。
- 已完成文件由 `media` 按业务策略检查引用，包括消息、头像、动态、封面和待提交的引用。清理前先阻止新引用并复核，存在引用或结果不明时保留。撤回、退群只影响后续领取 `File` 的权限，不改变其他引用方的文件。

### IM 文件的 AES 密钥

| 场景 | 加密与解密 |
| --- | --- |
| 普通客户端上传 | `media` 为每个文件生成独立的 32 字节随机密钥，通过 HTTPS 的 `PreUpload` 响应下发。客户端在上传前完成 AES-256-GCM 加密，获准读取的客户端从 `File` 取得 `decrypt_key` |
| 服务端生成 | 原件、完整封面和转码文件分别申请、加密、上传和确认。每个文件使用独立密钥和下载头。小尺寸公开缩略图按下述规则处理 |
| 端到端加密消息 | 保留[现有 E2EE 协议](CLIENT_E2EE.md)。发送设备生成文件密钥，放入加密正文交付接收设备。`media` 只交付密文地址和固定的下载头，服务端不生成明文预览 |

普通文件可复用 [Go 核心的分片加密实现](../client/core/media_crypto.go)。`PreUpload` 同时下发加密版本、随机上下文 ID、nonce 前缀和分片大小。每片明文最多 192 KiB 减 16 字节，密文含 16 字节认证标签。8 字节前缀加 4 字节大端片号构成 nonce，认证数据绑定协议域、上下文、原始长度和片号。遵守 [AEAD 的 nonce 唯一性要求](https://pkg.go.dev/crypto/cipher#AEAD)。下载时按预期片数和长度检查，逐片认证通过后再交给上层。

普通文件的密钥和下载凭证使用[信封加密](https://docs.cloud.google.com/kms/docs/envelope-encryption)保存，记录封装密钥版本。轮换封装密钥只需重新封装，保留原凭证的值。文件密钥与源站身份分离。含凭证或密钥的响应使用 `Cache-Control: no-store`，禁止记录响应正文，代理和追踪系统过滤 `Authorization` 及敏感字段。

## 缩略图和视频封面

- **缩略图**是普通文件的公开预览。服务端从已校验的原件或封面生成小尺寸图片，移除原图元数据。通过受限上传通道将图片写入单独的随机路径，由 `storage` 标记为公开缩略图。确认后只把 `thumbnail_url` 写回所属 `File`。生成失败或未生成时留空，不能用私有原件或封面的 URL 代替。
- **视频封面**保留 `cover_file_id`。按独立私有文件上传、加密和下载。可从同一张封面生成一张公开小图，二者使用不同的对象路径。知道小图 URL 不能据此访问完整封面。
- 缩略图的匿名权限只包括读取。客户端不能把任意文件标记为公开缩略图，也不能用公开 URL 列举、写入或删除对象。任何拿到该链接的人都能看到缩略图的内容。

## 下载与清理

1. **领取文件对象。** `media.Get(file_id, context)` 检查就绪状态和当前业务可见性。消息通过 `message.AuthorizeMedia` 核对引用及设备，动态通过 `timeline.AuthorizeMedia` 核对可见性，头像核对 `user` 的当前资料引用，独立上传核对归属。通过后一次返回 `File`，包括固定下载头和允许返回的解密材料。已有 `File` 的客户端可以直接下载。
2. **读取内容。** 每次 GET、HEAD 或 Range 时，文件入口按路径查已确认的对象并检查清理状态。私有文件只需校验请求头中的固定凭证与该对象的摘要是否匹配，无需回调业务服务。客户端按加密片边界续传，逐片验证并解密，完整下载后校验 `file_size` 和 `file_sha256`。E2EE 从加密消息取得文件密钥和原文件信息。
3. **缓存。** 文件入口先检查对象状态和所需凭证，再使用缓存内容。缩略图也要检查对象仍存在，无需校验用户身份。缓存按唯一对象路径隔离。无法在命中前执行检查的 CDN 不得直接返回缓存副本，改为回源校验。对外响应要求[复用前重新验证](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.2.2.4)，禁止缓存未授权响应。
4. **清理。** 确认文件应清理后，先将原件及其专属缩略图标记为不可读，使旧 URL 和固定头对新请求立即失效。清除 CDN 缓存并按各自的原始存储位置删除对象、清除凭证和密钥。物理删除失败可重试，不能恢复公开访问。独立封面按自身引用关系清理。路径永不复用。

**访问边界。** [Bearer 凭证的持有者即可使用凭证](https://www.rfc-editor.org/rfc/rfc6750.html#section-1.2)。退群、会话失效、消息撤回或管理员权限变化可阻止再次领取 `File`，无法单独收回已经交付的固定下载头。持有 URL 和有效头的人可以持续下载密文，持有解密密钥的人还可读取明文。清理无法收回已保存的副本。

## admin 公开文件和 IM 特权访问

### 管理后台自己的公开文件

`adminweb → gateway → admin → storage` 申请后台公开文件的上传参数。adminweb 用 `Authorization: Bearer <upload_token>` 上传原文件。`storage` 确认后，`admin` 通过 `ConfirmUpload` 取得稳定的公开 `file_url`。文件上传完成不会自动提交管理页面的业务修改。此流程不经过 `media`，不生成 IM 的 `file_id` 或 AES 密钥。

admin 公开入口只允许匿名 GET 和 HEAD 已确认的 `admin` 对象。域名、路径和记录中的用途必须一致，不能切换路径读取 IM 原件或封面。管理员代表 IM 用户生成的附件仍按 IM 资源处理。

### 管理员读取 IM 文件

`admin` 按[管理员鉴权流程](../service/admin/README.md)核验管理会话和`admin.media.read` 权限，记录目标、访问原因和结果。`admin` 通过 `media.InspectFile` 按 `file_id` 读取已确认的 `File`，管理页面用同一文件的固定只读头访问 `storage`。普通文件的解密材料由 `media` 在管理授权通过后交付，E2EE 文件始终无法从服务端取得解密密钥。跨桶特权不会把原件变成公开文件，也不允许覆盖或删除。

## 接口改动与客户端影响

| 接口 | 设计约定 |
| --- | --- |
| [media](../pb/media/api.proto) 对外业务 RPC | `PreUpload` 接收文件大小，预留文件并返回 `file_id`、`upload_id`、`upload_deadline` 和上传参数。可选的 `CompleteUpload` 主动触发确认并返回当前状态，允许迟到或重试。`Get` 按 ID 和业务上下文一次返回 `File`，含固定下载头、可选缩略图 URL 和封面 ID。现有 `Asset` 的 `size`、`media_type` 和 `filename` 分别对应普通文件的 `file_size`、`file_content_type` 和 `file_name` |
| media 内部 RPC | 供服务端生成方申请和确认，按 `file_id` 校验引用和派生关系，清理无引用文件及其缩略图 |
| [message](../pb/message/api.proto) 消息内容 | 附件只保存 `file_id`。沿用 `MediaContent.resource_id`（字段号 1）和[消息索引](../pb/message/model.proto)中的 `resource_id` 承载该 ID，保留 `caption`。E2EE 的 `resource_ids` 继续承载文件引用。消息协议不新增 URL、文件属性、下载凭证或解密密钥 |
| [admin](../pb/admin/api.proto) | 对外提供对象存储配置、连接检查、保存和同步状态接口，管理文件直接调用 `storage`。配置变更与特权文件访问分别校验管理权限 |
| [storage](../pb/infra/storage/storage.proto) 内部 RPC | `ApplyUpload` 接收 `expected_bytes` 并返回任务截止时间。增加 `ConfirmUpload`、分段上传、清理及配置管理接口。入口自动确认完整对象，`ConfirmUpload` 按原任务幂等推进或查询状态，已确认时返回同一结果，过期时返回 `expired`。下载阶段无需申请接口 |
| [user](../pb/user/api.proto) 与 bot | 头像通过 `media` 上传和读取，资料通过新字段 `avatar_file_id` 引用。设置时向 `media` 核对用途和归属，清空时解除引用。机器人上传沿用 bot 身份，由 bot 服务向 `media` 申请 |

服务间使用 littlerpc。仅业务服务的外部方法经 gateway 开放，`storage` 保持 `SERVICE_KIND_INFRA`，方法均为 `METHOD_VISIBILITY_INTERNAL`。新 RPC 使用 `airim.common.Status`，逐层保留 `source/code/message`。PB 原有字段号和含义保持稳定，不将旧 `avatar_url` 字段改作 ID。

**客户端上层操作保留，传输协议调整。**

- [头像核心](../client/core/avatar.go)保留 `runtime/UploadAvatar`，通过 `user.ApplyAvatarUpload` 代理申请 `media.PreUpload`。加密直传后把 `avatar_file_id` 交给 `user.SetAvatar`，资料页沿用公开缩略图，原件支持按 ID 获取。
- [共享 Go 核心](../client/core/file_transfer.go)保留宿主逐块回调。普通文件每 192 KiB 减 16 字节切片加密，聚合成最大 6 MiB 的密文段直传。已由端到端协议加密的文件直接传密文。旧分块接口仍由 `media` 代理，临时分块写入 S3，合并后清理。
- 文件请求只允许受信文件域名，沿用客户端代理，不向重定向地址转发凭证。浏览器跨域访问时，文件入口按允许的来源和方法响应 CORS 预检，在 [`Access-Control-Allow-Headers`](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Access-Control-Allow-Headers) 中显式列出 `Authorization`。新服务与客户端配套发布，旧客户端无法自动完成这套加密直传流程。

## storage 后端配置与文件定位

### 管理入口和配置来源

```mermaid
flowchart LR
    W[adminweb 对象存储页] -->|同源管理 API| G[gateway]
    G --> A[admin]
    A -->|内部 RPC 查询、检查、保存| S[storage]
    S -->|带预期版本写入 JSON| K[(metakv)]
    K -->|Get + Watch| J[每个 storage 副本的 JsonConfig]
    J -->|新建上传时 Load| U[ApplyUpload]
    U -->|绑定 target_id 与物理位置| P[(storage_uploads)]
    F[文件入口] -->|按 URL 查原记录| P
```

- **写入。** `adminweb → gateway → admin → storage`。沿用[服务配置页](../service/adminweb/src/views/Operations.vue)的管理员身份、版本和变更原因。`admin` 负责鉴权与审计，`storage` 核验绑定本次操作和版本的管理授权，校验配置、测试目标、封装密钥并通过 metakv RPC 保存。普通文件 URL、上传凭证和 `from_service` 都不能授权修改配置。
- **读取。** 每个 `storage` 副本启动时调用一次 [`config.NewJsonConfig`](../infra/config/metakv.go)，服务名 `storage`、配置名 `object_storage`，对应 metakv 的 `config/storage/object_storage`。整个 JSON 作为一个版本更新。运行时直接用[配置库的原子快照](../infra/config/config.go)，无需额外的配置缓存或逐请求查询 metakv。
- **通用配置入口。** 现有 [`GetServiceConfig / PutServiceConfig`](../service/admin/config.go) 能直接读取和覆盖 JSON。对象存储配置在通用页面引导至专页，服务端对该键统一走 `storage` 的脱敏读取和专用变更流程，避免绕过密钥处理、引用检查或版本控制。

### metakv 中的 JSON

`routes` 指定每类业务新上传使用的目标。`targets` 按不可变的 `target_id` 保存后端、区域、桶和受保护的凭据。以下示例中 IM 已切至 OSS，历史 IM 文件仍可访问 SeaweedFS。`admin` 保持原目标。密文字段均为示意值。

```json
{
  "routes": {
    "im": "im-oss-v1",
    "admin": "admin-local-v1"
  },
  "targets": {
    "im-local-v1": {
      "scope": "im",
      "provider": "seaweedfs",
      "region": "us-east-1",
      "endpoint": "http://seaweedfs:8333",
      "bucket": "airim-im",
      "credentials": { "key_version": "k1", "sealed": "<encrypted-im-local>" }
    },
    "im-oss-v1": {
      "scope": "im",
      "provider": "oss",
      "region": "cn-hangzhou",
      "endpoint": "https://s3.oss-cn-hangzhou.aliyuncs.com",
      "bucket": "airim-im-hz",
      "credentials": { "key_version": "k1", "sealed": "<encrypted-im-oss>" }
    },
    "admin-local-v1": {
      "scope": "admin",
      "provider": "seaweedfs",
      "region": "us-east-1",
      "endpoint": "http://seaweedfs:8333",
      "bucket": "airim-admin",
      "credentials": { "key_version": "k1", "sealed": "<encrypted-admin-local>" }
    }
  }
}
```

**密钥管理。** 管理员可在专页配置或替换 COS 的 SecretId/SecretKey、OSS 和 S3 的 AccessKey ID/Secret、SeaweedFS 的 S3 凭据。凭据只写入，已有密钥仅显示“已配置”，留空保留原值。`storage` 在受保护的连接上接收凭据，使用[独立于密文保存的封装密钥](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)加密后存入 JSON，封装密钥由 Swarm secret 或 KMS 提供。凭据与目标身份绑定。新目标变更了厂商、账号或端点时必须提供对应凭据。配置查询、审计、RPC 快照和错误信息不返回明文或可复用的密文。业务文件的 AES 密钥独立管理。

**校验。** `routes` 必须引用存在且 `scope` 匹配的目标。IM 与 admin 不能指向同一物理桶。各桶使用[独立且限定桶范围的身份](https://github.com/seaweedfs/seaweedfs/wiki/S3-Credentials)。厂商、桶、地域、寻址和凭据应匹配。云端按地域生成受信端点，AWS 可省略 `endpoint`。自建端点只允许部署时登记的[受信目标](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html#case-1-application-can-send-request-only-to-identified-and-trusted-applications)。测试连接只操作该目标下专用的随机探测对象，核对写入、读取和清理结果。

### 保存与热更新

1. 页面调用 `admin.ManageStorage(action=get)` 获取已保存版本、脱敏目标和当前路由。编辑、测试和保存经 `admin` 代理至 `storage` 的内部 RPC。`storage` 服务端重新校验变更，不能信任页面的测试结果。使用 `jjs-go` 编解码并遵守[配置库](../infra/config/README.md)的 1 MiB 限制。
2. 保存提交 `version`、变更内容和变更原因。`storage` 基于当前版本生成完整 JSON，使用 metakv 条件写入（`PutRequest.Version = version + 1`）。冲突时保留服务端新值并提示重新核对。结果不确定时先核对已保存版本和目标，避免重复创建。审计仅记录操作 ID、操作者、变更原因、目标、版本、时间和结果。
3. 每个副本用 `config.NewJsonConfig[ObjectStorageConfig](ctx, "storage", "object_storage", opts)` 先 Get 再 Watch。`Options.Validate` 校验完整配置，运行中收到无效版本时保留上次有效快照，配置库记录不含配置正文的告警。订阅断开或历史压缩后由库重新读取。`Load().Present == false` 时禁止创建新任务，管理入口可初始化配置。若首次加载已有配置时校验失败，服务拒绝启动，先核对封装密钥和已保存的配置。
4. 条件写入成功代表版本已保存。各副本报告已加载版本，管理台分别显示“已保存”“同步中”和“全部生效”。同步期间按各副本实际读取的版本分配新任务并记录版本，所有在用副本加载完成后再宣告切换完成。未加载目标的副本先等待配置追上，失败则返回可重试错误，绝不改用当前默认桶。

### 只影响新上传

| 场景 | 选择存储位置的依据 |
| --- | --- |
| 第一次成功创建上传任务 | 一次 `Load()` 取得同一版本的 `routes` 和 `targets`，将 `scope`、`target_id`、配置版本、桶和路径写入 `storage_uploads` |
| 重复申请、分段、重试、确认和中止 | 依据业务幂等标识或 `upload_id` 找原任务，即使尚未上传第一字节也沿用原目标。并发申请由唯一约束确定胜出的记录 |
| 旧消息、头像、历史附件的下载和删除 | `media` 按 `file_id` 取回原 `file_url`，`storage` 按原记录的 `target_id` 取得连接参数和凭据。禁止用当前 `routes` 重算位置 |
| 更改端点、桶、地域或密钥 | 创建新目标版本，选择是否切换新上传。已引用目标保持原样。撤销云端旧凭据会影响旧文件，页面需在操作前提示 |
| 回切或停用 | 回切只修改后续新任务的路由。仍有路由、对象、未完成上传或清理任务引用的目标不得删除。旧对象不复制、不改 URL、不跨桶回退 |

例如 IM 从 SeaweedFS 切换到 OSS 前，任务 A 已完成，B 已预申请。全部副本同步后再申请 C。A 的旧链接和 B 的续传仍走 SeaweedFS，C 写入 OSS。此时回切不会改变 C 的下载位置，后台公开文件始终按自己的记录读写。

### 管理台页面

[查看对象存储交互原型](storage-admin.html)（本地打开，示例数据，仅演示操作）。[实现入口](../service/adminweb/src/views/Storage.vue)为「系统运维 → 对象存储」。root 可管理全部配置，其他管理员按 `admin.storage.read`、`admin.storage.write`、`admin.storage.upload` 和 `admin.media.read` 分别授权。生产页面复用 Vue 2、Element UI、`DataTable` 和 `EditDialog`。

- **业务写入目标。** 分别展示 IM 与管理后台的当前后端、地域、桶、配置版本和副本同步状态。“切换存储”只列出与业务匹配的目标，确认前展示旧值、新值、影响范围和变更原因。
- **存储目标。** 支持新增、编辑为新版本、测试连接和查看历史引用。表单按厂商显示地域、端点、Bucket 和凭据字段。已使用的目标保留，独立标识“用于新上传”“仅历史引用”和“可切换”。
- **提交与恢复。** 未配置时引导添加首个目标。未加载完成或请求失败时禁止覆盖。测试失败定位字段，提交中防重复点击。版本冲突时重新加载后确认，保存超时先查结果。切换账号、关窗、会话失效或提交完成后清空密钥输入，浏览器不持久化密钥。

### 四种后端的共同约定

1. 基本操作包括 PUT、HEAD、GET、单段 Range、DELETE，以及分段上传的创建、上传、列举、完成和中止。上传和下载请求不能指定 `target_id`、云端 endpoint 或原生分段上传 ID。
2. 采用有界缓冲或可回读的临时文件，为每次 PUT 和分段提供确定的长度。按服务能力配置 [SDK 校验和](https://docs.aws.amazon.com/sdk-for-go/v2/developer-guide/s3-checksums.html)，验证 SDK 实际发出的请求头和编码。对象 ETag 只作为后端返回的标识，不能统一视为内容摘要。
3. 并发上传以数据库条件提交为准。对于实测支持的后端，可以额外使用 [S3 条件写入](https://docs.aws.amazon.com/AmazonS3/latest/userguide/conditional-writes.html)保护同名对象，避免把某一家的扩展请求头作为公共接口的前提。

## Docker Swarm 部署架构

[应用清单](../infra/deploy/stack.yaml)中的 `storage` 接入 PostgreSQL，移除原本地卷和固定节点约束。自建集群使用[独立存储清单](../infra/deploy/stack.seaweedfs.yaml)和[应用网络覆盖清单](../infra/deploy/stack.origin.yaml)。环境变量见[部署说明](../infra/deploy/README.md#seaweedfs-与-s3-部署)。

| 环境 | Swarm 部署方式 | 文件存放位置 |
| --- | --- | --- |
| 本地开发、单机联调 | 在应用 stack 上叠加 [stack.local.yaml](../infra/deploy/stack.local.yaml)，增加单实例 `seaweedfs` 服务 | SeaweedFS 专用持久卷，固定到 `AIRIM_DATA_NODE` |
| 多节点自建 | 应用和 SeaweedFS 分成两个 stack，独立发布和扩容 | SeaweedFS 的 Volume Server 数据盘，跨主机放置副本 |
| 云上托管 | Swarm 只部署 airim 及配套服务，`storage` 连接同地域的托管端点 | COS、OSS 或 Amazon S3 的私有桶 |

### 应用与文件入口

- 统一用 [`docker stack deploy`](https://docs.docker.com/engine/swarm/stack-deploy/) 发布。对象存储版本移除 `storage` 的 `storage-data` 挂载和固定节点 ID，按普通 infra 服务调度，按任务槽位分配节点 ID。各副本通过 `storage_uploads` 协调上传和确认，任意副本都能接手续传、下载和清理。
- 客户端通过文件域名访问 `storage` HTTP 入口。多节点使用 Swarm ingress。本地覆盖清单以 [host 模式发布固定端口](https://docs.docker.com/engine/swarm/services/#publish-a-services-ports-directly-on-the-swarm-node) `8081`，单机运行一个 `storage` 副本。跨副本测试在多节点环境进行。
- 对象存储配置由 metakv 统一分发。部署只需提供 metakv 连接、密钥封装所需的 Swarm secret 或 KMS 身份、受信自建端点和 `AIRIM_STORAGE_PUBLIC_URL`。修改业务写入目标无需重新发布 stack。
- 就绪检查覆盖 PostgreSQL、已加载的配置和每类业务的写入目标。按 `scope` 和 `target_id` 监控仍有引用的后端。单个故障目标的请求单独报错，其他目标仍可读写。

### SeaweedFS 单机与集群

**单机联调。** 使用 [`weed server -s3`](https://github.com/seaweedfs/seaweedfs/blob/master/weed/command/server.go) 在同一任务中运行 Master、Volume Server、Filer 和 S3 网关，持久化 Master 和 Volume Server 数据目录，Filer 连接外部 PostgreSQL。显式加载 [S3 身份配置](https://github.com/seaweedfs/seaweedfs/wiki/S3-Credentials)，禁止匿名回源。`storage` 与 `seaweedfs` 使用专用存储网络，`8333` 和各组件端口均不发布到宿主机。单机用于验证协议与重启后的数据持久性。

**多节点自建。** 两个 stack 通过预建的[专用 overlay 网络](https://docs.docker.com/engine/network/drivers/overlay/) 连接 `storage` 和 S3 网关。网关到 Filer、Master、Volume Server 的流量留在 SeaweedFS 内部网络。建议从以下配置起步。

| 组件 | 部署与数据归属 |
| --- | --- |
| S3 网关 | 至少 2 个副本，分布在不同主机，对 `storage` 提供一个稳定的 S3 端点 |
| Filer | 至少 2 个副本，使用同一个独立的 PostgreSQL 元数据库。所有副本使用一致的 Filer 配置 |
| [Master](https://github.com/seaweedfs/seaweedfs/wiki/Failover-Master-Server) | 3 个成员分布在不同主机，各自使用稳定地址和独立持久卷 |
| Volume Server | 每个实例绑定实际数据节点和磁盘。扩容时新增数据盘或节点，按真实主机和机架配置[卷副本](https://github.com/seaweedfs/seaweedfs/wiki/Replication) |

### 复用 PostgreSQL 与 Valkey

单机和多节点自建环境均复用现有基础设施。SeaweedFS 的[原生 Filer 配置](https://github.com/seaweedfs/seaweedfs/blob/master/weed/command/scaffold/filer.toml)由 Swarm 部署维护，业务写入路由继续由 metakv 管理。

| 现有实例 | 分库和账号示例 | 使用范围 |
| --- | --- | --- |
| PostgreSQL | 独立库 `seaweedfs_filer`，专用登录角色 `seaweedfs_filer_rw` | 使用 `postgres2` 作为 Filer 默认元数据存储，关闭本地默认元数据后端。仅授予该库和专用 schema 所需的建表、索引及读写权限，核对 [PUBLIC 的默认权限](https://www.postgresql.org/docs/current/ddl-priv.html) |
| Valkey | 预留独立逻辑库（示例 DB 2）、ACL 用户 `seaweedfs_tmp` 和键前缀 `seaweedfs:tmp:` | 仅在有可丢弃的临时目录时，验证所选版本的 `redis2` 兼容性后，对独立路径配置 `location`、`database`、`username` 和 `keyPrefix`。正式桶和分段上传元数据始终由 PostgreSQL 托管 |

- [当前 Swarm 清单](../infra/deploy/stack.yaml)的 Valkey 配置为 256 MiB、`noeviction` 且关闭持久化。`redis2` 是 Filer 存储后端，不会自动给 PostgreSQL 加缓存。初版只启用 PostgreSQL，Valkey 按需复用，临时数据丢失不得影响上传确认或文件定位。
- Valkey 的[逻辑库](https://valkey.io/commands/select/)共享实例内存和持久化策略。启用复用时，先确认库号未占用，按[数据库与键权限](https://valkey.io/topics/acl/#database-permissions)限定专用账号的 `db=2`、键前缀和命令，限制现有业务账号访问该库。验证双向隔离、重连选库和内存余量，不共用默认密码。
- 仅给需要连接的 Filer 任务挂载独立凭据，单机模式挂给合并任务。多节点的存储 stack 显式配置到共享实例的内网连接，不对外发布数据库端口。Filer 库单独核算连接预算、备份和恢复，避免业务库重置、清缓存或部署回滚影响文件索引。
- 单机和集群均保持 Filer 的 [`saveToFilerLimit`](https://github.com/seaweedfs/seaweedfs/blob/master/weed/command/filer.go) 为 `0`，文件字节写入 Volume Server，元数据库只保存索引等元数据。用微小头像、单块语音和不足一块的尾块检查实际落盘位置。

Swarm 负责调度任务，SeaweedFS 负责复制数据。使用[节点本地卷](https://docs.docker.com/engine/swarm/services/#data-volumes)的任务要绑定对应节点，防止故障后在其他节点挂载同名空卷。同机架三台独立主机做三副本时，掉一台可读取幸存副本。若要求此时仍能按三副本写入，至少准备第四台符合放置条件的主机和可用卷空间，实测降级写入与修复。另行备份对象和元数据，演练联合恢复。

## 开发环境首次部署对象存储版本

**在对象存储版本就绪并部署到开发机时，一次性重置 airim 全部业务库。** 开发账号、消息、附件、动态和头像引用都会清空。此操作独立于服务启动和日常重启，只适用于本次开发环境初始化。

1. 先为 SeaweedFS 准备独立的 Filer 数据库、账号和凭据，再在开发机 Swarm 准备 SeaweedFS、IM 和 admin 两个私有桶、文件入口与封装密钥。通过管理入口写入初始 JSON，验证各副本加载、源站凭据和隔离对象读写。确认新版服务可部署后，停止开发环境的应用写入和后台消费，防止旧进程重新创建原表。
2. 根据[数据库配置](../infra/database/database.go)核对开发环境主库 `database` 和 `AIRIM_DATABASE_NAMES` 指定的全部业务库（默认包含 `message`）。按实际库名重建，保留角色和授权。排除 PostgreSQL 系统库、SeaweedFS 的 Filer 元数据库、Grafana 和其他项目，保留共享实例及其数据卷。
3. 由各服务在空库创建表。同步更新 [media 模型](../pb/media/model.proto)、生成的 ORM 和启动建表语句，创建 `media_files`、`media_part_hashes`、`storage_uploads` 及 `storage_upload_outbox`，取消 `media_chunks`。停用旧头像卷，清除失效会话，隔离重置前的待投递事件，避免复用旧用户 ID 后串号。
4. 初始化开发账号并验证头像、普通附件、端到端加密附件和动态媒体。核对 SeaweedFS 中的实际对象和 PostgreSQL 中的引用，重启应用后再次下载并校验内容，验证成功后恢复联调。

## 实现与验证范围

- `storage` 的[真实对象测试](../infra/service/storage/s3_integration_test.go)在本机隔离 PostgreSQL 和 SeaweedFS 上覆盖单次上传、分段合并、兼容分块、Range、HEAD、删除和超时中止。使用专用测试库并设置 `AIRIM_TEST_POSTGRES=1`、回环地址 `AIRIM_TEST_SEAWEEDFS` 和测试进程专用的 `AIRIM_TEST_S3_ID`、`AIRIM_TEST_S3_SECRET`，在 `infra` 目录运行 `go test ./service/storage -run TestSeaweedFSLifecycle -count=1`。测试创建随机临时桶并在完成后删除。
- 本机还联调了 metakv 配置订阅、MQ、`storage` 和 `media`。省略 `CompleteUpload` 后，头像、独立封面和两段上传的附件均自动就绪。新目标探测失败时保留原路由，切换成功后旧对象和续传仍使用原桶。[切换回归测试](../infra/service/storage/server_test.go)覆盖原链接、固定凭证和删除位置。
- 目前由 `storage` 校验每次下载，返回 `Cache-Control: no-store`。已完成文件不参与上传超时清理。尚未启用跨业务未引用文件回收和第三方 CDN 缓存清除。普通静态预览为 JPEG，GIF 公开预览取首帧，原文件保留全部帧。完整视频封面由生成方以 `cover` 用途单独上传。
- [SDK 请求测试](../infra/service/storage/provider_test.go)检查四种后端的寻址、签名头和请求体编码。真实 COS、OSS、Amazon S3 桶和多节点 Swarm 故障切换仍需在相应环境验收。

## 验收重点

1. **上传范围。** 修改目标路径、桶、方法、授权头或分段号均被拒绝。并发使用同一凭证只成功写入一份内容。覆盖短传、超长、过期、丢响应、重试、跨副本确认和伪造他人 `upload_id`。
2. **密钥与内容。** 普通 IM 原件、完整封面和转码文件在对象存储中均为密文。错误密钥、截断、换片或损坏不能通过验证。E2EE 不返回解密密钥、不生成公开小图。日志中没有密钥或凭证。
3. **文件鉴权。** 缺失、重复、篡改或跨文件使用私有下载头均失败。上传与下载凭证不能互换。仅通过 URL 参数提交有效凭证失败。核对 Bearer 凭证不会透传到 S3。同一固定头跨时间、跨副本、重启、存储切换及 Range 续传均可用。验证业务权限变化后不能重新领取文件对象，已领取的固定头在文件清理前仍能读取。
4. **业务隔离。** [头像测试](../service/message/storage_integration_test.go)和[群附件测试](../service/message/services_integration_test.go)覆盖申请、确认、引用、授权下载和本地解密。admin 公开文件无需登录即可下载，无法用公开入口访问 IM 桶或匿名上传。
5. **后端兼容性。** SeaweedFS、COS、OSS、Amazon S3 分别使用隔离测试桶运行同一套集成测试。验证签名、寻址、普通上传、分段上传与中止、HEAD、Range、删除、并发写和凭据轮换。检查实际请求的 Host、长度、校验和及编码。记录每个后端的验证结果。
6. **切换与故障。** 在后端 A 创建文件并开始另一个分段上传，将新写入切到 B。验证旧 URL 可读、分段仍在 A 完成、新文件写入 B、删除只作用于原后端。模拟 A 超时，确认不会在 B 创建同名对象或误报成功。比较各后端的小文件和 100 MiB 文件上传延迟、下载首字节时间、回读流量和请求成本。
7. **Swarm 与 SeaweedFS。** 单机重建任务并复用原卷，核对文件摘要，确认外部无法直连源站。多节点在一个 `storage` 副本创建上传，停止该副本后由另一个副本续传、确认和下载。分别下线一个 S3 网关、一个 Filer 和一个数据节点，验证可用性、卷副本修复及恢复后的内容一致性。
8. **配置变更。** 验证初次创建、密钥脱敏、跨业务选错桶、非法端点、同时编辑、结果未知和重复提交。模拟错误 JSON、配置缺失、订阅掉线、不同副本加载进度不一致及重启重载。按上述 A、B、C 三个文件演练切换和回切。
9. **消息引用与文件对象。** 消息入库、推送、补拉和转发的附件引用均只有 ID。用 JPEG、PNG、MP4 视频和 PDF 核对 `file_content_type`、明文大小、摘要、时长及尺寸。重复确认和不同获准用户领取同一文件时下载头完全相同，领取后可直接播放和续传。
10. **派生文件和清理。** 验证缩略图没有独立文件 ID、不加密、无需鉴权。完整封面有独立 ID、下载头和密钥。命中 CDN 缓存时清理原件，原链接、旧下载头和所属缩略图均不能再读取。仍有独立引用的封面继续可读。
11. **管理特权。** `admin` 审计 IM 特权访问，通过 `media.InspectFile` 取回文件对象后从 `storage` 下载。管理员撤权后不能重新领取文件对象，E2EE 文件始终不返回解密密钥。
12. **缺少主动确认。** 分别在单次 PUT 成功后、末段先到且其他段补齐后关闭客户端，完全不调用 `CompleteUpload`。验证同一 `file_id` 最终就绪且未自动发送消息。覆盖未传、缺段、上传截止时仍在合并、S3 成功但进程未提交、MQ 不可用、重复事件与迟到确认，检查文件对象和固定下载凭证各生成一次，已引用文件不会被清理。
13. **共用实例。** 检查 Filer 账号和业务账号相互隔离。重启 Filer 后核对历史文件和续传任务。若启用 Valkey 临时路径，模拟该路径数据丢失，验证持久文件索引和在途上传不受影响。
14. **上传超时。** 用可控时钟覆盖未上传、差 1 字节、重复上传同一段、截止时仍在接收、截止前收齐但延迟确认等情况。验证换发凭证不能延长 24 小时，未传完的任务到点即失败且每 6 小时批量回收。模拟多副本并发确认和清理、源站回执丢失及中止失败重试，核对不重复计数、不误删已传齐的对象、不扫描整桶。
