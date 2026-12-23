---
name: airim-biz
description: 在 AirIM 仓库实现、排查或评审 Go 业务服务与客户端核心的行为。用于账号和关系、私聊群聊、同步已读、动态与附件授权、机器人回复、通话信令及管理操作。纯组件接入、部署或界面样式由对应专项技能处理。
---

# AirIM 业务开发

从一个具体的业务动作入手。记录调用者、操作对象、所属会话或设备、首次请求与重试时应保持的结果。先看[仓库约定](../../../AGENTS.md)，代码路径和命令按仓库根目录解释。

| 当前问题 | 阅读入口 | 重点区分 |
| --- | --- | --- |
| 发送、撤回、群投递、漏消息、重复消息、未读 | [消息投递与同步](references/messaging.md) | 数据库提交、通知、设备保存、账号已读 |
| 注册、联系人、屏蔽、密钥、动态、媒体和头像 | [关系、可见性与媒体](references/social-media.md) | 当前账号权限、对象引用、设备范围、访问凭据 |
| 商户回调、机器人分块回复、多端接听、断线 | [机器人与通话](references/bot-call.md) | 事件确认、临时状态、最终消息 |
| 管理员、权限、监控、定时任务、SQL 与配置变更 | [管理操作](references/admin.md) | 登录状态、当前授权、版本与审计 |

## 找到应当修改的服务

- 从 `pb/<service>/api.proto` 定位方法与调用身份，查 `service/<service>` 的实现和测试。示例 `git grep -n 'AuthorizeMedia' -- pb service/media service/message service/timeline`。需要新数据时扩展所有者的内部 RPC。按[仓库约定](../../../AGENTS.md)处理管理服务例外。
- 核对 HTTP 到业务服务的边界。IM 身份可从 [user/client](../../../service/user/client/identity.go) 读取。后台、商户、机器人使用各自凭据。对异步回调，从受信调用方、持久化引用与当前状态重建判断。
- 标出事务提交点、幂等字段和中断后的恢复入口。检查同一请求重送、不同参数复用原 ID、访问权限在处理期间变化这几种情况。跨服务保留 `source/code/message`，按来源和枚举分类。
- 改 PB、生成物、MQ 投递或部署时按需查 [airim-infra](../airim-infra/SKILL.md)。改终端交互时看 [airim-ux](../airim-ux/SKILL.md)。区分 [Go 核心本地方法](../../../client/core/protocol.go)、外部 API 与内部 RPC。

## 选择测试

每个 Go 服务有独立模块。以本次改动的服务及实际调用方为单位执行，例如 `go -C service/message test ./...` 与 `go -C client test ./core`。具体用例见上表。

查看测试文件顶部的构建标签、`t.Skip` 和 [dbtest.Isolate](../../../infra/database/dbtest/postgres.go)。需要数据库时用独立的 `database`、`message` 两个 PostgreSQL 测试库和 `AIRIM_TEST_POSTGRES=1`。带 `integration` 标签仅表示纳入编译。需要真实进程、测试邀请码、Valkey 或 S3 的用例按 [test-compose.sh](../../../infra/deploy/test-compose.sh) 和各用例实际前提准备，报告哪些场景确实执行。
