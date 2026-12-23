# MQTT 服务

本服务内置面向设备通知的 [MQTT Broker](broker.go)。[fib](https://github.com/lesismal/fib/tree/v1.13.0) 负责 WS 和 WSS，[gmqtt 的 packets 包](https://github.com/DrmagicE/gmqtt/tree/v0.5.0/pkg/packets) 负责编解码。内部设备管理和业务通知使用 littlerpc。`mqtt_devices` 统一保存设备凭证、状态和路由，Valkey 保存短期防重放记录和设备缓存。各实例在内存中管理自己的连接。完整协议见 [PB](../../../pb/infra/mqtt/api.proto)，设计背景见 [MQTT 设计](../../mqtt.md)。

## 连接与资源边界

[WebSocket 接入](websocket.go) 使用事件回调。每条连接按到达顺序组装报文，支持跨 WebSocket 消息分包和单条 WebSocket 消息内多包。数据库和 RPC 操作在短时工作协程中执行。空闲连接无需常驻读写协程。

- 每个实例最多同时接入 100,000 台设备，另留 256 个传输连接供健康检查及同设备重连使用。部署时请为连接和其他文件预留足够的文件描述符，开发机实测使用的 `nofile` 为 300,000。WS 升级后须在 10 秒内发送 CONNECT，之后按 Keep Alive 的 1.5 倍判定超时。
- MQTT 报文和单条 WS 消息上限各 256 KiB，单连接待解码和待发送队列分别限制为 512 KiB。数据帧必须是二进制。
- 一个设备只持有自己的订阅。投递 QoS 取订阅授权值，最高 1。每条连接最多同时等待 64 个 PUBACK，MQTT 5 还遵守更小的 Receive Maximum 以及客户端的 Maximum Packet Size。未确认窗口满时向调用方返回 BUSY，收到 PUBACK 后释放对应编号。
- 只支持 clean session/start。断线后丢弃未确认的通知，业务侧通过重连补同步恢复。详见[单实例 10 万设备测试](../../../docs/IM_MQTT_100K_35.md)和[完整私聊压测](../../../docs/IM_DM_100K_35.md)。

## 启动与部署

本地构建需 Go 1.27.3 或更新版本，容器构建使用 Go 1.27.4。

```powershell
docker compose -f infra/deploy/compose.yaml up -d --build postgres valkey mqtt
```

Compose 会同时启动 PostgreSQL、Valkey 及其依赖。默认外部入口为 `ws://host:17748/mqtt`，宿主机端口可通过 `AIRIM_MQTT_WS_PORT` 调整。内部 RPC 端口 16711、WebSocket 端口 17748 登记在根目录 services.json；修改容器端口时同步修改清单中的映射。RPC 不对宿主机开放。

服务启动时连接 PostgreSQL 和 Valkey，迁移设备表后启动 WebSocket 和 RPC。启动和运行期间均不扫描全量连接，也不向 MQ 发送设备上下线事件。监听就绪后才接受设备连接和控制请求。`mqttcheck -addr host:16711` 查询真实就绪状态，Compose 复用该工具做健康检查。

本地运行时将 `AIRIM_METAKV_HOST` 指向可用的引导地址，另按[直连配置](../../database/README.md)设置 PG 凭据，执行 `go -C infra run ./service/mqtt`。设备数据保存在 PostgreSQL 主库。

| 配置 | 行为 |
| --- | --- |
| `AIRIM_NODE_ID` | 默认 mqtt-single，多副本要求每个槽位唯一且稳定 |
| `AIRIM_BIND_HOST` | RPC 和 WebSocket 的监听地址 |
| `AIRIM_DISCOVERY_MODE` | Swarm 设为 `swarm`，使用任务 DNS 发现服务 |
| `AIRIM_SESSION_VALKEY_ADDR`、`AIRIM_SESSION_VALKEY_PASSWORD` | 所有 MQTT 副本共用同一 Valkey，默认地址 `valkey:6379`。启动时连接失败则退出 |
| `AIRIM_MQTT_TLS_CERT_FILE`、`AIRIM_MQTT_TLS_KEY_FILE` | 同时设置以启用 WSS；加载失败或仅设置一个时拒绝启动 |
| `AIRIM_RPC_DENY_FROM_SERVICE` | 公共 perm 额外拒绝列表；MQTT 所有 RPC 始终拒绝 gateway |

默认 WS 用于本地开发；加密部署使用 WSS。可通过 Compose override 挂载证书和私钥，并设置上述两个文件路径；证书必须覆盖实际连接地址的 DNS/IP SAN。也可以由受信反向代理终止 WSS，后端的 WS 网络需受部署保护。客户端应信任部署 CA 并验证主机名，禁止忽略验证。实现测试覆盖受信证书、未知 CA 和主机名不匹配。

### 多实例运行

正式部署使用 [Docker Swarm](../../deploy/README.md#mqtt-扩容与升级)。`AIRIM_MQTT_REPLICAS` 默认 1。各实例共用 PostgreSQL、Valkey 和 metakv，分别使用槽位 ID 和独立任务地址。客户端登录获得 `AIRIM_MQTT_PUBLIC_URL` 配置的统一地址，连接由 Swarm ingress 分配。Compose 仍用于单机联调。

连接建立、断开和 Keep Alive 超时时由 broker 回调更新状态。重连到 B 时，B 提交新路由并刷新缓存，再尽力调用 A 的内部 `CloseConnection`。跨节点踢下线、注销、吊销也走这条路径。请求只关闭原节点上匹配 `device_id` 和 `connection_id` 的连接。延迟的断线回调须同时匹配原节点和连接 ID 才能写离线。

进程异常退出或断线回调写库失败可留下在线记录。离线写入失败时仅记录警告，其他连接继续服务。定向发布时，目标实例查询内存并逐设备返回结果。业务调用方仅在指定节点明确返回该连接代次失效时，才通过 `DisconnectDevice` 携带旧连接 ID 修正路由。若这期间已重连，旧请求无法覆盖新路由。DNS 暂时缺少节点或 RPC 超时均不能证明设备已掉线。永久移除槽位后，旧记录可能保留到设备重连或主动注销。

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

时间允许前后 5 分钟偏差。验签通过后，服务端用 [SET NX EXAT](https://valkey.io/commands/set/) 在 Valkey 原子登记 `airim:mqtt:nonce:<device_id>:<key_version>:<nonce>`，值为 `1`。签名在 `timestamp + 300` 这一秒仍然有效，键在 `timestamp + 301` 时自动过期。并发提交同一份凭据最多成功一次。每次重连都要重新生成完整 password，可使用客户端的动态凭证回调。

MQTT 重启或切换节点时继续使用共享记录。重复凭据会收到未授权响应。运行中 Valkey 写入失败或超时时，本次 CONNECT 返回服务暂不可用（MQTT 3.1.1 为 `0x03`，MQTT 5 为 `0x88`），已建立的连接继续工作。默认部署的 Valkey 未开启持久化，重启会丢失防重放记录，窗口内用过的凭据可能再次通过校验。升级和恢复步骤见[部署说明](../../deploy/README.md#mqtt-扩容与升级)。

Go 客户端提供 `client.NewConnectPassword(deviceID, deviceKey, time.Now())` 和 `SignConnect`。例如其他语言可用这个固定向量核对实现：

```text
device_id = d_00000000000000000000000000000000
device_key = AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8
nonce = 0123456789abcdef0123456789abcdef
timestamp = 1700000000
signature = ef5a79b2de954ac2928022d765630eaaa67f169bb244fb172824f5a53b5fdc1b
```

客户端只允许订阅 `airim/users/{user_id}/devices/{device_id}/events`，topic 由可信设备记录生成，也随 Register 返回。跨设备、通配符和 shared 订阅均拒绝。业务写操作仍走 API。

注销和吊销在事务中清除可用密钥、递增密钥版本，必要时更新离线状态。提交后更新 Valkey，再清理本地连接或通知原节点按连接 ID 断开。重复注销安全，旧 registration_id 的延迟 Register 重试返回 DEVICE_INACTIVE；重新登记应使用新 registration_id。连接建立时再次校验状态及密钥版本，注销期间已通过初步签名校验的连接也不能重新上线。

同设备连接接管生成新的 connection_id；旧连接的回调按代次判断，不能清除新状态。其他设备保持独立在线。MQTT req/rsp 的 device_key、CONNECT password 和 signature 会脱敏；Compose 默认关闭 MQTT RPC 的正文快照。

## 通知 RPC

| 方法 | 用途 |
| --- | --- |
| Register | 设备注册及幂等重试，返回密钥与通知 topic |
| Unregister | 设备注销、凭证失效、连接与会话清理 |
| RevokeDevice | 吊销凭证并清理连接 |
| DisconnectDevice | 只断开当前连接，可携带 connection_id 防止操作旧代次；有效凭证仍可重连 |
| CloseConnection | 仅供 MQTT 节点间定向清理已失效的连接，必须指定原节点、设备和连接 ID，不更新数据库路由 |
| ListDevices | 按账号分页查询状态，每页最多 200 条，不返回密钥。`refresh` 跳过缓存读取，`online` 不填返回全部，传 true 或 false 按在线状态筛选 |
| BatchListDevices | 每批 1～100 个不同的用户 ID，按用户返回设备页和独立游标，支持与 ListDevices 相同的筛选和刷新 |
| BatchPublish | 按节点批量发送不同账号、不同事件的通知，合计最多 100 个带连接 ID 的目标，结果与输入按顺序一一对应 |
| Publish | 向同一账号最多 100 台指定设备投递通知，逐设备返回结果 |
| GetNodeStatus | 节点就绪与连接数量查询 |

```go
c := mqttclient.NewClient("") // DNS 发现 mqtt
registered, err := c.Register(ctx, &pb.RegisterRequest{
    UserId: userID, RegistrationId: registrationID,
})
```

调度在调用方进程内执行。`user/client.PublishHints` 通过 `mqtt.BatchListDevices` 请求在线设备，再通过 `user.ListActiveSessionDevices` 批量核实登录。调用方通过 `rpc.Discover` 取得节点地址，按 `node_id` 并行调用 `BatchPublish`。每项包含用户、通知和一组 `device_id`、`connection_id`。兼容的 `Publish` 仍支持互斥的 `device_ids` 和 `targets`。两种发布入口都只校验本地连接、归属和订阅并发送，不读写数据库和缓存。

路由冲突时，调用方跳过缓存刷新一次并重新筛选登录，只重调度失败的事件和设备。RPC 响应丢失时投递结果未知，重发可能重复，客户端按事件 ID 去重。新连接尚未订阅时返回 `MQTT_BUSY`。

Publish 接收 PB Notification：event_id、event_type、schema_version、payload 和 created_at_ms，单条最多 64 KiB。设备收到的 MQTT payload 是整个 Notification 的 PB 编码。服务器采用非 retained 发布，QoS 上限 1；未在线、尚未订阅和队列已满会分别返回 OFFLINE 或 BUSY，成功表示已接受入通知队列。响应丢失后允许同 event_id 重试，设备按 event_id 去重；首版不提供通知内容的持久化去重或离线会话缓存。

业务服务负责接收者权限、消息 meta/content、同步游标和已读状态。设备重连后通过业务接口补同步，MQTT QoS 确认不推进业务游标。通知本身可能重复，传输异常也可能使已接受的通知没有到达；设备需通过同步接口补齐。详见[私聊推送](../../../service/message/README.md#私聊推送)。

## 设备缓存与升级

Valkey 以 `airim:mqtt:devices:v1:<user_id>` 存储 Hash。每台设备占一个字段，内容为版本前缀和公开的 `Device` PB，不含密钥。注册、上下线、注销、吊销及回源查询完成后更新缓存，写入时设置 90 秒过期，读取不续期。Lua 比较状态和密钥版本，防止延迟回填覆盖新状态。读取出错时回源，连接签名始终使用库中的凭证。

设备查询需要完整列表，单设备上线不能证明其他设备不存在。批量查询先批读 Valkey，再将未命中的首屏账号合并查库。合并查询最多读取 201 行，溢出时回退到逐用户分页，避免某个账号截断其他人的结果。只有完整读取后才能标记缓存完整，按在线状态过滤的子集不能代替全量。90 秒只限制缓存有效时间，数据库中的在线标记没有固定租期。

升级时先更新全部 MQTT 实例，再更新 user 和使用批量推送客户端的业务服务，见[升级说明](../../deploy/README.md#mqtt-扩容与升级)。新版本不再读写 `mqtt_runtime`、`mqtt_leases`、`mqtt_presence_shards`、`mqtt_presence_outbox`、`user_device_routes`、`user_presence_cursors`，不自动删除存量表。正常关停时关闭连接。

## 验证

防重放、缓存和进程测试使用独立的测试 Valkey。以下示例使用本机 6379 端口。启用认证时，通过环境变量 `AIRIM_SESSION_VALKEY_PASSWORD` 传入密码。

```powershell
go -C infra test ./...
$env:AIRIM_TEST_POSTGRES = "1"
$env:AIRIM_MQTT_INTEGRATION = "1"
$env:AIRIM_SESSION_VALKEY_ADDR = "127.0.0.1:6379"
$env:AIRIM_SESSION_TEST_VALKEY_ADDR = $env:AIRIM_SESSION_VALKEY_ADDR
go -C infra test ./service/mqtt -run 'TestProcessDevicesWebsocketPresenceAndRecovery|TestValkey' -count=1 -timeout=180s
go -C service/message test . -run '^TestProcessMQTTCluster$' -v -count=1 -timeout=210s
Remove-Item Env:AIRIM_TEST_POSTGRES, Env:AIRIM_MQTT_INTEGRATION, Env:AIRIM_SESSION_VALKEY_ADDR, Env:AIRIM_SESSION_TEST_VALKEY_ADDR
```

进程测试使用专用 PG（`AIRIM_TEST_POSTGRES=1`），启动真实 metakv 和 MQTT，使用 MQTT WebSocket 客户端验证凭证、ACL、独立设备通知、注销和吊销、接管、异常重启后的按需修正、离线写入期间断库和恢复，以及 WSS 证书校验。

双实例测试启动 User 和两个 MQTT 进程，校验同一账号的两台设备各自获得独立的 UUID 和设备绑定，且共享同一个限流主体。通过不同的本地 WS 端口确定连接落点，再从 message 的私聊推送协程发通知。测试覆盖跨节点重放拒绝、A 到 B 的设备接管、同账号分组投递、旧代次拒绝、节点崩溃后按投递修正离线状态和登出过滤。Swarm 入口的实际流量分配需在部署环境验证。
