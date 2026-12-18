# media 媒体服务

媒体使用不可预测的 `resource_id`。资源元数据与分块保存在 PostgreSQL 主库中，各业务接口返回 PB 定义的状态。通过网关提交 JSON 时，`data` 使用 Base64 编码。

1. 通过 `media/BeginUpload` 声明长度、类型、加密模式及 `request_id`，保存返回的 `resource_id` 和 `chunk_size`。
2. 按顺序调用 `media/UploadChunk`，从索引 0 开始。服务每次返回 `next_chunk`，相同索引和字节可重复提交。当前块上限 192 KiB，资源上限 100 MiB。
3. 完成所有分块后调用 `media/CompleteUpload`，再在消息中引用资源。
4. 接收者调用 `media/Get` 和 `media/DownloadChunk`，带上会话目标、`msg_id` 及 `resource_id`。每次请求均检查消息可见性、撤回状态及实际引用。密文资源还要求请求设备在该消息的接收设备中。所有者可访问自己的已完成上传。

| 模式 | 约定 |
| --- | --- |
| `MODE_SERVER_ENCRYPTED`（1） | 服务使用 AES-256-GCM 加密分块，资源和分块索引用作认证数据。配置 `AIRIM_MEDIA_STORAGE_KEY` 为 32 字节密钥的标准 Base64 表示。部署间保留该密钥以继续读取已存资源。 |
| `MODE_CLIENT_ENCRYPTED`（2） | 客户端加密后上传密文，使用 `application/octet-stream` 并省略文件名。独立文件密钥及原文件名、真实 MIME 等信息放入 E2EE 消息的加密正文，不以明文发送给服务端。 |

启用普通媒体上传前，给 Compose 或 Swarm 的 `AIRIM_MEDIA_STORAGE_KEY` 设置独立随机密钥。

## 当前桌面 E2EE 文件格式

发送端通过 Go 核心为每个文件生成独立 AES-256-GCM 密钥。明文分片最大 192 KiB − 16 字节，加上认证标签后符合服务端 192 KiB 分块要求。nonce 由随机 8 字节前缀和 4 字节大端分片序号组成；AAD 绑定协议域、文件上下文、原始长度和分片序号。100 MiB 上传限制针对密文长度，包含每片 16 字节标签。精确格式以 [客户端 E2EE](../../docs/CLIENT_E2EE.md) 为准。

文件密钥放在 `airim-sealed-media-v1` 消息的 sealed box 内，按接收设备公钥封装并签名；当前实现不复用预先执行 `Exchange` 得到的设备对密钥。`EncryptedContent.resource_ids` 只承载资源授权引用，不能用于解密。`media` 不解析加密描述，也不做 E2EE 文件的预览或转码。服务端仍可看到资源归属、资源 ID、分片和密文长度；由固定标签开销可推算原文件大小。

客户端先上传密文，再提交包含资源引用的消息。下载授权和解密能力相互独立：合法会话/设备请求通过授权后才能取得密文，还需本机私钥解开消息中的文件密钥。客户端须核对加密正文中的资源 ID 与外层引用一致，并认证各个分片后再使用文件。普通资源由服务器解密后返回，不属于端到端加密。

同一上传重试保持 `request_id` 和密文字节不变；原文件改变时须创建新任务和密钥。撤回和权限变化阻止后续未授权下载，但无法清除接收端已导出的明文。桌面端临时明文文件及缓存生命周期见上述协议说明。

[媒体 PB](../../pb/media/api.proto)
