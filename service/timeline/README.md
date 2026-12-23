# Timeline 朋友圈

[产品规则](../../docs/TIMELINE.md) · [RPC 定义](../../pb/timeline/api.proto) · [TUI 操作](../../client/README.md#朋友圈命令)

## 启动和升级

使用 [Compose 部署](../../infra/deploy/README.md) 或在仓库根目录运行 `go -C service/timeline run ./cmd`。业务服务通过 DNS 发现依赖，RPC 默认端口为 19183。客户端请求发往网关的 `POST /api/timeline/<Method>`，由 `IM_SESSION_ID` 标识会话。`AuthorizeMedia` 只接受 media 服务内部调用。

升级时先更新 user 和 contact，再更新 media 和 timeline，最后更新客户端。user 启动时给偏好表补充拉黑版本并创建事件表，timeline 自动创建 [业务表与索引](schema.go)。发布图片或视频前，media 需要配置持久的 `AIRIM_MEDIA_STORAGE_KEY`。避免记录含会话、正文和媒体的请求与响应，部署配置中已将 timeline 的 RPC 请求和响应日志字节上限设为 0。

## 数据与授权

- 账号的默认期限为全部，定向权限默认为允许。好友关系、双向拉黑和定向权限仍需同时满足。修改期限或单人权限时先读取版本，遇到版本冲突重新获取并让用户确认。
- 每次写入使用唯一的 `request_id`。未确认结果时沿用原请求。事务保存操作指纹和结果，发布重试按原动态 ID 重新鉴权。撤回清空正文并删除媒体引用及互动，原独立上传资源仍由 media 管理。
- 首页固定发布上界，按时间和动态 ID 倒序扫描，每次最多扫描 512 条。请求最多返回 50 条。即使当前页为空，只要仍有 `next_cursor` 就可继续。游标使用数据库中的共享密钥加密并绑定当前账号与查询范围。
- 互动提醒、已读位置和聊天会话分开保存。事务提交后将引用发布到 `timeline.notifications.v1`，MQ 通过内部 [HandleNotification](delivery.go) 回调 Timeline，重新检查可见性后通过 MQTT 投递最小提示。未确认的事件写入 `timeline_outbox`，启动或发布失败时唤醒补发。客户端重连后按收件箱序号补拉，并刷新最近一页。历史提醒比对好友关系、双向拉黑和定向授权版本，防止恢复权限后重新弹出。

## 命令行验证

```sh
go -C service/timeline test ./...
go -C client test ./core ./cmd/airim-tui
go -C client test -tags integration ./core -run '^TestTimelineJourney$' -count=1 -timeout 2m -v
```

最后一条命令需要可用的测试栈。将 `AIRIM_TEST_GATEWAY_URL` 设为网关地址，将 `AIRIM_TEST_INVITATION_CODES` 设为 4 个逗号分隔、未使用的测试邀请码。[集成脚本](../../infra/deploy/test-compose.sh) 会自动申请这组邀请码。用例创建 4 个账号和作者的第二台设备，验证发布、幂等、互动过滤、已读同步、媒体授权和撤回。
