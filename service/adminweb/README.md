# adminweb 管理台前端

管理台基于 vue-element-admin 的 Vue 2 / Element UI 技术体系与布局模式实现，使用 Vue Router、Vuex 和 Vite 构建。页面包含工作台、IM 用户、邀请码、管理员、角色权限、服务节点、队列与设备、请求日志和服务配置。保留独立管理员会话、首次登录改密、服务端授权、变更原因及版本校验。

「账号与权限 → 邀请码」支持每次生成 1–100 个一次性邀请码、批量复制、精确查询、按未使用/已使用/已禁用筛选，以及禁用未使用的邀请码。生成和禁用需要填写审计原因。权限分别为 `admin.invitations.read` 与 `admin.invitations.write`，由服务端验证。

## 定时任务

「系统运维 → 定时任务」提供任务配置和执行记录。新建任务默认暂停，输入五段 crontab 表达式后可预览指定时区的下五次计划。选择「运行一次」可以临时覆盖参数，关闭页面后任务继续执行。执行详情展示分片、每次尝试的节点、参数、时间和状态。任务列表按任务时区显示计划，执行记录按浏览器时区显示时间。

发布时同步更新注册表、cronjob 和 admin。试跑与业务执行器接入见 [cronjob 使用说明](../../infra/service/cronjob/README.md)，角色授权见 [admin 定时任务](../admin/README.md#定时任务)。

## 监控中心

启用 [监控部署](../../infra/deploy/MONITORING.md) 后，登录管理台，选择「系统运维 → 监控中心」打开 Grafana 看板。在「服务节点 → 发现节点」可查看实时指标，或用「历史监控」打开指定节点最近一小时的 RPC 曲线。未配置 `AIRIM_GRAFANA_URL` 时隐藏这两个 Grafana 入口。Vite 开发服务器仅代理管理 API，完整登录链路请使用构建后的 Node provider。

## SQL 控制台

根管理员完成首次改密后，可从「系统运维 → SQL 控制台」查看 PostgreSQL 主库。通过 `SHOW TABLES` 列出表，展开表读取字段、主键与类型，点击字段可插入编辑器。表旁的预览按钮查询前 100 行并保留草稿，点击「载入编辑器」可以继续修改预览 SQL。

- 编辑器支持关键字、表名、当前展开表的字段补全。按 `Ctrl + 空格` 或点「补全」查看候选项，按 `Ctrl + Enter`（macOS 为 `⌘ + Enter`）运行选中内容或整个编辑区，每次一条 SQL。
- 查询显示有序列和行，区分 SQL NULL 和空字符串。控制台最多接收 500 行或约 1 MiB 的 PB 结果，截断时会显示提示。大表请主动指定列和 `LIMIT`。
- 变更需要确认 SQL 并填写审计原因，会直接写入当前库。连接中断或超时后先查询核对，再决定是否重新执行。

目录、预览和手动 SQL 均通过同源 `/api/admin/ExecuteSQL` 调用。发布时同步升级 admin 和 adminweb。

## 开发

需要 Node.js 22 及以上。从仓库根目录执行：

```sh
npm ci --prefix service/adminweb
npm run dev --prefix service/adminweb
```

前端开发服务器不会启动后端。请先在安装 Docker 的主机启动 `infra/deploy/compose.yaml` 中的服务，或连接已有业务网关：

```sh
ADMIN_API_URL=http://backend-host:8080 npm run dev --prefix service/adminweb
```

打开 http://127.0.0.1:9527/admin/ 。开发服务器将 `/api` 转发至 `http://127.0.0.1:8080`；通过 `ADMIN_API_URL` 环境变量覆盖业务网关地址。页面使用真实管理 API，不包含生产模拟数据。浏览器会话令牌保存在 sessionStorage，页面刷新后通过 `Me` 校验。

## 构建与发布

```sh
npm run build --prefix service/adminweb
```

编译结果位于 `service/adminweb/dist/`，不提交到 Git。独立 `service/adminweb/Dockerfile` 构建 adminweb 镜像，Node HTTP provider 托管 `/admin/` 页面；`npm start` 可以本地启动，`PORT` 默认 8080，`ADMINWEB_DIR` 默认 dist。

Compose 页面入口为 http://127.0.0.1:8082/admin/ 。浏览器的同源 `/api/` 请求由 provider 通过 HTTP/2 转发到 `ADMIN_API_URL` 指定的统一 gateway（容器内默认 `http://gateway:8080`，使用 h2c）。provider 不连接 admin RPC、不注册服务目录、不做业务鉴权。完整链路为 adminweb → gateway → admin，不再部署 admin-gateway。

管理员请求仅通过 `ADMIN_SESSION_ID` Header 携带会话，IM 客户端使用 `IM_SESSION_ID`。HTTP 请求体中的 session_token 不作为凭据。provider 不记录会话，透传请求 ID、429/503 和 Retry-After。页面采用 hash 路由和同源 CSP。

provider 会覆盖 X-Forwarded-For 为连接来源；若匿名限流需要按浏览器 IP 区分，配置 gateway 的可信代理 CIDR 为实际 provider 网络范围，不能信任公网任意来源。未配置时匿名额度按 provider 的连接 IP 计算。

`web/` 保留此前的静态界面源码作参考，当前 Docker 构建使用 `src/` 编译产物。

## 验证

```sh
cd service/adminweb
npx playwright install chromium
npm run build
npm test
```

浏览器测试用固定接口夹具验证真实生产构建，并施加与网关相同的 CSP；覆盖登录、强制改密、游标分页、用户编辑、邀请码生成/复制/禁用与权限失败、配置版本冲突、运维页面、移动导航和会话失效。测试夹具仅位于 `tests/`，不参与生产打包。实际后端联调使用 Compose 业务网关。

## 上游与维护

参考 [vue-element-admin](https://github.com/PanJiaChen/vue-element-admin) 4.4.0 的 Sidebar / Navbar / TagsView / AppMain 组织方式，复用并适配其 Hamburger 组件；按 airim 业务重写页面和 API 层。上游 MIT 许可保存在 `LICENSE.vue-element-admin`。为兼容当前 Node 环境，构建采用 Vite，未引入上游演示页面、Mock 服务与旧版 Vue CLI 工具链。Vue 统一解析到同一 runtime；关闭 Rollup tree-shaking 以保留 Element UI 响应式表格的初始化副作用，保留代码压缩。生产构建的浏览器测试用于防止表格空白回归。

Vue 2 已结束官方维护；这里遵循指定框架，使用 Vue 2.7.16 与 Element UI 2.15.14。后续升级 Vue 3 / Element Plus 需要单独迁移组件与状态管理。

[管理服务接口](../admin/README.md)
