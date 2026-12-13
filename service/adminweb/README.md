# adminweb 管理台前端

管理台基于 vue-element-admin 的 Vue 2 / Element UI 技术体系与布局模式实现，使用 Vue Router、Vuex 和 Vite 构建。页面包含工作台、IM 用户、邀请码、管理员、角色权限、服务节点、队列与设备、请求日志和服务配置。保留独立管理员会话、首次登录改密、服务端授权、变更原因及版本校验。

「账号与权限 → 邀请码」支持每次生成 1–100 个一次性邀请码、批量复制、精确查询、按未使用/已使用/已禁用筛选，以及禁用未使用的邀请码。生成和禁用需要填写审计原因。权限分别为 `admin.invitations.read` 与 `admin.invitations.write`，由服务端验证。

## 开发

需要 Node.js 22 及以上。从仓库根目录执行：

```sh
npm ci --prefix service/adminweb
npm run dev --prefix service/adminweb
```

前端开发服务器不会启动后端。请先在安装 Docker 的主机启动 `infra/deploy/compose.yaml` 中的服务，或连接已有管理网关：

```sh
ADMIN_API_URL=http://backend-host:8082 npm run dev --prefix service/adminweb
```

打开 http://127.0.0.1:9527/admin/ 。开发服务器将 `/api` 转发至 `http://127.0.0.1:8082`；通过 `ADMIN_API_URL` 环境变量覆盖管理网关地址。页面使用真实管理 API，不包含生产模拟数据。浏览器会话令牌保存在 sessionStorage，页面刷新后通过 `Me` 校验。

## 构建与发布

```sh
npm run build --prefix service/adminweb
```

编译结果位于 `service/adminweb/dist/`，不提交到 Git。构建保留输出目录中已有文件；正式发布应从干净 checkout 构建。Docker 镜像使用独立 Node 构建阶段，通过锁文件安装依赖，将编译产物打包到 gateway 的 `/usr/local/share/airim/adminweb`。管理入口仍为 http://127.0.0.1:8082/admin/ ，API 仍为同源的 `POST /api/admin/<Method>`。

直接运行 gateway 联调时，将 `AIRIM_GATEWAY_ADMINWEB_DIR` 指向编译后的 `dist` 目录。页面采用 hash 路由；网关提供 HTML、JS、CSS 和字体资源。脚本限制为同源，Element UI 动态布局需要内联样式许可，不启用 `unsafe-eval` 或内联脚本。Swarm 发布方式不变。

`web/` 保留此前的静态界面源码作参考，当前 Docker 构建使用 `src/` 编译产物。

## 验证

```sh
cd service/adminweb
npx playwright install chromium
npm run build
npm test
```

浏览器测试用固定接口夹具验证真实生产构建，并施加与网关相同的 CSP；覆盖登录、强制改密、游标分页、用户编辑、邀请码生成/复制/禁用与权限失败、配置版本冲突、运维页面、移动导航和会话失效。测试夹具仅位于 `tests/`，不参与生产打包。实际后端联调使用 Compose 管理网关。

## 上游与维护

参考 [vue-element-admin](https://github.com/PanJiaChen/vue-element-admin) 4.4.0 的 Sidebar / Navbar / TagsView / AppMain 组织方式，复用并适配其 Hamburger 组件；按 airim 业务重写页面和 API 层。上游 MIT 许可保存在 `LICENSE.vue-element-admin`。为兼容当前 Node 环境，构建采用 Vite，未引入上游演示页面、Mock 服务与旧版 Vue CLI 工具链。Vue 统一解析到同一 runtime；关闭 Rollup tree-shaking 以保留 Element UI 响应式表格的初始化副作用，保留代码压缩。生产构建的浏览器测试用于防止表格空白回归。

Vue 2 已结束官方维护；这里遵循指定框架，使用 Vue 2.7.16 与 Element UI 2.15.14。后续升级 Vue 3 / Element Plus 需要单独迁移组件与状态管理。

[管理服务接口](../admin/README.md)
