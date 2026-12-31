# AirIM 桌面客户端

同一 Flutter 工程现已包含 Android / iOS 手机客户端，提供单栏聊天、底部导航和系统相册/分享接入。移动端的环境、打包、连接与验证方法见 [移动端说明](../mobile/README.md)。

Windows、macOS 和 Linux 的桌面构建包含常驻的 `airim-host`、按需启动的 Flutter 聊天窗口和独立通话窗口。三者通过本机 UDS + Protobuf 通信。宿主管理 MQTT、SQLite、媒体文件、通知和通话裁决。通话进程只在主动拨号或明确接听后启动。Android 和 iOS 继续使用 Dart FFI 和原有 Go 核心。实现、验证范围和限制见[桌面宿主](../../docs/CLIENT_TRAY_HOST.md#10-实现与验证记录)。

桌面按 Ctrl+K 或 ⌘K 搜索聊天或联系人。会话列表支持筛选未读、群聊和置顶，搜索时会在全部会话中查找。导航栏角标显示未读消息条数，筛选按钮旁显示未读会话数。未发送的草稿只在列表标记状态。首次打开跟随系统外观，在登录页或左侧栏切换浅色和深色后，本机会记住选择。

同一人在同一分钟内连续发送的消息共用头像和时间。已读状态、加密方式变化或中间有撤回和失败时会分开显示。每条消息仍可单独操作。向上翻阅历史后，点向下箭头返回最新消息。

已接入：账号注册/登录/退出、恢复设备会话、会话搜索、好友申请/接受/拒绝、私聊、建群/邀请成员/群聊、文字与 Unicode 表情、历史分页、实时/离线同步、未读数、已读状态、右键复制/撤回、发送失败提示与幂等重试。Enter 发送，Shift+Enter 换行；中文输入法正在组词时不截获 Enter。需要手动刷新时，打开左下角「设置 → 同步消息和通讯录」。

拉黑好友后发送的消息会作为本机失败记录保留。气泡下方显示失败原因，旁边的「重试」会复用原消息标识。解除拉黑不会自动发送。网络超时导致的待确认消息仍按原队列恢复。存储和账号隔离规则见[发送和恢复](../../docs/CLIENT_CORE.md#发送和恢复)。

在好友单聊的标题栏点击语音或视频按钮即可发起通话。开启「私密发送」后也能拨打，通话不会改变消息加密设置。被叫的在线设备可以同时收到来电，一台接听后其他设备停止响铃。使用前请部署 [call 服务](../../service/call/README.md)，语音需要麦克风权限，视频还需要摄像头权限。

Windows 窗口失焦或收起到托盘时，任务栏上方的[通话卡片](../../docs/CALL_NOTIFICATIONS.md)可以直接接听、拒接、取消呼叫或挂断。点头像或姓名返回通话，右上角 × 只收起本机卡片。开启桌面聊天代理时，接听前需在通话页确认直连提示。完全退出后不会收到实时来电。

发送文字、链接或名片后，聊天里会先出现本地气泡，输入框可以继续使用。确认附件后，客户端关闭选择框，在后台计算摘要、上传和校验。进度显示在消息里的半透明圆环上。点击圆环可取消这一项，失败后可在原消息旁重试。切到其他聊天后原任务继续，后发的文字可以先到。

普通聊天和动态共用文件传输模块，按服务端回执续传。普通视频可选择一张不超过 5 MiB 的封面，播放时再下载原件。私密附件保留设备端加密，不上传原文件名、明文摘要或公开缩略图。

未撤回的普通聊天附件优先读取[本机缓存](../README.md#聊天媒体缓存)。打开原件时校验大小和摘要，命中后无需重新请求媒体授权，远端文件过期后仍能打开。只剩缩略图时可先看预览。没有缓存时，小于 5 MiB 的图片自动下载原图，达到 5 MiB 的图片在查看原图或保存时下载。下载期间，预览图中央显示进度圆环，完成后直接显示原图。私密图片仅临时解密。

桌面端为可复用的已解码图片保留最多 24 MiB 缓存。正在显示的图片和渲染资源可能占用额外内存。关闭看图窗口会释放原图的解码缓存，磁盘上的普通聊天附件不受影响。群头像只缓存缩略图，缩略图被淘汰后再次查看需要联网。

「设置 → 媒体缓存 → 个人头像」显示可复用的个人头像数量和大小。通讯录和群聊共享已确认的个人头像，重启后离线也能查看有效缓存。每次实际展示可续期 15 天，通知读取不续期。头像数据库大小包含索引和可复用的空闲空间。见[图片缓存架构](../../docs/CLIENT_IMAGE_CACHE.md)。

输入区的图片和文件夹按钮可直接选择媒体和文件。点加号打开完整附件菜单，可发送图片、GIF、视频、音频、文件及网页链接。点右上角的展开按钮可编辑长草稿。JPEG/PNG/WebP 原图可缩放查看，GIF 自动播放，视频/音频支持播放、暂停和进度拖动，文件可另存。网页链接自动提取标题、描述和图标，支持编辑后发送。私聊文字、媒体、文件和链接均支持端到端加密。群聊使用普通消息模式，可在启用[群语音](../../docs/GROUP_VOICE.md)的服务器上发起或加入最多 50 人的语音通话。单次上传上限 100 MiB（私密模式含加密开销），播放前先完整下载。

## 收起窗口与退出

- Windows 点 **×** 默认收起到右下角系统托盘。找不到 AirIM 时，点任务栏的 **∧** 展开隐藏图标。单击 AirIM 图标恢复原窗口，右键选择「退出 AirIM」结束进程。点 **−** 仍最小化到任务栏。
- macOS 关闭窗口后，点菜单栏的 AirIM 图标可恢复窗口或退出。
- Linux 需要桌面环境提供 StatusNotifierWatcher 才能收起到托盘。没有可用的托盘时关闭窗口会退出。
- 在「通知设置」取消「关闭窗口后继续接收」，下次关窗就会退出。退出应用保留登录状态，注销账号请使用左下角的「退出登录」。

窗口失去焦点、最小化或收起时，应用保留聊天草稿，保持 MQTT 连接并更新未读数，回到当前聊天后再上报已读。Windows 托盘不可用时，关窗会最小化。默认保留隐藏的聊天进程 5 分钟，之后释放 Flutter。未发送的草稿、编辑、未完成的传输和弹窗会延后释放。通话可在聊天 UI 退出后继续。需要优先降低内存时，在启动前设置 `AIRIM_TRAY_MODE=memory`，宽限期改为 15 秒。设置 `AIRIM_TRAY_MODE=instant` 会保留隐藏窗口。

升级沿用当前账号槽和设备路径，旧 PB 或 SQLite 快照第一次启动时会离线迁移。回退前需从托盘退出整个进程组。设置 `AIRIM_SINGLE_PROCESS=1` 可在下次启动时使用兼容 SQLite v2 的单进程入口。已转为独立文件的旧头像在回退后可能需要重新下载。

## 系统通知

收起窗口无需授予通知权限。在「通知设置」中允许系统通知后，每个会话只保留一条聊天通知。Windows 后台提醒显示会话名称、未读数和消息摘要，群聊包含已知的发送人名称。锁屏时收到的提醒隐藏姓名与正文。私密消息只展示本机已经验证并打开的内容，尚未打开时显示「加密消息」。当前会话可见时静默，其他会话前台显示应用内横幅，后台使用系统通知。点击本机聊天通知可定位到会话。

Windows 原生端退出后下次启动补拉。macOS 可选配 [FCM 与 APNs](../../docs/SYSTEM_NOTIFICATIONS.md#部署与验证) 离线提醒。单设备测试入口为「管理台 → 系统运维 → 系统推送测试」。

Windows 在前台使用应用内接听界面。聊天窗口在后台或已退出时，托盘宿主显示跟随明暗主题的来电卡片，可直接接听或拒接。收起通话窗口后可通过卡片返回或挂断。主叫取消时，卡片会短暂显示结果并自动关闭。

## 视频通话与延迟对比

Windows 从左下角「设置」进入「视频通话设置」，Android 从「我 → 设置」进入。设置由本机的所有账号共用。

- 「低延迟播放」默认开启。开启时，WebRTC 会尽早显示收到的视频，网络不稳时可能更容易卡顿。首次通话前可以直接切换。桌面通话进程每次启动时加载保存的设置。移动端和单进程模式共享 WebRTC 引擎，初始化后再切换 `zeroPlayoutDelay` 需要完全退出应用并重新打开。
- 「本机摄像头」默认请求 720p 30 fps，也可选 540p 30 fps 和原先的 720p 24 fps。选择后从下次通话生效。实际分辨率和帧率受设备及链路状况影响。
- 视频通话底部的「视频统计」显示本次播放模式、直连或中继路径、往返时间、收发帧率、码率、编解码实现及耗时、抖动、接收缓冲和丢包率。面板展开后每秒更新，未上报或还没有差值的项显示为「—」。编码和解码耗时按帧平均，缓冲耗时按释放帧数平均。
- 语音和视频通话会独立检测停流，平稳期每两秒检查一次，换网或恢复期间每秒一次。断线后在原通话内重连，只有视频停顿时保留语音。可随时挂断。协议兼容与真机验证见[换网恢复与中继管理](../../docs/CALL_RELAY.md)。

对比手机发往电脑的视频时，先固定手机的摄像头档位，只切换电脑的播放设置。把毫秒秒表和 AirIM 并排显示在电脑上，让手机拍秒表，等画面稳定后用电脑同时截下秒表和通话画面。两处读数之差近似反映画面延迟，受屏幕刷新、相机曝光和帧率影响。每组取多张截图比较中位数，记录实际帧率和网络路径。再固定电脑播放设置，单独比较手机摄像头档位。

## 添加朋友与个人名片

从聊天或通讯录的「+ → 添加朋友」按名字搜索。同名用户按头像和签名区分，选择结果后再确认发送好友申请。数字也按名字搜索。「我的二维码」可保存或刷新个人码，刷新会让旧码失效。Windows 和 macOS 可点「扫一扫」实时识别，也可点「识别图片」选择文件。摄像头权限被拒绝时仍可从图片识别。识别后先预览对方资料，确认后才发送申请。二维码使用二进制 PB，和 TUI 互通，和设备安全码各自独立。图片支持 PNG 和 JPEG，最大 8 MiB、4096 × 4096。

- 点击通讯录头像、好友申请上的名字、单聊标题或消息头像查看资料。好友资料页可修改自己的备注并进入对方的朋友圈。桌面空间充足时资料与聊天并排，窗口较小时在聊天区域内切换。待处理申请可以接受或拒绝。申请有效期内不重复发送，拒绝或到期后可重新申请。
- 在好友私聊中点回形针，选择「个人名片」，从通讯录选另一位好友并确认发送。名片保留发送时的头像、姓名和签名，点开查看最新资料。群聊、机器人和私密发送模式下不提供名片。
- 对方通过后，申请人在聊天首页看到问候提示。打开这条私聊后收起提示，不自动发送消息。

## 机器人

点击桌面左栏「机器人」，或在手机的「+」菜单中进入。顶部选择「我的私聊」或目标群。可搜索公开市场，或用机器人邀请码预览未上架的机器人。先确认商户和授权范围，再点击「确认添加」。管理群机器人需要群主或管理员权限。

- 在「已添加」里打开会话，通过菜单修改权限或移除。默认仅在 @ 时接收，主动发送单独授权。商户未申请的权限不会出现在界面上。
- 在机器人私聊或群聊中打开「机器人菜单」，选择「@ 机器人」后再输入文字，发送时包含结构化提及。可在命令列表中填写参数并执行，也可直接点击菜单按钮。机器人不会收到私密消息。
- 流式回复在原气泡里逐块追加，文本只按原文换行，链接和媒体沿用普通消息控件。发起人可点击「停止生成」，收到结束块后收起操作。撤回整条消息会同时移除正文和附件入口。

在本目录运行以下合成数据测试。先按下文构建对应平台的原生库。

```sh
flutter test test/social_features_test.dart
dart run tool/social_smoke.dart build/macos/Build/Products/Release/AirIM.app/Contents/Frameworks/libairim.dylib
flutter test -d macos integration_test/social_native_test.dart
dart run tool/social_smoke.dart native/airim.dll
flutter test -d windows integration_test/social_native_test.dart
```

Windows 和 Android 集成测试默认用合成二维码验证资料预览，不打开实际摄像头。在专用测试设备上可额外传入 `--dart-define=AIRIM_TEST_CAMERA=true` 验证原生取帧。Android 还可传入 `--dart-define=AIRIM_TEST_QR_EXPORT=true`，在系统文件选择器确认保存测试码。

## 朋友圈

macOS 和 Windows 从左侧栏进入「朋友圈」，点右上角「发布动态」，在按钮下方选择图文、分享链接或视频。桌面端通过系统文件选择器添加媒体。图文支持纯文字和最多 9 张可排序的图片。发布失败可保留草稿重试。手机从底部导航进入朋友圈，点加号选择发布类型，再从相册或文件添加媒体。

在同一桌面登录会话内，切到朋友圈、通讯录或其他聊天时，会按会话保留聊天输入框中的草稿。切换账号、退出登录或关闭应用时清除这些内存草稿。

点头像进入个人朋友圈。点铃铛查看互动消息，右上角菜单可进入我的朋友圈或调整好友可见期限。自己的动态可通过更多菜单撤回。通讯录中点击好友旁的相机图标，再点锁形按钮，可单独设置这位好友的查看权限。

从本目录运行以下测试。原生测试连接本机临时 HTTP 服务，使用测试会话，不会向开发机发布动态。

```sh
flutter test test/timeline_test.dart
# 在 macOS 按下文构建后，验证 Release 包内的动态库和原生界面
dart run tool/timeline_smoke.dart build/macos/Build/Products/Release/AirIM.app/Contents/Frameworks/libairim.dylib
flutter test -d macos integration_test/timeline_native_test.dart
# Windows 构建后检查随包发布的 Go 动态库
dart run tool/timeline_smoke.dart build/windows/x64/runner/Release/airim.dll
# Android 请将设备 ID 替换为本机模拟器
flutter test -d emulator-6000 integration_test/timeline_native_test.dart
```

## 工具链

- Flutter **3.50.3** / Dart 3.14，依赖版本由 pubspec.lock 固定。
- Go 版本按 `../go.mod`，构建核心需启用 CGO。
- macOS：完整 Xcode（Command Line Tools 不足以构建 Flutter macOS 应用），以及 Flutter 插件构建所需 CocoaPods。
- Windows：Visual Studio 的 Desktop development with C++ 工作负载、CMake、MinGW-w64 GCC（供 Go CGO 使用），均加入 PATH。

仓库只保留客户端使用的 Dart PB 消息和枚举。协议变更后，准备 Node.js 22.12+、protoc 和 `dart pub global activate protoc_plugin 25.1.0`，在本目录执行 `npm --prefix ../web ci` 和 `bash tool/generate.sh`。Go 和 Dart 共享[客户端协议清单](../README.md#更新客户端协议)。如 protoc 找不到标准 proto 文件，可设置 `PROTOC_INCLUDE` 为 protobuf include 目录。

## Linux

安装 Flutter Linux 构建依赖和插件需要的 GTK、libsecret、AppIndicator 等开发包。使用支持 UDS 的 Dart SDK，桌面统一建议 Dart 3.11 或更新版本。运行 `flutter pub get` 和 `bash tool/build_linux.sh`，分发整个 `build/linux/x64/release/bundle`。桌面通知依赖会话 D-Bus 和支持操作按钮的通知服务。

## macOS

从本目录运行：

```sh
flutter pub get
bash tool/build_macos.sh
open build/macos/Build/Products/Release/AirIM.app
```

脚本为当前 Mac 架构构建宿主和 Go 动态库，将宿主放在 `Contents/MacOS/` 并签名。Xcode 将动态库嵌入 `Contents/Frameworks/` 并签名，Debug 和 Release 均不依赖应用外部的动态库。对外发行另需 Developer ID 签名和公证；此脚本不产生通用双架构包。

开发模式：

```sh
# 先构建核心（从 client/ 目录）
CGO_ENABLED=1 go build -buildmode=c-shared -o desktop/native/libairim.dylib ./cmd/airim-c
# 回到 client/desktop/
flutter run -d macos
```

## Windows

从本目录在 PowerShell 中执行：

```powershell
flutter pub get
./tool/build_windows.ps1
./build/windows/x64/runner/Release/airim.exe
```

发布时分发整个 Release 目录，包含 `airim-host.exe`、`airim_shell.dll`、回退用的 `airim.dll`、Flutter 引擎、插件和 data。桌面构建要求 Dart ≥ 3.11，Windows 需要 AF_UNIX 支持。开发时先生成 native/airim.dll，再 `flutter run -d windows`。

需要单文件安装包时，安装 WiX Toolset CLI 6（`dotnet tool install --global wix --version 6.0.2`），在 Release 构建后运行 `./tool/build_msi.ps1`。MSI 输出在 `build/installers/`，会安装完整客户端及开始菜单快捷方式。

重新打包后，关闭正在运行的 AirIM，双击新 MSI 即可覆盖安装。安装器按 `主版本.次版本.修订号` 比较版本，同版本会替换旧程序并合并重复的安装记录。比较时忽略 `+构建号`，所以同版本的旧构建也能覆盖新构建。需要阻止回退时，请提高前三段版本号中的一段。

交互安装完成后会显示安装位置和「完成」按钮。取消或失败时有单独提示。静默安装时请检查 `msiexec` 的退出码。

## 网关和语言

网关由构建参数 `AIRIM_GATEWAY` 指定，桌面默认使用 `http://localhost:8080`。开发运行和打包时使用相同的参数，将示例域名换为目标部署的网关。

```sh
flutter run -d windows --dart-define=AIRIM_GATEWAY=https://im.example.org
./tool/build_windows.ps1 --dart-define=AIRIM_GATEWAY=https://im.example.org
bash tool/build_macos.sh --dart-define=AIRIM_GATEWAY=https://im.example.org
```

桌面端默认使用系统 DNS。可在网关的本机构建配置文件中填写自定义 DoH 地址 `AIRIM_DOH_URL` 或腾讯解析凭据 `AIRIM_TENCENT_HTTPDNS_TOKEN`，按[原生客户端 DNS 配置](../README.md#原生客户端-dns-配置)重新构建。两项互斥。启用 SOCKS5 后，目标域名仍由代理解析。

登录页和启动失败页均不提供服务器地址输入框，旧版 `settings.json` 中的网关也不会生效。升级时请将原网关地址传给构建命令，以便继续使用该网关下的账号和设备状态。改用另一网关时，原有本地数据会保留并隔离。

界面支持简体中文和英文，默认跟随系统，未匹配时使用英文。可以在登录页、左下角「设置 → 语言」或手机端「我 → 设置 → 语言」切换，偏好单独存放在应用支持目录下的 `language.txt`。系统权限弹窗和原生菜单跟随系统为应用选择的语言。文字优先使用系统安装的 Noto Sans SC、苹方或 Noto Sans CJK SC，缺字时使用本机后备字体。

- 在 [lib/l10n](lib/l10n) 同步更新 `app_en.arb` 和 `app_zh.arb`。运行 `flutter pub get` 或 `flutter gen-l10n` 生成 Dart 资源。增加语言时更新语言选择器和苹果平台的本地化资源。
- [错误文案](lib/l10n/errors.dart) 使用公共错误码和来源服务的 PB 枚举，按操作区分登录失败、会话过期等情况。服务端诊断文本保留在异常中，界面使用本地化提示。新增映射时运行 `flutter test test/localization_test.dart`。

## 桌面 SOCKS5 代理

Windows、macOS 和 Linux 可在登录页点击「代理」，或登录后打开左下角「设置 → 代理服务器」。启用 SOCKS5，填写主机与端口，例如 `127.0.0.1` 和 `1080`。主机支持域名、IPv4 和 IPv6。仅支持无需认证的 SOCKS5，主机栏不接受协议前缀或账号密码。

- 「测试连接」通过当前表单中的代理，尝试建立到编译时网关的 TCP 连接。测试不发送账号信息，不修改当前设置。测试通过只说明代理能连到网关端口。
- 「保存」对这台电脑上同一应用目录下的所有账号生效。地址改变时重新连接实时消息，保留账号、设备身份和聊天草稿。已在传输的请求可能沿用原路径。关闭代理恢复客户端原有网络行为，包括环境变量中的代理。
- 网关请求、MQTT WebSocket、附件、头像和链接预览都使用此代理。代理失败时不会改走直连。外部链接预览仍在本地解析并检查公网 IP，再通过代理连接校验过的 IP。用户点击链接打开的外部浏览器自行管理网络。
- 通话信令仍走网关和 MQTT。WebRTC 媒体不经过聊天代理，直连时对端可能获知你的 IP 地址。启用代理后，发起或接听通话前会显示提示。
- 设置仅保存在应用支持目录的 `proxy.json`，与账号数据库和编译网关分离。启动时如提示配置损坏，可在错误页打开「代理」，重新保存后点击「重试」。Android 和 iOS 不加载此文件，也不显示入口。

本地验证可运行 `flutter test test/desktop_proxy_test.dart`。构建 Windows 后可在当前目录运行 `dart run tool/proxy_smoke.dart build/windows/x64/runner/Release/airim.dll`，用本地模拟代理验证原生调用。

## 本地测试

注册聊天账号需要管理员发放的 16 位十六进制一次性邀请码。

Flutter 在系统应用支持目录按网关和账号分配设备状态路径。Dart 侧的 [DeviceDatabase](lib/storage/device_database.dart) 管理 `<设备状态路径>.sqlite`，同一事务保存协议快照与本地失败记录。Go 核心只接收协议数据。可用 `AIRIM_STATE=/绝对路径/other.pb` 为第二个客户端指定独立设备，此时数据库为 `other.pb.sqlite`。不同运行实例请使用不同路径。

升级后，首次打开没有快照的数据库时会导入原 `.pb` 文件，沿用已有的 `failed_messages` 表。之后只更新 SQLite，旧文件原样保留，旧版客户端不会读取升级后产生的新状态。两者都可能包含会话凭据和消息，勿提交或分享。

若运行环境无法写入系统应用支持目录，可设置 `AIRIM_SUPPORT_DIR` 为可写的绝对目录；账号列表、语言偏好和设备状态均保存于该目录。此目录包含敏感会话数据，需保持私有。

左下角菜单和登录页提供“切换账号”：可选择已登录过的账号或添加账号。切换会关闭当前连接并保留会话，切回时恢复；仅当前账号保持连接，其他账号的消息在切回后同步。每个账号槽位使用独立的设备数据库和设备身份，私钥仍由系统安全存储按设备隔离。`accounts.json` 仅记录各服务器的账号昵称、用户 ID、槽位和当前选择，不保存密码或令牌。“退出登录”仍注销当前账号，需要重新输入密码登录。

```sh
flutter analyze
flutter test
# macOS 原生 Keychain 读写测试（保留一条无敏感信息的测试记录）
flutter test integration_test/secure_storage_test.dart -d macos
# 可选：当前网关需已启动；会创建两个测试用户并保留数据
# macOS 示例，Windows 将 dylib 路径改为 native/airim.dll 的绝对路径
dart run tool/native_smoke.dart "$PWD/native/libairim.dylib" http://localhost:8080
# 可选：创建一个独立账号，验证头像上传、公开读取、资料保留和重启恢复
dart run tool/avatar_smoke.dart "$PWD/native/libairim.dylib" /path/to/avatar.png
```

可用 `dart run tool/host_state_smoke.dart native/libairim.dylib` 验证本机拒发、重启、同标识重试和确认清理。Windows 将库路径改成 `native/airim.dll`。该测试使用本地模拟网关，无需真实账号。

运行 `dart run tool/outbox_smoke.dart native/airim.dll` 可验证弱网连发。测试使用两个独立原生核心和本地 HTTP 测试服务。服务扣住上传分片回执及首条文字的发送响应，接收端必须在两者放行前同步到两条文字。其他平台改用对应的动态库路径。

原生链路测试覆盖 FFI 内存所有权、事件、UTF-8 文字、好友、消息幂等、已读、撤回、群聊和重新打开状态后的离线补拉。界面测试使用测试替身，验证最小窗口布局、发送失败保留草稿，并输出 `test-artifacts/` 中的截图。

每次运行会创建账号的脚本前，将管理员生成的新邀请码以逗号分隔写入环境变量 `AIRIM_TEST_INVITATION_CODES`。`native_smoke.dart` 和 `media_smoke.dart` 各需两个码，`avatar_smoke.dart` 需一个码。

GitHub Actions 的 Desktop client workflow 在 macOS 和 Windows 分别分析、测试和构建应用，成功后上传产物。工作流未运行前不代表两平台产物已验证。

## 会话隐私与实时更新

- 桌面点左上角头像、手机从「我」进入个人资料。点「更换头像」选图，在正方形内拖动调位置，用滑块、鼠标滚轮或双指缩放（1 至 4 倍）。「重置」恢复居中取景。「保存头像」只上传选中的区域，静态图导出为 1024×1024 PNG，其他资料草稿会保留。
- GIF 单独预览并上传原始动画，不参与静态裁切。上限为 5 MiB、每边 1024 像素、500 帧，画布宽×高×帧数不超过 32×1024×1024 像素。公开头像使用服务端生成的 JPEG 预览。
- 「我的资料 → 编辑」支持修改昵称、性别、签名和心情。未保存的文字只保留在本次登录的内存中，退出或切换账号会清除。头像加载失败时显示昵称头像。黑名单可从好友列表添加，也能查看并解除已删除好友的拉黑记录。拉黑限制双方私聊，不影响群聊。
- 从「个人背景」选择配色、图案或静态照片，照片按 5∶2 裁剪后上传。头像和姓名位于横幅下方。保存后背景随个人资料公开，非好友也可能看到，手机、桌面和 Web 下次读取资料时生效。恢复默认后需再次保存。
- 桌面从「设置」、手机从「我 → 设置」打开「私聊默认设置」，设置共享已读回执和端到端加密。新好友自动继承。会话右上角的「会话与隐私」可以单独更改一项，点「恢复账号默认」重新跟随。双方都开启才会共享回执，关闭后自己的已读和未读清除仍然正常。
- 开启加密后，文字、附件和链接默认发给对方最近一次校验通过的所有可用设备。设备保持登录即可离线接收，重连后同步。可在「会话与隐私」中限制接收设备。无可用设备时保留私密模式。
- 私密消息直接用接收设备公钥封装，无需提前发起密钥交换，不使用独立 `Exchange` 接口的会话密钥。每个媒体文件有独立随机密钥，该密钥包含在加密正文中，只有本次选中设备及发送端本机能够解开。安全码用于核对设备身份，不是文件密钥。
- **本机 SQLite 保存已解密的明文历史。** 能读取本机数据库或备份的人可直接读到这些内容。消息验签和解密后清空本机信封，附件密钥单独加密保存。详见[离线收发与存储验收](../../docs/E2EE_OFFLINE.md)。
- 私密音视频播放期间会使用本地明文临时文件，正常结束后清理；崩溃或文件占用可能遗留，主动“另存为”的明文会保留。链接预览由发送端访问目标网站；E2EE 不隐藏这次访问。密钥保存、多设备历史和未提供前向保密等边界见 [E2EE 协议说明](../../docs/CLIENT_E2EE.md)。
- 表情使用 8×8 网格，选中的表情插入当前光标/选区位置。
- 左侧聊天图标显示所有会话的未读总数，通讯录显示待处理的入站好友申请数，超过 99 显示 99+。
- `contact.changed` 事件触发联系人刷新；重连、返回前台和后台自动校验也会恢复状态。「设置 → 同步消息和通讯录」供排障使用，正常使用无需点击同步。
- UI 已拆分为登录页、导航/会话列表、聊天面板、隐私设置与表情面板。加解密/安全存储独立于展示组件。

本机 Go ABI 和 Docker 测试覆盖好友事件、离线密文收发、双方安全码一致、身份变更阻断、重试密文和重启后直接读取历史。Go 单测检查签名、密文和上下文。原生离线联调使用模拟安全存储，不能替代实际平台的安全存储测试。

## 媒体验收

先用 Python 3 和 FFmpeg 生成合成素材。以下测试使用独立账号，保留测试数据，不操作已有用户；原生测试通过压缩素材定义在沙箱内创建临时文件，不扩展应用文件访问权限：

```sh
python3 tool/prepare_media_fixtures.py /path/to/fixtures
dart run tool/media_smoke.dart "$PWD/native/libairim.dylib" /path/to/fixtures
flutter test integration_test/media_playback_test.dart -d macos --dart-define-from-file=/path/to/fixtures.defines.json
```

收发测试覆盖普通与 E2EE 附件、重试幂等、跨片下载一致性、错误密钥拒绝、服务端不暴露私密文件名及链接图标保留。原生测试检查四种图片解码、GIF 多帧和视频/音频播放、暂停及跳转。Windows 对应测试需在 Windows 主机执行。
