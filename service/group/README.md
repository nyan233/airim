# group 群组服务

群组使用随机生成的 `g_` 标识。成员关系、资料、角色和禁言状态保存在 PostgreSQL 主库中。每群最多 100,000 个成员。

| 网关方法 | 用途 |
| --- | --- |
| `group/Create` | 创建群组，创建者成为群主。重试使用相同的 `request_id`。 |
| `group/Get`、`group/Update` | 成员可读资料，群主与管理员可改名、修改描述、群头像、新成员历史条数和全员禁言。 |
| `group/AddMember`、`group/RemoveMember` | 群主及管理员添加成员，按角色移除成员。普通成员及管理员可退出。 |
| `group/SetMember` | 群主管理管理员角色，群主及管理员可禁言低于自身角色的成员。 |
| `group/ListMembers`、`group/ListMyGroups` | 分页读取成员及当前账号加入的群组。 |
| `group/SearchMembers`、`group/LookupMembers` | 按群名片前缀、用户 ID 和角色或禁言筛选，按 ID 批量查成员。 |
| `group/SetMyCard` | 修改自己的群名片。 |

普通成员在全群禁言时只能读，群主和未被单独禁言的管理员仍可发言。当前群主保留所有权。首版群组由管理员直接加人，新成员默认能回看最近 100 条。设为 0 时只可看入群后的消息。入群时固定可见起点，修改设置不改变现有成员的访问范围。退群即失去服务端群历史及附件授权，重新加入按新设置计算。

`message` 通过内网 `CheckAccess` 验证发言和历史读取权限。业务调用传入 `group_id` 就能使用共享消息流。个人置顶、免打扰和隐藏使用 `user` 的会话偏好接口。

[群消息订阅推送](../../docs/im-message-architecture.md#6-群消息订阅推送)由 Group 决定投递方式。默认不超过 100 人时通过内网 `ResolvePushTargets` 返回成员 ID，Message 复用私聊批量投递。超过 `AIRIM_GROUP_DIRECT_LIMIT`（1–100）后，Group 为现有成员刷新订阅，完成前继续按成员投递。切换成功后缩员也保留订阅模式。设备上线时只加载需要订阅的群。 为防止已退群设备在订阅刷新前收到正文，`message.new` 仍按当前成员定向投递。订阅群由 Message 分页调用 `ListDeliveryMembers`，撤回与内容块提示继续使用广播。

[群组 PB](../../pb/group/api.proto) · [消息服务](../message/README.md) · [群管理与群聊 @ 设计及验证](../../docs/GROUP_MANAGEMENT.md)
