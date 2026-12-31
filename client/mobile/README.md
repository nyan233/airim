# AirIM Android / iOS 客户端

移动端与 Windows、macOS 共用 `client/desktop/` 内的 Flutter 项目和 Go 通信核心。目录名保留以兼容原有桌面构建路径，移动端不是独立维护的聊天实现。Android 最低 API 24，iOS 最低 15.0。

设备状态和失败消息由 Flutter 在应用私有目录的 SQLite 中管理，旧 PB 快照只在首次迁移时导入。Go 通信核心通过 C 接口接收初始状态并向 Dart 通知变更。详见[宿主存储](../../docs/CLIENT_CORE.md#宿主存储)。

从「我 → 媒体缓存 → 个人头像」可查看和清理[头像缓存](../../docs/CLIENT_IMAGE_CACHE.md)。好友头像在群聊、成员列表和朋友圈中复用。磁盘缓存不限总容量，连续 15 天未使用后过期，聊天附件仍由用户手动清理。

点发送后立即显示本地气泡，可继续输入下一句。附件上传时点半透明圆环可取消单项，失败后在原消息旁重试。返回会话列表或打开另一个聊天不会取消任务。后发的文字可能先于大附件到达。系统终止应用后，尚未上传完成的附件可能需要重新选择。

手机使用“聊天 / 通讯录 / 朋友圈 / 我”底部导航，点会话进入聊天页，返回后保留列表位置、未发送草稿、私密模式和失败重试标识。消息长按可复制或撤回，表情为可滚动网格；输入框随键盘缩放，手机 Enter 换行，按钮发送。「我」里的个人资料、二维码、设置及其子页支持页面转场和边缘侧滑返回。点击单聊标题或消息头像进入资料，返回后保留原聊天位置。

聊天列表可筛选未读、群聊和置顶，搜索时覆盖所有会话。在输入区点图片或文件夹直接选附件，点加号可打开完整菜单。键盘弹出时，表情、加号、输入框和发送按钮放在同一行。向上翻阅后，点向下箭头回到最新消息。外观默认跟随系统，也可以在登录页或「我 → 设置 → 外观」切换浅色和深色，选择保存在本机。

在好友单聊中打开右上角的会话菜单，选择[语音通话或视频通话](../../service/call/README.md)。开启「私密发送」后也能拨打，通话不会改变消息加密设置。

Android 后台在线时可在[来电通知](../../docs/CALL_NOTIFICATIONS.md)中接听或拒接。亮屏解锁时，客户端请求让自定义来电横幅持续到本次呼叫被处理或超时，最长 30 秒。对方取消或其他设备接听后操作立即撤掉。无需授予跨应用悬浮窗权限。通话期间可在通知栏挂断。可在「通知设置」开启「锁屏隐藏通话联系人」。通话采集期间使用媒体前台服务，通话结束后停止。

锁屏或息屏时，允许全屏通知后可以亮屏显示独立来电页。已授权麦克风的语音来电可直接接听和挂断，视频来电先解锁再接听。在「通知设置 → 锁屏来电」检查全屏权限。小米用户还要在「小米锁屏权限」允许「锁屏显示」和「后台弹出界面」。系统勿扰、设备休眠策略和断网都可能影响亮屏。

支持画中画的 Android 手机在拨号或接听后上滑回到主屏，会显示可拖动的通话小窗。点小窗可展开通话或挂断。语音时显示联系人和时长，视频时显示对方画面。系统未允许画中画时仍可用通知栏控制通话。

从「我 → 个人背景」选择配色、图案或静态照片。照片按 5∶2 横幅裁剪，只上传裁剪结果。保存后能看资料的人都能看到背景，包括非好友。头像始终位于背景图下方。「我」右上角可直接出示二维码。

从「我」点头像进入个人资料，再点「更换头像」。在正方形内拖动图片，用双指或滑块缩放，点「重置」可恢复居中取景。保存时只上传裁好的 1024×1024 PNG，其他资料草稿不受影响。GIF 单独预览并保留原始动画，不做静态裁切。

相册图片和视频使用系统选择器，文件和音频使用文件选择器。HEIC/HEIF 识别为图片，实际解码取决于系统支持，不支持时可导出查看。文件通过系统“分享 / 存储”菜单导出。私密附件导出得到明文，选定的接收应用及系统分享缓存可能保留其副本。Android 若在相册选择期间销毁了进程，重启后提示重新选择，不会把恢复的文件自动发送到另一个账号或会话。

在「通知设置」中允许系统通知。Android 退到后台或锁屏后继续复用 MQTT，用户可在手机系统中自行决定是否允许驻留。进程被冻结、断网或被回收时，实时提醒可能中断。iOS 退到后台暂停 MQTT。两端恢复后自动重连并补拉，聊天通知按会话合并，显示最新摘要和未读数。

[离线提醒](../../docs/SYSTEM_NOTIFICATIONS.md#部署与验证)需要在应用构建和服务部署时配置同一 Firebase 项目，再由用户开启。Android 需要设备支持 Google 推送，iOS 需要匹配的推送签名和 APNs 凭据。默认构建无需配置 Firebase。

## Android

从聊天或通讯录的「+ → 添加朋友」进入「扫一扫」。允许使用摄像头后，将 AirIM 个人二维码放入画面即可预览资料。也可以点「识别图片」从相册选择。「我的二维码」可分享，或通过系统文件选择器保存 PNG。离开扫码页后释放摄像头。

需要 Flutter 3.50.3、Go（版本见 `../go.mod`）、JDK 21、Android SDK 36、Build Tools 36.0.0 和 NDK 28.2.13676358。媒体插件还会使用 SDK 35，首次构建会获取缺少的 SDK、Flutter/Gradle/插件依赖。可通过 `ANDROID_HOME` 与 `JAVA_HOME` 指定 SDK 和 JDK，或用 `flutter config --android-sdk ... --jdk-dir ...` 配置。

```sh
cd client/desktop
flutter pub get
bash tool/build_android.sh
# 开发时也可以连接设备直接运行
flutter run -d <device-id>
```

脚本和移动端 CI 默认只构建 ARM64 压缩 APK，适用于常见的 Android 手机。文件位于 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`，CI 下载项为 `airim-android-arm64-v8a`。可以用 `adb -s <device-id> shell getprop ro.product.cpu.abi` 查询设备架构。

| 目标 | 构建命令 | 输出文件 |
| --- | --- | --- |
| ARM64 | `bash tool/build_android.sh` | `app-arm64-v8a-release.apk` |
| x86_64 模拟器 | `bash tool/build_android.sh --x86_64` | `app-x86_64-release.apk` |
| 两种架构分别打包 | `bash tool/build_android.sh --all-abis` | 上述两个 APK |
| 两种架构共用一个包 | `bash tool/build_android.sh --universal` | `app-release.apk` |

架构选项放在脚本的第一个参数，其余参数会传给 Flutter。Windows 在 `client/desktop/` 下执行 `flutter build apk --release --split-per-abi --target-platform=android-arm64` 可得到相同的默认包。构建 x86_64 或两种架构时，将目标改成 `android-x64` 或 `android-arm64,android-x64`。构建通用包时选择两种架构并去掉 `--split-per-abi`。

手动运行 Mobile clients 工作流时，勾选 `include_x86_64` 会额外生成 `airim-android-x86_64`。分包与通用包使用相同的构建号，便于本地同签名覆盖安装。切换构建方式后按本次命令的输出文件名取包，目录里可能还留有旧包。

Release APK 默认压缩原生库，下载文件更小，安装时 Android 会额外解压一份原生库。希望设备从 APK 直接加载原生库时，运行 `AIRIM_COMPRESS_APK=0 bash tool/build_android.sh`。PowerShell 在构建前设置 `$env:AIRIM_COMPRESS_APK='0'`，完成后用 `Remove-Item Env:AIRIM_COMPRESS_APK` 恢复默认。两种模式的输出文件名相同。

Gradle 在 Linux 和 macOS 调用 `client/mobile/build-android.sh`，在 Windows 调用 `client/mobile/build-android.ps1`，Go 动态库使用 16 KiB 页对齐。当前 release APK 使用本地调试签名便于安装，正式分发前应配置自己的发布签名。Android 禁用应用数据云备份及设备迁移，以避免复制会话状态与设备密钥。

Android 和 iOS 使用 Flutter `video_player` 播放下载后的音视频文件。Android 由 Media3 ExoPlayer 解码，iOS 由 AVFoundation 播放。Windows、macOS 和 Linux 继续使用 `media_kit`。

## iOS

需要完整 Xcode、iOS SDK 和 CocoaPods；模拟器运行还需要安装对应运行时。

```sh
cd client/desktop
flutter pub get
bash tool/build_ios.sh --simulator --debug
# 构建不带签名的真机产物：
bash tool/build_ios.sh --release --no-codesign
# 通过 Xcode 配置开发团队并签名后，才可安装到真机：
open ios/Runner.xcworkspace
```

Xcode 构建阶段自动生成当前目标的 Go 静态库，链接并保留 C ABI 导出符号。支持真机 arm64、模拟器 arm64 / x86_64；Dart 从进程中加载符号。iOS 使用设备专属 Keychain，应用状态目录排除 iCloud/Finder 备份；JSON 解析在 iOS 使用不依赖 JIT 的兼容实现。

## 语言和连接

登录页和「我 → 设置 → 语言」可选择跟随系统、简体中文或英文。语言切换保留当前会话和草稿。资源与错误码映射见[网关和语言](../desktop/README.md#网关和语言)。

网关在构建时确定，旧版保存的服务器设置不再生效。Android 默认使用 `http://10.0.2.2:8080`（模拟器访问宿主），iOS 模拟器默认使用 `http://localhost:8080`。真机运行或打包时，将示例域名换成设备可访问的网关。

```sh
flutter run -d <device-id> --dart-define=AIRIM_GATEWAY=https://im.example.org
bash tool/build_android.sh --dart-define=AIRIM_GATEWAY=https://im.example.org
bash tool/build_ios.sh --release --no-codesign --dart-define=AIRIM_GATEWAY=https://im.example.org
```

手机和桌面端默认使用系统 DNS。按[原生客户端 DNS 配置](../README.md#原生客户端-dns-配置)在本机填写自定义 DoH 地址 `AIRIM_DOH_URL` 或腾讯解析凭据 `AIRIM_TENCENT_HTTPDNS_TOKEN`，使用 `--dart-define-from-file` 构建。两项互斥。

网关可达之外，登录返回的 MQTT 地址及对象域也必须能从设备访问。真机联调建议使用 `https://im.example.org`、`wss://rt.example.org/mqtt` 和 `https://objects.example.org` 这类可访问的同后缀域名。Android 通过 ADB 连接本机测试环境时，也可转发本仓库默认端口：

```sh
adb -s <device-id> reverse tcp:8080 tcp:8080
adb -s <device-id> reverse tcp:8333 tcp:8333
adb -s <device-id> reverse tcp:17748 tcp:17748
```

随后可在运行或构建时传入 `--dart-define=AIRIM_GATEWAY=http://localhost:8080`，使现有本地环境广告的 loopback MQTT 和 S3 入口地址也可达。此配置只用于本地测试；生产部署使用 HTTPS / WSS。本地调试的 HTTP 支持已在平台工程中配置。

## 验证

启用真实服务测试前，准备五个不同的一次性邀请码并用逗号分隔。测试按顺序将前两个用于消息、接下来的两个用于媒体、最后一个用于头像。只运行消息测试时需要两个码。

```sh
cd client/desktop
flutter analyze
flutter test
# 不需要后端，验证打包后的 Go 库及运行时状态：
flutter test integration_test/mobile_native_core_test.dart -d <device-id>
# 需要运行中的服务，会创建独立测试账号并保留测试状态：
flutter test integration_test/mobile_runtime_smoke_test.dart -d <device-id> \
  --dart-define=AIRIM_MOBILE_LIVE_TESTS=true \
  --dart-define=AIRIM_TEST_INVITATION_CODES="$AIRIM_TEST_INVITATION_CODES" \
  --dart-define=AIRIM_TEST_GATEWAY=http://localhost:8080
# 一次安装验证 FFI、安全存储及上述可选的真实服务测试：
flutter test integration_test/mobile_validation_test.dart -d <device-id> \
  --dart-define=AIRIM_MOBILE_LIVE_TESTS=true \
  --dart-define=AIRIM_TEST_INVITATION_CODES="$AIRIM_TEST_INVITATION_CODES" \
  --dart-define=AIRIM_TEST_GATEWAY=http://localhost:8080
# 真实引擎下的界面、系统键盘和表情截图（使用隔离的本地界面数据）：
flutter drive --no-dds --driver=test_driver/mobile_ui_driver.dart \
  --target=integration_test/mobile_ui_test.dart -d <device-id>
```

界面测试默认要求模拟器开启屏幕键盘；截图默认保存在 `test-artifacts/mobile-native/`，可用 `AIRIM_SCREENSHOT_DIR` 分别保存各平台结果。Xcode 27 使用 Device Hub，需在其键盘设置中关闭模拟硬件键盘；若只能使用硬件键盘，可传 `--dart-define=AIRIM_TEST_SOFTWARE_KEYBOARD=false` 检查导航、草稿、表情和资料，但该模式不会验证软键盘遮挡，也不生成键盘截图。`--no-dds` 避开当前本机测试环境中的调试服务连接问题。

Widget 测试覆盖 320 / 390 宽度、键盘高度变化、返回和滚动位置、账号路由隔离、已读可见性、失败保留草稿、E2EE 不降级，以及系统选择/分享适配。模拟键盘的 widget 截图不是实际系统键盘截图。移动端 CI 分别构建 Android APK 和无签名 iOS 应用；真机权限、相册系统 UI 和正式签名仍需对应设备及开发者身份验证。
