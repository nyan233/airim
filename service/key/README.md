# key 设备公开密钥服务

账号使用设备会话发布自己的公开密钥包。包内有 Ed25519 身份公钥、X25519 协商公钥、版本和签名。服务端保存公开材料，身份私钥及消息或媒体密钥由客户端持有。

- `key/Publish` 从 `expected_version=0` 开始。首次发布得到版本 1，每次更新按预期版本递增。签名覆盖以下字节序列，更新时按新版本签名。
- `key/List` 查本人时保留完整设备记录，查联系人时只返回已登记、未撤销且仍有有效登录的设备公钥包。`online` 仅表示查询时的在线状态。过滤后可能出现空页，继续按 `next_device_id` 翻页。指纹为身份公钥的 SHA-256 摘要。
- `key/Revoke` 撤销当前会话设备的公开包并推进版本。已撤销的包从对端可用列表移除。

签名输入为 UTF-8 的 `airim-device-bundle-v1\n<user_id>\n<device_id>\n<new_version>\n`，末尾直接追加 32 字节协商公钥。外部 JSON 的二进制字段使用 Base64。

`message` 调用内部 `CheckRecipients` 复核信封归属、公钥包版本、撤销状态、对端设备登记和有效登录。`mqtt.ListDevices` 查询时不按在线状态筛选，提交时刷新登记状态，再通过 `user.ListActiveSessionDevices` 核实有效登录。任一选定设备失效时拒绝整次新提交，保留错误来源 `key` 和错误码 `KEY_FORBIDDEN`。`KEY_RECIPIENT_OFFLINE` 仅保留旧版本兼容。

## 与桌面消息加密的关系

`key` 服务不创建或保存客户端会话密钥。Go 核心的 `local/Exchange` 可在验证公钥包后使用 X25519 + HKDF-SHA256 派生设备对密钥；当前桌面消息链路没有使用这个结果，而是通过 `local/SealText` / `local/OpenText` 对每个接收设备做 NaCl sealed box 封装，并由发送者 Ed25519 身份签名。

因此，发布公钥及核验设备身份是私密发送的准备步骤，提前调用 Exchange 不是当前消息收发的前置条件。媒体 AES 文件密钥由发送端独立随机生成，放入私密消息的加密正文；它不会通过 `key/Publish`、`key/List` 或媒体上传元数据分发。设备安全码来自双方身份指纹，也不是 AES 密钥。

设备离线时服务器仍能接收密文。原接收设备在重连后补拉，新增设备不继承其他设备的信封或私钥。撤销公钥只影响后续校验，无法收回已发送的信封或已解密的本机历史。

[密钥 PB](../../pb/key/api.proto) · [客户端 E2EE 协议与边界](../../docs/CLIENT_E2EE.md)
