# AirIM 群语音技术设计与 SFU 选型

> 历史设计稿。当前客户端交互、部署和验收结果见[群语音通话](GROUP_VOICE.md)。

2026-12-30 · 技术评审稿 · 代码基线 [main · 7b7740c](https://github.com/nyan233/airim/tree/7b7740c743da4243a35a41c50ab4c617d2167653) · [产品方案与三人交互示例](GROUP_VOICE_CALLS.md)

**首版每场 50 人，建议单独部署一台自托管 LiveKit Server，AirIM 现有的 `call` 继续管理业务。** 50 人全员持续发包时，本机 16 端口复用的短测通过。按单房约 200 Mbit/s 可用上行规划，真实服务器与客户端还须分机验收。 私聊继续走当前 WebRTC 直连或 TURN。新建群语音从第一个人起就连接 SFU，即使房间里只有两人，也不在第三人加入时切换拓扑。这样发起人先走不会影响其他人，代价是两人群语音也消耗服务器带宽。

首轮按 Android、Windows 前台在线、每群同时一场、每场最多 50 个账号、每人一条单声道语音轨设计。成员可先听再说，只有明确点选的人会收到来电。iOS、macOS、Linux 逐端验收后放开。浏览器和老版本先不提供群语音操作。没有部署到 35，也没有改变现有客户端。

## 结论依据与验证边界

| 组件 | 本次核对或实测 | 对选型的影响 |
| --- | --- | --- |
| [LiveKit Server v1.14.1](https://github.com/livekit/livekit/releases/tag/v1.14.1) | 从官方 Go 模块按该版本自身的依赖替换规则编译，原样运行 Windows 单节点 | 独立进程部署，升级时固定版本和镜像摘要，不把 SFU 编进 call |
| [Go Server SDK v2.20.1](https://github.com/livekit/server-sdk-go/releases/tag/v2.20.1) 与 [protocol v1.56.0](https://github.com/livekit/protocol/tree/v1.56.0) | 用临时 modfile 和测试覆盖文件将两个依赖和 group 客户端加入主线 call 包，Go 1.27.4 下该包测试通过。临时依赖图将 Go protobuf 从 1.36.8 提至 1.36.12 | 使用官方 RoomService、auth 和 webhook 包。上线前评审依赖变化并回归全部相关模块 |
| [Flutter livekit_client 2.16.0](https://pub.dev/packages/livekit_client/versions/2.16.0) | 复制 AirIM 主线的 pubspec 和锁文件，在 Flutter 3.50.3 / Dart 3.14.3 下解依赖成功，增加 14 个包，原 `flutter_webrtc 1.8.0` 和 `protobuf 6.1.0` 不变。导入两个 SDK 的示例通过 Dart 静态分析 | 可以共用现有插件版本。未构建原生安装包，音频会话和原生库仍须验证 |

### 8 人回环实验（权限与转发验证）

测试使用临时回环地址、随机测试凭据和 UDP 单端口，未接入 AirIM 鉴权或生产网络。Windows 的 Go 测试客户端默认没有可用的本机回环候选，第一次连接超时。在隔离副本中只改测试客户端的 Pion 设置，允许并限定回环候选，重新测试。服务端源码未改，测试后进程已关闭。

| 操作与判据 | 观察结果 |
| --- | --- |
| 显式创建 `max_participants=8` 的房间，关闭自动建房。8 个只听账号入场，再尝试第 9 个 | 8 个都达到 `ACTIVE`，第 9 个未能进入 |
| 逐人授权麦克风，每 20 ms 送一帧合成 Opus 静音数据。逐对统计远端非空 RTP 负载 | 8 × 7 = **56 个方向**均收到至少 10 包 |
| 收回 1 人的发布权限，继续允许订阅 | 服务端该成员音轨数归零。等 400 ms 排空后，900 ms 观测窗内其余 7 人从他收到的新增包为 0，他从另一人收到的包仍在增长 |
| 移除另一人并指定 `revoke_token_ts`，校验原始只听票 | 房内剩 7 人。默认配置下 `/rtc/validate` 从 200 到 200。启用 `token_revocation.enabled`、保留 15 分钟时从 200 到 401 |

8 人实验验证了真实转发、在线撤权和指定条件下的入场票校验。没有验证声音解码、SDK 自动刷新的票、同秒签发与撤销、真实设备、弱网、跨网或容量。静音包体很小，不能用本实验推算吞吐量。

### 50 人同房实验（首版容量目标）

[官方基准](https://docs.livekit.io/transport/self-hosting/benchmark/)报告 16 核 c2-standard-16 的纯音频样例有 10 个发布者、3,000 个订阅者、平均音频码率 3 kbit/s。它反映了大量旁听的场景。50 位成员同时持续发包时，必须单独验证每个订阅者收 49 路的情况。

本机 Windows 回环测试保持 LiveKit v1.14.1 原始服务端和上面相同的测试客户端，SFU 与 50 个 Go 模拟客户端共用主机，服务端和客户端进程各设 `GOMAXPROCS=6`。房间上限设为 50。所有账号先以只听状态加入并确认 ACTIVE，再让不同数量的账号同时发包。每个发布者每 20 ms 发送一个[填充到 60 字节的 Opus 静音包](https://www.rfc-editor.org/rfc/rfc6716.html#section-3.2.5)，每路目标负载 24 kbit/s，不含 IP、UDP、SRTP、控制包等开销。每档预热后取 12 秒窗口。每条方向目标 600 包，按每条至少 570 包做粗筛。总包数比是接收端计数与目标之比，不能直接当成网络丢包率或音质指标。

以下三轮独立实验均确认 50 个账号 ACTIVE，第 51 个未能入场。下列每一行都保持 50 人在场。进程 CPU 核数按 SFU 进程的内核和用户 CPU 时间增量除以窗口时长估算，未计模拟客户端。

| UDP 配置 | 持续发布人数 | 接收方向数 | 实收包数 / 目标 | 每方向包数范围 | SFU 平均占用核数 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 单端口复用 | 2 | 98 | 58,800 / 58,800 | 600 | 0.15 |
| 单端口复用 | 8 | 392 | 235,200 / 235,200 | 600 | 0.54 |
| 单端口复用 | 50 | 2,450 | 696,031 / 1,470,000 | 274–294 | 1.54 |
| 分配独立端口 | 2 | 98 | 58,800 / 58,800 | 600 | 0.13 |
| 分配独立端口 | 8 | 392 | 235,200 / 235,200 | 600 | 0.40 |
| 分配独立端口 | 16 | 784 | 470,400 / 470,400 | 600 | 0.92 |
| 分配独立端口 | 32 | 1,568 | 940,842 / 940,800 | 599–601 | 1.78 |
| 分配独立端口 | **50** | **2,450** | **1,470,000 / 1,470,000** | **600** | **2.78** |
| 16 端口复用 | 8 | 392 | 235,200 / 235,200 | 600 | 0.40 |
| 16 端口复用 | **50** | **2,450** | **1,470,000 / 1,470,000** | **600** | **2.79** |

**结果。** 单端口 50 路同时发布时虽然每个方向都收到过包，实际窗口计数仅达目标的 47.35%，没有任何方向达到 570 包。最初测试只检查连通，之后按持续收包数量重新评价。分配独立端口、16 端口复用两组的满载窗口内，各方向均为 600 包，合计每秒约 122,500 包、58.8 Mbit/s 音频净负载。个别档位略多或略少一包可能与窗口边界有关，不据此推断丢包或重复率。未定位单端口瓶颈的具体系统调用，不能把本机现象当作 LiveKit 的通用极限。

**决策。** 采用 50 人入场上限，发起人和只听者均计入，两端都限制容量。AirIM 在 Lua 中原子限制席位，媒体侧显式设置 [`max_participants=50`](https://docs.livekit.io/reference/other/roomservice-api/)。发言权不另设 8 人上限。试点首选多端口复用。每个满载订阅端仍要接收和解码 49 路，回环客户端只收 RTP，未做真实音频解码或混音。这些短测不代表 35 的生产容量、弱网表现或手机可持续运行能力。

## SFU 候选比较

**首选自托管 LiveKit，先验证禁言与重连。** 按[群语音产品方案](GROUP_VOICE_CALLS.md)，选中谁只决定提醒谁。AirIM 负责群资格、定向提醒和席位，媒体服务器要能让已开麦的人立即停发、继续收听。验收时让该成员再发一条音轨、断网重进，检查其他人能否听见。只看麦克风图标会漏掉这两种情况。

| 方案与服务端许可证 | 房间、信令与发言控制 | AirIM 需要维护的部分 |
| --- | --- | --- |
| [LiveKit](https://github.com/livekit/livekit) · Apache-2.0 | Go 实现的 SFU，自带[房间信令和订阅协议](https://docs.livekit.io/reference/internals/client-protocol/)。通过[参与者权限](https://docs.livekit.io/intro/basics/rooms-participants-tracks/participants/)撤销 `CanPublish`，服务端会撤下该成员已发布的所有轨道 | 官方 [Flutter SDK](https://github.com/livekit/client-sdk-flutter) 覆盖 Android、Windows，[Go SDK](https://github.com/livekit/server-sdk-go) 可管理房间。需部署独立服务，在入场和重连时核验权限。[通用授权文档](https://docs.livekit.io/frontends/reference/tokens-grants/)与指定版本的撤销开关有差异，见上文实测 |
| [mediasoup](https://github.com/versatica/mediasoup) · ISC | 服务端提供 Node.js 模块和 Rust crate。[暂停 Producer](https://mediasoup.org/documentation/v3/mediasoup/api/#producer-pause) 可停止转发该流。应用要[自行定义信令和成员](https://mediasoup.org/documentation/v3/communication-between-client-and-server/)，拒绝禁言者创建或恢复发布 | [官方提供 JS、C++ 客户端，Go 封装属于第三方贡献](https://mediasoup.org/github/)。Go 后端接官方实现需加适配服务，采用 [MediaSFU 的 Flutter 移植](https://github.com/MediaSFU/mediasfu_mediasoup_client) 需自行验证兼容性 |
| [Janus VideoRoom](https://github.com/meetecho/janus-gateway) · GPL-3.0 | [发布和订阅使用不同的 PeerConnection](https://github.com/meetecho/janus-gateway/blob/v1.4.7/src/plugins/janus_videoroom.c#L10-L40)。[`moderate` 按流的 `mid` 禁音](https://github.com/meetecho/janus-gateway/blob/v1.4.7/src/plugins/janus_videoroom.c#L339-L379)，新建流和重新入房需另行鉴权 | 有[官方 janus.js 和第三方 Go 接口](https://janus.conf.meetecho.com/docs/resources)。使用[社区 Flutter 客户端](https://github.com/januscaler/flutter_janus_client) 需处理插件会话、订阅恢复和身份映射。另一个插件 [AudioBridge](https://github.com/meetecho/janus-gateway/blob/v1.4.7/src/plugins/janus_audiobridge.c#L9-L16) 在服务端混音 |
| [Pion WebRTC](https://github.com/pion/webrtc) 自研 · MIT | 纯 Go WebRTC 库。[官方 sfu-ws 示例](https://github.com/pion/example-webrtc-applications/blob/master/sfu-ws/README.md) 演示多路转发、重协商和基本 RTCP，附 Flutter 示例 | 能沿用 Go 工具链，但要自行维护房间隔离、发布授权、断线恢复、异常处理与指标。首版没有需要自研转发层的特殊需求 |

如果实际需求变成几百人以听为主，先评估限制活跃讲者和订阅路数。若低端手机只能解码一路，再对照 Janus AudioBridge 等混音方案，评估服务器解码、混音、重编码成本，以及分人调音和端到端加密的限制。

## 1. 哪一层负责什么

以下均为拟议改动。保留原生客户端与 Go 核心的调用边界。只有 LiveKit 自己的房间协议和音频从 Flutter 直达媒体侧。

```mermaid
flowchart LR
  F["Flutter 通话界面"] --> G["Go Runtime"]
  G -->|"HTTPS /api/call/*"| GW["gateway"]
  GW -->|"LittleRPC 签名身份"| C["call 多副本"]
  C -->|"内部 RPC"| B["group / user / contact / message"]
  C --> V["专用 call-valkey"]
  C -->|"邀请与变更提示"| M["user.PublishHints → MQTT"]
  M --> G
  F --> L["LiveKit Flutter SDK"]
  L -->|"WSS /rtc 或 /rtc/v1"| T["Traefik"]
  T -->|"ForwardAuth"| C
  T -->|"通过后转发"| S["自托管 LiveKit SFU"]
  L <-->|"WebRTC 音频 · 优先 UDP"| S
  C -->|"私网 RoomService"| S
  S -->|"签名 Webhook"| C
```

| 所在层 | 沿用 | 新增或调整 |
| --- | --- | --- |
| Flutter | [私聊控制器](../client/desktop/lib/core/calls.dart)、[WebRTC 媒体](../client/desktop/lib/core/call_media.dart)、通话浮层、通知和音频设备入口 | 并列增加 `GroupVoiceController` 与 `LiveKitGroupMedia`。应用级协调器一次只允许一个媒体会话，统一音频焦点和收尾 |
| Go 核心 | [invokeCall、CallEvents、call.resync](../client/core/call.go) 已有独立通路，RPC 超时 5 秒 | 增加生成路由和群通话事件。入场票只通过本次 RPC 响应返回，不写 RuntimeState、SQLite、快照或通知 |
| call | [身份、关系与屏蔽校验](../service/call/server.go)、[Valkey Lua 占用](../service/call/store.go)、[定向投递与到期任务](../service/call/delivery.go) | 新增群通话状态机、房间管理、票据、私网 HTTP 鉴权及回调。服务端不作为音频参与者，不转发 RTP |
| LiveKit | 新增独立基础设施 | 管理自己的 SDP、ICE、订阅、重连、发言者检测。AirIM 不向每个成员复制一份 [双人 Signal](../pb/call/api.proto)，也不把原来的通话恢复代号套到群里 |

**有两个容易漏掉的兼容点。** [私聊 Sync](../service/call/calls.go) 在空 ID 时直接拿 `busy(uid)` 当一对一通话 ID。群占用要有独立前缀，并先让所有 call 副本识别它。另一个是 [ChatModel](../client/desktop/lib/core/chat_model.dart) 当前把所有 `call.*` 送给私聊控制器。先分流 `call.group.*`，再处理旧事件。`call.resync` 同时触发双人和群通话补拉。

## 2. 房间、席位与接口

### 状态及并发

- **业务通话** 用随机 `call_id` 标识，`group_id` 只指向当前一场。媒体房名为 `gv_<call_id>_<epoch>`，不用群名或固定群号。群、通话和媒体房实例各有独立寿命。旧房名永不复用。
- **席位** 绑定 `uid + device_id + 登录会话代次 + lease_id`，记录入群代次 `joined_revision`、本次权限版本和当前 LiveKit participant SID。LiveKit identity 为随机、不含个人信息的 `seat_id`，只由服务端映射到账号。一次明确退场后重新加入分配新 identity。相同 identity 再连接会[顶掉旧连接](https://docs.livekit.io/intro/basics/rooms-participants-tracks/participants/)，不能用这个副作用处理双端抢接。
- **邀请** 与席位分离。发起人每场最多提醒 3 位互为联系人的群友，每人一次，有效 30 秒。拒绝只收掉本账号本次邀请，随时可重新主动加入。仅收到邀请不写 busy，不占容量。
- **版本** 以 `call_id + version` 判断新旧，媒体事件还要核对 epoch、房间 SID、seat_id 和 participant SID。心跳续租不改变可见版本。延迟到达的旧离场事件不得清掉新席位。

建议首版用现有 `call-valkey` 的同一 `{call}` 哈希槽，群数据放单独的 `gv:` 命名空间，沿用现有 `airim:{call}:busy:<uid>` 键。群值为 `gv:<call_id>:<lease_id>`，私聊仍为 32 位十六进制。私聊空 ID 的 Sync 遇到群值返回无私聊。私聊拨号仍把非空值视为占用。每次续租和释放都比较完整拥有者。群邀请不阻挡私人来电，已在私聊的用户不可加入群语音。

| 状态 | 进入与退出条件 |
| --- | --- |
| 创建中 | Lua 原子检查群指针、发起人 busy、幂等记录，写房间初始快照和 20 秒预留。事务外调用 CreateRoom，成功后记录房间 SID 并比较版本再签发入场票。超时先按同名房查询，只有确认失败才释放 |
| 等待中 | 首个成员媒体连接为 ACTIVE 后才公开入口并发出待处理邀请。单人等待 120 秒提示后关闭。始终无人接通则不记历史 |
| 通话中 | 第二个不同账号达到 ACTIVE 时只写一次 `connected_at`。允许迟到、主动离开和重新加入。已接通后只剩一人也给 120 秒等待时间，记录另存最后一次多人结束时间，剔除尾部独等 |
| 恢复中（个人） | 进入中、在线、恢复中的席位都计入 50 人。每 10 秒续租，最后一次有效续租后预留 30 秒，busy 比席位多保留 5 秒供清理。没有人在线但尚有恢复席位时暂不结算。超时只移除对应席位 |
| 结束中 → 已结束 | 最后一个席位主动离开、全部恢复超时或管理员明确结束。先封住新入场并撤掉邀请，再删媒体房，补交历史，按拥有者释放占用和群指针。终态保留给迟到请求，不能重新签票 |

建议的数据键如下，均属于 call 服务。

| 键（省略公共前缀 `airim:{call}:`） | 内容和失效条件 |
| --- | --- |
| `gv:group:<gid>`、`gv:room:<cid>` | 当前通话指针和含成员的版本化快照。有效期覆盖待处理截止时间，清理前核对指向 |
| `busy:<uid>`、`gv:seat:<seat_id>` | 与私聊共享的全局占用，及供握手和回调反查的席位。续租必须同时更新 |
| `gv:invites:<uid>`、`gv:due` | 用户待响应邀请及按到期时间排序的任务。群任务和现有一对一 due 分开消费 |
| `gv:req:<uid>:<device>:<op>:<rid>` | 请求摘要、通话及席位引用、操作结果。过期重试仍须核验当前房间和成员资格 |

**原子操作的边界。** 一场最多 50 人，名单变更按房间版本做条件更新。心跳单独按席位校验和续租，错开时间，每场稳定时平均约 5 次续租/秒。避免每个人的心跳都重写整张名单或向 50 台设备广播。Lua 一次校验群指针、期望版本、容量、账号占用、设备代次和幂等键，写席位、busy、到期索引和待办。外部 RPC 均在脚本外。远端成功但本地提交失败时重新读取状态，清除本次产生且已经失效的房间或席位。两个用户同时发起只允许一人建房，另一人看到现有通话并确认加入。两个设备同时抢最后一席只能成功一个。

### 建议新增的 PB 接口

仍在 [call 服务](../pb/call/api.proto) 增量定义，普通客户端方法标 `external`，服务间方法标 `internal`。所有业务请求使用网关签名的账号和设备，忽略调用方自称的角色。下表省略 session 和通用 Status。

| 对外方法 | 关键字段与结果 |
| --- | --- |
| `StartGroupVoice` | `group_id, topic_msg_id?, remind_uids[], request_id`。返回自己预留的席位和入场信息，或现有通话摘要，绝不自动加入别人的场次 |
| `GetGroupVoice` | 按群查询当前可见的房间摘要、在场群名片、人数、本人能否说话。预览无票。未入场者也可查询 |
| `JoinGroupVoice` | `group_id, call_id, request_id`。重新校验成员和席位后，仅向胜出设备返回 `lease_id, seat_id, endpoint, token, expires_at`。相同请求不重复占位 |
| `RemindGroupVoice`、`DismissGroupVoice` | 前者需发起人的有效席位和目标 UID，后者只用本人 invitation_id。所有设备撤铃，发起人看不到屏蔽或免打扰原因 |
| `SyncGroupVoice` | 支持按当前账号恢复本设备席位和有效邀请，或携带 `call_id, lease_id, known_version` 续租、查状态。只有明确要求重连时才返回新票。客户端报告不能单独证明已经接通 |
| `SetGroupVoiceMic` | `call_id, lease_id, enabled, mic_seq, request_id`。检查群发言权，返回服务端允许的发布状态。新序号优先，旧的开麦成功回包不得覆盖后来的关麦 |
| `LeaveGroupVoice`、`EndGroupVoice` | 前者操作本人席位，后者重新核验当前群主或管理员。主动离开不需要等网络返回才停采集 |

写操作统一携带 `request_id`，以账号、设备、方法、请求 ID 和参数摘要去重，保存业务结果至少到结束后 10 分钟，不缓存可直接重放的明文票。同 ID 异参报冲突，补票须重新鉴权。沿用 `CALL_BUSY / CALL_FORBIDDEN / CALL_CONFLICT / CALL_NOT_FOUND`，新增群满、席位失效、媒体不可用等枚举前先核对编号。跨服务保留 `source/code/message`，客户端按源枚举分支。5 秒内不能完成的建房返回「处理中」，由 Sync 查结果。

## 3. 从发起到开麦

```mermaid
sequenceDiagram
    participant A as 林夏的 Flutter 和 Go 核心
    participant C as AirIM call
    participant G as group 与 user
    participant S as LiveKit
    participant B as 小满的 Flutter 和 Go 核心
    A->>C: StartGroupVoice(群、话题、提醒周屿、请求 ID)
    C->>G: 校验群身份、发言权和提醒策略
    C->>C: 原子预留首席和群指针
    C->>S: CreateRoom(随机房名, max=8)
    C-->>A: 仅本设备的只听票
    A->>S: WSS 入场经 Traefik 与 call 鉴权，建立 WebRTC
    S-->>C: participant_joined 或查询确认 ACTIVE
    C-->>B: 仅群内状态变化，周屿另收定向邀请
    B->>C: GetGroupVoice 后主动 JoinGroupVoice
    C->>G: 重新校验小满的当前群资格
    C-->>B: 原子占位成功，签发只听票
    B->>S: 连接同一媒体房
    S-->>C: 第二个账号 ACTIVE，开始计时
    B->>C: 用户明确开麦，SetGroupVoiceMic(true)
    C->>G: 复核 can_send 和入群代次
    C->>S: UpdateParticipant(仅允许麦克风)
    S-->>B: 发布权限变化
    B->>S: 用户授权采集后发布一条 Opus 轨
    S-->>A: 转发小满的音频
```

### 权限由谁判定

1. **能否在场。** [group.CheckAccess](../service/group/server.go) 提供 `can_read / can_send / role / self`。只听需要当前成员资格，发起、提醒、开麦另需发言权。首版排除机器人。扩展内部批量检查，在一个一致的读视图中取最多 50 人和群 revision，只返回必要的身份与权限字段。用 `self.joined_revision` 识别退群再加入，不能恢复上一段成员关系的席位。
2. **能否打扰。** `call` 复用 contact 的 `CheckRelationship` 与 user 的 `GetChatPolicy`。现有 [GetConversationPreferences](../service/user/preferences.go) 查的是调用者自己的偏好。增加 user 内部的 `CheckGroupVoicePolicy`，由 user 判断目标群免打扰、账号状态及屏蔽关系，只返回所需的决策。共同在场时按产品约定单独向屏蔽方提示，预览时可以取消，正在通话时可离开。不得把屏蔽方向或拒接原因发给群里。
3. **哪台设备。** [当前 call 身份](../service/call/server.go)只有 UID 和设备 ID。[现有设备查询](../pb/user/api.proto)能查活跃与有效期，不能证明仍是同一次登录。需要由 user 提供稳定的登录实例标识及有效性检查，通过现有签名身份链传给 call，刷新登录凭据时保留，退出重登时更换。席位不保存登录令牌。退出、封号、换账号均收回旧席位。
4. **权限变化。** 在 [group.change](https://github.com/nyan233/airim/blob/7b7740c743da4243a35a41c50ab4c617d2167653/service/group/changes.go) 的禁言、解除禁言、角色变化、移除和全群禁言事务中写 `group_voice_outbox`。提交后通过内部 RPC 通知 call，失败由 group 的待办重试，去重键为群和 revision。call 重新查当前权限，避免倒序通知恢复旧授权。user 注销和封禁同理。每 5 秒批量核对活跃房间成员和设备，覆盖丢通知。避免在群事务持锁时调用 SFU。

### 只听、发布与收回

- **首次签票** 用官方 auth 库，首票建议 60 秒，只能加入这个房间。显式指定 `roomJoin=true, canSubscribe=true, canPublish=false, canPublishData=false, canUpdateOwnMetadata=false`。不授予创建房间、管理、隐藏或录制权限。API secret 只在服务端以密钥文件注入。预览、邀请、普通快照、日志和 MQTT 均不含票。
- **开麦** 需要本地明确操作。权限询问只在该动作后触发。业务授权成功且 SDK 已确认本人有发布权，才允许采集与发布。服务端设置 `canPublish=true` 且 `canPublishSources=[MICROPHONE]`（Go 端使用枚举），保留订阅并禁止数据发布。检查轨道类型、数量与来源，发现额外轨道即撤权、清理。仅限制来源不能证明只有一条轨道。
- **关麦或管理员禁言** 本地立即停采集和发布，服务端把期望发布权改为 false，再调用 [UpdateParticipant](https://docs.livekit.io/intro/basics/rooms-participants-tracks/participants/)。检查实际轨道已撤，继续订阅。按席位串行提交变更，迟到的授权成功要重新对齐最新版本。管理端解禁只恢复申请资格。用户未主动操作时永远不开麦。
- **退群、移除、退出登录** 先把席位标为拒绝重连，执行 RemoveParticipant 并核对实际离场，再释放占用。撤权失败立即重试，必要时移除该人。正常路径目标为变更提交到 SFU 停发或断开 P95 小于 2 秒。

**控制链路故障。** 当 call 与 SFU 失联时，JWT 过期不会切断现有媒体。上线前要验证同机守护程序（拟放在 `service/call/cmd/voice-guard`）能在连续 15 秒无法确认房间授权时关闭受影响房间，删房失败时隔离专用群媒体节点并告警。该策略可能中断同节点的其他群聊。守护程序通过私网内部 RPC 按房间查询 call 的最近成功校验时间，与成员个人的掉线宽限分开计算。

### 自托管令牌撤销的版本差异

[官方通用说明](https://docs.livekit.io/frontends/reference/tokens-grants/)提示自托管时不能依赖自动撤销。[v1.14.1 配置样例](https://github.com/livekit/livekit/blob/v1.14.1/config-sample.yaml#L53-L60)和[存储装配](https://github.com/livekit/livekit/blob/v1.14.1/pkg/service/wire.go#L242-L261)已有可选撤销能力，默认关闭。上面的回环实验验证了这个开关。[权限更新和移除](https://github.com/livekit/livekit/blob/v1.14.1/pkg/service/roomservice.go#L265-L358)的时间语义有差异，默认有[一分钟时钟容差](https://github.com/livekit/livekit/blob/v1.14.1/pkg/service/auth.go#L140-L156)。[刷新票据](https://github.com/livekit/livekit/blob/v1.14.1/pkg/service/roommanager.go#L1196-L1227)可能把有效期延至至少十分钟。短首票无法单独解决问题。

建议同时启用以下控制，联调通过后再扩大试点。

- 固定上述服务端版本，打开撤销，保留 15 分钟，统一时钟。移除时指定 `revoke_token_ts` 并检查返回值。同秒边界、自动刷新票、节点重启和禁言后的快速重连必须单测。旧席位不再复用。
- 所有公开的 RTC 握手和重连先经 [Traefik ForwardAuth](https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/forwardauth/) 到 call 私网鉴权处理器。原生 [Flutter SDK 的 Authorization 头](https://github.com/livekit/client-sdk-flutter/blob/v2.16.0/lib/src/core/signal_client.dart#L195-L264)携带票，禁止 URL 传票和多份身份。验签后核对房名、当前席位、租期、登录实例、最新群资格及票面权限是否超出当前授权。过期、旧席位、旧可发票、无法确认一律拒绝，客户端经 AirIM Sync 取新票。RTC 票属于持有者凭据，设备绑定靠业务签发与租约，不宣称防止被窃票冒用。
- 握手通过和实际建连之间仍有时间差。回调和定期对账都要处理无席位、错代和越权轨道。管理 API、其他信令入口与源站 7880 必须对外不可达，否则前置鉴权没有覆盖所有路径。

**加密边界。** 首轮使用 HTTPS/WSS 和 WebRTC 传输加密，SFU 是受信媒体节点。私聊消息的 E2EE 开关不覆盖群语音。若要求运营方也无法读取声音，另行评审 [LiveKit 媒体 E2EE](https://docs.livekit.io/transport/encryption/)、平台支持、设备信任和成员变更后的密钥更新，未完成前不展示端到端加密标记。

## 4. 事件、换网与结束记录

### 三条状态来源

| 来源 | 能确认什么 | 丢失后的处理 |
| --- | --- | --- |
| AirIM 的 call 快照 | 群是否有通话、可加入状态、邀请、占用、成员权限、业务计时 | 首次进群、回前台、重连、版本跳跃和 `call.resync` 后重新查询。只看群页的用户也能恢复顶部入口 |
| LiveKit Flutter 事件 | 本端音频设备、实时说话人、实际轨道、连接质量 | 从当前 Room 的参与者和轨道重建界面。音量、波形和说话人高亮留在本地，不广播给全群 |
| LiveKit 服务端事件和查询 | 媒体是否 ACTIVE、房间是否仍存在、是否还在发布 | Webhook 加速更新，缺事件或冲突时调用 ListParticipants、GetParticipant、ListRooms 核对 |

**发现与响铃。** 小群试点只在首人接通和结束时向在线群友发不含名单的 `call.group.changed`，通过 group 的成员投递 RPC 和现有用户提示通道发送。后续大群沿用 [群投递分流](../service/group/README.md)，仅广播无正文的变更提示。进入群页时主动查询，停留时低频刷新。名单、设备状态和邀请仅向需要的客户端定向推送。新客户端登录后注册 `group_voice_v1` 设备能力，只给已声明的设备下发专用载荷。广播覆盖旧端时只用可安全忽略的空载荷提示，由新端拉取。

定向 `call.group.invite` 和 `call.group.dismiss` 使用 `invitation_id + expires_at` 去重，延迟通知先查询，绝不延长原截止时间。Android 和 Windows 的[现有在线来电通知](https://github.com/nyan233/airim/blob/7b7740c743da4243a35a41c50ab4c617d2167653/client/desktop/lib/core/call_notifications.dart)目前围绕单人来电设计。复用通知宿主和隐私偏好，分开群操作键。接听映射为只听加入，暂不加入只结束本人邀请。群状态条和摘要不触发来电，不承诺进程被杀后的唤醒。

**回调。** call 增加私网 HTTP 监听器，例如 6636，独立处理 `/rtc-auth` 与 `/livekit/events`，只允许指定入口及 SFU 网络访问，保留现有 6635 LittleRPC。Webhook 限制正文大小，使用官方 [ReceiveWebhookEvent](https://github.com/livekit/protocol/blob/v1.56.0/webhook/verifier.go) 校验原始字节和签名，按事件 ID 去重，处理完成或可靠入队后返回成功。只接受当前房间和席位。按[官方事件定义](https://docs.livekit.io/intro/basics/rooms-participants-tracks/webhooks-events/)，`participant_joined` 才代表媒体已连，SDK 的远端成员出现可能更早。处理 aborted、left、track 变化和 room_finished。Webhook 不保证必达。初次等待时约 2 秒核对一次，稳定时按房间每 5 秒核对，多个副本用带代次的短租约认领任务。

### 自己掉线，其他人继续

- [RoomResumingEvent](https://github.com/livekit/client-sdk-flutter/blob/v2.16.0/lib/src/events.dart#L69-L121) 表示尝试只恢复信令，媒体可能仍通。`RoomReconnectingEvent` 表示完整重连。都先交给 SDK，AirIM 同时核对本人席位。禁止再对群语音执行[原双人 ICE 重启流程](https://github.com/nyan233/airim/blob/7b7740c743da4243a35a41c50ab4c617d2167653/docs/CALL_RELAY.md)。
- 恢复时保留静音意图。已经关麦、被禁言、退出或换账号的用户不能因自动重发轨道而开麦。只在同一进程、相同租约、仍有开麦意图且服务端允许时恢复发送。SDK 最终失败后，同设备在 30 秒内可补票重建一次，按 lease 和新 SID 重新绑定。过期则提示重新加入。
- `participant_left` 先区分显式离开、被移除和意外掉线，不能只靠一次离开事件销毁全场。最后一人意外断线的房间保留 45 秒，长于 30 秒宽限。用户明确离开立即关闭本地轨道及回放，释放音频焦点，迟到的回调按本地连接代次丢弃。
- SFU 单节点丢失且房间确认消失，首版明确结束本场，用户主动重开。call 副本重启由其他副本接管待办。`call-valkey` 当前[关闭持久化](../infra/deploy/stack.yaml)，若整体丢失，暂停群入口，按独立房名前缀与待办日志清除无主媒体房，核对完成再开放。不可仅根据 SFU 在线名单恢复群权限。

### 摘要为什么需要单独处理

现有 [RecordCall](../service/message/call.go) 只写双人私聊。[Flutter 未读](../client/desktop/lib/core/chat_model.dart)、[Web 未读](../client/web/src/core/messages.ts) 和[离线推送计数](../service/message/offline.go) 都可能把普通群消息计入未读。只关闭通知不能满足产品要求。

建议用 **message 管理的独立群通话记录**。首版不向普通群消息流塞一条新消息，避免改变旧客户端的未读、阅读游标和新成员历史条数。

1. call 在 PostgreSQL 增加 `call_group_journal`，以 call_id 为主键，保存 group_id、媒体房标识、最后确认的群 revision、话题引用、首次接通时间、最后多人时间、结束原因和摘要交付状态。建房前先落创建意图，首两人接通时确认，通话中每 10 秒更新检查点。无原始音频、票据和邀请名单。Valkey 仍负责临时成员和占用。
2. 结束时禁止新入场，持久提交终态和待交付标志，再执行幂等清场和内部 `message.RecordGroupCall`。每个副本可认领到期项，退避重试至确认。PG 不可用时仍优先停媒体，保留待补任务并告警。进程崩溃后扫描未结算日志，与 Valkey 和 SFU 对账。状态全失时按最后可信检查点记录「连接中断」，无法证明两人接通则不伪造时长。零人响应不写摘要。
3. message 只接受 call 的内部请求，新增 `message_group_call_records`，唯一键 `(group_id, call_id)`，重复写核对相同内容。用服务端结束时间和 call_id 稳定排序。通过 `ListGroupCallRecords` 按群和时间游标读，客户端按服务端时间合入聊天时间线，断线或打开历史时补拉，按 call_id 合并。老版本无此查询，自然不显示。
4. 读取前由 message 重新向 group 验证成员。建议首版只让结束时已在群内、且入群代次未变化的成员看摘要，以最后确认的群 revision 为界，保守隐藏结束后新入群者的旧记录。原消息独立走 message 的可见性与撤回判断。只有用户确认回复后才发送普通群消息。两张新表及 group 的待办表需按 [数据库路由](../infra/database/config/routes.toml) 配置与迁移，不能临时改动已有分片指纹。

## 5. Flutter 接入最先验证音频会话

[AirIM CallSettings](../client/desktop/lib/core/call_settings.dart) 首次打开媒体时初始化 WebRTC，读取用户的零播放延迟选项，后续初始化可能无效。[LiveKit 2.16.0 的实现](https://github.com/livekit/client-sdk-flutter/blob/v2.16.0/lib/src/livekit.dart#L26-L100)在原生插件注册阶段就接管音频管理。即使用户从不进群语音，新安装包也可能影响私聊。

1. 把初始化提升到应用级，由同一个 Future 保证只执行一次。设置加载后、任何 WebRTC 调用前执行 `LiveKitClient.initialize(zeroPlayoutDelay: 原设置, enableWARP: false, enableFlexFec: false)`，先保持旧行为。不要让第一次使用哪种通话决定全局配置。
2. 手机端先验证两条路径共用 [AudioManager](https://github.com/livekit/client-sdk-flutter/blob/v2.16.0/lib/src/audio/audio_manager.dart#L235-L310)。私聊用手动模式配置 `AudioSessionOptions.communication()` 音频会话，退出时释放。群语音连接前切回自动管理，结束时断开并销毁 Room。手动管理 API 标有实验性质，必须锁版本。两套控制器不能同时改听筒、扬声器、蓝牙或音频焦点。Windows 单测输入、输出设备和设备拔出。
3. 只听调用 `Room.connect`，不预采集、不传预打开的轨道。只在授权后调用 `setMicrophoneEnabled(true)`。将静音、正在说话、被禁言分开显示。用 `ActiveSpeakersChangedEvent` 标示说话者，用真实收发统计判断媒体是否可用。全员关麦时没有语音包属于正常情况。
4. 先用 [Opus 语音预设 24 kbit/s](https://github.com/livekit/client-sdk-flutter/blob/v2.16.0/lib/src/types/audio_encoding.dart)，打开 DTX，第一组实验关闭 RED，第二组打开 RED 对照丢包质量与带宽。在 Android 验收拒绝麦克风授权后仍可只听、开麦时的前台服务类型和锁屏行为。通知只听入口不能提前启动麦克风采集。
5. 私聊 → 群聊 → 私聊及相反方向各做冷启动、反复切换、断线和挂断。只在真实聊天内容可见时继续上报已读。客户端自身的 DNS 映射和聊天代理不能假定被 LiveKit 的 WSS 或 ICE 自动继承，须分别验证解析和选路。

### 可选扩展 · IM Web 与原生客户端同房

**可使用同一套自托管 LiveKit 和 AirIM 业务接口。** [官方 JavaScript SDK](https://github.com/livekit/client-sdk-js/tree/v2.26.3#browser-support) 可以直接接入 Vue 3 和 TypeScript。Web、手机和桌面共用一场通话、50 个席位和同一套发言权限。这里记录可行性，未变更首轮发布范围。

| 接入点 | 建议 |
| --- | --- |
| 控制和媒体 | 在 [Web 核心](../client/web/src/core/core.ts) 补群语音 RPC 和 `call.group.*` 分流。在 [LiveSession](../client/web/src/core/session.ts) 下管理单个 Room，首次进语音时动态导入 `livekit-client`。切换聊天不销毁房间。退出、切账号和[标签页接管](../client/web/src/core/vault.ts)时旧页先停采集、离房，再释放设备锁。新页不自动开麦 |
| Web 鉴权 | 第 3 节只接受授权头的规则适用于原生端。[浏览器 WebSocket 构造器](https://developer.mozilla.org/en-US/docs/Web/API/WebSocket/WebSocket)不能自定义 Authorization，[JS SDK](https://github.com/livekit/client-sdk-js/blob/v2.26.3/src/api/SignalClient.ts) 在握手 URL 中使用 `access_token`。给 Web 配独立 RTC 入口，指向同一 SFU。仅在规定的握手与校验路径接收唯一短期房间票，校验 Origin、签名、席位和群权限，重连同样校验。拒绝多份凭据，禁止把 AirIM 登录令牌放入 URL。代理、鉴权、错误监控和访问日志均不记录查询串、带查询串的转发头或票据 |
| 权限和声音 | IM 页面使用 HTTPS，扩展 [CSP](../infra/deploy/web.toml) 的 connect-src，明确放行对应 WSS、HTTPS 源并核对跨源校验。默认只听，点击开麦时才请求[麦克风权限](https://developer.mozilla.org/en-US/docs/Web/API/MediaDevices/getUserMedia)。订阅远端音轨并挂载播放元素，自动播放受限时展示「点击播放声音」，由用户手势调用 [Room.startAudio](https://docs.livekit.io/reference/client-sdk-js/classes/Room.html#startaudio)。后台挂起后回前台重新对账，不承诺关页或手机锁屏后继续通话 |

**本机验证。** 使用 LiveKit Server v1.14.1、JS SDK 2.26.3 和两个独立的无头 Chromium 161 上下文，开启本机回环候选。首次单端口连接未建立媒体。改用独立 UDP 端口范围和 16 端口复用后均完成同房双向收发，未预授麦克风权限。两端用 Web Audio 生成不同频率的测试信号，分析远端解码波形与频谱，未使用实体麦克风或扬声器。观察到 WebSocket 走 `/rtc/v1`，票据在查询串中。没有通过 AirIM 生产鉴权、HTTPS 入口或 Flutter 端联调，仍需验证 Chrome、Edge、Firefox、Safari 真机与 50 人混合终端场景。

## 6. 35 的试点拓扑与预算

下表是端口规划，未连接主机核对运行中配置。保留[原双端中继模式](https://github.com/nyan233/airim/blob/7b7740c743da4243a35a41c50ab4c617d2167653/docs/CALL_RELAY.md)和[受限 coturn 模板](https://github.com/nyan233/airim/blob/7b7740c743da4243a35a41c50ab4c617d2167653/infra/deploy/turnserver.udp.conf.example)。模板只允许流量到同节点的中继地址，无法直接承担客户端到 SFU 的单侧转发。现有 relay-agent 只管对应的 coturn，不能拿它的配额当 SFU 限额。

| 流量 | 建议入口 | 限制 |
| --- | --- | --- |
| AirIM 请求、设备信令 | 原 HTTPS / MQTT WSS | gateway 继续执行会话、限流与方法可见性 |
| 群语音信令 | 独立域名，例如 `wss://voice.example.invalid`，与现有 TCP 入口按 Host 分流，Traefik 到私网 7880 | 可信证书，只放行 [RTC 路径](https://github.com/livekit/livekit/blob/v1.14.1/pkg/service/rtcservice.go#L102-L107) `/rtc`、`/rtc/v1` 和各自的 `/validate`，统一前置鉴权。禁用未接入鉴权的其他入口。不给外网暴露 Twirp |
| WebRTC 媒体 | 直接到媒体节点的一组 UDP 端口，多网段测试 ICE/TCP 7881 兜底 | 不走 HTTP 代理或 Swarm routing mesh。UDP 35443 仍给原 coturn。防火墙必须允许实际通告的候选地址和端口 |
| 只允许 TLS 出口的网络 | 按需要启用 LiveKit 内置 TURN/TLS，独立可达的 IP 和证书，TCP 443 | 443 已被占用时应分配另一个地址或设计四层负载均衡。只换域名不能解决同 IP 的监听冲突 |
| 管理、状态与监控 | call 到 LiveKit 私网 7880，Traefik、SFU 到 call 私网 6636，Prometheus 私网采集 | 管理调用加密或置于隔离受控网络，限制来源。凭据和完整 URL 不进入代理日志、错误追踪或分析 |

**部署方式。** 先用单独的 Linux 宿主机网络容器，关闭 `room.auto_create`，业务显式建房，`max_participants=50, empty_timeout=90, departure_timeout=45`。50 人房首选多端口复用，例如 `rtc.udp_port: 7882-7897`（16 个连续端口），不要同时设置 `port_range_start` 和 `port_range_end`。验收时检查实际绑定和外部可达的端口。独立分配端口的对照实验设 `rtc.port_range_start=40000`、`rtc.port_range_end=41499`，测试范围不代表必须开放 1,500 个端口。按 [v1.14.1 配置建议](https://github.com/livekit/livekit/blob/v1.14.1/config-sample.yaml#L91-L96)从至少与虚拟 CPU 数相同的端口数开始验证。显式设置受控 STUN，核对[没有配置时的默认回退](https://github.com/livekit/livekit/blob/v1.14.1/pkg/service/roommanager.go#L1185-L1192)。参照 [LiveKit 端口表](https://docs.livekit.io/transport/self-hosting/ports-firewall/)、[证书与 TURN](https://docs.livekit.io/transport/self-hosting/deployment/)和[关闭自动建房的说明](https://docs.livekit.io/intro/basics/rooms-participants-tracks/rooms/)。

如果 35 只有可用的公网 IPv6，先做局域网与 IPv6 试验。IPv4-only 客户端还需要可达的双栈信令和媒体入口。建议优先把媒体节点放到双栈服务器，AirIM 业务仍留原处。没有验证候选实际连通前不开放公网试用。多节点阶段才为 LiveKit 增加独立 Redis，按[官方分布式架构](https://docs.livekit.io/transport/self-hosting/distributed/)分配不同房间并排空旧节点。单个房间仍需装进单个节点，不能承诺无缝迁房。

### 带宽估算

假设 N 人在场、K 人持续发包、每路上下行各按 50 kbit/s 预留。24 kbit/s 是编解码预设上限，50 是包含小包头等开销的规划假设。每人最多发一条轨道，全员订阅，SFU 入站为 `K × 50`，出站为 `K × (N−1) × 50` kbit/s。下表按十进制换算，不含额外 TURN 链路、重传、冗余、突发和其他服务流量。

| 在场人数 | 每人最多接收 | 全员发包时 SFU 入站 | 全员发包时 SFU 出站 | 仅 2 人发包时 SFU 出站 |
| --- | ---: | ---: | ---: | ---: |
| 8 | 7 路 / 350 kbit/s | 0.40 Mbit/s | 2.80 Mbit/s | 0.70 Mbit/s |
| 16 | 15 路 / 750 kbit/s | 0.80 Mbit/s | 12.00 Mbit/s | 1.50 Mbit/s |
| 32 | 31 路 / 1,550 kbit/s | 1.60 Mbit/s | 49.60 Mbit/s | 3.10 Mbit/s |
| **50** | **49 路 / 2,450 kbit/s** | **2.50 Mbit/s** | **122.50 Mbit/s** | **4.90 Mbit/s** |

50 人全互连需要 1,225 对连接，每个发言端要发 49 份。采用 [SFU 转发](https://docs.livekit.io/reference/internals/livekit-sfu/)后每个发言端只上传一份。50 人全部持续发包、每 20 ms 一包时，SFU 每秒需转发 122,500 个音频 RTP 包。即使 50 人都在场，实际只有 2、8、16 人持续发包时，每房出站预算约为 4.9、19.6、39.2 Mbit/s。未发言者完全不发数据是简化假设，实际仍有控制与静音流量。

**容量建议。** 允许全部 50 人开麦时，单房先预留至少 160 Mbit/s 可用上行（122.5 × 1.3，向上取整），若按每路 60 kbit/s 作敏感性估算，出站 147 Mbit/s，再留 30% 即约 191 Mbit/s。建议按 200 Mbit/s 可用上行规划并实测。要扣除同机其他业务占用，另算中继和冗余。若 35 实测可用上行不足，优先将 SFU 移至独立双栈主机。[单房需要在一个节点内完成](https://docs.livekit.io/transport/self-hosting/distributed/)，增加节点主要分摊不同房间。不要用一个房间的结果推断并发房数。

**客户端建议。** 首版以 50 人可在场、所有有发言权的成员都能开麦为目标。默认关闭麦克风，启用 DTX。用真实低端手机分别验收 2、8、16、50 路发布时的 CPU、耗电、发热、混音和首音延迟。只有下行或解码实测受限时才试按活跃发言人选择订阅，保留置顶说话人并设置切换缓冲，防止吞掉首字。限制同时开麦人数会改变产品体验，应作为独立的可选模式。

## 7. 实施、验收与回退

| 顺序 | 可独立评审的工作 | 通过条件 |
| --- | --- | --- |
| ① 先验证原生 SDK | 隔离 Flutter 构建，真实 Android 与 Windows 接同一测试房。先不上业务开关 | 拒绝麦克风后可听。收音、回声消除、蓝牙和媒体释放正常。来回切换私聊音视频无回归。失败则停在技术试验 |
| ② 协议与存储 | 增量 PB、生成物单独提交，补 group、user、message 内部能力和表迁移。所有 call 副本先识别新 busy 前缀，默认关闭 | 两端抢接、群与私聊同时抢占、49/50 时两台设备争最后一席，第 51 人拒绝入场、两人同时发起、相同请求重试均无重复占位 |
| ③ 服务端与媒体入口 | 接 RoomService、私网鉴权、Webhook、状态核对、撤权保护、摘要重试和告警 | 用一台真实客户端断网，另外两人仍可聊。测试禁言后再发布、旧票重连、退群重加、锁屏迟到、乱序回调、丢失 Webhook、Valkey 重启和权限服务分区 |
| ④ 灰度体验 | 按 3、8、16、32、50 人逐级验证，再向指定群开放 50 人。依次启用只听、开麦、定向提醒、通知动作 | 免打扰不响铃，未入场不收音。发起人先走其他人继续。结束只有一条摘要，不增加未读，撤回原话题后不泄漏正文 |
| ⑤ 容量决策 | 用 [LiveKit 压测工具](https://docs.livekit.io/transport/self-hosting/benchmark/)分开验证单房人数和并发房数，并用真机播放非静音测试音源复核 | 覆盖 UDP、TCP、必要时 TURN、IPv4/IPv6、Wi-Fi 与蜂窝切换，分别报告首音、单向无声、恢复、真实吞吐和客户端资源消耗 |

**实施范围。** 代码放在本仓库。建议在 `service/call` 增加独立的 `group_voice.go`、`group_store.go`、`livekit.go`、`group_delivery.go`，在 `client/desktop/lib/core` 增加群控制器和媒体适配。契约改动进入 `pb/call`、`pb/group`、`pb/user`、`pb/message` 并用现有生成器同步各端。集成测试在隔离 PostgreSQL、Valkey 和 SFU 上跑，补 `go -C service/call test ./...`、受影响的 group/user/message 模块、`go -C client test ./core`、Flutter 分析和测试。实际构建 Android、Windows，保留不含插件的上一版安装包用于回退。

**50 人放量条件。** 目标 Linux 主机与压测端分机，固定同一版本，分别测试 2、8、16、32、50 人发包。满房至少持续 30 分钟，再加 50 人集中加入、频繁开关麦、10 人同时换网和多房并行。采集发送与接收序号、包间延迟、每核利用率、UDP 丢包、网卡和手机统计。仅看到入房成功或每条轨道都收到过包不足以放量。首轮建议在可控良好网络下逐方向验证持续收包率达到 99% 且延迟不持续累积，再叠加弱网测语音质量。

**建议观测。** 分开统计点击加入到 ACTIVE、存在说话人时到首个解码音频样本、撤权延迟、30 秒内重连率、媒体房与席位差异、补交摘要积压。首轮目标为正常网络下加入至 ACTIVE 的 P95 小于 3 秒，已建立通话中 1/3/10 秒断网后 30 秒内恢复比例至少 95%。样本按设备、接入类型和中断时长分层，报告分母。指标不带用户、群、房间或设备标识。这些都是建议验收线，尚无现场数据。

**回退。** 按群关闭新建和提醒，允许在途通话结束，保留校验、撤权、清场与摘要任务。出现权限问题立即关闭受影响的媒体房。确认无活动房、无群 busy、无未交付记录后再回退服务。插件加载本身造成私聊音频回归时，服务端关开关不够，需要回退原生客户端包。私聊的 TURN 配置与已有双人信令全程保持独立。
