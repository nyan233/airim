# MQTT 服务

本服务通过 Mochi MQTT v2.7.9 提供 MQTT over WebSocket，内部设备管理和业务通知使用 littlerpc。设备凭证、nonce 防重放、在线状态和 presence outbox 都存于 database。设备上下线通过现有 MQ 的有序 topic 通知业务服务。完整协议见 [PB](../../../pb/infra/mqtt/api.proto) 和 [presence 事件](../../../pb/infra/mqtt/events.proto)，设计背景见 [MQTT 设计](../../mqtt.md)。

## 启动与部署

```powershell
docker compose -f infra/deploy/compose.yaml up -d --build database mq mqtt
```

Compose 会同时启动 database、MQ 及其依赖。默认外部入口为 `ws://host:17748/mqtt`，宿主机端口可通过 `AIRIM_MQTT_WS_PORT` 调整。内部 RPC 端口 16711、WebSocket 端口 17748 登记在根目录 services.json；修改容器端口时同步修改清单中的映射。RPC 不对宿主机开放。

服务启动时创建或校验 presence MQ topic、迁移设备相关表，并领取本节点的租约。重启时仅对账同一节点遗留的在线记录，在一个事务中更新设备并写入 NODE_RESTART outbox。随后启动 WebSocket 和 RPC。监听就绪后才接受设备连接和控制请求。`mqttcheck -addr host:16711` 查询真实就绪状态，Compose 复用该工具做健康检查。

本地运行时将 `AIRIM_METAKV_HOST`、`AIRIM_DATABASE_HOST`、`AIRIM_MQ_HOST` 指向可用的引导地址，执行 `go -C infra run ./service/mqtt`。运行时不需要本地 MQTT 数据卷，数据保存在 database 的持久卷。

| 配置 | 行为 |
| --- | --- |
| `AIRIM_NODE_ID` | 默认 mqtt-single，多副本要求每个槽位唯一且稳定 |
| `AIRIM_BIND_HOST` | RPC 和 WebSocket 的监听地址 |
| `AIRIM_DISCOVERY_MODE` | Swarm 设为 `swarm`，使用任务 DNS 查找 MQ、database 等依赖 |
| `AIRIM_MQTT_TLS_CERT_FILE`、`AIRIM_MQTT_TLS_KEY_FILE` | 同时设置以启用 WSS；加载失败或仅设置一个时拒绝启动 |
| `AIRIM_RPC_DENY_FROM_SERVICE` | 公共 perm 额外拒绝列表；MQTT 所有 RPC 始终拒绝 gateway |

默认 WS 用于本地开发；加密部署使用 WSS。可通过 Compose override 挂载证书和私钥，并设置上述两个文件路径；证书必须覆盖实际连接地址的 DNS/IP SAN。也可以由受信反向代理终止 WSS，后端的 WS 网络需受部署保护。客户端应信任部署 CA 并验证主机名，禁止忽略验证。实现测试覆盖受信证书、未知 CA 和主机名不匹配。

### 多实例运行

正式部署使用 [Docker Swarm](../../deploy/README.md#mqtt-扩容与升级)。`AIRIM_MQTT_REPLICAS` 默认 1。各实例共用 database、MQ 和 metakv，分别使用槽位 ID 和独立任务地址。客户端登录获得 `AIRIM_MQTT_PUBLIC_URL` 配置的统一地址，连接由 Swarm ingress 分配。Compose 仍用于单机联调。

`mqtt_runtime.epoch` 仅分配进程代次。节点每 2 秒续租，租期 12 秒。所有状态事务校验本节点租约。同槽位重启可立即接管，其他节点继续服务。节点异常退出后，存活节点对账过期租约，只清理仍属于故障节点的在线记录，按所有者和过期时间清理旧租约。主机时钟需要同步。

同一设备从 A 重连到 B 时，B 提交新连接和更高版本的上线事件。A 在下次连接检查时关闭旧 socket，投递时立即复查数据库里的节点和连接代次。旧回调需要同时匹配节点和连接 ID 才能更新离线状态。

## 注册、连接与权限

业务服务先确认用户身份，再调用 `Register(user_id, registration_id)`。同用户同 registration_id 返回同一 device_id/device_key。设备 ID 为 `d_` 加 32 个小写十六进制字符，密钥为 32 个随机字节的无填充 Base64URL 表示。数据库保存计算 HMAC 所需的共享密钥材料；对外 ListDevices 不包含密钥。

CONNECT 使用如下参数：

| 参数 | 取值 |
| --- | --- |
| 协议版本 | MQTT 3.1.1 或 MQTT 5 |
| Client ID、username | 同一个 device_id |
| password | JSON：nonce、timestamp、signature 三个字符串 |
| clean session/start | true；MQTT 5 session expiry 为 0 |
| keepalive | 1～300 秒 |
| Will | 不允许；客户端业务发布也全部拒绝 |

```text
nonce     = 16 字节随机数的小写十六进制，共 32 字符
timestamp = Unix 秒的规范十进制字符串
message   = "airim-mqtt-connect-v1\n" + device_id + "\n" + nonce + "\n" + timestamp
signature = lowercase_hex(HMAC-SHA256(decoded_device_key, message))
```

时间允许前后 5 分钟偏差。签名验证后，在事务中登记 `(device_id, key_version, nonce)` 的唯一哈希及过期时间，再允许建立连接。重复、并发和重启后的窗口内重放都会被拒绝。每次重连重新生成完整 password，不能把首次 password 固定给自动重连客户端；可以使用客户端的动态凭证回调。

Go 客户端提供 `client.NewConnectPassword(deviceID, deviceKey, time.Now())` 和 `SignConnect`。例如其他语言可用这个固定向量核对实现：

```text
device_id = d_00000000000000000000000000000000
device_key = AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8
nonce = 0123456789abcdef0123456789abcdef
timestamp = 1700000000
signature = ef5a79b2de954ac2928022d765630eaaa67f169bb244fb172824f5a53b5fdc1b
```

客户端只允许订阅 `airim/users/{user_id}/devices/{device_id}/events`，topic 由可信设备记录生成，也随 Register 返回。跨设备、通配符和 shared 订阅均拒绝。业务写操作仍走 API。

注销和吊销在事务中清除可用密钥、递增密钥版本，必要时更新离线状态并写 outbox，再清理本节点连接、订阅和在途通知。重复注销安全，旧 registration_id 的延迟 Register 重试返回 DEVICE_INACTIVE；重新登记应使用新 registration_id。连接建立时再次校验状态及密钥版本，注销期间已通过初步签名校验的连接也不能重新上线。

同设备连接接管生成新的 connection_id；旧连接的回调按代次判断，不能清除新状态。其他设备保持独立在线。MQTT req/rsp 的 device_key、CONNECT password 和 signature 会脱敏；Compose 默认关闭 MQTT 和 database RPC 的正文快照。

## 通知 RPC

| 方法 | 用途 |
| --- | --- |
| Register | 设备注册及幂等重试，返回密钥与通知 topic |
| Unregister | 设备注销、凭证失效、连接与会话清理 |
| RevokeDevice | 吊销凭证并清理连接 |
| DisconnectDevice | 只断开当前连接，可携带 connection_id 防止操作旧代次；有效凭证仍可重连 |
| ListDevices | 按账号分页查询状态，最多 200 条，不返回密钥 |
| Publish | 向同一账号最多 100 台指定设备投递通知，逐设备返回结果 |
| GetNodeStatus | 节点就绪与连接数量查询 |

```go
c := mqttclient.NewClient("") // DNS 发现 mqtt
registered, err := c.Register(ctx, &pb.RegisterRequest{
    UserId: userID, RegistrationId: registrationID,
})
```

业务调用 `user/client.PublishHint`。它通过 `user.ListDeviceRoutes` 获取有效会话的在线设备，按 `node_id` 分组，通过 `rpc.Discover` 将节点 ID 映射到任务 IP，再以显式 RPC 地址调用 `Publish`。每个 `targets` 元素包含 `device_id` 和 `connection_id`。旧版 `device_ids` 仅支持本节点投递，与 `targets` 互斥。若节点或连接代次已变化，服务返回逐设备的 `MQTT_VERSION_CONFLICT`，调用方回查 `ListDevices` 并重新检查会话。新连接尚未订阅时，定向投递返回 `MQTT_BUSY` 供 outbox 重试。

Publish 接收 PB Notification：event_id、event_type、schema_version、payload 和 created_at_ms，单条最多 64 KiB。设备收到的 MQTT payload 是整个 Notification 的 PB 编码。服务器采用非 retained 发布，QoS 上限 1；未在线、尚未订阅和队列已满会分别返回 OFFLINE 或 BUSY，成功表示已接受入通知队列。响应丢失后允许同 event_id 重试，设备按 event_id 去重；首版不提供通知内容的持久化去重或离线会话缓存。

业务服务负责接收者权限、消息 meta/content、同步游标和已读状态。设备重连后通过业务接口补同步，MQTT QoS 确认不推进业务游标。通知本身可能重复，传输异常也可能使已接受的通知没有到达；业务 outbox 与补拉仍然必要。

## Presence 与 MQ

服务自动创建或校验 `airim.mqtt.device.presence.v1`：16 分片、ORDERED、每分片在途上限 1，初始业务消息容量 1 GiB。发现分片或顺序配置不兼容时拒绝启动；不自动修改已有 topic 的容量或暂停状态。按 device_id 使用与 MQ 相同的 FNV-1a 分片。

每次状态变更把设备状态、presence_version、分片连续 shard_seq 和完整 MQ Message 写入同一个 database 事务。RPC 触发的变更保存通用 header 列表，自主连接事件创建 req_id；outbox 通过 MQ 客户端恢复上下文，沿用现有 call_id/call_from_id/from_service 规则。

每个非空分片由一个实例持有发布租约。发布者按 shard_seq 读取最早未确认事件，收到 MQ 确认后在同一事务内标记完成并释放租约。节点故障时其他实例在租约到期后重发原 event_id。同一节点重启会释放旧进程的分片租约。MQ 超时或不可用时保留待发布事件，其他分片可独立推进。

user 自动创建或检查 `user.mqtt-presence.v1` 订阅。MQ 调用内部方法 `user.HandleDevicePresence`，在同一事务内维护 `user_device_routes` 和 `user_presence_cursors`。重复投递可安全确认，序号缺口阻止后续进度。RPC 结果未知时按 MQ 的 BLOCKED 运维流程恢复。路由缺失或过期时，推送端回查 MQTT 权威状态并跳过本轮已送达的设备。

正常退出停止接入和注册，清理连接并保存离线 outbox，尝试在限定时间内补发；未发完的记录保留待重启。异常退出由同槽位新进程或其他存活节点清理对应的在线记录并写 NODE_RESTART 事件。nonce 过期记录每分钟清理；presence outbox 和设备注销记录当前保留，不自动删除历史。

## 验证

双节点测试中的 User 和测试进程通过 [session 包](../../session/README.md) 连接同一套独立的测试 Valkey。以下示例使用本机 6379 端口。启用认证时，通过环境变量 `AIRIM_SESSION_VALKEY_PASSWORD` 传入密码。CI 使用 Compose 启动的测试实例。

```powershell
go -C infra test ./...
$env:AIRIM_MQTT_INTEGRATION = "1"
go -C infra test ./service/mqtt -run TestProcessDevicesWebsocketPresenceAndRecovery -count=1 -timeout=180s
$env:AIRIM_SESSION_VALKEY_ADDR = "127.0.0.1:6379"
go -C service/message test . -run '^TestProcessMQTTCluster$' -v -count=1 -timeout=210s
Remove-Item Env:AIRIM_MQTT_INTEGRATION, Env:AIRIM_SESSION_VALKEY_ADDR
```

进程测试启动真实 metakv、database、MQ、MQTT 和业务消费者，使用 MQTT WebSocket 客户端验证凭证、ACL、独立设备通知、注销/吊销、接管、outbox 补发、重启恢复、链路头和 WSS 证书校验。测试不需要 Docker daemon。

双实例测试启动 User 和两个 MQTT 进程，校验同一账号的两台设备各自获得独立的 UUID 和设备绑定，且共享同一个限流主体。通过不同的本地 WS 端口确定连接落点，再从 message 的 outbox 投递路径发通知。测试覆盖 A 到 B 的设备接管、暂停订阅时的路由刷新、同账号分组投递、旧代次拒绝、节点崩溃后的租约清理和登出过滤。Swarm 入口的实际流量分配需在部署环境验证。
