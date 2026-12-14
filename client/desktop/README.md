# AirIM 桌面客户端

同一 Flutter 工程现已包含 Android / iOS 手机客户端，提供单栏聊天、底部导航和系统相册/分享接入。移动端的环境、打包、连接与验证方法见 [移动端说明](../mobile/README.md)。

Flutter 实现 Windows x64 和 macOS 原生客户端，使用微信式三栏布局。Dart FFI 在独立 isolate 中调用现有 Go 核心的 C ABI，以 Protobuf 交换请求、响应和事件。不会绕过核心直接实现另一套 HTTP/MQTT 客户端。

已接入：账号注册/登录/退出、恢复设备会话、会话搜索、好友申请/接受/拒绝、私聊、建群/邀请成员/群聊、文字与 Unicode 表情、历史分页、实时/离线同步、未读数、已读状态、右键复制/撤回、发送失败提示与幂等重试。Enter 发送，Shift+Enter 换行；中文输入法正在组词时不截获 Enter。待确认消息可在聊天区点击“重试”；手动检查更新收在左下角设置菜单中。

输入区的回形针按钮可发送图片、GIF、视频、音频、文件及网页链接。JPEG/PNG/WebP 原图可缩放查看，GIF 自动播放，视频/音频支持播放、暂停和进度拖动，文件可另存。网页链接自动提取标题、描述和图标，支持编辑后发送。私聊文字、媒体、文件和链接均支持端到端加密；群聊暂只支持普通模式，不提供音视频通话。单次上传上限 100 MiB（私密模式含加密开销），播放前先完整下载。应用关闭会保留登录状态；退出账号使用左下角菜单。此版本没有托盘驻留或操作系统通知。

## 朋友圈

Windows 从左侧栏打开朋友圈，Android 从底部导航进入。点右上角的加号发布图文、分享链接或发布视频。图文支持纯文字和最多 9 张可排序的图片。Windows 使用文件选择器，Android 支持相册和文件。发布失败可保留草稿重试。

点头像进入个人朋友圈。点铃铛查看互动消息，右上角菜单可进入我的朋友圈或调整好友可见期限。自己的动态可通过更多菜单撤回。通讯录中点击好友旁的相机图标，再点锁形按钮，可单独设置这位好友的查看权限。

从本目录运行以下测试。原生测试连接本机临时 HTTP 服务，使用测试会话，不会向开发机发布动态。

```powershell
flutter test test/timeline_test.dart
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

仓库已包含生成的 Dart PB 代码。协议变更后，安装 protoc 和 `dart pub global activate protoc_plugin 25.1.0`，运行 `bash tool/generate.sh`。如 protoc 找不到标准 proto 文件，可设置 `PROTOC_INCLUDE` 为 protobuf include 目录。

## macOS

从本目录运行：

```sh
flutter pub get
bash tool/build_macos.sh
open build/macos/Build/Products/Release/AirIM.app
```

脚本为当前 Mac 架构构建 Go 动态库，Xcode 构建步骤将其嵌入 `Contents/Frameworks/` 并签名，Debug 和 Release 均不依赖应用外部的动态库。对外发行另需 Developer ID 签名和公证；此脚本不产生通用双架构包。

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
./build/windows/x64/runner/Release/airim_desktop.exe
```

发布时分发整个 Release 目录，包含 `airim.dll`、Flutter 引擎、插件和 data。开发时先生成 native/airim.dll，再 `flutter run -d windows`。

需要单文件安装包时，安装 WiX Toolset CLI 6（`dotnet tool install --global wix --version 6.0.2`），在 Release 构建后运行 `./tool/build_msi.ps1`。MSI 输出在 `build/installers/`，会安装完整客户端及开始菜单快捷方式。

## 本地测试

默认网关 `http://localhost:8080`，对应仓库的 Swarm 测试环境。登录页底部可以修改服务器地址。注册聊天账号需要管理员发放的 16 位十六进制一次性邀请码。

设备状态存放在系统应用支持目录中，按网关地址区分，包含会话凭据与消息缓存。Go 核心以私有文件权限写入，单个状态文件只允许一个运行时打开。可用 `AIRIM_STATE=/绝对路径/other.pb` 为第二个客户端指定独立设备状态；不要提交或分享这些文件。

若运行环境无法写入系统应用支持目录，可设置 `AIRIM_SUPPORT_DIR` 为可写的绝对目录；账号列表、服务器地址和设备状态均保存于该目录。此目录包含敏感会话数据，需保持私有。

左下角菜单和登录页提供“切换账号”：可选择已登录过的账号或添加账号。切换会关闭当前连接并保留会话，切回时恢复；仅当前账号保持连接，其他账号的消息在切回后同步。每个账号槽位使用独立的 Go 状态文件和设备身份，私钥仍由系统安全存储按设备隔离。原版本的默认状态文件保持原路径。`accounts.json` 仅记录各服务器的账号昵称、用户 ID、槽位和当前选择，不保存密码或令牌。“退出登录”仍注销当前账号，需要重新输入密码登录。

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

原生链路测试覆盖 FFI 内存所有权、事件、UTF-8 文字、好友、消息幂等、已读、撤回、群聊和重新打开状态后的离线补拉。界面测试使用测试替身，验证最小窗口布局、发送失败保留草稿，并输出 `test-artifacts/` 中的截图。

每次运行会创建账号的脚本前，将管理员生成的新邀请码以逗号分隔写入环境变量 `AIRIM_TEST_INVITATION_CODES`。`native_smoke.dart` 和 `media_smoke.dart` 各需两个码，`avatar_smoke.dart` 需一个码。

GitHub Actions 的 Desktop client workflow 在 macOS 和 Windows 分别分析、测试和构建应用，成功后上传产物。工作流未运行前不代表两平台产物已验证。

## 会话隐私与实时更新

- 左上角头像直接打开个人资料编辑，左下角设置提供个人资料和黑名单管理。支持选择 JPG/PNG/WebP/GIF 头像：静态图片居中裁方并转换为 512×512 PNG；GIF 保留原始文件及全部帧、时长、循环和透明设置，预览与头像位置均播放动画并居中显示。GIF 上限为 5 MiB、每边 1024 像素、500 帧，画布宽×高×帧数不超过 32×1024×1024 像素，超限会提示重新选择，不截取首帧。预览后单独保存，不丢失其他资料草稿。支持编辑昵称、性别、签名和心情；已有头像图片加载失败时显示昵称头像。黑名单可从好友列表添加，也能查看并解除已删除好友的拉黑记录；拉黑限制双方私聊，不影响群聊。
- 会话右上角“会话与隐私”可切换共享已读回执。双方都开启才会共享，关闭后自己的已读和未读清除仍然正常。
- 输入区的“普通消息”可打开设备选择，选择后显示“私密发送”；文字及回形针菜单中的媒体、文件、链接均沿用该模式。再次点击可由用户明确切回普通模式。初次提交要求所选接收设备在线；失败不会自动降级。
- 私密消息直接用接收设备公钥封装，无需提前发起密钥交换，不使用独立 `Exchange` 接口的会话密钥。每个媒体文件有独立随机密钥，该密钥包含在加密正文中，只有本次选中设备及发送端本机能够解开。安全码用于核对设备身份，不是文件密钥。
- 私密音视频播放期间会使用本地明文临时文件，正常结束后清理；崩溃或文件占用可能遗留，主动“另存为”的明文会保留。链接预览由发送端访问目标网站；E2EE 不隐藏这次访问。密钥保存、多设备历史和未提供前向保密等边界见 [E2EE 协议说明](../../docs/CLIENT_E2EE.md)。
- 表情使用 8×8 网格，选中的表情插入当前光标/选区位置。
- 左侧聊天图标显示所有会话的未读总数，通讯录显示待处理的入站好友申请数，超过 99 显示 99+。
- `contact.changed` 事件触发联系人刷新；重连、返回前台和后台自动校验也会恢复状态。设置菜单中的手动检查更新仅供排障，正常使用无需点击同步。
- UI 已拆分为登录页、导航/会话列表、聊天面板、隐私设置与表情面板。加解密/安全存储独立于展示组件。

本机 Go ABI 和 Docker 端到端测试覆盖好友事件、密文收发、双方安全码一致、身份变更阻断、重试密文不变及历史密文恢复。Go 单测验证签名、密文和上下文篡改被拒绝。macOS 原生集成测试已验证 Keychain 写入及重新读取。Windows 的系统安全存储及原生构建仍需在 Windows 环境验证。

## 媒体验收

先用 Python 3 和 FFmpeg 生成合成素材。以下测试使用独立账号，保留测试数据，不操作已有用户；原生测试通过压缩素材定义在沙箱内创建临时文件，不扩展应用文件访问权限：

```sh
python3 tool/prepare_media_fixtures.py /path/to/fixtures
dart run tool/media_smoke.dart "$PWD/native/libairim.dylib" /path/to/fixtures
flutter test integration_test/media_playback_test.dart -d macos --dart-define-from-file=/path/to/fixtures.defines.json
```

收发测试覆盖普通与 E2EE 附件、重试幂等、跨片下载一致性、错误密钥拒绝、服务端不暴露私密文件名及链接图标保留。原生测试检查四种图片解码、GIF 多帧和视频/音频播放、暂停及跳转。Windows 对应测试需在 Windows 主机执行。
