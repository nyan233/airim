# contact 联系人服务

使用当前会话识别调用者。每对用户共享一条联系人关系，双方各自维护备注和分组标签。对称关系和个人资料都保存在 database 的 `contact_pairs` 表中。

| 网关方法 | 用途 |
| --- | --- |
| `contact/Apply` | 提交好友申请，响应包含接收方接受或拒绝时需要的 `application_version`。重复申请返回现有待处理关系。双方同时申请时，先提交的申请仍需由另一方确认。 |
| `contact/Respond` | 接收方按 `peer_id` 和 `application_version` 接受或拒绝。版本校验防止延迟响应误处理后续申请。 |
| `contact/List` | 默认列出已建立的联系人。指定 `state=1` 查询待处理申请，通过 `requested_by` 区分收件和发件。下一页使用返回的 `next_peer_id` 作为 `after_peer_id`。 |
| `contact/Update` | 修改本人对该联系人的 `remark` 或 `label`。省略字段时保留当前值，空字符串清除该字段。 |
| `contact/Remove` | 解除联系人关系或关闭待处理申请。用户可在之后发起一次新申请。 |

以上方法均接受 `session_token`。任一方拉黑时，拒绝新申请与接受申请。接受后，`message` 通过内网 `contact.CheckRelationship` 查询关系。已提交的私聊历史仍由原参与者读取。

错误响应和 Go 错误类型遵循[用户服务的错误说明](../user/README.md#业务错误)。接口和状态枚举见 [contact PB](../../pb/contact/api.proto)。
