# 机器人服务

`bot` 是业务服务，默认 RPC 端口为 `9721`。HTTP 请求统一使用 `POST /api/<service>/<method>`。完整字段见 [bot PB](../../pb/bot/api.proto)、[message PB](../../pb/message/api.proto) 和 [设计文档](../../docs/BOT_PLATFORM.md)。

[Flutter 机器人入口与操作说明](../../client/desktop/README.md#机器人) 涵盖私聊和群聊授权、同步菜单及分块回复。

| 调用方 | HTTP Header | 可以做什么 |
| --- | --- | --- |
| 平台管理员 | `ADMIN_SESSION_ID` | 通过 `admin` 创建或停用商户、封禁机器人、查询或重试投递 |
| 商户 | `MERCHANT_SESSION_ID` | 创建机器人、更新简介、配置回调、上架、管理邀请码、轮换凭证和查询投递 |
| 机器人程序 | `BOT_TOKEN` | 查询授权会话、上传附件、主动发送、写入多块消息、注册命令和菜单 |
| IM 用户 | `IM_SESSION_ID` | 浏览市场、预览邀请码、安装、管理权限、交互、拉取消息和停止生成 |

每次只带一种凭证。请求体里的 `session_token` 不参与 HTTP 认证。`bot/MerchantLogin` 无需凭证，返回的商户会话有效期为 12 小时，`bot/MerchantLogout` 可提前注销。机器人账号没有可用的 IM 密码。

## 本机演示

从仓库根目录执行。先启动 AirIM 服务，至少需要数据库、元数据、服务发现、网关及其限流依赖、MQ、MQTT、user、contact、group、message 和 bot。完整依赖见 [Compose](../../infra/deploy/compose.yaml)。测试附件需为 media 配置 `AIRIM_MEDIA_STORAGE_KEY`。

1. 开发时让 **bot 进程与回调程序处于同一网络命名空间**，启动 bot 前给它设置 `AIRIM_BOT_DEV_WEBHOOK=http://127.0.0.1:38104/hook`。仅这个精确地址允许明文回环访问。容器里的 `127.0.0.1` 指向容器本身，容器部署可改用外部可达的 HTTPS 回调并给演示程序传 `-webhook https://…/hook`。
2. 管理员通过 `admin/CreateMerchant` 开通测试商户。需要 `admin.bots.write` 权限，请求示例如下。密码请自行生成并保管。

```json
{"account":"example_shop","name":"演示商户","password":"<独立商户密码>","reason":"本地流式消息测试"}
```

3. 将测试商户账号和密码分别放入 `AIRIM_DEMO_MERCHANT`、`AIRIM_DEMO_PASSWORD`。下面的命令会创建并公开上架一个演示机器人，注册 `help` 命令和测试按钮，并在回环端口上验签、输出 SSE。每次新建都要使用尚未占用的用户名。如果已有机器人，可只设置它的 `AIRIM_DEMO_SECRET` 为创建时的 `webhook_secret`，此时程序只启动回调监听。

```sh
go -C service/bot run ./cmd/demo -gateway http://127.0.0.1:8080 -username echo_test
```

4. 在另一个终端运行 TUI。先用 `/login 账号 密码` 登录 IM，随后从 `/bots` 复制机器人 ID。

```sh
go -C client run ./cmd/airim-tui -gateway http://127.0.0.1:8080
```

```text
/bots
/bot-add <bot_id> all
你好
/bot-menu
/bot-run help
/bot-click demo
/history
```

`/bot-add` 成功后自动打开私聊。每次回复占一条消息，末尾的 `▌` 表示仍在接收。使用 `/stop <msg_id>` 停止自己触发的回复。下次启动时可用 `-bot echo_test` 直接打开已安装的机器人。

## 安装和权限

- 默认不上架。商户用 `CreateInvitation` 生成指定机器人的邀请码，默认一次、七天有效。`scope` 可选 `private` 或 `group`，也可不限。`DisableInvitation` 禁用剩余次数。`SetListing` 的 `listed` 控制市场可见性，`disabled` 控制可用性。下架保留现有安装。
- `/bot-invite <code>` 仅预览，`/bot-invite <code> all` 确认安装。`/mybots` 查询私聊安装，`/bot-use <username>` 选中。`/bot-mode mention` 切换权限，`/bot-remove` 卸载。
- 群主或管理员先进入群，再执行 `/bot-add <bot_id> mention group` 或 `/bot-invite <code> mention group`。群内用 `/mybots group` 列出安装，`/bot-use <username> group` 选中，`/at 你好` 生成真正的富文本提及。单纯输入 `@昵称` 不算提及。
- 显式选择 `none`、`mention`、`all`。`none` 禁止消息、命令和按钮回调，仍可收到安装状态变化。`mention` 只给出结构化 @ 以及用户主动选择的命令和按钮。`all` 额外允许新消息，需机器人创建时声明 `can_read_all`。历史不补发。
- `send` 单独授权主动发送。例如 `/bot-mode none send` 允许通知机器人主动发言，前提是机器人声明了 `can_send_message`。每次修改都完整替换这两项授权。直接响应当前事件无需主动发送权限。消息服务仍校验好友关系、黑名单或群内发言权限。
- 只有 `bot` 内部调用才能创建机器人关系、以机器人身份上传和写入多块消息。商户拿到的是按商户和对象类型分域的 HMAC 标识。`ListMyInstallations` 只返回当前机器人的授权目标，不能直接用 IM 用户 ID 或群 ID 发送。

## 消息与回调

`message` 在写消息的事务内记录待发布事件，随后发布到 `bot.messages`。`bot` 启动时注册订阅，按安装、事件和权限版本去重。实际调用前再次检查源消息。机器人自己的消息、E2EE 密文和含原始联系人 ID 的名片不会转给商户。富文本提及先校验目标，再转换为纯文字。安装变化通过 `installation.created`、`installation.updated` 和 `installation.removed` 下发。

生产环境只接受公网 HTTPS 的 443 端口，禁止重定向。验签使用创建或轮换时一次性返回的 `webhook_secret`。`X-AirIM-Timestamp` 为 Unix 秒，`X-AirIM-Nonce` 每次尝试重新生成，`X-AirIM-Signature` 为以下结果。

```text
hex(HMAC-SHA256(webhook_secret, timestamp + "\n" + nonce + "\n" + raw_request_body))
```

先验签、验时间窗，再按 nonce 和 `event_id` 去重。连接失败、429 和服务端错误会退避重试，最多自动尝试六次。`admin/ListBotDeliveries` 和 `admin/RetryBotDelivery` 分别需要 `admin.bots.read` 与 `admin.bots.retry`。管理员重试需指定 `bot_id`、`event_id` 和 `reason`，只允许重试失败且尚未接收 SSE 的事件。

- `204` 或 `202` 确认收到。普通回复返回 `200 application/json`，正文为 `{"kind":1,"content":{"text":{"text":"收到"}}}`。
- `200 text/event-stream` 启动流式回复。`block` 的 SSE id 从 1 连续递增，写入消息表时转为从 0 开始的块号。同号同内容去重，冲突或跳号中断。每段都要 flush，换行由文本里的 `\n` 控制。
- 主动发送使用 `SendMessage`，或者 `StartStream` 携带 `conversation_id`、`client_msg_id` 和首块，随后调用 `AppendStream` 携带 `stream_id`、`client_block_id` 和下一块，最后调用 `FinishStream`。重试保持请求标识不变。
- 图片、音频、视频、文件先通过 `bot/BeginUpload`、`UploadChunk`、`CompleteUpload` 上传。返回的 `or_` 资源 ID 填入普通的 `content.media.resource_id`。只能引用该机器人上传的资源。服务端使用与普通附件相同的分片、存储加密和下载鉴权。

```text
event: start
data: {}

id: 1
event: block
data: {"kind":1,"content":{"text":{"text":"第一句。"}}}

id: 2
event: block
data: {"kind":1,"content":{"text":{"text":"\n第二句。"}}}

event: done
data: {}

```

`start` 不创建空消息。应用收到 `done` 时正常结束，断流、协议异常、主动停止按异常结束。客户端只看到 `type=end`。首块后满 24 小时停止接受写入，消息服务启动时和每天本地时间零点补扫。

## 运维边界

所有副本共享一把稳定的 32 字节主密钥，可通过 `AIRIM_BOT_MASTER_KEY` 提供 64 位十六进制字符串。未指定时在 metakv 初始化并复用。更换该密钥会改变商户侧标识和回调签名，需与数据一同备份。`AIRIM_BOT_DEV_WEBHOOK` 只用于本地测试。独立部署 message 且暂不运行 bot 时可设置 `AIRIM_BOT_EVENTS=off`，此时不会积压待发事件，也不会补发期间的消息。

当前实现提供 Go 核心和 TUI。GUI、历史读取授权、商户下载用户附件、内联消息按钮和按群独立的菜单配置尚未开放。TUI 会显示附件类型、说明和引用，终端不直接播放媒体。
