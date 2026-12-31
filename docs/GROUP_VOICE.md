# 群语音通话

在群聊顶部选择「发起群语音」或「静音加入」。每群同一时间一场，**最多 50 人，包含发起者、静音听众和正在连接的人**。移动端、桌面端和 IM Web 共用席位。功能默认关闭，开通前请先准备[部署环境](#部署)。

## 客户端界面

三端采用原型的「建议稿」。默认 1 至 9 人使用头像宫格，10 至 50 人使用列表。右上角可以切换视图，手动选择保留到本场结束。LiveKit 报告正在说话的成员时，头像会显示高亮环，面板底部也会显示说话人的名字。

| 平台 | 通话中 | 收起后 |
| --- | --- | --- |
| [移动端](images/group-voice-mobile.png) | 全屏显示，支持听筒和扬声器切换 | 当前群顶部显示计时和说话人，可直接开关麦或离开。切到其他页面后通过浮条返回 |
| [桌面端](images/group-voice-desktop.png) | 独立通话窗口，可同时阅读和发送消息 | 关闭通话窗口会最小化。通过群聊顶部的「返回通话」恢复，发起者也能从这里打开提醒面板 |
| [IM Web](images/group-voice-web.png) | 在当前页面显示通话面板，播放被拦截时可点「点击播放声音」 | 点击左上角收起或按 Esc，浮条保留返回、开关麦和离开操作 |

以上截图由 Flutter 组件测试和浏览器测试使用演示数据渲染。[窄屏 50 人列表](images/group-voice-web-list.png)展示滚动到最后一名、仅可收听和浏览器限制自动播放同时出现的状态。

### 离线原型

用浏览器打开[离线交互原型](group-voice-client.prototype.html)，可在移动端、桌面端和 Web 之间切换。宽屏下三部手机分别演示群聊入口、通话中、收起后聊天，各自独立。点预览上方的场景名称可以切换到指定状态。成员、消息、网络和授权均为模拟，原型不会访问麦克风。

原型保留了评审时的两种方案。「现有布局」对应改版前的列表，「建议稿」对应本次采用的布局。

[移动端改版前](images/group-voice-client-base.png) · [移动端建议稿](images/group-voice-client.png) · [桌面独立窗口](images/group-voice-client-desktop.png) · [Web 通话面板](images/group-voice-client-web.png)

## 用户能做什么

- 发起和加入都要确认，默认关麦。加入前可以预览在场成员，超过 5 人可展开查看全部。禁言成员可听，不能发起或开麦。只在主动开麦时申请麦克风，拒绝授权后仍可听。浏览器拦截声音时可点面板中的播放按钮。
- 面板显示人数、成员、麦克风和正在说话的人。可以收起再返回。移动端支持切换扬声器。屏蔽名单中有人在场时，加入前会提示。进入同一房间后仍可听到彼此。
- 没有全群响铃。发起者可在通话面板里按姓名或群名片搜索尚未入场的群内好友。每场最多提醒 3 人，每人一次，有效期 30 秒。「已提交」表示请求已被服务接受，不代表对方已收到提醒。服务核对双方联系人关系、屏蔽、通话占用和成员身份。只有符合条件的在线设备才有机会收到，客户端按免打扰和本地状态过滤。忽略、入场或通话结束时会通知被提醒者的其他在线设备重新核对并收起提醒。发起者无法通过回执判断对方是否屏蔽自己。
- 离开仅退出自己，发起者离开后其他人可以继续。群主和管理员入场后可确认结束全场。最后一人离开立即结束，仅剩一人约 2 分钟后也会结束。
- 至少两人实际接通后开始计时。结束后只保留最近一次已接通的起止时间，24 小时过期，不保存参与名单，不写群消息，不增加未读。当前成员还需满足本次入群版本不晚于通话创建版本，退出再入群不能看上一次的时长。

第一版面向在线使用。没有群视频、录制、离线唤醒或后台保活保证。音频经 WebRTC 加密传至 LiveKit SFU，SFU 属于受信任的媒体节点，群语音没有媒体端到端加密。单聊消息加密和[一对一通话](../service/call/README.md)沿用各自的机制。

## 信令与媒体

```text
移动端 Flutter / 桌面 Go 主进程 / Web
   ├─ HTTPS → gateway → call ──→ group、contact、user
   │                      ├───→ call-valkey
   │                      └───→ LiveKit RoomService（私网）
   └─ MQTT ← 原设备订阅，仅接收点名提醒

移动端 Flutter / 桌面通话子进程 / Web
   ├─ WSS → Traefik → call 签发的凭据和实时席位校验 → LiveKit 信令
   └─ WebRTC 音频 ⇄ LiveKit SFU
```

[业务协议](../pb/call/api.proto)与[房间状态](../pb/call/store.proto)由 `call` 管理。浏览器和移动端在会话内持有连接，SDK 分别为 `livekit-client` 与 `livekit_client`。桌面聊天进程通过 [IPC](../pb/client/desktop_ipc.proto) 发送 `GROUP_VOICE`。Go 主进程等独立通话进程完成 READY，才会申请席位，并仅向该进程返回媒体凭据。[主进程](../client/internal/desktop/group_voice.go)绑定连接、房间和请求 ID，通话子进程可以同步本场状态、切麦、提醒、离开或结束本场。子进程异常退出时主进程尝试释放席位。

成员头像来自 `group/LookupMembers`，在场名单不变时无需跟随心跳查询。查询或图片加载失败时使用名字首字。桌面端由[主进程](../client/internal/desktop/voice_directory.go)根据本场成员决定查询范围。发起者打开提醒面板时，主进程仅返回本群内未入场的好友，剔除机器人。子进程凭用户 ID 请求头像，下载沿用主进程网络配置。子进程无法传入任意图片地址或查询完整通讯录。

1. 群聊前台约每 7 秒用 `GetGroupVoice` 查看有无房间。提醒用 `RemindGroupVoice` 与 `DismissGroupVoice`，MQTT 的 `call.group_voice` 只带群 ID，接收方重新取状态。
2. `StartGroupVoice`、`JoinGroupVoice` 使用同一操作的随机请求 ID 重试。网关提供签名用户和设备身份，群服务核对当前成员和禁言状态。Valkey 通过[比较并交换和 Lua 脚本](../service/call/voice_store.go)原子更新房间和账号占用。同一账号只能在一台设备参加一场通话，和一对一通话互斥。席位不足返回 `CALL_ROOM_FULL`，SFU 创建房间时也设置 `max_participants=50`。
3. [入场代理](../service/call/livekit.go)校验签名、到期时间、房间、随机席位身份、成员入群版本和发布权限。初始令牌有效期 45 秒，仅可订阅。开麦先调 `SetGroupVoiceMic` 取得仅发布麦克风的权限，禁用摄像头、屏幕轨道和数据发布。重新入场使用新身份，旧设备的延迟请求无法释放新席位。
4. 入场预留 20 秒。客户端每 4 秒调用 `SyncGroupVoice`，确认接通后续租至 30 秒。[后台任务](../service/call/voice_worker.go)约每 2.5 秒对照 SFU 在线列表和群权限，撤销被禁言者的发布权，清理离群、过期和迟到的连接。权限查询失败时按不可访问处理，群服务异常可能导致掉线。
5. `LeaveGroupVoice` 释放个人席位，`EndGroupVoice` 结束整场。服务立即尝试关闭相应连接或房间，失败后由后台任务重试。无须新增数据库表。

## 部署

沿用 [Swarm 发布步骤](../infra/deploy/README.md#发布与启动)准备同一版本的 gateway、call、Web 及其他服务镜像、域名、证书与站点配置。保持桌面 Go 主进程、Flutter 和随包动态库版本一致。配置示例为 Linux 单节点 SFU，一个副本，支持多房间，没有跨 SFU 故障转移。

1. 为实时域名和 Web 域名配置正确的 DNS、TLS。实时域名的 443 保留 `/mqtt`，新增 GET `/rtc`、`/rtc/v1` 及两者的 `/validate`，详见 [Traefik 规则](../infra/deploy/traefik/routes.toml)。禁止公网直接连接 `call:7980`、`voice-sfu:7880` 和 RoomService。浏览器可能在查询参数传入令牌，边缘层和排障工具不要记录完整 URL、查询参数、转发 URI、Authorization 或 RPC 正文。
2. 给一台 Linux 节点设置 `airim.voice=true` 标签。放通直达该节点的 **UDP 7882–7897** 和 **TCP 7881**，必要时逐端口做公网同端口映射。检查 [livekit.yaml](../infra/deploy/livekit.yaml) 的 `use_external_ip` 能经 STUN 发现实际可达地址。多网卡、受限 NAT 或内网部署需按站点修正候选地址。默认没有为 SFU 配置 TURN，一对一通话的 TURN 设置不会自动生效。
3. 由可信的密钥系统创建外部 Swarm secret `airim_livekit_keys`，内容为一份只含一个 API key 到 secret 映射的 JSON 对象，secret 至少 32 字节。call 和 LiveKit 读取同一个文件。下方给出首次创建示例。已有密钥时跳过创建，轮换前先排空通话。
4. 递增 `AIRIM_CONFIG_REVISION`，在原有配置最后叠加 [stack.voice.yaml](../infra/deploy/stack.voice.yaml)。示例保留生产的 `stack.origin.yaml`，有额外站点配置时一并传入。部署后检查节点标签、服务状态和入口路由。

```sh
docker node update --label-add airim.voice=true "$VOICE_NODE_ID"
python3 -c 'import json,secrets; print(json.dumps({secrets.token_hex(12):secrets.token_hex(32)}))' | docker secret create airim_livekit_keys -

docker stack config -c infra/deploy/stack.yaml -c infra/deploy/stack.origin.yaml \
  -c infra/deploy/stack.voice.yaml > /dev/null
docker stack deploy --with-registry-auth -c infra/deploy/stack.yaml \
  -c infra/deploy/stack.origin.yaml -c infra/deploy/stack.voice.yaml "$AIRIM_STACK_NAME"
docker stack services "$AIRIM_STACK_NAME"
```

| 组件 | 设置 | 作用 |
| --- | --- | --- |
| call | `AIRIM_LIVEKIT_URL` | 公开的 `wss://${AIRIM_RT_HOST}`，无路径或尾斜杠。留空关闭群语音，接口返回 `CALL_VOICE_DISABLED` |
| call | `AIRIM_LIVEKIT_WEB_ORIGINS` | 允许的浏览器来源，逗号分隔，默认配置为 `https://${AIRIM_IM_HOST}`，需精确匹配协议、域名及非标准端口 |
| call | `AIRIM_LIVEKIT_INTERNAL`、`AIRIM_LIVEKIT_LISTEN` | 内部服务 `http://voice-sfu:7880` 与代理监听地址 `:7980` |
| call、LiveKit | `AIRIM_LIVEKIT_KEY_FILE`、`key_file` | 同为 `/run/secrets/airim_livekit_keys` |
| Traefik | `AIRIM_GROUP_VOICE` | 设为 `true` 加载路由 |
| Web | `AIRIM_RT_ORIGIN`、`AIRIM_RTC_VALIDATE_ORIGIN` | CSP 允许实时域名的 WSS 和 HTTPS |
| Swarm | `AIRIM_LIVEKIT_IMAGE` | 默认 `livekit/livekit-server:v1.14.1`，关闭自动建房，启用令牌撤销 |

**回退**时先让各场结束，确认 SFU 无在线参与者，再移除语音叠加文件，按原站点配置重新发布并确认 RTC 路由已撤下。Swarm 默认会保留从配置中消失的服务，确认无流量后单独下线该栈的 `voice-sfu`。保留对应的配置版本和密钥以备恢复。

## 验证和容量

从仓库根目录运行服务和客户端回归。Go 竞态测试及桌面存储测试需要可用的 CGO 工具链。先按 [Flutter 客户端](../client/desktop/README.md) 与 [IM Web](../client/web/README.md) 的说明准备依赖。

```sh
go -C service/call test -race ./...
go -C service/admin test ./...
go -C infra test ./cmd/webserver ./service/gateway
go -C client test ./core ./internal/desktop
(cd client/desktop && flutter analyze && flutter test)
(cd client/web && npm ci && npm run build && npm test)
```

[桌面进程权限测试](../client/internal/desktop/group_voice_test.go)使用模拟的两个渲染进程连接和 HTTP 服务，经过真实的 Go 常驻核心、分页存储和 IPC 请求分派，检查媒体授权、房间范围、头像和提醒对象限制，以及子进程离开时的席位回收。

[Flutter 组件测试](../client/desktop/test/group_voice_test.dart)和 [IM Web 交互测试](../client/web/tests/group-voice.spec.ts)覆盖视图切换、说话人、收起返回、搜索提醒和结束确认。可将 `AIRIM_VOICE_PREVIEW` 指向本地临时目录，在执行 Web 用例时保存通话面板和窄屏列表截图。

[浏览器媒体集成测试](../service/call/voice_integration_test.go)需要本地 LiveKit 可执行文件、Playwright Chromium 和可用的本地 UDP 42810–42825 端口。它在回环地址启动临时服务，使用测试身份、模拟的群成员与 Valkey、简化的网关，实际运行 call、RTC 入口、LiveKit 和两个独立的 IM Web 浏览器会话。分别检查静音入场、开麦、双向解码测试音、收起返回与管理员结束。未设置可执行文件路径会跳过该用例。

```sh
export AIRIM_TEST_LIVEKIT=/absolute/path/to/livekit-server
go -C service/call test -tags=integration -count=1 -run TestLiveKitBrowser -timeout=120s -v .
```

**50 人的验证范围**

- [并发席位测试](../service/call/group_voice_test.go)预占 49 席，让 10 个账号同时争最后一席，仅 1 个成功。另测同账号互斥、重复请求、令牌、权限变更、过期、迟到连接和历史可见性。
- 本地另做了回环压测，并在最终代码上复测。50 个 Go 测试客户端通过 AirIM 席位和 RTC 代理接入 LiveKit v1.14.1，模拟成员和登录，使用 16 个 UDP 复用端口。第 51 人被拒绝。发送端每 20 毫秒发一个填充到 60 字节的 Opus 静音包，分别测 8 人和 50 人同时发送，每档采样 12 秒。392 条和 2,450 条接收路径全部有流量，最终复测中 50 人档每条收到 599 至 601 个包，合计 1,469,952 个包。结束前 50 个席位续租成功，结束后旧席位全部失效。此项只统计 RTP 收包，未测 50 台真实设备的解码、功耗或公网丢包。
- 容量初估可按每路含开销 50 kbit/s 规划。50 人全订阅时，SFU 下行约为同时发送人数 × 49 × 50 kbit/s，8 人约 19.6 Mbit/s，50 人约 122.5 Mbit/s。实际开销受编码、静音检测、网络和重传影响。按峰值和并发房间留余量，在目标节点复测上下行、丢包和 CPU。

**上线验收**需用真实账号跨移动、桌面与 Web 混合通话，确认 HTTPS/WSS、双向音频、拒绝麦克风、桌面子进程退出、网页换标签页接管、群禁言和移出、弱网与蜂窝切换、满员和结束后再加入。分别验证 UDP 可达与只剩 ICE/TCP 的网络。
