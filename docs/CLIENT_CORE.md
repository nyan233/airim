# IM 客户端核心库设计

Go 核心库管理一个设备的会话，负责网关请求、实时通知、消息收发、离线恢复和设备密钥协商。Go TUI 直接导入核心库。Flutter 的 Windows、macOS、Linux 和移动端通过 C 接口交换 PB 字节，浏览器通过 WASM 使用同一套 PB 契约。

Android / iOS 与桌面共用 `client/desktop/` 的 Flutter 项目。Android 打包 arm64-v8a / x86_64 的 `libairim.so`；iOS 将 Go 静态库链接到应用，从进程解析相同的 C ABI，头像 JSON 使用无需 JIT 的实现。移动端以生命周期事件调用 `runtime/SetActive`，回到前台自动恢复连接和同步；尚未接入 APNs / FCM 后台推送。平台构建、系统选择器和设备连接方式见 [移动客户端说明](../client/mobile/README.md)。

## 协议边界

| 功能 | 客户端与服务端的分工 |
| --- | --- |
| 身份与设备 | 核心库保存稳定的设备实例标识，在注册、登录和恢复会话时使用。账号切换时，消息、游标和待发送记录归属于各自的账号。 |
| 头像 | 宿主负责图片选择、静态图片裁切及 PNG 编码，GIF 保留完整原文件；核心库校验格式、申请上传通道、直传 storage、保存头像 URL 并更新本地资料。头像属于公开用户资料。 |
| 消息 | 私聊由对端用户 ID 定位，群聊由群 ID 定位。各端共用 `MessageContent` 的正文分支。历史、补拉、撤回、已读状态及附件授权沿用现有业务 PB。 |
| 联系人和群 | 核心库提供申请、回应和联系人维护，以及群资料、成员、权限和列表等公开协议。服务端判断是否有权发起操作。 |
| 设备密钥 | 客户端生成身份和协商密钥，发布签名公钥包，验证对端签名、指纹和版本，再执行协商。核验对方身份时，应用应通过可信渠道确认指纹。私钥与协商结果保存在设备侧。 |
| 公共事件 | 宿主消费 PB 事件，通过会话标识和消息 ID 更新界面。实时通知携带业务提示，消息正文和读状态从所属服务读取。 |

界面与核心库之间的请求、结果和回调事件使用 Protobuf。网关保持现有 HTTP 接口及其 JSON 字段格式，核心库负责转换。服务错误保留源服务、PB 枚举数值和说明，同一个数值在不同服务中可以有不同含义。

外部宿主以 `InvokeRequest` 提交方法和对应的 PB 请求，从 `InvokeResponse` 读取 PB 结果或错误。消息类型复用服务端的 `MessageContent`。`RuntimeEvent` 可以携带 MQTT 原始通知、消息记录和错误。事件队列有容量限制，界面恢复前台或消费落后时，可用 `runtime/Sync` 和 `runtime/Snapshot` 重建当前会话视图。[调用契约](../pb/client/protocol.proto) · [事件与状态](../pb/client/runtime.proto)

核心库使用本地 PB 快照保存会话、已确认消息和等待确认的发送请求。原生客户端把明确拒发的消息单独保存在设备状态文件旁的 SQLite 数据库。状态绑定网关地址，一个运行中的设备实例独占一份状态文件或浏览器存储键。快照会随本地消息量增长，浏览器写入配额耗尽时，保存返回错误，核心库保留原游标。原生宿主应将文件放在应用私有目录，设备私钥和已核验指纹由宿主保存。

设备密钥能力分为两条独立路径。`local/Exchange` 验证对端 Ed25519 签名及指定的身份指纹，再用 X25519 和 HKDF-SHA256 派生设备对的 32 字节密钥；该结果不自动建立消息会话，也未接入当前桌面消息加密。桌面文字和结构化私密正文使用 `local/SealText` / `local/OpenText`，按接收设备公钥独立封装并签名，无需提前执行 Exchange。媒体每个文件另用随机 AES 密钥加密，文件密钥位于上述加密正文内。协议、密钥职责及安全限制见 [客户端 E2EE](CLIENT_E2EE.md)。TUI 默认发送普通文本。

## 注册邀请码

新账号注册必须提交管理员生成的 16 位十六进制邀请码。Go `Runtime.Register` 接受 `invitationCode` 参数；原生/WASM 的 `runtime/Register` 使用 `RuntimeCredentials.invitation_code`，直接调用 `user/Register` 使用 `RegisterRequest.invitation_code`。核心补入设备实例标识时保留邀请码。Flutter 注册页支持粘贴、去除首尾空白和统一小写，登录不需要邀请码；邀请码不写入本地会话状态。

客户端按 `source=user` 和 PB 错误码展示无效（10006）、已使用（10007）或已禁用（10008）的提示，并保留表单供修改。服务器以同一事务提交账号和邀请码核销，失败不消耗邀请码；若提交后会话或 MQTT 设备签发失败，应使用刚创建的账号登录。管理操作与存储事务见 [用户服务](../service/user/README.md) 和 [管理服务](../service/admin/README.md)。

## 发送和恢复

1. 首次发送前保存目标、正文和 `client_msg_id`。网络超时导致结果未知时，以同一个标识重试。调用方可据此把待发送记录关联到服务端返回的消息。
2. 设备连接 MQTT 并订阅会话指定的主题，连接恢复后枚举私聊和群聊，从本机游标补拉。按会话和 `msg_id` 合并记录，避免在线通知和离线补拉同时抵达时重复展示。
3. 一页消息和对应游标成功保存在设备后，向服务端确认。应用重启时从已保存状态恢复。收到撤回或已读提示时，更新已有消息或读状态。
4. 退出登录或切换账号时，结束旧会话的订阅及后台任务。终端退出可以保留设备状态，供同一用户再次启动。

### 权限拒发与手动重试

- `message/Send` 返回 `source=message`、`MESSAGE_FORBIDDEN` 时，[Go 核心](../client/core/failed.go)将原请求从自动重试队列转为 `RuntimeState.failed_sends`。私聊仅在 `user/GetConversationPreferences` 确认自己已拉黑对方时给出黑名单提示。好友关系变化、群聊发言受限等情况分别给出权限提示。
- 原生文件存储使用 [SQLite](../client/core/failed_sqlite.go) 的 `<设备状态路径>.sqlite` 文件。`failed_messages` 按网关、当前用户、私聊或群聊目标和 `client_msg_id` 唯一定位，保留本地时间、消息类型、原 PB 消息体、错误来源、错误码和说明。私密消息仅保存原密文及设备信封，重试保留相同的接收设备。内存、浏览器及未启用 CGO 的宿主使用原快照存储。
- Flutter 收到拒发错误后，确认快照已有该记录才清空对应草稿。气泡旁提供「重试」，下方显示失败原因，聊天页顶部不再重复提示。失败消息没有服务端 `msg_id`，不参与同步游标、未读、已读和撤回。
- 恢复网络、重启应用或解除拉黑都不会自动重发。手动重试复用原 `client_msg_id` 和请求内容。再次失败只更新原因，成功回包或同步收到同一账号和会话下的本人消息后，服务端消息替换本地失败记录。

桌面端将窗口焦点和实时连接分开管理。窗口失焦或最小化时保持 MQTT 订阅，继续更新未读数，暂停已读上报并隐藏朋友圈内容。恢复焦点时补拉数据并重新校验朋友圈可见性。`runtime/SetActive` 用于移动端挂起和恢复，不随桌面窗口焦点切换。

手机使用独立会话路由，返回列表后保留本次会话的草稿、私密模式和失败请求标识。只有聊天路由完成入场、位于最上层且应用在前台时才上报可见消息的已读；列表页、后台和覆盖聊天页的弹层不触发此上报。更换账号或服务器时销毁旧路由和内存草稿，避免旧选择器或界面继续操作新会话。

## 添加联系人与用户资料

[Flutter](../client/desktop/README.md#添加朋友与个人名片) 和 [TUI](../client/README.md#联系人操作) 共用 [Go 核心](../client/core/contacts.go)。运行时快照中的 `contacts`、`applications`、`greetings` 分开维护。用 `RefreshContacts` 主动同步，打开私聊时调用 `OpenPrivateChat` 收起问候。

[用户服务设计](../service/user/README.md#添加联系人与用户资料) 统一扫码、按名字搜索和好友名片的资料预览。客户端先展示对方的公开资料及关系状态，用户确认后才发起申请。

- Go 核心负责联系人二维码的 PB 编解码、扫码校验、按名字搜索、资料预览与申请提交。扩展 [公开路由](../client/core/protocol.go) 和 PB 绑定。扫码、搜索和名片都用目标用户的 `contact_id` 调用 `contact/Apply`，申请人以当前会话为准。
- Flutter 提供相机与图片入口、同名结果列表和资料页面。搜索和建群入口分开，返回时保留搜索内容或聊天位置。`runtime/ContactQR` 返回 `RuntimeContactImage`，`runtime/ScanContactQR` 接收图片并交由 [共用编解码器](../client/internal/contactqr/image.go) 还原 PB 字节。旧会话缺少签发方时，核心从自己的个人码补齐，校验通过后才向当前服务器解析目标。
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

`runtime/UploadAvatar` 接受 `UploadAvatarRequest.data`（有效 PNG 或 GIF，最多 5 MiB、每边最多 1024 像素），返回 `user.ProfileResponse`。GIF 另外限制最多 500 帧、画布宽×高×帧数不超过 32×1024×1024 像素；核心在完整解码校验前扫描 GIF 块结构限制解码内存，随后验证所有帧，按真实格式申请 `image/png` 或 `image/gif` 通道。核心使用当前会话依次执行 `user/ApplyAvatarUpload`、向临时地址 POST 图片、`user/SetAvatar`，成功后持久化 `RuntimeState.session.profile` 并发出状态事件。整个过程与账号操作互斥，storage 请求不携带会话令牌、不跟随重定向；上传失败不调用 `SetAvatar`。Flutter 将 JPG/PNG/WebP 居中裁切为 512×512 PNG；GIF 原字节上传，完整保留帧、时长、循环、透明及帧处置设置，在预览和头像位置播放动画并居中显示。预览后单独保存，不提交尚未保存的昵称等字段。头像使用现有 storage 公开 URL，不走聊天附件或 E2EE 路径。

`local/PreviewLink` 接受网页 URL，返回标题、描述和内嵌 PNG 图标；公网地址校验、DNS 固定连接、重定向限制和内容限额均在 Go 核心执行。`local/GenerateMediaKey` 产生文件密钥，`local/TransformMediaChunk` 执行带文件上下文和分片序号认证的 AES-256-GCM。媒体传输仍通过核心调用已有 `media/BeginUpload`、`UploadChunk`、`CompleteUpload`、`Get`、`DownloadChunk`，不增加 Flutter 独立网络实现。嵌套的 `DownloadRequest` 需显式提供会话令牌。宿主负责文件选择、进度、播放、缓存和私密临时文件生命周期，协议说明见 [客户端 E2EE](CLIENT_E2EE.md)。

本地密码接口的私钥、文件密钥和解密结果只在宿主与 Go 核心之间传递，不应把包含这些字段的请求转发为网关 HTTP 请求或记录到日志。`key/Publish` 只发布公钥材料；`media/BeginUpload` 的私密模式只声明密文长度、通用 MIME 和空文件名。接收端的下载授权与本地解密是两个独立检查：有资源 ID 不代表有下载权限，有下载权限也不代表持有文件密钥。
