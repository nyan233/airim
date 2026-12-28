# Flutter 界面

[桌面端](../../../../client/desktop/README.md) 和 [移动端](../../../../client/mobile/README.md) 共用 `client/desktop` 工程。以下 Dart 文件相对 [lib/ui](../../../../client/desktop/lib/ui) 定位。先检查共享组件，在输入方式、窗口约束和系统导航的差异处做适配。

## 视觉与交互

- 从 [theme.dart](../../../../client/desktop/lib/ui/theme.dart) 的 `airimTheme`、`AirColors` 和 `Avatar` 开始。通过 `context.air` 读取当前外观的颜色。`rail`、`surface`、`chat` 分别用于导航、列表和聊天区，`selected`、`outgoing` 用于选中行和发出的消息。用 [Web 样式](../../../../client/web/src/style.css) 校对浅色、深色和紧凑布局。分组先用留白和对齐，避免为每条消息或列表行再套卡片。
- 会话行以名称和摘要为主，时间、未读数留稳定位置。用长群名、混排昵称、长链接和大号文字试排。列表摘要可截断，正文可换行并保留选择能力，文件名优先保留扩展名。
- 纯图标操作提供可读名称、提示和可见焦点。手机发送键与表情格沿用现有测试的 44 逻辑像素最小触控范围。选中与未读各有独立标记，避免只靠颜色区分。动画服务于导航或状态变化，尊重系统减弱动画设置。

| 路径 | 桌面端 | 手机端 |
| --- | --- | --- |
| 进入与返回 | `chat_shell.dart`、`shell_lists.dart` 保持导航栏、列表和会话面板的选中项一致 | `mobile_shell.dart` 从聊天、通讯录或我进入独立页面，返回恢复列表位置与当前账号的会话草稿 |
| 输入与发送 | `conversation_pane.dart` 用 Enter 发送、Shift+Enter 换行。输入法组词时让输入法处理 Enter，发送后检查焦点 | Enter 换行，点按钮发送。键盘弹起、多行输入、切表情和横竖屏变化时检查输入区、安全区与末条消息 |
| 操作消息 | 右键菜单、文本选择与键盘焦点都要可用 | 长按菜单，关闭后留在当前会话。键盘、底部面板与系统返回按层退出 |
| 表情 | `emoji_picker.dart` 沿用八列网格，插入光标处或替换选区 | 按可用宽度排列可滚动网格，选择后保持草稿和插入位置 |
| 资料与设置 | 左上角头像打开资料编辑，左下角设置提供资料、黑名单和账号入口 | 从「我」进入，窄屏表单可滚动，键盘弹起后仍能保存和取消 |

## 专项检查

- **登录与注册**　在 `login_page.dart` 检查两种模式切换。注册输入一次性 16 位十六进制邀请码，支持粘贴。登录不要求邀请码。字段错误靠近输入项，遇到限流保留输入并展示等待时间。
- **资料与头像**　`user_settings.dart`、`avatar_editor.dart` 区分预览和保存。保存头像不提交其他未保存字段。GIF 保留完整动画，检查预览、重新打开和列表头像。失败保留可继续编辑的内容。
- **邀请入群**　`group_invite_dialog.dart` 复用通讯录多选列表，排除已有成员。检查搜索后已选项、无匹配、无可邀请好友、加载失败，以及部分邀请成功后的重试对象。
- **媒体**　`media_composer.dart` 处理选择与提交，`media_bubble.dart` 处理展示，`platform_media.dart`、`platform_playback.dart` 处理原生行为。验证 JPG、PNG、WebP、GIF 多帧、音视频暂停与跳转、文件导出。手动输入链接时校对域名、图标、标题和摘要，预览失败仍可识别原网址。私密内容另查 [聊天与状态](chat.md)。
- **通话**　沿 [calls.dart](../../../../client/desktop/lib/core/calls.dart)、[通话浮层](../../../../client/desktop/lib/ui/call_overlay.dart) 和 [统计面板](../../../../client/desktop/lib/ui/call_stats_panel.dart) 查看状态。覆盖另一台设备已接听、连接中取消、切换摄像头、重连和挂断后资源释放。聊天代理开启时保留 WebRTC 直连提示。真实媒体路径需双设备验证。

## 选择验证

在 `client/desktop` 中执行 `flutter analyze`，按影响选择测试。复现问题时优先在现有 [test](../../../../client/desktop/test) 对应文件增加行为断言。

| 影响面 | 命令 |
| --- | --- |
| 桌面布局、搜索、注册、未读、输入 | `flutter test test/widget_test.dart test/ui_polish_test.dart` |
| 手机导航、键盘、草稿和资料 | `flutter test test/mobile_shell_test.dart test/mobile_chat_test.dart test/mobile_settings_test.dart` |
| 账号、资料、头像、群邀请 | `flutter test test/account_catalog_test.dart test/user_settings_test.dart test/avatar_editor_test.dart test/group_invite_test.dart` |
| 通话、视频设置、统计与代理 | `flutter test test/calls_test.dart test/call_settings_test.dart test/call_stats_test.dart test/desktop_proxy_test.dart` |
| 媒体选择、传输 | `flutter test test/platform_media_test.dart test/media_transfers_test.dart` |

参考已有用例，桌面看 760×560 和 1120×760，手机看 320×640 带软键盘和 390×844。窄屏检查溢出与触控，大屏检查阅读宽度与对齐。涉及系统选择器、播放或软键盘时按平台文档选用 [原生集成测试](../../../../client/desktop/integration_test)。区分组件测试、模拟器和真机结果。真实服务测试会创建账号或消费邀请码，先确认使用的是获准的测试数据与环境。
