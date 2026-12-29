# adminweb 管理台前端

管理台使用 Vue 3、TypeScript、Element Plus、Vue Router 4 和 Vite。侧栏保留「工作台」直达入口，其余页面分为「账号与权限」「服务管理」「可观测性」「系统运维」。服务节点、接口限流和服务配置位于「服务管理」。点击组名展开或收起，一次只展开一组。打开子页面时，侧栏自动展开对应分组并标出当前页。

桌面端收起侧栏后可用图标直达各页。手机端点击页首菜单展开导航，选择页面后自动关闭。底部账号菜单提供修改密码和退出登录。页首的「最近访问」可以切换或关闭已访问的页面，保留 Traces 与 Logs 的查询参数，退出后清空。

账号管理和运维列表在窄屏上按记录分行展示。SQL 结果和调用时间轴可在各自的区域内滚动。独立管理员会话、首次登录改密、服务端授权、变更原因及版本校验沿用管理服务的规则。

「账号与权限 → 邀请码」支持每次生成 1–100 个一次性邀请码、批量复制、精确查询、按未使用/已使用/已禁用筛选，以及禁用未使用的邀请码。切换状态会立即查询。手机上可点「使用详情」查看使用时间和使用者 ID。生成和禁用需要填写审计原因。权限分别为 `admin.invitations.read` 与 `admin.invitations.write`，由服务端验证。

「新建管理员」可在创建账号时选择角色并填写授权原因，也可暂不分配角色。创建账号与授权分两步执行。账号创建成功后，即使授权失败，账号也会保留。点击「重试授权」会先核对当前角色，避免重复创建账号或覆盖其他人已做的授权变更。

管理员列表的「当前角色」列显示角色名称和 ID。未分配角色的账号会单独标明，角色读取失败可按行重试。点击「设置角色」可按名称或 ID 搜索有效角色，或选择「撤销角色授权」。填写变更原因并保存后，当前行会立即更新。受保护的超级管理员角色不可分配。

「账号与权限 → 角色权限」支持按组勾选、全选本组，以及按中文名或权限标识跨组搜索。编辑和恢复时会回显原有权限，清单外的权限列在「其他权限」中，默认保留。管理服务增减可分配权限时，同步更新 [权限清单](src/rolePermissions.ts)。仅根管理员可用的操作不列入清单。

「系统运维 → 系统推送测试」位于 `/static/adminweb/#/syspush`。按完整账号或用户 ID 查找，单选设备后核对预览并填写审计原因。在线优先使用 MQTT，确认离线后按远程绑定决定是否走 FCM。发起测试后，本标签页按管理员保留最近的请求 ID。刷新后点击「查询结果」可查看原记录，不会再次发送。权限和投递状态见[管理服务](../admin/README.md#系统推送测试)。

## 定时任务

「系统运维 → 定时任务」提供任务配置和执行记录。新建任务默认暂停，输入五段 crontab 表达式后可预览指定时区的下五次计划。选择「运行一次」可以临时覆盖参数，关闭页面后任务继续执行。执行详情展示分片、每次尝试的节点、参数、时间和状态。任务列表按任务时区显示计划，执行记录按浏览器时区显示时间。

发布时同步更新注册表、cronjob 和 admin。试跑与业务执行器接入见 [cronjob 使用说明](../../infra/service/cronjob/README.md)，角色授权见 [admin 定时任务](../admin/README.md#定时任务)。

## 可观测性

- **Metrics**（`#/metrics`）打开 [Grafana 看板](../../infra/deploy/MONITORING.md)，原 `#/monitor` 书签仍可用。「服务节点 → 发现节点」保留实时指标和指定实例的「历史监控」。`web` 在监控启用时向首页注入 `airim-monitor`。完整登录链路使用 Traefik HTTPS 入口。
- **Traces**（`#/traces`）默认列出最近 24 小时的链路，按最后一次调用完成时间倒序排列，每页 50 条。可选最近 15 分钟、1 小时、24 小时或自定义时段。勾选「包含成功的 MQ 探活」可查看被默认隐藏的健康检查。点击一行打开瀑布图，详情链接固定列表查询时的起止时间。「返回列表」保留原时间选项、页码和位置。也可以输入网关响应头 `X-Request-ID` 精确查询。
  可按服务名、接口关键字、入口耗时范围（毫秒）和错误状态组合筛选。服务和接口匹配同一调用，接口支持 RPC 方法名或 HTTP 路径的部分文字。比如在服务填 `user`，接口填 `ListUsers`，最小耗时填 `100`，即可查找入口耗时至少 100 ms 且调用了 `user.AdminListUsers` 的链路。点击结果会定位到耗时最长的匹配调用。「有错误」包含入口成功、下游失败的请求。「重置筛选」保留当前时间范围。手机上点击「筛选条件」展开。
  展开调用树或点击色条查看调用详情。入口耗时取唯一根调用的耗时，观测跨度覆盖最早开始到最晚结束的调用，包括入口返回后的异步执行。缺父调用、多个根、截断及推算的开始时间会分别提示。
  若同步 RPC 耗时不超过父调用、起止时间却超出父调用区间，页面会提示时钟偏差，并将该 RPC 居中放在父调用区间内估算位置。仅处理网关返回 HTTP 200 时路由对应的 RPC，以及该 RPC 为 admin 时成功完成的直接下游调用。保留实测耗时、节点时间及其他调用的时间。点击「查看原始时间轴」可对照未经调整的记录。
- **Logs**（`#/logs`）默认查最近 15 分钟的业务和系统日志。可以按服务、实例、级别、请求 ID、调用 ID 过滤，关键字在消息和错误中按字面匹配。点击时间或消息展开结构化字段。需要查看原始访问记录时勾选「包含 HTTP / RPC 访问日志」。

在 Logs 点击请求 ID 打开对应链路，有调用 ID 时自动展开该次调用。Traces 的「查看请求日志」查整条请求，「查看此调用日志」额外按调用 ID 过滤。链接携带 `request_id` 和时间范围，可直接打开或刷新，例如 `#/traces?request_id=example-request-id`。自定义时间按浏览器本地时间输入，跨度最多 24 小时。浏览器返回可恢复上次筛选。

Traces 和 Logs 分别由 admin 鉴权，部署与授权见 [管理服务说明](../admin/README.md#可观测性)。

## SQL 控制台

根管理员完成首次改密后，可从「系统运维 → SQL 控制台」查看 PostgreSQL 主库。通过 `SHOW TABLES` 列出表，展开表读取字段、主键与类型，点击字段可插入编辑器。表旁的预览按钮查询前 100 行并保留草稿，点击「载入编辑器」可以继续修改预览 SQL。

- 编辑器支持关键字、表名、当前展开表的字段补全。按 `Ctrl + 空格` 或点「补全」查看候选项，按 `Ctrl + Enter`（macOS 为 `⌘ + Enter`）运行选中内容或整个编辑区，每次一条 SQL。
- 查询显示有序列和行，区分 SQL NULL 和空字符串。控制台最多接收 500 行或约 1 MiB 的 PB 结果，截断时会显示提示。大表请主动指定列和 `LIMIT`。
- 变更需要确认 SQL 并填写审计原因，会直接写入当前库。连接中断或超时后先查询核对，再决定是否重新执行。

目录、预览和手动 SQL 均通过同源 `/api/admin/ExecuteSQL` 调用。发布时同步升级 admin 和 adminweb。

## 开发

建议使用与容器构建一致的 Node.js 24。运行测试至少需要 Node.js 22.18，以便直接执行 TypeScript 脚本。依次在仓库根目录运行以下命令。

```sh
npm ci --prefix service/adminweb
npm run dev --prefix service/adminweb
```

前端开发服务器不会启动后端。请先在安装 Docker 的主机启动 `infra/deploy/compose.yaml` 中的服务，或连接已有业务网关：

```sh
ADMIN_API_URL=http://backend-host:8080 npm run dev --prefix service/adminweb
```

打开 http://127.0.0.1:9527/static/adminweb/ 。开发服务器将 `/api` 转发至 `http://127.0.0.1:8080`；通过 `ADMIN_API_URL` 环境变量覆盖业务网关地址。页面使用真实管理 API，不包含生产模拟数据。浏览器会话令牌保存在 sessionStorage，页面刷新后通过 `Me` 校验。

## 构建与发布

```sh
npm run build --prefix service/adminweb
```

构建先运行 `vue-tsc --noEmit`，严格检查 Vue 组件、应用代码、配置和测试。检查通过后，Vite 生成的静态文件位于 `service/adminweb/dist/`。[web.Dockerfile](../../infra/deploy/web.Dockerfile) 将它和 IM Web 打包到同一个 `ddio/http` 静态服务。生产路径为 `/static/adminweb/`。

本地 Compose 页面位于 http://127.0.0.1:8082/static/adminweb/ 。开发模式只开放管理 API 和页面。监控依赖 [HTTPS、ForwardAuth 与 Grafana Auth Proxy](../../infra/deploy/MONITORING.md)。

Traefik 将 `/api/admin/` 转到 gateway。管理 API 读取 `ADMIN_SESSION_ID`。登录和改密时 gateway 在同一响应设置限于 `/grafana/` 的加密 Cookie，退出时清除。看板在独立标签页直接打开，每次请求均重查管理员会话和权限。

## 验证

```sh
cd service/adminweb
npx playwright install chromium
npm run build
npm test
```

`npm test` 先检查开发代理在网关不可达时的响应，再用 Playwright 验证启用 CSP 的生产包。浏览器使用固定接口数据，覆盖登录、强制改密、游标分页、用户编辑、邀请码生成/复制/禁用与权限失败、配置版本冲突、运维页面、移动导航和会话失效。测试夹具仅位于 `tests/`，不参与生产打包。实际后端联调使用 Compose 业务网关。

## 上游与维护

布局参考 [vue-element-admin](https://github.com/PanJiaChen/vue-element-admin) 4.4.0，复用并适配其 Hamburger 组件。页面和 API 层按 airim 业务实现。上游 MIT 许可保存在 `LICENSE.vue-element-admin`。

[入口](src/main.ts) 配置中文环境。[Vite](vite.config.ts) 按模板自动引入 Element Plus 组件和样式，图标从 `@element-plus/icons-vue` 按需导入。[工作区](src/views/Workspace.vue) 按页面加载管理功能。会话与最近访问记录由 [Vue 响应式状态](src/store.ts) 维护。[管理 API](src/api.ts) 根据方法名关联[返回类型](src/types.ts)，业务协议以服务端 PB 为准。

[管理服务接口](../admin/README.md)
