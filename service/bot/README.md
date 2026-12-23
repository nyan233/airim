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

3. 将测试商户账号和密码分别放入 `AIRIM_DEMO_MERCHANT`、`AIRIM_DEMO_PASSWORD`。下面的命令会创建并上架一个演示机器人，注册 `help` 命令和测试按钮。程序验签后立即返回 `204`，再用 `reply_token` 分块发送消息。每次新建使用尚未占用的用户名。已有机器人需同时设置 `AIRIM_DEMO_SECRET` 和 `AIRIM_DEMO_BOT_TOKEN`，分别提供回调签名密钥和机器人程序凭证。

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
- `send` 单独授权主动发送。例如 `/bot-mode none send` 允许通知机器人主动发言，前提是机器人声明了 `can_send_message`。每次修改都完整替换这两项授权。使用有效的 `reply_token` 回复用户无需主动发送权限。消息服务仍校验好友关系、黑名单或群内发言权限。
- 只有 `bot` 内部调用才能创建机器人关系、以机器人身份上传和写入多块消息。商户拿到的是按商户和对象类型分域的 HMAC 标识。`ListMyInstallations` 只返回当前机器人的授权目标，不能直接用 IM 用户 ID 或群 ID 发送。

## 消息与回调

私聊发送通过 `user.GetChatPolicy` 返回的 `peer_is_bot` 判断收件人类型。撤回在写事务前通过 `user.GetProfile` 判断，不要求双方仍是好友。确认对端为普通用户时，两种操作都跳过 Bot RPC。旧版 User 省略字段或撤回时资料查询失败，仍由 Bot 服务核验。

`message` 提交后直接调用 `bot.PublishMessage`。Bot 根据消息引用、提及用户和安装权限筛选接收方，去重后直接发布到 MQ。Message 不保存待办，若请求未到 Bot，该通知可能丢失。用户停止流式回复时直接更新正在运行的流，以免取消请求排在该流之后。

回调前，Bot 通过 `message.GetBotVisibleMessage` 读取当前可见的正文。已撤回内容、机器人自己的消息、E2EE 密文和含原始联系人 ID 的名片不会转给商户。富文本提及先校验目标，再转换为纯文字。安装变化通过 `installation.created`、`installation.updated` 和 `installation.removed` 下发。

商户回调使用独立的 [有序订阅](webhook_queue.go)。`bot` 既是 `bot.webhooks.v1` 的发布者，也是订阅者。消息、安装变化、命令和按钮共用 `MurmurHash64(十进制 merchant_id + "/" + bot_id)`。同一机器人的所有会话按 MQ 入队顺序逐条处理，其他机器人可以并行。MQ 只携带投递记录引用。调用前重新检查来源和权限，使用当前商户配置签名。收到 HTTP 回执或请求失败即可处理下一条，商户生成回复的耗时不占用队列。

`bot_deliveries` 保存去重、投递结果和流式取消状态。消息回调只记录消息引用，不保存正文。`PublishMessage` 在 RPC 内直接提交 MQ，每批最多 100 条。安装和交互事件在事务提交后唤醒发布器。MQ 尚未确认的记录保留为 `publishing`，由 Bot 使用原事件 ID 补交。已确认的记录为 `queued`。HTTP 由 MQ 回调触发，发送前以条件更新进入 `sending`。同一事件在 MQ 重投或服务重启时不会再次 POST。进程在标记发送后崩溃可能导致该次通知丢失。

生产环境只接受公网 HTTPS 的 443 端口，禁止重定向。验签使用创建或轮换时一次性返回的 `webhook_secret`。`X-AirIM-Timestamp` 为 Unix 秒，`X-AirIM-Nonce` 每次尝试重新生成，`X-AirIM-Signature` 为以下结果。

```text
hex(HMAC-SHA256(webhook_secret, timestamp + "\n" + nonce + "\n" + raw_request_body))
```

先验签、验时间窗，再按 nonce 和 `event_id` 去重。每个事件最多尝试一次 HTTP。连接失败、超时、429、5xx 和无效响应记为 `dropped`，权限或可见性已失效记为 `skipped`。这些结果与成功一样确认 MQ，放行同一 hash 的下一条。`admin/ListBotDeliveries` 可查看结果。`admin/RetryBotDelivery` 只兼容旧版未接收 SSE 的 `failed` 记录，不能重投 `dropped`。

### 回执与监控

商户可直接返回 `204`，或返回 `2xx` 和 JSON `{"code":0}`。也支持整数 `data_code`。非零业务码、非 2xx、超时或无效 JSON 均记录失败，HTTP 不重试。回执正文最多 64 KiB。旧版 JSON 消息和 SSE 响应均不会写入会话。HTTP 回调最多等待 10 秒。

[Prometheus](../../infra/metrics/README.md) 按 `merchant_id`、`bot_id` 汇总回调。计数器 `airim_bot_webhook_requests_total` 还记录 `http_code`、`data_code` 和 `result`。未收到 HTTP 响应记为 `http_code="0"`，未提供业务码记为 `none`，回执解析失败记为 `invalid`。每个 Bot 最多单列 64 种非零业务码，超出部分归入 `other`。直方图 `airim_bot_webhook_duration_seconds` 记录 HTTP 耗时。

### 回复用户

请求始终使用 `BOT_TOKEN` 认证机器人。最新且可回复的 `message.received` 和 `message.mentioned` 回调在 `data` 中提供 `reply_token` 和 `reply_expires_at_ms`。安装、撤回、命令及按钮事件不签发回复凭证。回调可能因排队而被更新的消息取代，此时仍会通知商户，但省略这两个字段。

同一商户、Bot、发送用户在私聊与群聊之间共用一个回复资格。Bot 接到该用户下一条符合接收权限的消息时，旧 token 立即失效。撤回原消息、发起人停止生成、授权版本变化也会使其失效。有效期从原消息发送时起最多 24 小时。追加、重试、重新连接均不续期。遇到 `BOT_FORBIDDEN` 时停止对应的上游生成，不要把旧内容转发到新 token。

普通回复调用 `POST /api/bot/SendMessage`，例如

```json
{"reply_token":"<回调中的值>","client_msg_id":"answer-1","kind":1,"content":{"text":{"text":"收到"}}}
```

流式回复由商户读取上游 SSE，按顺序发送短请求。同一条流的每一步都带同一个 `reply_token`。

| 接口 | 除 `reply_token` 外的请求字段 |
| --- | --- |
| `StartStream` | `client_msg_id`、首块 `kind` 和 `content`。返回 `stream_id`、`message_id` |
| `AppendStream` | `stream_id`、稳定的 `client_block_id`、本块 `kind` 和 `content` |
| `FinishStream` | `stream_id` |

商户收到第一块再建流，文本直接拼接。相同请求重试使用原幂等键。用户停止生成或 token 失效后禁止继续写入。授权被新消息替换或被撤回时，Bot 立即尝试为原回复补写结束块。自然到期或收尾失败的流由 `message.expire_streams` 补齐。

主动发送仍需 `can_send_message`。用 `conversation_id` 代替 `reply_token`，后续追加和结束只使用主动流的 `stream_id` 及对应业务参数。两条路径不能混用。附件通过 `BeginUpload` 获取分片预签名地址，按片 PUT 后向 `CompleteUpload` 提交 ETag 列表，获得本 Bot 的资源 ID。

## 回复状态与并发

所有 Bot 副本通过 `AIRIM_SESSION_VALKEY_ADDR` 连接同一个 Valkey。Bot 在 `airim:bot:v2:` 下保存当前凭证摘要、回复目标、授权版本、各条流的消息编号和最后确认的块号。回复的有效期从用户发出消息时起算，最长 24 小时。新消息原子替换同一商户、机器人和用户的旧凭证。撤回或停止生成后保留排序标记到原到期时间，防止迟到的事件恢复旧凭证。

同一条流的 `AppendStream` 和 `FinishStream` 共用 Valkey 写入锁，其他流可并行。Bot 拿到锁后调用 Message 写入，返回时再核对凭证、授权版本和锁的归属。已被 Message 接收的块可能在吊销后才返回，这种返回不能推进新流。商户需要保证文本顺序时应顺序发送，超时重试沿用原 `client_block_id`。

Bot 在追加和结束时不访问 PostgreSQL。附件的资源 ID 在上传时写入 Valkey，首次升级时从 Bot 资源表分页补齐。消息正文、块幂等检查和最终落库仍由 Message 负责。Valkey 丢失回复状态后原凭证和流失效，投递历史不会恢复它们。升级前先结束旧流，新版不读取旧的 `bot_streams`。

用隔离的测试实例设置 `AIRIM_SESSION_TEST_VALKEY_ADDR` 后，在本目录运行 `go test -run TestStreamState -count=1 .` 可验证双副本并发、幂等、吊销和权限变更。联测 Webhook 时还需按 `dbtest.Isolate` 准备临时 PostgreSQL 并设置 `AIRIM_TEST_POSTGRES=1`。

## 运维边界

升级时暂停新写入。如需保留旧通知，先让旧版 Message 和 Bot 排空 `message_bot_outbox` 及 `bot.messages` 的旧订阅，停掉旧版投递 worker。新版不会消费旧表和旧订阅。依次更新 MQ、Bot、Message，再恢复写入。保留原 MQ 订阅的 140 秒配置。商户需同步迁移到独立的回复接口。旧版未尝试过的 `pending` 记录会转入新队列，已经尝试过的待重试记录到期后丢弃。

直接发布失败、其他事件提交和手动重发都会唤醒发布器。启动时恢复积压，只有已知记录的租约截止时间或失败重试会安排下一次唤醒，空闲时不做周期扫描。中断的 POST 不再次发送。旧版 Valkey 的 `due` 有序集合停止写入，确认所有旧实例退出且完成收尾后再清理遗留键。

所有副本共享一把稳定的 32 字节主密钥，可通过 `AIRIM_BOT_MASTER_KEY` 提供 64 位十六进制字符串。未指定时在 metakv 初始化并复用。更换该密钥会改变商户侧标识和回调签名，需与数据一同备份。`AIRIM_BOT_DEV_WEBHOOK` 只用于本地测试。独立部署 message 且暂不运行 bot 时可设置 `AIRIM_BOT_EVENTS=off`，此时不会积压待发事件，也不会补发期间的消息。

当前实现提供 Go 核心和 TUI。GUI、历史读取授权、商户下载用户附件、内联消息按钮和按群独立的菜单配置尚未开放。TUI 会显示附件类型、说明和引用，终端不直接播放媒体。
