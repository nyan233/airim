# media 媒体服务

媒体使用不可预测的 `resource_id`。资源元数据与分块保存在 database 中，各业务接口返回 PB 定义的状态。通过网关提交 JSON 时，`data` 使用 Base64 编码。

1. 通过 `media/BeginUpload` 声明长度、类型、加密模式及 `request_id`，保存返回的 `resource_id` 和 `chunk_size`。
2. 按顺序调用 `media/UploadChunk`，从索引 0 开始。服务每次返回 `next_chunk`，相同索引和字节可重复提交。当前块上限 192 KiB，资源上限 100 MiB。
3. 完成所有分块后调用 `media/CompleteUpload`，再在消息中引用资源。
4. 接收者调用 `media/Get` 和 `media/DownloadChunk`，带上会话目标、`msg_id` 及 `resource_id`。每次请求均检查消息可见性、撤回状态及实际引用。密文资源还要求请求设备在该消息的接收设备中。所有者可访问自己的已完成上传。

| 模式 | 约定 |
| --- | --- |
| `MODE_SERVER_ENCRYPTED`（1） | 服务使用 AES-256-GCM 加密分块，资源和分块索引用作认证数据。配置 `AIRIM_MEDIA_STORAGE_KEY` 为 32 字节密钥的标准 Base64 表示。部署间保留该密钥以继续读取已存资源。 |
| `MODE_CLIENT_ENCRYPTED`（2） | 客户端加密后上传密文，使用 `application/octet-stream` 并省略文件名。密钥和原始媒体元数据随客户端加密的消息传递。 |

启用普通媒体上传前，给 Compose 或 Swarm 的 `AIRIM_MEDIA_STORAGE_KEY` 设置独立随机密钥。

[媒体 PB](../../pb/media/api.proto)
