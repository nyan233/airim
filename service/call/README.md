# 通话服务

[群语音](../../docs/GROUP_VOICE.md)使用独立的 LiveKit SFU，移动端、桌面端和浏览器共享每场 50 人的上限。服务默认关闭群语音。开启后群语音和一对一通话共用账号占用状态。

## 一对一语音与视频通话

互为联系人的双方可以在单聊中发起语音或视频通话。桌面端使用标题栏按钮，手机端从会话菜单中选择。被叫的在线设备同时响铃，第一台接听成功的设备参与通话，其他设备停止响铃。主动拒接会结束整次呼叫，单纯退出尚未接听的客户端则保留其他设备的来电。

开启[消息端到端加密](../../docs/CLIENT_E2EE.md)后仍可拨打和接听。通话使用独立的 WebRTC 连接，私密消息的接收设备选择不限制来电响铃范围。通话结束后，消息加密设置保持不变，通话摘要仍写入普通私聊历史。

Flutter 宿主使用 `flutter_webrtc`，提供静音、开关摄像头、移动端切换摄像头和挂断。只有本机主动呼叫或点过接听且双方进入连接阶段，才会申请采集权限。语音只请求麦克风。通话界面遮住聊天时暂停已读上报。应用重新启动后不会自动打开麦克风或摄像头。

Android 和 Windows 客户端在线时支持[系统来电通知](../../docs/CALL_NOTIFICATIONS.md)，其他 Flutter 平台使用前台通话界面。暂不支持离线唤醒、通话录制和屏幕共享。浏览器仅提供群语音界面，TUI 没有通话界面。

## 信令和媒体路径

```text
Flutter ── Go 核心 ── HTTPS ── gateway ── RPC ── call ── Valkey
   ↑                                           │
   └───── 现有设备订阅 ← MQTT ← 按设备投递 ──────┘
   └───── WebRTC 音视频 ⇄ 对端 Flutter（必要时经 TURN）
```

- [call 外部接口](../../pb/call/api.proto) 使用现有网关登录会话，服务从签名 RPC Header 取得用户和设备。发起前分别调用 contact、user 检查联系人关系和屏蔽状态。每个用户同时只占用一条通话。
- `Invite` 携带对方用户 ID、语音或视频标记及随机请求 ID。超时重发沿用原请求 ID。服务通过 `user.PublishHints` 查询在线且仍登录的设备，按 MQTT 实例批量发布 `call.invite`。收到任一设备的响铃确认后停止补发，否则最多补发两次。
- 被叫用 `Accept` 或 `Reject` 回应。Valkey 原子更新两方占用和接听设备。只有发起设备和成功接听的设备可以交换信令。其余被叫设备收到 `answered_elsewhere` 后收起弹窗。主叫可取消，接通后双方均可 `Hangup`。
- 主叫发 Offer，被叫回 Answer。双方用 `Signal` 发送 SDP 和分批 ICE 候选。每次协商用 `generation` 区分，两个方向的 `seq` 各自从 1 开始。当前代每方向上限 64 个信令包，单包上限 48 KiB，整份通话状态上限 192 KiB。双方支持恢复时，任一端可在 `Sync` 里请求恢复，主叫统一发起 ICE 重启，必要时双方重建连接一次。详见[换网恢复与中继管理](../../docs/CALL_RELAY.md)。
- 下行通知为现有设备 topic 上的 `mqtt.Notification`，版本 1，载荷是 `call.Update`。Go 端单独读取 `Runtime.CallEvents()`，原生和 WASM 绑定通过 `NextEvent` 优先返回。队列溢出会发出本地 `call.resync`。首次订阅、重连、回到前台和信令缺号时使用 `Sync`。通过 `call_id`、`generation` 和 `after_seq` 获取状态和未处理的对端信令。
- 媒体由 WebRTC 端点传输。IM 服务只接收信令和通话结果。桌面端的聊天代理覆盖网关和 MQTT 信令，WebRTC 媒体由原生网络栈发送。启用代理时，客户端会在呼叫或接听前提示直连可能向对方透露本机 IP 地址。信令依赖可信网关和服务端。对外使用 HTTPS 和 WSS。不要记录 SDP、ICE 候选、登录令牌和 TURN 凭据。

## 状态和历史

`RINGING` 最多 30 秒，`CONNECTING` 最多 20 秒。双方上报连接成功才进入 `CONNECTED` 并开始计时。通话中每 20 秒通过 `Sync` 上报存活，以较早的一方最后上报时间加 60 秒为截止时间。任一端失联均会释放双方占用。

所有 call 实例共用一套 `call-valkey`。每 500 毫秒只查询有序集合中到期的任务。结束时立即清除 SDP 和候选，终态保留 60 秒。后台调用内部 [message.RecordCall](../message/call.go) 写入普通私聊历史，按 `call:<call_id>` 去重。内容只含通话 ID、通话类型、结果和时长。写入失败时每 3 秒重试，限于终态保留期。客户端普通发消息接口禁止构造此类型。

默认通话 Valkey 使用独立实例，容量 256 MiB，禁用持久化和自动淘汰。重启会丢失通话状态。Valkey 故障或 message 持续不可用可能使通话摘要缺失。已有历史仍由 message 和 PostgreSQL 管理。

## 部署

1. 按[部署说明](../../infra/deploy/README.md) 更新 `services.json`，Swarm 递增 `AIRIM_CONFIG_REVISION`。先更新 message 和网关目录，再启动 call-valkey、call，最后升级客户端。call 的内部 RPC 端口为 6635，客户端仍然使用现有 gateway 和 MQTT 地址。
2. [Compose](../../infra/deploy/compose.yaml) 与 [Swarm](../../infra/deploy/stack.yaml) 已配置通话服务、独立 Valkey 和共享的 `AIRIM_RPC_IDENTITY_KEY`。手动运行时用 `AIRIM_CALL_VALKEY_ADDR`、`AIRIM_CALL_VALKEY_PASSWORD` 指向通话 Valkey。
3. 默认 `AIRIM_ICE_URLS` 为空，可在双方网络能够直接互通时试用。跨网络建议配置自有 STUN 和 TURN。仅指定 STUN 不能保证穿透所有 NAT。

### 可选的 TURN 中继

- 在有公网入口的 Linux 主机上，把 [配置模板](../../infra/deploy/turnserver.conf.example) 复制到受保护的文件。设置实际 `realm`、`listening-ip`、`relay-ip`，有 NAT 时配置 `external-ip=公网地址/内网地址` 并确保中继端口映射一致。添加独立的 `static-auth-secret`，使用至少 32 字节随机密钥。保留内网目标限制，并按环境补充禁止访问的地址。
- 令 `AIRIM_TURN_CONFIG` 指向该文件的绝对路径，确保容器只读访问。可单独执行 `docker compose -p airim-turn -f infra/deploy/compose.turn.yaml up -d`。通用拓扑需使监听端口和 UDP 中继范围可达。受限的双端中继部署请使用[独立模板](../../infra/deploy/turnserver.udp.conf.example)。
- 在 call 服务上设置 `AIRIM_ICE_URLS=stun:turn.example.invalid:3478,turn:turn.example.invalid:3478?transport=udp`，域名换成实际地址。当前只下发 UDP 中继。通过密钥管理工具注入与 coturn 一致的 `AIRIM_TURN_SECRET`。也可单独挂载密钥文件并在 call 容器内配置 `AIRIM_TURN_SECRET_FILE`，文件优先。不要将真实密钥放入仓库或命令行。
- 参与协商的两台设备通过已登录的 HTTPS 响应获取默认 600 秒有效的临时凭据。MQTT 通知没有这些凭据。确保 call 与 TURN 主机时钟同步。call 启动时读取 metakv 的 `config/call/relay_policy`，策略缺失时使用默认值。可选的节点管理程序由 call 镜像提供。

## 验证

```sh
go -C service/call test -race ./...
go -C service/message test ./...
go -C client test ./...
cd client/desktop
flutter analyze
flutter test test/calls_test.dart
```

[隔离 Compose 测试](../../infra/deploy/test-compose.sh) 会在临时栈中为 [TestComposeCall](../../client/core/call_integration_test.go) 分配两个一次性邀请码。它通过真实网关和 MQTT 验证邀请、接听、模拟信令、挂断及唯一历史摘要。该脚本会清理测试卷，只在隔离测试环境运行。

验收时建议用两人三台设备。先验证一端接听会让另一台立即停响，再试拒接、超时、重复挂断和切换账号。最后在不同网络确认双向声音和画面，并限制直连验证 TURN 路径。检查两边历史各有一条摘要，挂断后摄像头与麦克风已释放。
