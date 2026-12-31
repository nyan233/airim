# 版本与发布

AirIM 使用[语义化版本](https://semver.org/lang/zh-CN/) `MAJOR.MINOR.PATCH`，发布标签为 `vX.Y.Z`。0.x 阶段 MINOR 版本可包含不兼容改动；从 1.0.0 起严格遵循 SemVer。预发布标签（如 `v0.2.0-rc.1`）只用于测试，不作为商店或安装器的版本字符串：Apple 要求三段数字版本，MSI 只比较前三段。

同一个发布标签对应整个仓库：服务端镜像、Web、管理台、桌面端、移动端和 Go 核心一起发布。

## 版本号写在哪里

| 位置 | 当前值 | 用途 |
| --- | --- | --- |
| git 标签 | `v0.1.0` | 发布版本的唯一事实来源 |
| [`client/desktop/pubspec.yaml`](../client/desktop/pubspec.yaml) | `0.1.0+1` | Flutter 构建名与构建号；Android `versionName`/`versionCode`、iOS/macOS `CFBundleShortVersionString`/`CFBundleVersion`、MSI 前三段版本 |
| [`client/desktop/lib/core/app_version.dart`](../client/desktop/lib/core/app_version.dart) | `0.1.0`、构建号 `1` | 桌面端与移动端界面显示的版本，需与 `pubspec.yaml` 同步 |
| [`client/web/package.json`](../client/web/package.json) | `0.1.0` | 构建时注入网页版设置页的版本号 |
| [`service/adminweb/package.json`](../service/adminweb/package.json) | `0.1.0` | 构建时注入管理台登录页的版本号 |
| [`client/version/version.go`](../client/version/version.go) | `0.1.0` | Go 客户端的默认版本，TUI 用 `-version` 查看；可用 `-ldflags -X` 覆盖 |
| 部署环境变量 `AIRIM_VERSION` | 与标签一致 | 服务端镜像与部署版本 |

构建号 `N` 是每次发布单调递增的整数，不随版本重置，可用连续累加的发布序号或 CI 运行号等稳定递增来源，但必须保证下一个发布包的 `N` 大于上一个。Android `versionCode` 与 iOS `CFBundleVersion` 取自 `N`；MSI 比较时忽略 `+N`，同版本安装包会替换旧程序，若要阻止回退需提高前三段版本号之一。

## 更新日志

根目录 [`CHANGELOG.md`](../CHANGELOG.md) 面向用户，采用 Keep a Changelog 结构：

- 顶部保留 `## [未发布]`，功能合入时在此记录；发布时改为 `## [X.Y.Z] - YYYY-MM-DD`，并在顶部补回新的 `## [未发布]`。
- 分节使用 新增 / 变更 / 修复 / 安全 / 移除，同节内按端归类（桌面端、移动端、网页版、终端、管理台、服务端与基础设施）。
- 只写用户可感知的变化与升级注意事项，不写内部重构和依赖升级；破坏性改动或需要用户操作的变更写入「升级须知」。
- 提交信息使用 Conventional Commits（`feat(scope): ...` 等），可用来整理草稿，但发布前需改写成用户可读的中文条目。
- GitHub Release 正文摘取对应版本小节，并附上构建产物。

## 发布步骤

1. 整理 `CHANGELOG.md`：补充 `[未发布]` 条目，确定版本号 `X.Y.Z` 与日期。
2. 同步版本号：`pubspec.yaml` 写为 `X.Y.Z+N`（`N` 递增），同步 `app_version.dart`、两份 `package.json` 与 `client/version/version.go`。
3. 按影响运行测试与构建：Go 各模块测试、`flutter analyze`/`flutter test`、网页版与管理台构建及测试，确认 CI 通过。
4. 提交改动，创建并推送标签：`git tag -a vX.Y.Z -m "AirIM vX.Y.Z"`、`git push origin vX.Y.Z`。
5. 构建并分发产物：Windows 安装器为 `AirIM-X.Y.Z-x64.msi`；Android APK 默认产出 `app-<abi>-release.apk`；macOS 分发 `.app`；网页版与管理台由镜像随服务端一起发布。
6. 创建 GitHub Release，正文复制对应更新日志小节，上传各端产物；服务端部署使用同一版本的 `AIRIM_VERSION`。
7. 下一个周期从新的 `[未发布]` 开始记录。

## 标识约定

以下标识一旦发布不再更改，避免破坏覆盖安装、商店记录或本地数据：

- 客户端应用 ID：`io.github.nyan233.airim`（Android `applicationId`/`namespace`、iOS 与 macOS bundle id、Linux GTK `APPLICATION_ID`，测试 target 使用 `.RunnerTests` 后缀）。
- Windows 安装器 UpgradeCode：`55A33F53-26F8-4D97-85C7-8567E43376BA`；可执行文件名为 `airim.exe`，安装器显示名为 `AirIM`，资源中的 `CompanyName`/`ProductName` 为 `io.github.nyan233`/`airim`，应用数据目录为 `%APPDATA%\io.github.nyan233\airim`。
- Flutter Dart 包名：`airim_app`（目录仍为 `client/desktop`，同时包含移动端工程）。
- 原生与 Dart 之间的 MethodChannel 名（`airim/notifications`、`io.github.nyan233.airim/state`）及 Windows 通知 AUMID `io.github.nyan233.airim` 使用新标识，不再兼容旧值。

### 从早期测试包升级

早期测试包使用 `io.airim` 应用标识、`airim_desktop.exe` 可执行文件和 `%APPDATA%\io.airim\airim_desktop` 数据目录。新版本改用 `io.github.nyan233.airim`、`airim.exe` 与 `%APPDATA%\io.github.nyan233\airim`，不再读取旧目录；需要保留本机数据时，先完全退出客户端，再把旧目录内容复制到新目录。

Android 旧包 `io.airim.airimDesktop` 与新包 `io.github.nyan233.airim` 属于不同应用。Apple 平台更换 bundle ID 时签名、数据容器和钥匙串访问也需要重新确认。
