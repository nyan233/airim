# IM 客户端核心库设计

Go 核心库负责网关请求、连接、事件、消息同步和设备密钥协议。运行时只在内存中维护协议状态，设备数据由各客户端自行管理。Go TUI 直接导入核心库。Flutter 原生端通过 C 接口交换 PB 字节，[IM Web](../client/web/src/core/core.ts) 用 TypeScript 实现同一套消息、通知和会话 PB 契约。其他宿主可以单独构建 Go WASM 绑定。

Android / iOS 与桌面共用 `client/desktop/` 的 Flutter 项目。Android 打包 arm64-v8a / x86_64 的 `libairim.so`；iOS 将 Go 静态库链接到应用，从进程解析相同的 C ABI。移动端用 `runtime/SetRealtimeMode` 区分前台、后台驻留和挂起，回到前台自动恢复连接和同步。平台构建、系统选择器和设备连接方式见 [移动客户端说明](../client/mobile/README.md)。

按[系统通知设计](SYSTEM_NOTIFICATIONS.md)，客户端独立处理 MQTT 事件的本机通知。Android 默认在后台复用连接，驻留由用户通过系统设置控制。只有聊天新消息和新收到的好友申请允许离线兜底，分别由 Message 和 Contact 确认设备离线后写入推送主题，`syspush` 消费并发送 FCM。朋友圈只用 MQTT 提示和上线补拉。实时消息持久化后，核心发出 `REALTIME_NOTICE`。普通恢复同步只校正未读与已展示的通知。

聊天通知的[标题和摘要](SYSTEM_NOTIFICATIONS.md#11-聊天通知的标题和摘要)按会话组织。私聊显示对方名称和消息摘要，群聊显示群名，摘要前加发送者名称。文本直接展示，图片和视频使用 `[图片]`、`[视频]`，文件有名称时展示 `[文件] 会议纪要.pdf`，否则展示 `[文件]`。

## 协议边界

| 功能 | 客户端与服务端的分工 |
| --- | --- |
| 身份与设备 | 核心库生成设备实例标识。宿主可在重启时传回该标识，沿用原设备身份。账号切换时，消息、游标和待发送记录归属于各自的账号。 |
| 头像 | 宿主负责图片选择、静态图片裁切及 PNG 编码，GIF 保留完整原文件；核心库校验格式并申请上传通道，在本地加密并直传 storage，按文件 ID 更新资料。公开资料只使用缩略图 URL。 |
| 消息 | 私聊由对端用户 ID 定位，群聊由群 ID 定位。各端共用 `MessageContent` 的正文分支。历史、补拉、撤回、已读状态及附件授权沿用现有业务 PB。 |
| 联系人和群 | 核心库提供申请、回应和联系人维护，以及群资料、成员、权限和列表等公开协议。服务端判断是否有权发起操作。 |
| 设备密钥 | 客户端生成身份和协商密钥，发布签名公钥包，验证对端签名、指纹和版本，再执行协商。核验对方身份时，应用应通过可信渠道确认指纹。私钥与协商结果保存在设备侧。 |
| 公共事件 | 宿主消费 PB 事件，通过会话标识和消息 ID 更新界面。实时通知携带业务提示，消息正文和读状态从所属服务读取。 |

界面与核心库之间的请求、结果和回调事件使用 Protobuf。网关保持现有 HTTP 接口及其 JSON 字段格式，核心库负责转换。服务错误保留源服务、PB 枚举数值和说明，同一个数值在不同服务中可以有不同含义。

外部宿主以 `InvokeRequest` 提交方法和对应的 PB 请求，从 `InvokeResponse` 读取 PB 结果或错误。消息类型复用服务端的 `MessageContent`。`RuntimeEvent` 可以携带 MQTT 原始通知、消息记录和错误。事件队列有容量限制，界面恢复前台或消费落后时，用 `runtime/Sync` 补拉，按宿主模式读取 `runtime/Header` 或 `runtime/Snapshot`。[调用契约](../pb/client/protocol.proto) · [事件与状态](../pb/client/runtime.proto)

## 通话信令

[一对一语音与视频通话](../service/call/README.md) 通过 `call/*` 网关接口上行，设备原有的 MQTT 订阅接收下行。Go 宿主从 `Runtime.CallEvents()` 读取独立的通话事件，原生和浏览器绑定通过 `NextEvent` 优先返回这些事件。通话事件不进入持久化状态。出现 `call.resync` 或重连时调用 `call/Sync` 补齐信令。宿主负责 WebRTC 媒体和本机采集权限，Go 核心不处理音视频帧。

[群语音](GROUP_VOICE.md)复用网关登录身份，移动端与 Web 会话各自持有媒体连接。桌面端由 Go 主进程管理席位，通话子进程完成 READY 后才接收本场 LiveKit 凭据。聊天窗口仅接收通话摘要。

## 宿主存储

[轻量托盘进程设计](CLIENT_TRAY_HOST.md)将 Windows、macOS 和 Linux 的首版桌面架构划分为三种角色，通过 UDS + Protobuf 通信。常驻 Go 宿主负责同步、设备库、媒体缓存、文件存储、通知和通话控制。聊天 UI 向 Core 请求[只读文件引用](CLIENT_IMAGE_CACHE.md#92-批量解析与文件引用)，并发读取、解码和显示图片。[独立通话进程](CLIENT_TRAY_HOST.md#22-独立通话进程)按需持有 WebRTC 和采集权限。桌面构建的 [Go 设备库](../client/internal/desktop/store.go) 与 [Flutter 适配器](../client/desktop/lib/core/desktop_core.dart) 使用[本地协议](../pb/client/desktop_ipc.proto)。移动端及单进程回退使用下述 Dart 存储和 FFI。

Flutter 原生端默认请求[消息分页模式](CLIENT_MESSAGE_STORAGE.md)。[Go 核心](../client/core/paged.go)通过 `RuntimeOptions.Paged` 按批提交变更，等待宿主落盘和回传进度。它与 `OnState` 互斥。Go 持有会话进度和待发标识，`runtime/Header` 返回不带历史正文和分块的状态。聊天页从 [SQLite](../client/desktop/lib/storage/message_store.dart) 读窗口。旧宿主仍可使用下面的完整快照接口。

[Go 接口](../client/core/store.go) 支持 `core.NewRuntime(gateway, nil)` 直接运行。需要跨进程恢复时，由宿主提供 `RuntimeOptions`。核心库不读写本地文件、不打开数据库，也不要求宿主实现特定存储接口。

- `Initial` 是可选的 `RuntimeState`，包含设备标识、会话、消息、游标和待确认请求。核心复制输入并检查网关地址。宿主应按网关和设备隔离状态，并保护会话凭据。设备私钥由宿主另行管理。
- `OnState` 按顺序收到独立的 `StateChange` 副本，包含完整的协议状态及本次变更的 `RuntimeEvent`。首次分配设备标识时也可能触发。宿主可自行存储 PB、拆表或只提取需要的字段。回调期间请勿重新调用同一运行时的操作。
- `StoreState` 供单独管理密文信封的宿主使用，优先于 `OnState`。宿主确认已接管时返回 `true, nil`。核心保留私密标记、协议和资源引用，释放已确认消息的信封，保留待重试请求。失败返回错误，不推进游标。
- 宿主接受后，核心才发布新状态并确认对应的同步页。需要可靠恢复的客户端应在写入成功后再接受。写入失败可返回错误，避免推进同步游标。`Events()` 面向界面刷新，队列满时会丢弃旧事件，持久化应使用 `OnState`。

| 客户端 | 本地策略 |
| --- | --- |
| [Flutter 移动端与桌面 FFI 回退](../client/desktop/lib/storage/device_database.dart) | 独立 Dart isolate 串行写入 SQLite，升级旧快照或 PB 时保留来源、进度、待发和失败记录。[私密正文和附件密钥](E2EE_OFFLINE.md#本机明文历史)按设备隔离。 |
| [桌面 Go 宿主](../client/internal/desktop/store.go) | 与 Dart 迁移器串行交接同一份 SQLite v2 设备库，按增量提交，提供分页与私密历史查询。 |
| [Go TUI](../client/internal/statefile/file.go) | 使用独立的私有 PB 文件，`-state ""` 可关闭持久化。 |
| [IM Web](../client/web/src/core/vault.ts) | Web Crypto 加密会话和待发队列，存入 IndexedDB。 |
| [独立 WASM 绑定](../client/cmd/airim-wasm/main.go) | 默认内存。可提供 `localStorage` 键，或交给 JavaScript 回调写入 IndexedDB 等存储。 |
| 其他宿主 | 可只处理请求和事件，也可用宿主已有的存储系统恢复会话。 |

具体接入方式见 [Go、C ABI 与 WASM 示例](../client/README.md#go-库)。

## 设备密钥

设备密钥能力分为两条独立路径。`local/Exchange` 验证对端 Ed25519 签名及指定的身份指纹，再用 X25519 和 HKDF-SHA256 派生设备对的 32 字节密钥；该结果不自动建立消息会话，也未接入当前桌面消息加密。桌面文字和结构化私密正文使用 `local/SealText` / `local/OpenText`，按接收设备公钥独立封装并签名，无需提前执行 Exchange。媒体每个文件另用随机 AES 密钥加密，文件密钥位于上述加密正文内。协议、密钥职责及安全限制见 [客户端 E2EE](CLIENT_E2EE.md)。TUI 默认发送普通文本。

## 注册邀请码

新账号注册必须提交管理员生成的 16 位十六进制邀请码。Go `Runtime.Register` 接受 `invitationCode` 参数；原生/WASM 的 `runtime/Register` 使用 `RuntimeCredentials.invitation_code`，直接调用 `user/Register` 使用 `RegisterRequest.invitation_code`。核心补入设备实例标识时保留邀请码。Flutter 注册页支持粘贴、去除首尾空白和统一小写，登录不需要邀请码；邀请码不写入本地会话状态。

客户端按 `source=user` 和 PB 错误码展示无效（10006）、已使用（10007）或已禁用（10008）的提示，并保留表单供修改。服务器以同一事务提交账号和邀请码核销，失败不消耗邀请码；若提交后会话或 MQTT 设备签发失败，应使用刚创建的账号登录。管理操作与存储事务见 [用户服务](../service/user/README.md) 和 [管理服务](../service/admin/README.md)。

## 发送和恢复

### 本地回显和附件传输

点发送后，[Flutter 发件箱](../client/desktop/lib/core/outbox.dart)和 [Web 会话](../client/web/src/core/session.ts)立即接管本次草稿，将本机消息插入列表。临时行按当前账号、会话和本人的 `client_msg_id` 匹配，确认后保留行身份并绑定正式 `msg_id`。临时行不计入已读、未读和同步进度。发送中的文件、封面和文字都绑定原来的会话，切换聊天不会改变收件人。

每端可同时处理三个聊天附件。附件上传和消息提交使用独立的执行位置。同一次点击提交的附件与独立文字先一起展示，服务端按实际提交顺序编号。比如先发视频、再补一句话，文字可以先到，最终双方按会话内的 `msg_id` 排列。确认顺序不同或同步先收到消息时，按标识合并，已撤回内容不会恢复。

原生端的 [FFI 工作线程](../client/desktop/lib/core/native_core.dart)分别调度上传、消息和本地控制。Go 以单个上传任务为单位串行处理帧，预上传、对象 PUT 和上传完成请求不会占住聊天状态写入锁。`runtime/ControlUpload` 仅在本机使用，按当前登录和上传请求 ID 查询传输字节、取消上传。Web 按对象存储确认的分片推进圆环，未取得首片回执时显示旋转短弧。圆环不显示数字，读屏仍提供可测的进度。开始提交消息后收起取消上传操作。

完整的发送请求交给核心前，附件任务只在当前客户端内存中。应用退出或网页刷新后，未完成上传的文件可能需要重选。重试使用原来的上传申请和已确认分片，已有可用资源时只重试消息。普通图片可复用本机经过校验的副本，私密图片不写入普通缓存。

### 待确认队列与同步

1. `runtime/Send` 在首次请求前将目标、正文和 `client_msg_id` 加入待确认队列。网络超时导致结果未知时，后续同步复用同一标识。宿主可从状态变更中保存队列，供重启恢复。
2. 设备连接 MQTT 并订阅会话指定的主题，连接恢复后枚举私聊和群聊，从本机游标补拉。核心按会话维护 `msg_id` 严格递增的消息列表。新消息直接追加，补缺和重复记录通过二分查找定位。迟到的正文不能覆盖已撤回的占位。恢复宿主快照时会整理乱序和重复记录，保留原同步游标。
3. 一页消息和对应游标在同一次变更中提交。启用 `OnState` 时等待宿主接受后再向服务端确认。收到撤回或已读提示时，更新已有消息或读状态。
4. 退出登录或切换账号时，结束旧会话的订阅及后台任务。终端退出可以保留设备状态，供同一用户再次启动。

`message.new` 在私聊的 `NotificationHint.updates[].entries` 或群聊的 `NotificationHint.entries` 中附带消息。Go 和 Web 将推送与发送响应都按会话和消息 ID 合并，游标只向前跨过已收到的连续消息。连续收齐时无需调用消息拉取接口，进度在下次同步时确认。通知中的 `last_msg_id` 或 `msg_id` 仅用于发现缺口，不能单独推进游标。

旧格式提示、内容缺失、超出推送大小限制或消息跳号时，按本地游标补拉。Go 的[私聊批量同步](../client/core/batch_sync.go)每次最多处理 50 个会话，保存整批后再用 `confirm_after` 确认。群聊、旧版单会话提示和 Web 走 `Sync`。Web 将短时间内同一会话的消息和撤回合并处理。先收到撤回时，同批迟到的正文不会展示。

### 增量检查和离线撤回

重连和周期同步时，客户端从会话列表分别判断新消息和撤回是否需要补拉。消息已经追平的会话如有待确认进度，只调用 `ConfirmSync` 确认该进度。Go 核心额外跟踪未结束的流式消息，收到结束块或撤回后停止轮询该流。

### 原生分页客户端的已读同步

- [实时处理](../client/core/realtime.go)收到 `message.read` 或 `message.peer_read` 时，用通知中的私聊或群标识只查询该会话的 `GetReadState`。群聊只维护本人读状态。两种通知都不携带权威读区间。返回值与本地相同时跳过写入，服务端不再返回对方回执时清除本地旧值。
- 本机调用 `MarkRead` 后直接提交回包内的 `own` 和 `peer`，包括非连续区间。桌面和手机复用同一逻辑。同一私聊并发标读合并，保留可见性和私密消息解密检查。切换会话回执权限或屏蔽关系时定向核对，改变账号级回执默认值时令下次全量校准立即到期。
- 首次同步、新私聊、MQTT 恢复订阅、订阅绑定重试成功和队列溢出都会校准已读。其余时间两端共享 [Go 的 10 分钟兜底间隔](../client/core/sync.go)，同一运行时内 Flutter 前台 30 秒同步与 Go 每分钟补拉不再各自轮询所有私聊。若校准失败，下一轮可重试。群聊仍复用列表里的本人读状态。断网、对方变更回执权限但未推送提示时，显示可能延迟到下一次成功校准。
- [增量刷新](../client/desktop/lib/core/chat_pages.dart)通过 `runtime/Metadata` 获取账号等信息，按提交版本向 SQLite 请求变更的会话头和摘要。首次启动、账号切换或超出变更日志覆盖范围时重建。原生能力协商和旧宿主回退见[客户端接口说明](../client/README.md)。Web 和 TUI 保留原路径。

每个会话单独保存 `revocation_seq`。设备先按撤回序号更新已有缓存，再拉新消息。Go 核心将每页撤回占位、内容块清理和进度一起提交给宿主。页内缺号或保存失败时，下次从最后保存的位置重试。Web 只在当前页面维护历史和游标，刷新后从消息页重建，已撤回消息只会返回占位。

老快照首次连接支持增量撤回的服务时，先按消息 ID 分批核对已有缓存。中途超时后从 `revocation_check_next_id` 指向的批次继续。核对结束后，从第一批开始前记录的撤回序号补拉，覆盖核对期间新发生的撤回。接口和升级顺序见[消息和同步](../service/message/README.md#消息和同步)。

### 权限拒发与手动重试

- 服务端明确拒发时，[Go 核心](../client/core/failed.go)将请求移出待确认队列，通过 `SEND_FAILED` 通知宿主。`event.send` 包含原始目标、`client_msg_id`、类型和 PB 消息体，不含会话令牌。`event.error` 保留来源、错误码和说明。失败历史由宿主决定是否保留。
- Flutter 对 `source=message` 且为 `MESSAGE_FORBIDDEN` 的拒发记录本地时间、原请求和失败原因，以网关、账号、私聊或群聊目标和 `client_msg_id` 唯一定位。仅在 `user/GetConversationPreferences` 确认自己已拉黑对方时显示黑名单提示。私密消息保存原密文和设备信封，重试时接收设备保持不变。
- Flutter 收到拒发错误后，确认本地数据库已有该记录才清空对应草稿。气泡旁提供「重试」，下方显示失败原因，聊天页顶部不再重复提示。失败消息没有服务端 `msg_id`，不参与同步游标、未读、已读和撤回。
- 恢复网络、重启应用或解除拉黑都不会自动重发。手动重试调用 `runtime/SendOnce`，复用原 `client_msg_id` 和请求内容。该请求即使超时也不会进入自动重试队列。再次失败只更新原因，成功回包或同步收到同一账号和会话下的本人消息后，服务端消息替换本地失败记录。

桌面端将窗口焦点和实时连接分开管理。窗口失焦或最小化时保持 MQTT 订阅，继续更新未读数，暂停已读上报并隐藏朋友圈内容。恢复焦点时补拉数据并重新校验朋友圈可见性。切换 `FOREGROUND` 和 `BACKGROUND` 保留连接，进入 `SUSPENDED` 才暂停。旧的 `runtime/SetActive` 映射到前台和挂起两种状态。

手机使用独立会话路由，返回列表后保留本次会话的草稿、私密模式和失败请求标识。只有聊天路由完成入场、位于最上层且应用在前台时才上报可见消息的已读；列表页、后台和覆盖聊天页的弹层不触发此上报。更换账号或服务器时销毁旧路由和内存草稿，避免旧选择器或界面继续操作新会话。

## 添加联系人与用户资料

[Flutter](../client/desktop/README.md#添加朋友与个人名片) 和 [TUI](../client/README.md#联系人操作) 共用 [Go 核心](../client/core/contacts.go)。运行时快照中的 `contacts`、`applications`、`greetings` 分开维护。用 `RefreshContacts` 主动同步，打开私聊时调用 `OpenPrivateChat` 收起问候。

[用户服务设计](../service/user/README.md#添加联系人与用户资料) 统一扫码、按名字搜索和好友名片的资料预览。客户端先展示对方的公开资料及关系状态，用户确认后才发起申请。

- Go 核心负责联系人二维码的 PB 编解码、扫码校验、按名字搜索、资料预览与申请提交。扩展 [公开路由](../client/core/protocol.go) 和 PB 绑定。扫码、搜索和名片都用目标用户的 `contact_id` 调用 `contact/Apply`，申请人以当前会话为准。
- Flutter 提供相机与图片入口、同名结果列表和资料页面。搜索和建群入口分开，返回时保留搜索内容或聊天位置。`runtime/ContactQR` 返回 `RuntimeContactImage`，`runtime/ScanContactQR` 接收图片并交由 [共用编解码器](../client/internal/contactqr/image.go) 还原 PB 字节。`runtime/ScanContactFrame` 使用相同的图片输入和资料响应，画面未识别出二进制二维码时返回空资料，客户端继续取帧。摄像头画面不上传。旧会话缺少签发方时，核心从自己的个人码补齐，校验通过后才向当前服务器解析目标。
- `runtime/ContactProfile`、`runtime/ApplyContact`、`runtime/OpenPrivateChat` 使用 `RuntimeContactTarget` 绑定当前用户和目标联系人。`runtime/RefreshContacts` 更新通讯录、待处理申请和首页问候。
- [个人名片消息](../service/message/README.md#个人名片消息) 用 `user_avatar`、`user_name` 和 `user_sign` 展示发送时的资料快照。`user_sign` 取被推荐人自定义的个性签名，空值隐藏。点击名片后按 `contact_id` 拉取最新资料，签名展示当前的 `Profile.signature`。名片撤回后移除气泡里的操作入口，已提交的申请不受影响。切换账号或服务器时丢弃旧页面的请求与结果。
- 好友申请按[同一方向 15 天内最多一条活跃申请](../service/contact/README.md#15-天活跃申请规则)处理。网络重试复用 `request_id`，拒绝后或满 15 天可立即用新请求重新申请。按到期时间、`contact.changed` 和恢复前台事件刷新资料页、申请列表及角标，只统计仍有效的入站申请。

### 好友通过后的首页问候

申请方在聊天首页看到对方的头像、名字和「已通过你的好友申请，打个招呼吧」。点击这一行，桌面端在右侧打开私聊，手机端进入聊天页。保留已有草稿，用户点击发送后才发出第一条问候。收到事件时不自动切换当前会话。

- **收到通过事件。** Go 核心通过[实时通知](../client/core/realtime.go)的 `NOTIFICATION` 分支识别 [`contact.accepted`](../service/contact/README.md#申请通过事件) 并刷新通讯录和资料页。确认当前账号是 `requested_by`，对方、申请版本与事件一致，关系为 `STATE_ACCEPTED` 且服务端允许展示问候，再更新首页。账号已切换或关系已失效时丢弃旧结果。
- **复用私聊。** [会话列表](../client/desktop/lib/core/chat_model.dart)按 `peer_id` 合并到唯一的私聊行。按通过时间将问候排入最近会话，保留置顶、隐藏设置和已有聊天记录。提示只用于界面展示，不写入消息历史，不增加聊天未读数，也不产生已读回执。
- **离线和重复投递。** 重连或恢复前台时从 `contact/List` 补齐通过记录，无须手动同步。按 `event_id` 去重，实时通知和补拉共用同一条问候。本机按服务器、当前账号、`peer_id` 和 `application_version` 保存处理状态。打开私聊或已有通过后的真实消息时收起问候，重启或重复收件都不再弹出。
- **拒绝。** 申请方不收到事件，首页不出现提示或新会话。下次打开资料页时刷新关系，已无活跃申请即可重新申请。

## 机器人会话与分块消息

Flutter 的 [SocialSession](../client/desktop/lib/core/social.dart) 使用当前账号的会话调用 `bot/ListMarket`、`bot/PreviewInvitation`、`bot/InstallBot` 等公开方法。按会话查询安装和菜单，安装或调用超时重试沿用原请求 ID。群内 @ 使用 `RichTextNode.mention_user_id`。机器人命令和按钮分别走 `InvokeCommand`、`InvokeCallback`。

主消息和块从同一份 `ConversationState` 读取。Go 核心处理 `MESSAGE_BLOCK_WRITTEN`、补拉、排序和去重。Flutter 按会话和消息 ID 匹配 `blocks`，连续文本原样拼接，其余内容复用 `MessageContent` 的展示组件。`runtime/ReadBlocks` 用于补拉历史页，返回 `message.BlocksResponse`，不推进会话同步游标。停止操作走 `message/CancelStream`，展示以 `type=end` 为准。界面不读取结束原因。

## 朋友圈互动与恢复

[Timeline 互动提醒](TIMELINE.md#事件与多端恢复) 有独立的通知游标、未读数和账号已读位置。`Runtime.RefreshTimeline` 同步收件箱、账号设置和动态首页，读取本身不会标已读。只在内存中保存动态首页，持久化通知引用、去重记录、同步位置和设置。启动或重连、恢复前台、收到关系变化提示时重新校验。过期、校验失败、切换账号或会话后不显示旧首页。调用者可订阅 `TIMELINE_CHANGED`，重新读取 `Snapshot().Timeline`，空值表示暂无已校验的结果。

## 验收场景

- 两个终端使用各自的设备状态注册账号、成为联系人、互发文字并读取历史。关闭其中一个终端，再发送一条，重新打开后补齐离线消息，每条消息在会话中只有一份。
- 创建群并邀请成员，验证群消息和私聊按各自会话保存。对端设备发布密钥后，验证双方从可信公钥包协商出相同结果，篡改签名必须失败。
- Windows、macOS 和 Linux 分别构建和测试客户端。原生宿主和浏览器使用相同的业务 PB，验证请求、事件和关闭句柄的行为。服务端继续在 Linux Docker 环境验证。

## 媒体本地接口

Flutter 通过[客户端图片缓存](CLIENT_IMAGE_CACHE.md)在通讯录、私聊、群消息和成员列表之间复用个人头像。个人公开头像按账号和设备保存，连续 15 天未使用后过期。群自身头像和聊天附件保留各自的访问规则。

`runtime/UploadAvatar` 接受 `UploadAvatarRequest.data`（有效 PNG 或 GIF，最多 5 MiB、每边最多 1024 像素），返回 `user.ProfileResponse`。GIF 另外限制最多 500 帧、画布宽×高×帧数不超过 32×1024×1024 像素；核心在完整解码校验前扫描 GIF 块结构限制解码内存，随后验证所有帧，按真实格式申请 `image/png` 或 `image/gif` 通道。核心通过 `user/ApplyAvatarUpload` 获取 `media` 预留的头像 ID、写入凭证和加密参数，在本地加密后向 `storage` 发起 PUT。成功后调用 `user/SetAvatar` 提交 `avatar_file_id`，更新 `RuntimeState.session.profile` 并发出状态事件。整个过程与账号操作互斥，文件请求不携带会话令牌，不跟随重定向。Flutter 将 JPG/PNG/WebP 居中裁切为 512×512 PNG，GIF 保留全部原始帧。资料中的 `avatar_url` 指向公开的静态 JPEG 缩略图。带 `avatar_user_id` 和 `resource_id` 访问 `media/Get` 可取得当前头像原件的下载及解密参数。

`local/PreviewLink` 接受网页 URL，返回标题、描述和内嵌 PNG 图标；公网地址校验、DNS 固定连接、重定向限制和内容限额均在 Go 核心执行。`local/GenerateMediaKey` 产生文件密钥，`local/TransformMediaChunk` 执行带文件上下文和分片序号认证的 AES-256-GCM。Flutter 和 TUI 通过 `Runtime.Invoke` 调用 `media/PreUpload`，[IM Web](../client/web/src/core/transfer.ts) 直接请求相同的媒体授权，用 Web Crypto 实现相同的分帧格式。Go 核心保管预上传返回的凭证和普通附件的 AES 参数，向宿主返回文件 ID、上传 ID、截止时间与续传帧号。宿主按 `next_chunk` 继续调用 `media/UploadChunk`。核心组合加密帧，按分片签名 URL 上传并保存 ETag，在 `media/CompleteUpload` 一次交还回执。

下载时先按消息、动态或头像上下文调用 `media/Get`。`media/DownloadChunk` 是宿主到 Go 核心的本地调用。核心用短时预签名 URL 发送 Range 请求，过期后带原上下文重新申请并校验文件身份，保留分片进度和摘要。默认对象域为 `https://objects.<IM 域名后缀>`，使用私有 IPv4 的默认 HTTPS 入口时，对象地址为同一 IP 的 HTTPS 9443 端口。自定义域使用 `RuntimeOptions.ObjectOrigin`。Web 从站点配置读取对象域。详见[文件传输](STORAGE.md)。

本地密码接口的私钥、文件密钥和解密结果只在宿主与 Go 核心之间传递，不应把包含这些字段的请求转发为网关 HTTP 请求或记录到日志。`key/Publish` 只发布公钥材料；`media/PreUpload` 的私密模式只声明密文长度、通用 MIME 和空文件名。接收端的下载授权与本地解密是两个独立检查：有资源 ID 不代表有下载权限，有下载权限也不代表持有文件密钥。
