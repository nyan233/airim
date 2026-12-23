# 关系、可见性与媒体

## 身份和关系各自由谁决定

| 业务动作 | 先读实现 | 检查点 |
| --- | --- | --- |
| 注册与邀请码 | [邀请码](../../../../service/user/invitations.go)、[注册存储](../../../../service/user/store.go) | 一次核销和账号创建的事务边界。并发注册只有一个成功。后续会话签发失败时核对已提交结果 |
| 登录、设备、刷新或撤销 | [会话](../../../../service/user/auth.go)、[设备](../../../../service/user/session_device.go) | 区分 Valkey 登录记录、PG 会话摘要与设备绑定、MQTT 当前连接。注销一台设备后检查另一设备。IM、管理员和商户有效期各自配置 |
| 好友请求 | [Contact](../../../../service/contact/README.md)、[通知](../../../../service/contact/delivery.go) | 按本人视角和 `requested_by` 区分收发。`Respond` 携带原 `application_version`，避免迟到结果处理新申请。双向同时提交仍需确认 |
| 拉黑、解除和聊天策略 | [偏好](../../../../service/user/preferences.go)、[提示](../../../../service/user/policy_delivery.go) | 同时检查双方。只在屏蔽状态转换时发可见性失效提示，避免向对方泄露操作方向。联系人关系、消息权限与动态可见性分别核实 |
| 设备加密 | [Key](../../../../service/key/README.md)、[客户端密钥](../../../../client/core/keys.go) | 服务器维护公开密钥包。私钥和解密留在客户端。检查目标设备、指纹变更、撤销和消息返回的设备信封，避免向其他设备返回密文授权 |

## 动态和提醒

- [Timeline 策略](../../../../service/timeline/policy.go)结合关系、双向屏蔽、默认期限与定向权限。核对列表、详情、互动和附件读取是否遵循同一规则。修改设置沿用读取时的版本，冲突后重读。
- [Feed](../../../../service/timeline/feed.go) 游标绑定账号、查询范围及发布上界。过滤后本页可能为空，仍要检查 `next_cursor`。[写入](../../../../service/timeline/posts.go)超时后复用 `request_id`，结果返回前再核对当前可见性。撤回清理引用与互动。
- [提醒](../../../../service/timeline/delivery.go)在提交后将引用交给 MQ，回调时再判可见性，MQTT 只提示刷新。测试排队后撤权、删除动态、重复事件和提醒已读。聊天游标与互动提醒各自推进。

## 附件上传和验证

1. 从 [media.PreUpload](../../../../service/media/upload.go) 或 [bot.BeginUpload](../../../../service/bot/media.go) 追踪申请，头像由 [user.ApplyAvatarUpload](../../../../service/user/avatar.go) 发起。相同操作 ID 和元数据可重取未完成分片。分清业务文件 ID、上传任务 ID 与分片号。
2. [共享核心](../../../../client/core/file_transfer.go) 组合本地帧并按预签名 URL 直接 PUT。普通附件按服务返回的参数在客户端加密，端到端加密文件上传客户端密文。`media/UploadChunk`、`media/DownloadChunk` 是宿主与核心的本地接口。对象请求不带业务会话头。
3. 按片号收集 ETag，调用 `CompleteUpload`。storage 从 S3 核实并合并，media 验证文件内容后才可引用。丢失回执时重新核对分片，不能仅凭 PUT 成功标记文件就绪。检查 [MQ 回调与恢复](../../../../service/media/worker.go) 和 [定时任务](../../../../service/media/maintenance.go) 对重复事件、队列饱和和处理进程退出的处理。
4. 文件就绪与消息发送、头像设置或动态发布分别确认。头像失败时原资料应保持可用。检查客户端切换账号后旧上传结果不能写入新会话。

## 读取前先选一种上下文

对照 [授权表](../../../../service/media/README.md) 与 [files.go](../../../../service/media/files.go)。服务验证当前引用后再通过内部 RPC 签发短时下载 URL。测试授权时分别断言新申请结果和已经签发链接的剩余有效期。

| 上下文 | 所需事实 |
| --- | --- |
| 自己的独立上传 | 仅给 `resource_id` 时核对上传者与文件就绪状态。消息撤回不等于删除上传者的独立文件 |
| 消息 | 提供正数 `msg_id`，另从 `peer_id` 和 `group_id` 中选一项。message 核对可见性、实际引用与撤回状态，密文另查设备范围。上传者通过消息读取也走这条路径 |
| 动态 | `post_id` 对应可见动态并真实引用文件，不能混入聊天字段 |
| 头像与封面 | `avatar_user_id` 必须仍引用该头像。完整封面需用 `parent_file_id`、原件上下文、封面关联与所有者核对。公开缩略图与私有原件分开 |

## 验证

```sh
go -C service/user test -v -count=1 -run 'Test(RegisterKeepsInvitationConsumedWhenSessionFails|ApplyAvatarUpload|SetAvatar|PolicyHintsOnlyOnBlockTransition)$' .
go -C service/timeline test -v -count=1 -run 'Test(VisibilityBoundaries|CursorScope|QueuedNotificationReferences)$' .
go -C client test -v -count=1 -run 'Test(MediaTransferEncryptsBeforePUT|PrivateLANObjectOrigin|FileFramesStayLocal|DeviceKeysExchange)$' ./core
```

`TestPolicyHintsOnlyOnBlockTransition` 与[媒体队列恢复](../../../../service/media/worker_test.go)需要隔离 PG。包测试未设置 `AIRIM_TEST_POSTGRES=1` 时相应用例会跳过。贯穿网关的 [群消息附件](../../../../service/message/services_integration_test.go) 和 [头像](../../../../service/message/storage_integration_test.go) 需要测试栈及邀请码。预签名与 S3 验收见[存储接入](../../airim-infra/references/components.md)。
