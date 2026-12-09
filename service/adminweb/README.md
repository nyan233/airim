# adminweb 管理台前端

`service/adminweb/web/` 是管理台的静态前端项目。gateway 镜像构建时把 HTML、CSS 和 JavaScript 打包到 `/usr/local/share/airim/adminweb`。管理网关配置 `AIRIM_GATEWAY_ADMINWEB_DIR` 后从 `/admin/` 提供页面。

浏览器在同一网关直接调用 `POST /api/admin/<Method>`，gateway 使用管理路由白名单，通过 littlerpc 调用 `admin`。静态项目没有进程或监听端口。鉴权、权限检查、会话和审计由管理服务处理。

## 使用

启动 Compose 后打开 [本地管理台](http://127.0.0.1:8082/admin/)。首次使用独立的管理员账号登录并改密。页面提供 IM 用户管理、管理员账号、角色权限、服务节点、MQ 与 MQTT 查询、请求日志和服务配置。

Swarm 通过管理入口把页面与管理 API 一起接入 HTTPS 反向代理。更新前端时从同一提交构建并发布 gateway 镜像，再更新管理网关任务。直接运行 gateway 联调时，可将 `AIRIM_GATEWAY_ADMINWEB_DIR` 指向本项目的 `web` 目录。

[管理服务接口](../admin/README.md)
