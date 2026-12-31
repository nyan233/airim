# 更新日志

本文件记录 AirIM 面向用户的版本变化。格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号遵循[语义化版本](https://semver.org/lang/zh-CN/)。版本规则与发布步骤见 [docs/RELEASE.md](docs/RELEASE.md)。

## [未发布]

## [0.1.0] - 2026-12-31

首个公开发布版本。

### 新增

**桌面端（Windows、macOS）**

- 注册登录、个人资料与头像、联系人与黑名单、好友申请。
- 私聊与群聊的文字、图片、GIF、视频、音频、文件和链接消息，支持撤回、离线补拉与多设备同步。
- 私密发送逐消息端到端加密，可选择接收设备并核验身份密钥指纹。
- 朋友圈、机器人会话（流式回复与命令菜单）、一对一语音和视频通话。
- 系统通知与托盘常驻、通知偏好、媒体缓存管理、SOCKS5 代理与自定义 DNS 解析。

**移动端（Android、iOS）**

- 与桌面端共用通信核心，支持相册和文件分享、扫一扫加好友、朋友圈、通话与系统通知。
- 聊天通知按会话合并；回到前台后自动重连并补拉消息。
- 支持可选的 Firebase 离线推送，未配置时继续使用 MQTT 提醒。

**网页版**

- 登录状态恢复、通讯录，以及私聊和群聊的文字、图片、文件收发。
- 通知按会话合并并协调多个标签页。
- 内置可打包为单个离线 HTML 文件的演示模式。

**终端（TUI）与 Go 核心**

- 通过命令注册登录、聊天、收发附件、发布朋友圈和使用机器人。
- 设备会话与本地消息缓存保存在独立状态文件中，支持断线重试和离线同步。
- 提供 C 与 WebAssembly 绑定，Go 核心可被桌面、移动和浏览器宿主复用。

**管理台（adminweb）**

- 管理员账号与角色权限、邀请码管理、接口限流覆盖。
- 定时任务、对象存储配置、设备查询与推送测试。
- 按请求 ID 查询日志与调用链、SQL 控制台和监控入口。

**服务端与基础设施**

- 业务服务：`user`、`contact`、`message`、`group`、`media`、`key`、`timeline`、`bot`、`call`、`syspush`、`admin`。
- 消息按会话内递增 `msg_id` 持久化，经 MQ 与 MQTT 定向通知，设备按独立同步游标补拉；重试沿用 `client_msg_id` 保证幂等。
- 附件经授权直传 S3，支持普通加密存储与客户端 E2EE 媒体存储。
- 基础设施服务：`gateway`、`metakv`、`storage`、`mq`、`mqtt`、`permission`、`cronjob`，以及 PostgreSQL 分库分表、Valkey 会话与限流、日志和指标监控。
- 提供 Docker Swarm 部署清单与 Traefik 入口。

### 变更

- 客户端应用标识统一为 `io.github.nyan233.airim`（Android `applicationId` / `namespace`，iOS 与 macOS bundle id，Linux `APPLICATION_ID`）。
- Windows 可执行文件更名为 `airim.exe`，窗口与安装器显示名统一为 `AirIM`，应用数据目录改为 `%APPDATA%\io.github.nyan233\airim`；文件属性与安装器快捷方式同步更新。
- 原生通道与 Windows 通知 AUMID 同步改为新标识 `io.github.nyan233.airim`。
- 版本号从 `0.1.0` 开始，并启用本更新日志；客户端界面与登录页展示版本号。

### 升级须知

- 应用标识、Windows 可执行文件名与本地数据目录随本次更名变化。Windows 旧目录 `%APPDATA%\io.airim\airim_desktop` 中的记录可在完全退出客户端后复制到 `%APPDATA%\io.github.nyan233\airim`；Android 与 Apple 平台的旧包数据不会自动迁移，需要卸载旧包后重新安装。

[未发布]: https://github.com/nyan233/airim/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/nyan233/airim/releases/tag/v0.1.0
