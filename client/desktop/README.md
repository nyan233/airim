# AirIM 桌面客户端

Flutter 实现 Windows x64 和 macOS 原生客户端，使用微信式三栏布局。Dart FFI 在独立 isolate 中调用现有 Go 核心的 C ABI，以 Protobuf 交换请求、响应和事件。不会绕过核心直接实现另一套 HTTP/MQTT 客户端。

已接入：账号注册/登录/退出、恢复设备会话、会话搜索、好友申请/接受/拒绝、私聊、建群/邀请成员/群聊、文字与 Unicode 表情、历史分页、实时/离线同步、未读数、已读状态、右键复制/撤回、发送失败提示与幂等重试。Enter 发送，Shift+Enter 换行；中文输入法正在组词时不截获 Enter。左下角同步按钮也用于重试核心持久化的待发送消息。

图片、文件、语音和视频目前只展示类型占位，不支持上传、预览或通话；私聊文字已支持端到端加密。应用关闭会保留登录状态；退出账号使用左下角菜单。此版本没有托盘驻留或操作系统通知。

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

## 本地测试

默认网关 `http://localhost:8080`，对应仓库的 Swarm 测试环境。登录页底部可以修改服务器地址。普通聊天账号与后台管理员不同，请在客户端注册账号，不要使用后台 root 凭据。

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
```

原生链路测试覆盖 FFI 内存所有权、事件、UTF-8 文字、好友、消息幂等、已读、撤回、群聊和重新打开状态后的离线补拉。界面测试使用测试替身，验证最小窗口布局、发送失败保留草稿，并输出 `test-artifacts/` 中的截图。

GitHub Actions 的 Desktop client workflow 在 macOS 和 Windows 分别分析、测试和构建应用，成功后上传产物。工作流未运行前不代表两平台产物已验证。

## 会话隐私与实时更新

- 左上角头像直接打开个人资料编辑，左下角设置提供个人资料和黑名单管理。支持编辑昵称、性别、签名和心情；已有头像图片加载失败时显示昵称头像。黑名单可从好友列表添加，也能查看并解除已删除好友的拉黑记录；拉黑限制双方私聊，不影响群聊。
- 会话右上角“会话与隐私”可切换共享已读回执。双方都开启才会共享，关闭后自己的已读和未读清除仍然正常。
- 输入区的“普通”可打开设备选择，选择后显示“私密”；再次点击可由用户明确切回普通模式。私密发送不会在失败后自动降级。安全码、核验、限制及密钥存储见 [E2EE 协议说明](../../docs/CLIENT_E2EE.md)。
- 表情使用 8×8 网格，选中的表情插入当前光标/选区位置。
- 左侧聊天图标显示所有会话的未读总数，通讯录显示待处理的入站好友申请数，超过 99 显示 99+。
- `contact.changed` 事件触发联系人刷新；重连、返回前台和后台自动校验也会恢复状态。左下角按钮仅供手动排障，正常使用无需点击同步。
- UI 已拆分为登录页、导航/会话列表、聊天面板、隐私设置与表情面板。加解密/安全存储独立于展示组件。

本机 Go ABI 和 Docker 端到端测试覆盖好友事件、密文收发、双方安全码一致、身份变更阻断、重试密文不变及历史密文恢复。Go 单测验证签名、密文和上下文篡改被拒绝。macOS 原生集成测试已验证 Keychain 写入及重新读取。Windows 的系统安全存储及原生构建仍需在 Windows 环境验证。
