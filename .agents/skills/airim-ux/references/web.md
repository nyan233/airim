# 浏览器 IM

浏览器 IM 在 [client/web](../../../../client/web/README.md)，使用 Vue 3、TypeScript 和 Vite。管理台是另一套 Vue 2 工程。正式站从 IM 域根路径跳转到 `/static/imweb/`，开发服务器默认在根路径。先确认当前运行的是已登录站点、登录页还是 `?demo=1` 的演示数据。

## 先确认谁持有状态

| 现象 | 检查位置和用户结果 |
| --- | --- |
| 登录、刷新、账号切换 | [Login.vue](../../../../client/web/src/Login.vue) 和 [vault.ts](../../../../client/web/src/core/vault.ts)。区分网络不可用、会话失效、存储不可用。网络恢复允许重试，失效后清除对应登录。旧回调不能覆盖新账号 |
| 两个标签页反复断连 | Web Locks 协调同一设备连接。检查「在此页继续」、原标签页释放和重新接管。两个账号要用独立浏览器上下文。同一账号接管则在同一个上下文开两页 |
| 已登录但会话列表或聊天不更新 | 从 [session.ts](../../../../client/web/src/core/session.ts) 追到 [client.ts](../../../../client/web/src/core/client.ts)、[Worker](../../../../client/web/src/core/worker.ts) 和 [WASM 入口](../../../../client/cmd/airim-wasm/main.go)。由 Worker 持有 Go 核心与 MQTT 连接。核对事件、快照及当前会话，避免 UI 再开一条连接 |
| 发布后空白、刷新加载旧核心 | 检查站点 base、`VITE_RUNTIME_VERSION`、版本目录下的 WASM 与 `wasm_exec.js`、Content-Type 和缓存。核对对象源跟随站点配置。用实际构建验证子路径加载 |
| 发送或切会话出现串图 | [Composer](../../../../client/web/src/Composer.vue)、[附件视图](../../../../client/web/src/AttachmentView.vue) 和 [媒体适配](../../../../client/web/src/core/media.ts)。检查草稿、进度、预览 URL 与下载结果归属。切换会话、撤回和退出后清理失效资源 |

## 交互回归

- 正式登录失败后检查密码清除和重试路径。离线演示只能验证界面与模拟状态，不能证明持久登录、真实消息投递或附件权限。
- 在 [会话列表](../../../../client/web/src/ChatList.vue)、[聊天](../../../../client/web/src/Conversation.vue) 和 [通讯录](../../../../client/web/src/Directory.vue) 间切换，覆盖中文输入法回车、草稿恢复、未读标记、滚动位置、撤回和弹窗焦点。用窄窗口检查返回路径与长文件名。
- 真实登录分支与演示分支分别核对。涉及客户端密钥或多端能力时，先查当前平台已接入的方法，再决定显示哪些操作。

## 验证

在仓库根目录使用 `npm --prefix client/web ci` 安装锁定依赖，构建和测试分别用 `npm --prefix client/web run build`、`npm --prefix client/web test`。需要 Go、protoc 和 Playwright 浏览器。[构建脚本](../../../../client/web/scripts/build-core.mjs) 生成 TS 类型与核心资源。可选用 `AIRIM_BROWSER_CHANNEL=chrome` 指定已安装浏览器。

[登录用例](../../../../client/web/tests/login.spec.ts) 与 [聊天用例](../../../../client/web/tests/chat.spec.ts) 可独立运行。[双端联调](../../../../client/web/tests/live.spec.ts) 需 `AIRIM_WEB_LIVE=1`、指向测试网关的 `AIRIM_WEB_GATEWAY` 和两枚未使用的 `AIRIM_TEST_INVITATION_CODES`，会注册测试账号。未开启时会跳过。
