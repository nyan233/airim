# IM 文件上传、下载与对象存储

[Web 入口与下载时序](WEB_INGRESS.md#存储管理与文件传输) · [媒体权限](../service/media/README.md) · [部署与密钥](../infra/deploy/README.md#seaweedfs-与-s3-部署)

## 服务边界

客户端通过 gateway 申请授权和提交回执。media 核对用户、用途、文件大小和引用可见性，admin 负责管理操作和审计。storage 只在内网提供 [RPC](../pb/infra/storage/storage.proto)，管理存储目标、随机对象键、签名及任务状态。实际文件流走对象域到 S3 Gateway。公开链接只指向独立的公开桶。

| 内容 | 存储位置 | 客户端取得的地址 |
| --- | --- | --- |
| 聊天和动态原件、头像、完整封面 | IM 私有桶 | `media/Get` 返回的 60 秒 GET 签名 |
| 公开缩略图 | 核验后复制到公开桶的 `thumb/` | 稳定的 `thumbnail_url` |
| 管理台公开文件 | 后台私有桶分片，确认后复制到公开桶的 `admin/` | `ManageStorage(confirm)` 返回的稳定 URL |

## 上传与发送

```mermaid
sequenceDiagram
    participant C as 客户端
    participant M as gateway → media 或 admin
    participant R as storage
    participant S as S3 Gateway
    C->>M: 文件元数据、request_id
    M->>R: ApplyUpload（服务端确定 scope、用途和大小）
    R->>S: 新任务创建 multipart，重试时列出已传分片
    R-->>M: 任务 ID、缺片 PUT 签名、已有 ETag
    M-->>C: 分片授权和必要的加密参数
    loop 每个缺失分片
        C->>S: PUT 签名 URL
        S-->>C: 200 和 ETag
    end
    C->>M: 确认任务，按片号提交 etags
    M->>R: ConfirmUpload
    R->>S: ListParts，按权威回执完成合并，再核对大小
    opt 缩略图或后台公开文件
        R->>S: CopyObject 到公开桶
    end
    R-->>M: 文件状态和公开副本 URL（如有）
    M-->>C: 业务核验完成后返回可引用的文件 ID
```

1. IM 使用 `media/PreUpload`，机器人使用 `bot/BeginUpload`，管理台使用 `admin/ManageStorage` 的 `apply` 操作。相同操作标识与相同元数据可重试，已创建任务绑定创建时的目标。上传任务有效期 24 小时，分片授权最长 15 分钟。
2. 每片为 6 MiB，最后一片可以更短。单片文件同样走 S3 UploadPart。直接 PUT URL 原文，禁止携带 Cookie、Authorization 或业务令牌。保留 S3 的 ETag，重试时用原申请获取未完成分片。Go 核心将本地加密帧组合后上传。S3 ETag 仅用于确认分片，文件完整性由媒体服务与客户端另外校验。
3. `media/CompleteUpload`、`bot/CompleteUpload` 或后台 `confirm` 回传任务 ID 和按片号排序的 `etags`。storage 校验范围、长度、重复片、ETag 和总长度。内部恢复、头像引用及缩略图确认可以直接按 S3 回执完成。确认后的私有文件只返回对象引用。业务核验完成前禁止引用，上传和发消息分开。
4. 后台查看 IM 原件时，`admin` 校验权限和理由，调用 `media.InspectFile` 并记录审计。访问使用相同的短时授权。业务访问策略、存储端签名凭据和桶策略各自负责相应边界。

### 自动确认与失败恢复

[上传状态机](../infra/service/storage/upload.go)先持久化组装状态。超时或丢失完成回执时，通过 HEAD 核对对象，按版本与租约重试。重复确认读取同一结果。确认状态提交后，storage 向 [MQ](../infra/service/mq/README.md) 发布 `storage.uploaded`。未收到确认时，将事件写入 `storage_upload_outbox` 待补发。

media 按 `upload_id` 登记恢复时间并唤醒核验队列，队列满时请求 MQ 重投。若通知丢失或处理进程退出，cronjob 默认每 5 分钟派发 `media.recover_uploads`，由一个 media 副本分批复核到期记录。文件就绪以服务重新核实的结果为准。

### 上传超时与清理

cronjob 默认每 6 小时派发 `storage.expire_uploads`。storage 扫描超期任务，核对 S3 分片后终止并清理未传齐的上传。业务删除先在记录上禁止签发新链接，后台清理私有对象和公开副本。S3 运维还应配置未完成分片生命周期，回收创建 multipart 后、任务记录落盘前进程退出留下的孤立上传。

## 下载与清理

`media/Get` 先调用 [readable](../service/media/server.go) 审核请求上下文，再由 storage 按已确认、未删除的任务签发。响应的 `asset.file_url` 和 `asset.expires_at` 只用于当次传输。消息、业务表和长期缓存不得记录完整预签名 URL。

[客户端](../client/core/file_transfer.go)在受信对象域使用 Range 读取并校验 Content-Range。过期时按原引用上下文重新申请，校验对象、摘要和加密参数后续传。已签发链接在剩余有效期内仍可用。服务器生成和检查文件时通过内部 RPC 指定 `internal`，直接使用对应的内网签名地址。

### IM 文件的 AES 密钥

普通文件使用独立密钥。media 使用信封加密保存文件密钥，客户端按 [filetransfer](../infra/filetransfer/) 的帧参数加解密。端到端加密文件遵循[客户端协议](CLIENT_E2EE.md)，media 只保存密文元数据。客户端上下文和分片序号参与校验。

## 缩略图和视频封面

media 从已校验的图片或视频封面生成小尺寸 JPEG，缩略图还须经私有桶上传和 S3 确认。完整封面使用独立的 `cover_file_id` 和授权上下文。任何获得公开 URL 的人均可看到缩略图，匿名权限限于公开桶的对象读取。

## storage 后端配置与文件定位

### 管理入口和配置来源

```mermaid
flowchart LR
    W[adminweb 对象存储页] -->|同源管理 API| G[gateway]
    G --> A[admin]
    A -->|内部 RPC 查询、检查、保存| S[storage]
    S -->|带预期版本写入 JSON| K[(metakv)]
    K -->|Get + WatchStream| J[每个 storage 副本的 JsonConfig]
    J -->|新建上传时 Load| U[ApplyUpload]
    U -->|绑定 target_id 与物理位置| P[(storage_uploads)]
    F[签名与确认 RPC] -->|按任务 ID 查询| P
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
3. 每个副本用 `config.NewJsonConfig[ObjectStorageConfig](ctx, "storage", "object_storage", opts)` 先 `Get` 再通过 `WatchStream` 接收变更。`Options.Validate` 校验完整配置，运行中收到无效版本时保留上次有效快照，配置库记录不含配置正文的告警。短暂断线后按版本续订，历史截断后由配置库重新读取。`Load().Present == false` 时禁止创建新任务，管理入口可初始化配置。若首次加载已有配置时校验失败，服务拒绝启动，先核对封装密钥和已保存的配置。
4. 条件写入成功代表版本已保存。各副本报告已加载版本，管理台分别显示“已保存”“同步中”和“全部生效”。同步期间按各副本实际读取的版本分配新任务并记录版本，所有在用副本加载完成后再宣告切换完成。未加载目标的副本先等待配置追上，失败则返回可重试错误，绝不改用当前默认桶。

### 只影响新上传

| 场景 | 选择存储位置的依据 |
| --- | --- |
| 第一次成功创建上传任务 | 一次 `Load()` 取得同一版本的 `routes` 和 `targets`，将 `scope`、`target_id`、配置版本、桶和路径写入 `storage_uploads` |
| 重复申请、分段、重试、确认和中止 | 依据业务幂等标识或 `upload_id` 找原任务，即使尚未上传第一字节也沿用原目标。并发申请由唯一约束确定胜出的记录 |
| 旧消息、头像、历史附件的下载和删除 | `media` 按 `file_id` 取回 `upload_id`，`storage` 按原记录的 `target_id` 取得连接参数和凭据。禁止用当前 `routes` 重算位置 |
| 更改端点、桶、地域或密钥 | 创建新目标版本，选择是否切换新上传。已引用目标保持原样。撤销云端旧凭据会影响旧文件，页面需在操作前提示 |
| 回切或停用 | 回切只修改后续新任务的路由。仍有路由、对象、未完成上传或清理任务引用的目标不得删除。旧对象不复制、不改 URL、不跨桶回退 |

[S3 SDK](../infra/service/storage/s3.go) 保留多后端连接及探测。当前外部部署使用同一对象域与同一 S3 Gateway，切换前需确认新旧桶均由该入口提供，签名身份和地域匹配。直接切换到独立云端点不会自动组建跨云路由。

### 管理台页面

[查看对象存储交互原型](storage-admin.html)（本地打开，示例数据，仅演示操作）。[实现入口](../service/adminweb/src/views/Storage.vue)为「系统运维 → 对象存储」。root 可管理全部配置，其他管理员按 `admin.storage.read`、`admin.storage.write`、`admin.storage.upload` 和 `admin.media.read` 分别授权。生产页面复用 Vue 3、Element Plus、`DataTable` 和 `EditDialog`。

- **业务写入目标。** 分别展示 IM 与管理后台的当前后端、地域、桶、配置版本和副本同步状态。“切换存储”只列出与业务匹配的目标，确认前展示旧值、新值、影响范围和变更原因。
- **存储目标。** 支持新增、编辑为新版本、测试连接和查看历史引用。表单按厂商显示地域、端点、Bucket 和凭据字段。已使用的目标保留，独立标识“用于新上传”“仅历史引用”和“可切换”。
- **提交与恢复。** 未配置时引导添加首个目标。未加载完成或请求失败时禁止覆盖。测试失败定位字段，提交中防重复点击。版本冲突时重新加载后确认，保存超时先查结果。切换账号、关窗、会话失效或提交完成后清空密钥输入，浏览器不持久化密钥。

### 四种后端的共同约定

1. 基本操作包括 PUT、HEAD、GET、单段 Range、DELETE，以及分段上传的创建、上传、列举、完成和中止。上传和下载请求不能指定 `target_id`、云端 endpoint 或原生分段上传 ID。
2. 采用有界缓冲或可回读的临时文件，为每次 PUT 和分段提供确定的长度。按服务能力配置 [SDK 校验和](https://docs.aws.amazon.com/sdk-for-go/v2/developer-guide/s3-checksums.html)，验证 SDK 实际发出的请求头和编码。对象 ETag 只作为后端返回的标识，不能统一视为内容摘要。
3. 并发上传以数据库条件提交为准。对于实测支持的后端，可以额外使用 [S3 条件写入](https://docs.aws.amazon.com/AmazonS3/latest/userguide/conditional-writes.html)保护同名对象，避免把某一家的扩展请求头作为公共接口的前提。

## Docker Swarm 部署架构

单机叠加 [stack.local.yaml](../infra/deploy/stack.local.yaml)。多节点部署使用[文件 stack](../infra/deploy/stack.seaweedfs.yaml)。应用通过 `file-origin` 连接内网 S3，Traefik 通过 `edge-objects` 转发外部对象域。私有目录关闭匿名读取。配置和检查见[部署说明](../infra/deploy/README.md#seaweedfs-与-s3-部署)。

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

本次开发版直接替换旧文件表和客户端协议。联调时使用新建的独立数据库，创建三个桶，配置 S3 身份及路由，随后验证头像、普通附件、端到端加密附件与动态媒体。服务启动不自动清空库或卷。
