# Adminweb 操作与反馈

先看 [管理台说明](../../../../service/adminweb/README.md) 和 [当前前端](../../../../service/adminweb/src)。工程使用 Vue 3、TypeScript、Element Plus 和 Vite。共享状态位于 `store.ts`。定位页面从 `router.ts`、`views/Workspace.vue` 和具体视图进入。

部署入口为管理域的 `/static/adminweb/`，由共享 Web 镜像托管。路由与资源路径要能在此子路径刷新。Vite 开发代理可用 `ADMIN_API_URL` 覆盖上游。

## 页面与组件

- 从 [style.css](../../../../service/adminweb/src/style.css) 复用 `--mint-tint`、`--accent`、`--ink`、`--muted`、`--line`、`--canvas`、`--surface`、`--radius`。侧栏和内容区用白底，侧栏选中和悬停项用浅薄荷绿，主操作和键盘焦点用深绿。用文字与图形补充颜色传达的状态。
- 操作页优先呈现当前对象、筛选和主要动作。高频列靠前，数值和单位对齐，保留请求 ID 的完整查看或复制路径。窄屏允许表格局部横滚，保持页面导航、筛选、提交与取消可达。
- 沿用 [共享组件](../../../../service/adminweb/src/components) 中的 `DataTable` 与 `EditDialog`。区分初次加载、无记录、筛选无结果和请求失败。换条件重置游标，编辑后尽量保留有效的筛选与位置，避免慢响应覆盖新查询。
- 在弹窗标题或摘要写清操作和目标，显示关键旧值、变更后的效果及服务端要求的审计原因。按动作命名按钮，如「禁用邀请码」「确认恢复」。校验失败定位字段并保留输入。提交中防连点，关闭后恢复触发处的焦点。

## 关键流程

| 路径 | 评审与验收 |
| --- | --- |
| 登录、用户与角色 | 检查首次改密、有限权限、直接进入受限路由及会话过期。服务端作最终授权，权限失败和登录失效有不同的恢复操作 |
| [邀请码](../../../../service/adminweb/src/views/Invitations.vue) | 核对一次生成 1–100 个、复制结果反馈、按状态筛选和精确查询。只对未使用的码提供禁用。生成超时先确认结果，避免自动重复生成。演示用合成码 |
| [接口限流](../../../../service/adminweb/src/views/RateLimits.vue) | 分列展示默认值、生效值、覆盖状态。速率标「次/秒」，突发容量标「次」。只允许编辑 `biz` 且 `external` 的路由。恢复默认前展示目标值。区分保存成功和所有网关完成同步 |
| [定时任务](../../../../service/adminweb/src/views/CronJobs.vue) | 核对时区、下次执行、只读与手动执行权限。区分计划、运行、分片和尝试。回执丢失先查运行记录，避免重复执行 |
| [对象存储](../../../../service/adminweb/src/views/Storage.vue) | 检查读、写和公开上传分别授权。远端配置保存与全副本生效分别反馈。分片授权过期后复用申请 ID，保留已完成的 ETag。跨域 PUT 不附带管理凭据 |
| 可观测性 | [Metrics 入口](../../../../service/adminweb/src/components/MonitorLink.vue)由站点标记决定是否显示，点击直接打开同源 `/grafana/` 新标签页。验证服务、实例筛选和退出后的访问。URL 不携带会话。Traces 与 Logs 独立判断授权，切换筛选时防范乱序响应和旧分页残留 |
| [SQL 控制台](../../../../service/adminweb/src/views/SqlConsole.vue) | 验证非 root 直接导航被拒绝、查询结果截断可见、写模式明确且填写原因。演示使用隔离测试数据 |
| 请求日志与配置 | 搜索和分页可恢复，长 ID 可核对。变更绑定原记录版本，冲突时提示读取最新记录后重新确认，避免静默覆盖 |

## 识别失败并给出下一步

复用 [api.ts](../../../../service/adminweb/src/api.ts) 的同源 `/api/admin/` 调用，经业务网关访问 admin。管理员使用 `ADMIN_SESSION_ID`，与 IM 用户会话隔离。结合响应来源、错误码与 HTTP 状态分支，错误文本只用于展示。网关语义见 [网关文档](../../../../docs/GATEWAY.md)。

| 条件 | 界面处理 |
| --- | --- |
| 当前 token 的请求返回 HTTP 200、`admin / 10001`，或 HTTP 401、`gateway / 10007` | 按现有逻辑清除失效会话。旧请求不能影响新登录 |
| `permission / 10006` | 说明缺少操作权限，保留当前会话和可用的只读视图 |
| `gateway / 10003` 限流版本冲突 | 刷新列表，提示从最新记录重新打开，保留核对机会 |
| HTTP 429、`gateway / 10004` | 保留会话。有效的 `Retry-After` 可用于提示等待秒数 |
| HTTP 503、`gateway / 10005` 或连接中断 | 保留会话，提示暂不可用。写操作结果未知时先核对结果再决定是否重试 |

## 验证

在仓库根目录用 `npm --prefix service/adminweb ci` 准备依赖。依次执行 `npm --prefix service/adminweb run build` 和 `npm --prefix service/adminweb test`。用 [Playwright 用例](../../../../service/adminweb/tests/admin.spec.ts) 的固定接口数据覆盖生产构建，检查 1440×1000 和 390×844 下有真实表格行、菜单可操作、弹窗能提交或退出。按改动增加权限拒绝、版本冲突或限流恢复用例。将夹具测试和真实网关联调的结果分开报告。
