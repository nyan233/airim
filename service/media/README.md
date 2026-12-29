# media 媒体服务

[文件传输](../../docs/STORAGE.md)覆盖聊天、动态、头像、封面和机器人附件。`media_files` 保存文件元数据、封装后的密钥及上传状态。客户端通过对象域直接向 S3 传输，storage 负责内部签名和确认。

1. `media/PreUpload` 接收 `size`、`media_type`、`request_id`、`mode` 和可选用途。当前 PB 在 `Asset` 中同时返回 `resource_id` 与 `file_id`，值相同。`parts` 按顺序给出预签名 PUT 地址、字节数和已上传标记，已上传的片返回 ETag。
2. 普通文件按返回的 `aes_key` 与 `encryption` 参数加密。E2EE 文件直接上传客户端密文。重复申请使用同一 `request_id`，可领取新写入凭证和已有进度。24 小时未传齐则用新 ID 重新开始。
3. 调用 `CompleteUpload`，传回任务 ID 与按片号排序的 `etags`。storage 向 S3 核对并合并，发送 `storage.uploaded`。media.HandleStorage 记录恢复时间并唤醒核验任务，检查密文、长度、摘要和媒体内容，失败时拒绝引用。
4. `media/Get` 按下表返回 `Asset`。原件和完整封面用 60 秒预签名 `file_url` 直接 GET 或 Range 下载，普通文件用 `decrypt_key` 解密，公开缩略图只使用 `thumbnail_url`。
5. 共享 Go 核心将宿主的本地帧回调组合成 6 MiB 分片。机器人通过 `bot/BeginUpload` 获得相同传输参数，保留机器人资源别名。逐帧上传和下载不再走网关。

普通图片通过校验且原件不超过 16 MiB 时，media 使用 Catmull–Rom 抗锯齿缩放，保持宽高比，最长边上限为 512 像素，小图不放大。缩略图按 JPEG 质量 90 编码，原件保持不变。缩略图上传使用 `thumb-v2-<file_id>`，同一版本的重试复用上传任务，和旧版 192 像素缩略图的任务及缓存地址分开。

新上传的头像单独生成最长边 1024 像素的公开 JPEG 预览，质量从 94 开始，超过存储服务的 1 MiB 上限时降低质量。上传任务使用 `avatar-thumb-v1-<file_id>`。已有头像继续使用原地址，重新上传后才会采用新规格。

个人资料横幅使用 `profile_background`，与视频封面 `cover` 分开。先裁成 5∶2 的静态 PNG，最大 1500 × 600、5 MiB，使用普通加密上传流程。storage 保留私有原件，公开 JPEG 预览使用独立的 `profile-bg-v1-<file_id>` 任务。只有 user 可以用该用途绑定个人资料。聊天和动态不能直接引用横幅文件。

| 读取场景 | 资源及上下文 | 授权规则 |
| --- | --- | --- |
| 自己的上传 | 仅 `resource_id` | 仅上传者可访问已完成的资源。撤回消息不会删除独立上传。 |
| 消息附件 | `resource_id`、正数 `msg_id`，以及 `peer_id`、`group_id` 二选一 | message 核对消息可见性、撤回状态和实际引用。密文还要求设备在接收范围内。上传者通过消息读取时也遵守这些规则。 |
| 动态附件 | `resource_id` 和 `post_id` | timeline 核对查看权限和实际引用，不可混入消息字段。 |
| 头像 | `resource_id` 和 `avatar_user_id` | 核对用户当前头像引用 |
| 完整封面 | `resource_id`、`parent_file_id` 和原件上下文 | 核对原件授权、封面引用与所有者 |

## 重建历史图片缩略图

升级服务后，新上传的图片使用新版缩略图，历史图片保留原地址。需要更新时，在使用相同数据库路由、存储 RPC 和密钥配置的 media 运行环境中执行独立工具 [rebuild-thumbnails](cmd/rebuild-thumbnails/main.go)。默认按文件 ID 顺序列出一批候选，不下载原件或修改媒体记录。

```sh
go -C service/media run ./cmd/rebuild-thumbnails -limit 32
go -C service/media run ./cmd/rebuild-thumbnails -id "$FILE_ID" -apply
go -C service/media run ./cmd/rebuild-thumbnails -limit 32 -apply
go -C service/media run ./cmd/rebuild-thumbnails -after "$LAST_FILE_ID" -limit 32 -apply
```

单批默认 32 张，最多 256 张。`-id` 指定单张，`-after` 从上批最后一个 `file_id` 之后继续。候选限于已有公开缩略图的普通图片附件（`purpose=file`，包括聊天和动态），跳过头像、视频封面和端到端加密文件。旧记录未保存缩略图版本，候选可能包含已更新的图片，重复执行会重新读取原件并复用同一版本的存储任务。

工具逐张解密原件并核对摘要，待 storage 确认新图后，只有原件标识、摘要、就绪状态和旧地址仍匹配时才更新 `thumbnail_url`。客户端下次获取附件信息时会读到新地址。工具不删除旧缩略图，不改原件或消息。失败时停止当前批次，已完成的更新保留，可按日志中的文件 ID 重试。

## 上传验证和恢复

Media 订阅 `storage.uploads`，收到 `storage.uploaded` 或 `storage.upload_expired` 后按 `upload_id` 定位记录。先持久化恢复时间，再交给本副本的验证线程，队列已满时要求 MQ 重试。文件内容读取独立于 MQ 回调的 10 秒超时。验证和客户端主动确认都向 Storage 调用 `ConfirmUpload`，通过条件更新领取验证租约，避免重复下载。

[`media.recover_uploads`](../../infra/cronjob.md#已接入的维护计划) 默认每 5 分钟由主调度器派发给一个副本。每批最多领取 32 条，持续处理本次开始时已到期的记录。尚未收到提示的上传可重新查询，已中断的验证在租约到期后可接管，被拒绝的文件会重试删除。运行摘要按领取的任务统计复核上传、接管验证、重试清理三项次数，仍待处理的文件留到后续计划复查。管理员可在定时任务中查看执行记录、暂停或手动运行。暂停计划不影响新事件的实时验证。

## 加密模式

| 模式 | 约定 |
| --- | --- |
| `MODE_SERVER_ENCRYPTED`（1） | 普通文件每个文件独立生成 AES-256-GCM 密钥，客户端直传前加密。配置 `AIRIM_MEDIA_STORAGE_KEY` 为 32 字节密钥的标准 Base64 表示。部署间保留该密钥以继续读取已存资源。 |
| `MODE_CLIENT_ENCRYPTED`（2） | 客户端加密后上传密文，使用 `application/octet-stream` 并省略文件名。独立文件密钥及原文件名、真实 MIME 等信息放入 E2EE 消息的加密正文，不以明文发送给服务端。 |

Swarm 通过 `AIRIM_MEDIA_STORAGE_KEY_FILE` 与 `AIRIM_STORAGE_APPLY_TOKEN_FILE` 分别挂载封装密钥和 IM 上传凭据。详见[部署说明](../../infra/deploy/README.md#seaweedfs-与-s3-部署)。

## 当前桌面 E2EE 文件格式

发送端通过 Go 核心为每个文件生成独立 AES-256-GCM 密钥。明文分片最大 192 KiB − 16 字节，加上认证标签后符合服务端 192 KiB 分块要求。nonce 由随机 8 字节前缀和 4 字节大端分片序号组成；AAD 绑定协议域、文件上下文、原始长度和分片序号。100 MiB 上传限制针对密文长度，包含每片 16 字节标签。精确格式以 [客户端 E2EE](../../docs/CLIENT_E2EE.md) 为准。

文件密钥放在 `airim-sealed-media-v1` 消息的 sealed box 内，按接收设备公钥封装并签名；当前实现不复用预先执行 `Exchange` 得到的设备对密钥。`EncryptedContent.resource_ids` 只承载资源授权引用，不能用于解密。`media` 不解析加密描述，也不做 E2EE 文件的预览或转码。服务端仍可看到资源归属、资源 ID、分片和密文长度；由固定标签开销可推算原文件大小。

客户端先上传密文，再提交包含资源引用的消息。下载授权和解密能力相互独立：合法会话/设备请求通过授权后才能取得密文，还需本机私钥解开消息中的文件密钥。客户端须核对加密正文中的资源 ID 与外层引用一致，并认证各个分片后再使用文件。普通资源由服务端校验，直传客户端在本地解密。

同一上传重试保持 `request_id` 和密文字节不变；原文件改变时须创建新任务和密钥。撤回和权限变化阻止再次获取文件对象。已签发的下载地址在最多 60 秒内仍可能有效。桌面端临时明文文件及缓存生命周期见上述协议说明。

[媒体 PB](../../pb/media/api.proto)
