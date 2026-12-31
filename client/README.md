# AirIM 客户端

客户端 Go 模块位于 `client/`。Go 程序、原生 C ABI 和浏览器 WebAssembly 都使用同一个 Go 运行时处理设备会话、待发送队列、消息补拉和实时事件。

[网页客户端](web/README.md) 使用 Vue 3 和 TypeScript，由 [core.ts](web/src/core/core.ts) 实现浏览器通信，复用相同的 PB 契约。支持登录状态恢复、通讯录，以及私聊与群聊的文字、图片和文件收发。独立的演示模式可构建为单个离线 HTML 文件。

## 聊天媒体缓存

桌面端和网页版从「设置 → 媒体缓存」进入，手机端从「我 → 媒体缓存」进入。可以查看图片原图、缩略图、语音与音频、视频、文件各自的数量和大小，勾选一类或多类，也可全选。再次确认后只清理当前账号在此设备上的对应副本。聊天记录、其他账号、已另存到相册或下载目录的文件和 TUI 导出文件都会保留。

AirIM 不按缓存总量自动淘汰附件。实际容量取决于设备剩余空间或浏览器存储配额。重新进入聊天后，图片和缩略图可能按原有加载规则再次缓存。**远端文件失效后，清掉本地副本可能无法再下载。** 需要长期保留的附件请提前另存。

Flutter 桌面端和手机端会单独列出「个人头像」。通讯录、私聊、群成员和朋友圈作者复用同一份公开头像预览。头像磁盘缓存不限总容量，连续 15 天未使用后过期。换账号时各自保留，主动退出登录时清理当前账号的头像缓存。清理头像不会删除聊天附件。详见[图片缓存架构](../docs/CLIENT_IMAGE_CACHE.md)。

- Flutter 把普通聊天附件和公开缩略图存放在应用支持目录的 `media-cache/` 下，按网关、账号和设备隔离。旧版文件没有附带原始文件名和摘要，首次复用时用资源 ID 和扩展名代替原名，按现有内容建立本地摘要。端到端加密附件的临时解密内容不进入持久缓存。
- [网页端](web/README.md#图片和文件)使用当前登录的 IndexedDB 空间。退出、切换登录或登录失效时会清除该登录的缓存。只有密文的旧版附件需成功联网授权一次才能升级。
- 对于已加载且未撤回的消息，普通附件优先使用本地副本。打开原件时校验大小和摘要，命中后不请求 `media/Get` 或对象存储。只有缩略图时可以继续查看预览，查看原图仍需下载。客户端收到撤回后停止展示并拒绝从该消息打开附件。离线期间尚未同步的撤回会在同步后生效。
- 服务端签发的下载地址有效期为 60 秒，下载时可重新申请。这个时限只控制链接有效期，和已上传对象的保留策略、本地副本的寿命相互独立。

## 客户端图标

AirIM 气泡标志的源文件是 [web/src/airim.svg](web/src/airim.svg)。修改后，在装好 Web 开发依赖和 Playwright Chromium 的环境中，从仓库根目录运行 `npm --prefix client/web run icons`。也可以用 `AIRIM_BROWSER_CHANNEL=chrome` 指定本机 Chrome。

[生成脚本](web/scripts/generate-icons.mjs) 会同步管理台 SVG、两个网站的主屏幕图标、Flutter 界面资源和各平台应用图标。将生成结果与源文件一起提交，各客户端仍可独立构建。交互式 TUI 用白色斜体 `a` 表示这个标识，改色时同步更新 [终端标题栏](cmd/airim-tui/screen.go) 的底色。

## 在 TUI 体验机器人

先按[机器人接入指南](../service/bot/README.md)运行演示回调。登录后输入 `/bots` 查看公开机器人。`/bot-add <bot_id> all` 确认授权并打开私聊，`/bot-invite <code>` 可预览未上架的机器人。文本流会原位更新，`/stop <msg_id>` 停止自己发起的生成，`/history` 补拉并查看完整内容。

`/mybots` 查看已安装的机器人，`/bot-use <username>` 选中，`/bot-menu` 列出命令和按钮。群聊里先选择群，再执行 `/bot-use <username> group` 和 `/at <正文>`。已有登录状态时可以直接运行 `go -C client run ./cmd/airim-tui -bot <username>`。

## 在两个终端聊天

分发独立 TUI 时，在仓库根目录运行 `go -C client build -trimpath -ldflags="-s -w" ./cmd/airim-tui`。生成的 `client/airim-tui`（Windows 上为 `client/airim-tui.exe`）省去调试符号和本机构建路径。需要用调试器排查问题时，重新构建并去掉这两个选项。

TUI 通过[按名字搜索、个人码或名片](../service/user/README.md#添加联系人与用户资料)预览资料，确认后提交申请。数字搜索词也只匹配昵称。处理已有申请、选择会话和邀请好友仍可使用列表里的用户 ID。

按照[仓库说明](../README.md)启动服务。从 `client/` 在两个终端分别运行以下命令。

```sh
go run ./cmd/airim-tui -gateway http://127.0.0.1:8080 -state alice.pb
go run ./cmd/airim-tui -gateway http://127.0.0.1:8080 -state bob.pb
```

1. 向管理员领取两个不同的一次性邀请码。Alice 输入 `/register alice_demo password123 ALICE_CODE Alice`，Bob 输入 `/register bob_demo password123 BOB_CODE Bob`，将示例中的邀请码占位符替换为实际的 16 位十六进制邀请码。已有账号使用 `/login ACCOUNT PASSWORD`。登录成功或执行 `/me` 时，客户端会显示当前账号的用户 ID。
2. Alice 输入 `/find Bob`，按结果序号输入 `/profile 1`。确认后输入 `/apply`。Bob 输入 `/requests`，从 Incoming 行取得申请人和版本，例如 `/view 9` 查看资料，`/accept 9 v1` 接受或 `/decline 9 v1` 拒绝。拒绝后 Alice 可再次预览并立即申请。网络中断后再次确认会沿用原请求 ID。
3. 通过后 Alice 可从问候提示输入 `/peer BOB_ID` 打开私聊。双方也可用 `/contacts` 查找联系人，再用 `/peer 对方用户ID` 选择私聊，输入一行文字才会发送。
4. Alice 输入 `/newgroup Demo` 建群，再输入 `/invite BOB_ID`。Bob 输入 `/group GROUP_ID` 选择该群。两边都可以继续输入文字发送。
5. `/history` 查看当前会话的历史，`/sync` 主动补拉，`/quit` 关闭客户端。使用相同状态文件重新启动时，客户端会恢复该设备的会话和本地缓存。使用 `/logout` 退出账号。

### 收发附件与更新头像

在 `/peer` 或 `/group` 选定会话后，使用下面的命令。路径参数可包含空格。

| 命令 | 行为 |
| --- | --- |
| `/send D:\资料\说明.pdf` | 根据内容识别图片、音视频或普通文件，预上传时声明明文长度、文件名、类型与 SHA-256，上传确认后发送文件 ID |
| `/save 42 D:\下载\新文件.pdf` | 按当前会话的第 42 号消息获取授权，下载并校验后写入新文件。目标已存在或消息已撤回时拒绝保存 |
| `/avatar D:\资料\头像.png` | 上传 PNG 或 GIF，最多 5 MiB，每边不超过 1024 像素。公开资料使用 JPEG 缩略图 |

聊天与动态共用 Go 核心的 `media/PreUpload`、AES 加密和分段直传。普通附件上限为 100 MiB。中断后，在同一次运行中保持会话、文件和命令参数不变，再次执行上一条上传命令即可复用请求 ID。成功后再次执行会发送新消息。终端支持普通 IM 附件，端到端加密消息请在选中的接收设备上打开。

### 联系人操作

| 操作 | 终端命令 |
| --- | --- |
| 个人码 | `/qr bob.png` 写入新 PNG 文件，另一端用 `/scan bob.png` 查看资料。`/refreshqr new.png` 使旧码失效。请勿公开分享图片 |
| 推荐名片 | 在私聊中执行 `/share CONTACT_ID`，核对后用 `/confirm` 发送。收件人用 `/card MESSAGE_ID` 打开最新资料，撤回后不可再打开 |
| 昵称、签名 | `/name 新名字`、`/signature 个性签名`，省略签名文本可清空 |
| 私人备注与标签 | `/remark USER_ID 备注`、`/label USER_ID 标签`，省略文本可清空 |
| 关系管理 | `/block USER_ID`、`/unblock USER_ID`、`/remove USER_ID`。移除也能关闭待处理申请 |
| 同名结果 | `/more` 翻页，`/profile 序号` 只选择当前页。搜索与预览均不会发出申请 |

交互终端上方显示账号和会话，中间显示消息，下方输入命令或聊天内容。`Page Up` 和 `Page Down` 滚动消息，`Enter` 提交输入。密码和邀请码在交互输入栏中显示为星号。重定向标准输入或输出时，客户端使用逐行模式。

撤回当前会话中的消息使用 `/revoke MESSAGE_ID`，例如 `/revoke 3`；消息行中的 `#3` 就是该会话内的 ID。私聊和群聊均支持，由服务端检查是否为发送者及是否仍在发送后五分钟内。成功后本地缓存保存撤回占位，交互终端替换已经显示的正文；逐行输出模式会输出撤回占位，已输出到外部终端或文件的文字无法收回。设备重连后会复查缓存消息的撤回状态。

为不同客户端实例选择独立的状态文件。文件内包含会话凭据、消息缓存及待发送消息。使用 `-state ""` 可以在进程内临时保存状态。

### 朋友圈命令

两个账号成为好友后，在第一个终端用 `/tl text 周末见` 发布。第二个终端用 `/tl feed` 读取动态 ID，依次执行 `/tl like POST` 和 `/tl comment POST 好的`。第一个终端用 `/tl inbox` 查看提醒，再执行 `/tl read` 确认本次读到的上界。将下列大写参数替换成实际值。

| 操作 | 命令 |
| --- | --- |
| 查看 | `/tl mine`、`/tl user USER_ID`、`/tl get POST`、`/tl check POST`、`/tl next` |
| 图文与视频 | `/tl upload FILE` 返回资源 ID。用 `/tl images ID1,ID2 配文` 或 `/tl video VIDEO_ID 3000 COVER_ID 配文` 发布。时长单位为毫秒，无封面填 `-` |
| 绑定视频封面 | 先 `/tl cover IMAGE` 上传不超过 5 MiB 的封面，再 `/tl upload-video COVER_ID FILE`。发布时使用同一个封面 ID |
| 下载 | `/tl save POST RESOURCE FILE` 按动态权限获取文件对象，分段下载并校验后写入新文件 |
| 链接 | `/tl link URL 配文` 直接分享。`/tl preview URL 配文` 主动获取预览，失败时沿用原网址 |
| 互动 | `/tl unlike POST`、`/tl likes POST`、`/tl comments POST`、`/tl inbox BEFORE_SEQ` |
| 隐私 | `/tl window` 查询期限和版本，`/tl window 7d VERSION` 修改。可选 `3d`、`7d`、`1m`、`6m`、`all`。用 `/tl allow USER_ID` 查询我给对方的权限与版本，`/tl allow USER_ID no VERSION` 关闭，`yes` 恢复 |
| 撤回与重试 | `/tl revoke POST` 撤回自己的动态。写入结果未知时，当前终端可用 `/tl retry` 沿用原请求标识，或用 `/tl discard` 丢弃待重试请求，后者不会撤销服务端写入 |

## Go 库

导入 `github.com/nyan233/airim/client/core`，请求和响应使用 `github.com/nyan233/airim/client/pb/<服务名>`，例如 `messagepb "github.com/nyan233/airim/client/pb/message"`。公共错误类型由 `github.com/nyan233/airim/client/pb/rpcerror` 提供。生成物已提交，可单独在 `client/` 中执行 `go test ./...` 和构建，无需检出服务端模块。

从旧版升级时，把 `service/<服务名>/client/pb` 和 `infra/service/<服务名>/client/pb` 改为对应的客户端包，把 `infra/rpc/rpcerror` 改为 `client/pb/rpcerror`。消息全名、字段编号和 `Any` 类型 URL 保持兼容。Go 的类型归属发生了变化，同一进程同时导入新旧 PB 包会导致描述符重复注册。

对运行中的服务执行 `go test -tags integration ./core -run '^TestComposeClient'` 时，将网关写入 `AIRIM_TEST_GATEWAY_URL`，并将三个新邀请码以逗号分隔写入 `AIRIM_TEST_INVITATION_CODES`。测试按顺序使用前两个创建 Go 运行时账号，用第三个验证二进制绑定。

```go
gateway, err := core.NewGateway("http://127.0.0.1:8080")
if err != nil {
    return err
}
runtime, err := core.NewRuntime(gateway, nil)
if err != nil {
    return err
}
runtime.Start(ctx)
defer runtime.Close()

if runtime.Snapshot().GetSession() == nil {
    if err := runtime.Login(ctx, account, password); err != nil {
        return err
    }
}
return runtime.Send(ctx, peerID, "你好")
```

以上示例只使用内存。需要恢复设备时，可将第二个参数换成 `&core.RuntimeOptions{Initial: previous, OnState: accept}`。`previous` 是宿主读出的 `*clientpb.RuntimeState`，新设备可用 `nil`。`accept` 的签名是 `func(*clientpb.StateChange) error`，可在同一事务中保存协议状态和本地消息记录。回调应在写入完成后返回，避免重入运行时。详见[宿主存储](../docs/CLIENT_CORE.md#宿主存储)和 [TUI 实现](internal/statefile/file.go)。

创建账号时使用 `runtime.Register(ctx, account, password, name, invitationCode)`。邀请码由管理员发放，注册成功后即被消耗。

`Runtime.RevokeMessage(ctx, request)` 撤回指定会话和消息 ID，成功后更新本地占位并产生 `MESSAGE_REVOKED` 事件。跨语言宿主通过 `message/Revoke` 路由使用同一流程；重复请求可安全重试。

`Runtime.Events()` 提供实时事件，`Runtime.Snapshot()` 提供本地状态。使用 `SendMessage` 发送任意受支持的消息内容，并可提供自己的 `client_msg_id`。使用 `Runtime.Invoke(ctx, request, "group/ListMyGroups")` 等方法执行其他公共操作，运行时为支持该字段且未填写的请求补入当前 `session_token`。

[公共错误码](../pb/common/error.proto) 统一定义成功和系统错误。Go 调用成功时返回 `nil`。远端返回 `SYSTEM_ERROR` 时可用 `errors.As` 提取 `*core.CommonError`，业务错误按来源提取 `*core.UserError`、`*core.MessageError` 等。两者都能解包为 `*rpcerror.RemoteError`，读取原始 `Source`、`Code` 和 `Message`。

更新已有客户端时，`Status.code` 改用 `int32`。判断公共码用 `rpcerror.Success` 和 `rpcerror.SystemError`，判断业务码先核对来源，再与 `int32(userpb.ErrorCode_USER_UNAUTHENTICATED)` 等比较。PB 字段编号和二进制编码保持不变。

## 更新客户端协议

[客户端生成器](web/scripts/build-core.mjs) 读取仓库的 [PB 定义](../pb/)。在 [client-schema.mjs](web/scripts/client-schema.mjs) 的 `routes` 中列出 Go SDK 对宿主开放的网关方法，在 `browser` 中列出 Web 直接使用的子集。仅允许外部可见的普通业务 RPC。生成器沿请求、响应的字段收集消息和枚举，另行保留宿主调用、历史快照、错误码、通知和本地附件分片所需的类型。新加通过 `Any` 或不透明字节传递的类型时，需要在 `project` 中登记。

Go 使用生成的[路由表](core/routes_gen.go)，Dart 只生成消息和枚举。Web 保留所选方法供运行时编码。消息和动态的 JSON 适配、公共错误处理、MQTT 签名及附件分帧代码由 `wireSources` 从仓库中的原实现同步。修改这些源文件后需要重新生成 Go 绑定，避免直接修改生成物。

在完整仓库根目录操作。准备 Node.js 22.12+、带标准头文件的 `protoc`、Go 和 Dart。当前 Go 生成物使用 protoc 31.1 和 protoc-gen-go v1.36.6。可用 `PROTOC_INCLUDE` 指定额外的标准头文件目录。

```sh
npm --prefix client/web ci
go install google.golang.org/protobuf/cmd/protoc-gen-go@v1.36.6
dart pub global activate protoc_plugin 25.1.0
npm --prefix client/web run core:go
bash client/desktop/tool/generate.sh
npm --prefix client/web run core
npm --prefix client/web run test:schema
go -C client test ./...
```

把 Go 和 Dart 生成物随改动一起提交。接入其他宿主时，运行 `node client/web/scripts/build-core.mjs descriptor airim-client.pb` 导出同一份精简描述符集，供 `protoc --descriptor_set_in=airim-client.pb` 使用。

## 原生客户端 DNS 配置

Android、iOS 和桌面客户端默认使用系统 DNS，不预设公共 DoH 服务。以下两项最多填写一项，同时填写会导致启动失败。Flutter 在构建时读取配置，Go 宿主在 `NewRuntime` 时传入配置。

| 方式 | Flutter 构建参数 | Go 宿主配置 |
| --- | --- | --- |
| 自定义 DoH | `AIRIM_DOH_URL` | `RuntimeOptions.DoHURL` |
| 腾讯 HTTPDNS | `AIRIM_TENCENT_HTTPDNS_TOKEN` | `RuntimeOptions.TencentHTTPDNSToken` |

DoH 需要支持 [RFC 8484](https://www.rfc-editor.org/rfc/rfc8484.html) 的 HTTPS 端点，使用 POST 和 `application/dns-message`。请填写完整 URL，保留服务商指定的路径和端口。只提供 JSON 的接口或带 `{?dns}` 的 GET 模板无法直接使用。端点域名由系统 DNS 解析，使用 IP 地址时证书必须覆盖该 IP。解析服务可以看到查询的域名，请选用可信且在目标网络可达的服务。

在仓库根目录执行 `git check-ignore -v -- .env/airim-native.json` 确认文件已忽略，再在本机创建该文件。下例中的网关和 DoH URL 都是占位地址，需要替换后使用。删除第二项或留空即可恢复系统 DNS。

```json
{
  "AIRIM_GATEWAY": "https://im.example.org",
  "AIRIM_DOH_URL": "https://resolver.example.org/dns-query"
}
```

使用腾讯 HTTPDNS 时，在腾讯云移动解析控制台添加网关、实时连接和对象存储域名，获取 [HTTPS Token](https://cloud.tencent.com/document/product/379/95498)。将示例第二项的键改为 `AIRIM_TENCENT_HTTPDNS_TOKEN`，值改为该 Token。构建参数可以从应用包提取，勿填入腾讯云账户密钥或含私密凭据的 DoH URL。

在 `client/desktop/` 下按目标平台选择一条命令。更改配置后需要重新构建客户端。

```sh
flutter run --dart-define-from-file=../../.env/airim-native.json
bash tool/build_android.sh --dart-define-from-file=../../.env/airim-native.json
bash tool/build_ios.sh --release --dart-define-from-file=../../.env/airim-native.json
./tool/build_windows.ps1 --dart-define-from-file=../../.env/airim-native.json
bash tool/build_macos.sh --dart-define-from-file=../../.env/airim-native.json
```

两种解析方式共用以下连接和缓存策略。解析配置和结果不写进设备快照。

- 启用后，HTTPS 网关、登录返回的 WSS 和配置的 HTTPS 对象域（含公开头像、缩略图）按需查询 A 和 AAAA。只改变 TCP 拨号目标，保留域名、端口、TLS 校验和 S3 签名。IP 入口、localhost、常见局域网后缀、第三方链接预览和 Web 端沿用原路径。使用 SOCKS5 时由代理解析目标域名。
- 同一域名的并发查询合并。按较短的有效 TTL 缓存，最长 10 分钟。DoH 会考虑 CNAME 链的 TTL 和 HTTP 响应的 `Age`、`Cache-Control`，零 TTL 结果只用于当前查询。TTL 经过 75% 后，下次建连会在后台刷新。已建立的 MQTT 连接不会因 TTL 到期而断开。新建连接检测到本机 IPv4 出口源地址变化时清空缓存。不同网络使用相同源地址时，仍依靠 TTL 和拨号失败处理。
- 解析超时、没有可用的公网 IP 或候选 IP 均无法建连时，按原域名回退系统 DNS。两种服务不会互相回退。失败重查有短暂退避。上游递归缓存仍可能在 DDNS 更新后返回旧地址。

## C 和 WebAssembly 的 protobuf 接口

两种绑定都接受 `InvokeRequest`，返回 `InvokeResponse`。请求的 `Any` 包装该方法对应的 PB 类型，成功时解包响应的 `Any`，失败时读取 `ServiceError` 的来源、数值错误码和说明。HTTP 错误可能还包含 `http_status`、`request_id` 和 `retry_after`（原始 HTTP 响应头）。网关限流返回 HTTP 429 和 `GATEWAY_RATE_LIMITED`，需要登录的接口在会话失效时返回 HTTP 401 和 `GATEWAY_UNAUTHENTICATED`。事件接口返回 `RuntimeEvent`。[调用协议](../pb/client/protocol.proto) · [事件协议](../pb/client/runtime.proto)

| Route | 输入 | 成功输出 |
| --- | --- | --- |
| `runtime/Login`、`runtime/Register` | `airim.client.RuntimeCredentials` | `google.protobuf.Empty` |
| `runtime/Logout`、`runtime/Sync` | `google.protobuf.Empty` | `google.protobuf.Empty` |
| `runtime/Snapshot`（旧宿主） | `google.protobuf.Empty` | `airim.client.RuntimeState` |
| `runtime/Header`（原生分页宿主） | `google.protobuf.Empty` | `airim.client.RuntimeState`，会话只含进度，待发只含标识 |
| `runtime/Metadata`（支持增量会话头的宿主） | `google.protobuf.Empty` | `airim.client.RuntimeState`，省略会话数组，变化的会话进度由 SQLite 提供 |
| `runtime/SendText` | `airim.client.RuntimeSendText` | `google.protobuf.Empty` |
| `runtime/Send`、`message/Send`、`runtime/SendOnce` | `airim.message.SendRequest` | `airim.message.MessageResponse` |
| `runtime/SetActive` | `airim.client.RuntimeActive` | `google.protobuf.Empty` |
| `runtime/SetRealtimeMode` | `airim.client.RuntimeRealtimeMode` | `google.protobuf.Empty` |
| `runtime/SetProxy`、`runtime/TestProxy` | `airim.client.RuntimeProxy` | `google.protobuf.Empty` |
| `runtime/ProxyAvatar`、`runtime/PublicImage` | `airim.client.RuntimeAvatarRequest` | `airim.client.RuntimeAvatarResponse` |

运行时操作的输入定义见 [bindings.proto](../pb/client/bindings.proto)。调用 `runtime/Register` 时填写 `RuntimeCredentials.invitation_code`，调用 `runtime/Login` 时仅需账号和密码。`runtime/Send` 和 `message/Send` 使用当前会话和待确认队列。`runtime/SendOnce` 要求提供 `client_msg_id`，只发送一次，适合手动重试。宿主可用 `SEND_FAILED` 获取原消息和错误信息。其他公开路由使用 `service/Method` 和该服务的 PB 请求类型，例如 [`contact/Apply`](../pb/contact/api.proto)。例如 `local/GenerateDeviceKeys`、`local/BuildPublishRequest`、`local/VerifyBundle` 和 `local/Exchange` 在客户端执行。通过 [protocol.proto](../pb/client/protocol.proto) 为这些本地操作生成绑定，并将私钥材料保存在设备专用的安全存储中。

当前桌面 E2EE 不使用 `local/Exchange` 返回的设备对密钥：`local/SealText` / `local/OpenText` 按接收设备公钥封装并签名，承载文字或结构化 JSON。媒体通过 `local/GenerateMediaKey` 生成独立文件密钥，再由 `local/TransformMediaChunk` 逐片加解密；文件密钥只放入加密正文，不交给媒体服务。`local/PreviewLink` 在发送端提取网页信息。详见 [E2EE 协议与安全边界](../docs/CLIENT_E2EE.md)。

### C

从 `client/` 使用可用的 C 编译器和启用 CGO 的 Go 工具链构建。

```sh
CGO_ENABLED=1 go build -buildmode=c-shared -o libairim.so ./cmd/airim-c
```

macOS 可使用 `libairim.dylib`。Windows PowerShell 下使用 MinGW-w64，确认 `gcc` 在 `PATH` 上，再执行以下命令。

```powershell
$env:CGO_ENABLED = '1'
go build -buildmode=c-shared -o airim.dll ./cmd/airim-c
```

在宿主程序中包含生成的头文件。内存模式使用 `AirimOpen(gateway_url, NULL, &handle, &out, &size)`。旧接口传入非空路径会返回错误，需改用 `AirimOpenWithState(gateway_url, initial, initial_size, callback, context, &handle, &out, &size)` 并由宿主自行读写。`initial` 是序列化的 `RuntimeState`，新设备传 `NULL, 0`。回调可为空。

移动端和桌面 FFI 回退入口会同时探测 `AirimOpenPaged` 和 `AirimReplyStore`。分页宿主用与 `AirimOpenWithState` 相同的参数布局调用 `AirimOpenPaged`，传入 [PagedOpen](../pb/client/storage.proto) 和必需的回调。回调读取 `StoreRequest`，用 `AirimFree` 释放请求缓冲。查询只返回请求的记录，写入完成后用 `AirimReplyStore(ticket, data, size)` 回传序列化的 `StoreReply`。调用返回后宿主可释放自己的应答缓冲。iOS 需要额外保留这两个符号，见 [AirIM.xcconfig](desktop/ios/Flutter/AirIM.xcconfig)。迁移和版本回退见[消息存储设计](../docs/CLIENT_MESSAGE_STORAGE.md)。

分页连接可选探测 `uint32_t AirimPagedFeatures(void)`。最低位为 1 时可用 `runtime/Metadata`，原生核心会持久化 `MarkRead` 回包，并在收到已读事件时按会话核对。缺少该符号或未置位时继续用 `runtime/Header` 和旧版标读流程。iOS 静态链接已保留该符号。此能力与本地库版本分开协商，沿用 v2 表结构。

`callback(context, ticket, data, size)` 可能在打开阶段或任意后台线程触发，需保持有效直到关闭完成。宿主读取 `StateChange` 后用 `AirimFree(data)` 释放缓冲区，在 30 秒内调用一次 `AirimAckState(ticket, result)`。`0` 拒绝变更，`1` 接受完整快照。`2` 还表示宿主已持久化已确认消息的信封，允许核心从内存快照移除它们。待发送的原始请求不受影响。用独立线程或 isolate 接收异步回调，参考 [Flutter 接入](desktop/lib/storage/state_host.dart)。

桌面宿主可在打开时调用 `AirimOpenWithProxy(gateway_url, proxy_address, initial, initial_size, callback, context, &handle, &out, &size)`。它在恢复实时连接前应用 SOCKS5 地址。地址格式为 `host:port`，IPv6 地址加方括号。运行期间用 `runtime/SetProxy` 修改，传空地址恢复默认行为。`runtime/TestProxy` 仅探测经代理连接到网关端口的能力。`runtime/ProxyAvatar` 仅在已启用代理时下载公开头像，不带会话头，也不跟随重定向。详见[桌面代理设置](desktop/README.md#桌面-socks5-代理)。

原生宿主可用 `AirimOpenWithDoH(gateway_url, proxy_address, doh_url, initial, initial_size, callback, context, &handle, &out, &size)` 配置 DoH。腾讯 HTTPDNS 使用 `AirimOpenWithNetwork`，第三个参数传 HTTPS Token，其他参数相同。代理地址和解析配置均可传 `NULL`。打开成功时，`out` 返回可交给 `runtime/PublicImage` 的 HTTPS 对象源（UTF-8），没有就返回空。按 `size` 读取，使用 `AirimFree` 释放非空缓冲区。该接口仅下载这个源的无签名公开图片。

用 `AirimCall(handle, request, request_size, &out, &size)` 执行命令，用 `AirimNextEvent(handle, timeout_ms, &out, &size)` 读取事件。超时范围为 0–60000 毫秒，0 表示立即轮询，成功且长度为 0 表示本次无事件。退出时使用 `AirimClose(handle, &out, &size)`。

返回 0 表示 ABI 调用成功，业务结果由 protobuf 响应给出。返回 -1 时，输出缓冲区可包含 UTF-8 错误文字。输出按长度读取，每个非空输出用 `AirimFree(out)` 释放。输入缓冲区在调用期间有效，调用完成后由宿主管理。可用 `python test/native_smoke.py ./libairim.so` 验证导出和设备状态恢复。

### 浏览器 WebAssembly

以下命令用于需要完整 Go 绑定的独立宿主。IM Web 直接使用 TypeScript，无需这一步。从 `client/` 构建 WASM，并复制同一 Go 工具链的 JavaScript 运行时。

```sh
GOOS=js GOARCH=wasm go build -trimpath -buildvcs=false -ldflags="-s -w" -o airim.wasm ./cmd/airim-wasm
cp "$(go env GOROOT)/lib/wasm/wasm_exec.js" .
```

通过 HTTP(S) 提供这两个文件。使用同源反向代理时，配置网关 HTTP 路由和 MQTT WebSocket。跨源部署应为 HTTP 请求配置 CORS，并允许页面连接服务返回的 MQTT WebSocket 地址。

```html
<script src="/wasm_exec.js"></script>
<script type="module">
  const go = new Go();
  const response = await fetch("/airim.wasm");
  const { instance } = await WebAssembly.instantiate(await response.arrayBuffer(), go.importObject);
  void go.run(instance);

  const api = globalThis.airim;
  const handle = await api.open(location.origin, "demo-device");
  // 使用生成的 protobuf 绑定组装 InvokeRequest，再通过 api.call(handle, requestBytes) 发送。
  // 应用退出时调用 await api.close(handle)。
</script>
```

`open(url, storageKeyOrOptions?)`、`call(handle, bytes)`、`nextEvent(handle, timeoutMs)` 和 `close(handle)` 都返回 Promise。请求和响应使用 `Uint8Array`，事件轮询在超时时解析为 `null`。参数和绑定错误会拒绝 Promise，业务错误出现在 `InvokeResponse` 中。省略存储键时使用内存状态。提供存储键后，状态保存在当前源的 `localStorage` 中，每个同时运行的客户端实例使用独立的键。

也可以传入 `await api.open(url, {initialState, onState})`。`initialState` 是可选的 `RuntimeState` 字节。`onState(stateBytes, eventBytes)` 依次接收每次变更的 `RuntimeState` 和 `RuntimeEvent`，均为 `Uint8Array`。回调可以返回 Promise，例如等待 IndexedDB 事务完成。返回 `false`、抛出异常或拒绝 Promise 可阻止本次变更。

### Android 和 iOS

移动端通过 Dart FFI 使用同一 C ABI。从仓库根目录运行对应脚本，输出目录可自行指定。

```sh
ANDROID_NDK_HOME=/path/to/ndk bash client/mobile/build-android.sh /tmp/airim-android
bash client/mobile/build-ios.sh /tmp/airim-ios
```

- Android 使用 NDK，直接运行原生库构建脚本会在 `arm64-v8a/` 和 `x86_64/` 下生成面向 API 24 及以上的 `libairim.so` 和 `libairim.h`。将对应架构的共享库放入宿主 Android 模块的 `src/main/jniLibs/<ABI>/`，通过 `DynamicLibrary.open('libairim.so')` 加载。Flutter 发布脚本默认只构建 ARM64 压缩 APK。模拟器、双架构分包和通用包见[移动端打包说明](mobile/README.md#android)。
- iOS 在安装了 Xcode 的 macOS 上生成 iOS 13 及以上的真机 arm64 静态库 `libairim.a` 和 `libairim.h`。将静态库和 CoreFoundation 链接到宿主应用，并保留 `AirimOpen`、`AirimOpenWithState`、`AirimAckState`、`AirimCall`、`AirimNextEvent`、`AirimClose`、`AirimFree` 这些 C 符号后使用 `DynamicLibrary.process()`。可通过链接器的 `-u _AirimOpen` 等选项保留符号，Mach-O 符号名有前导下划线。该脚本面向真机。

Flutter 在应用私有目录管理设备数据库。FFI 的阻塞调用适合放在后台 isolate，宿主通过 `runtime/SetRealtimeMode` 切换前台、后台连接和挂起。通知触发与各端驻留规则见[系统通知](../docs/SYSTEM_NOTIFICATIONS.md)。

## Flutter 桌面客户端

Windows/macOS 图形客户端位于 [`desktop/`](desktop/README.md)。采用微信式三栏界面，通过后台 isolate 中的 Dart FFI 复用上述 C ABI，支持注册登录、联系人、私聊/群聊、消息撤回、离线恢复、媒体/文件/链接及私聊 E2EE。构建和测试步骤见该目录说明。

Windows 和 macOS 的发布脚本会去掉 Go 动态库的调试符号和本机构建路径。需要调试 Go 核心时可按上面的 [C 绑定步骤](#c) 构建带符号的库。Windows 的 `build_msi.ps1` 使用高压缩级别，打包耗时会增加。运行时依赖的播放、通话和图形库仍需随客户端分发。

HTTP 请求使用 `IM_SESSION_ID` Header 传递会话；核心库从 PB 请求中提取 session_token 到 Header，不修改调用方消息，HTTP body 不再携带该字段。HTTPS 连接由 Go HTTP 客户端自动协商 HTTP/2，兼容 HTTP/1.1。
