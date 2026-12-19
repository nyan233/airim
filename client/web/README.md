# AirIM Web

Vue 3 + TypeScript 网页客户端。默认入口使用已有 AirIM 账号登录，在独立的 Web Worker 中运行[共享 Go WASM 通信核心](../README.md#浏览器-webassembly)。页面通过 Protobuf 调用核心，核心负责登录、HTTP 请求、MQTT 订阅、发送队列和断线补拉。演示模式使用单独的本地数据。

## 运行

准备 Node.js 22.12+ 或 24、[客户端模块](../go.mod)指定的 Go 工具链和带标准 Protobuf 头文件的 `protoc`。在 `client/web/` 中执行。

```sh
npm ci
npm run dev
```

打开终端输出的本地地址，默认使用 [127.0.0.1:5173](http://127.0.0.1:5173)。Vite 将业务接口代理至 `http://127.0.0.1:8080`。如使用其他网关，启动前设置 `AIRIM_WEB_GATEWAY` 为网关根地址，或写入仓库根目录下已忽略的 `env/web/.env.development.local`。浏览器还须能直连登录响应中的 MQTT WebSocket 地址。

开发、测试和常规构建会先运行 [build-core.mjs](scripts/build-core.mjs)，从仓库 `pb/` 生成 TypeScript 类型，编译 `client/cmd/airim-wasm`，并复制同一 Go 工具链的 `wasm_exec.js`。修改 Go 或协议后用 `npm run core` 重新生成。生成目录 `src/generated/` 和 `public/runtime/` 不提交。

`npm run build` 执行类型检查并将站点生成到 `dist/`。部署时使用 HTTPS，在站点根路径提供静态文件，确保 `.wasm` 的响应类型为 `application/wasm`。由同源反向代理转发业务 `/api/` 路由到 gateway，并让服务端下发浏览器可达的 `wss://` 地址。Vite 的开发代理配置不会写入静态站点。

## 登录和聊天

- 用已有账号登录。在「通讯录」中打开「添加朋友与好友申请」，按名字搜索、发送申请。对方可在同一入口同意或拒绝。点击好友开始私聊。
- 点击「+」再点「发起群聊」，选择至少一名好友，可填写群名。打开已有群聊查看成员。支持文字、表情、未读提示、已读同步和撤回。私聊双方都允许共享已读回执时才会显示对方的已读状态。电脑端默认 Enter 发送，Shift + Enter 换行，窄屏可用发送按钮。
- 会话列表顶部显示实时连接状态，点击可手动同步。网络恢复后核心会重发待确认的消息。明确失败的消息可点「重试」，沿用原消息标识。

## 保持登录

刷新或重新打开同一站点时，网页会使用原设备会话向服务端核对身份，重新连接 MQTT 并拉取消息和通讯录。网络不可用时可重试。会话失效或点击「设置 → 退出登录」后会清除本地登录记录。共用设备请主动退出。浏览器存储不可用时会提示仅当前页面有效。

同一浏览器配置下，同源的标签页共享一个登录记录。Go 核心使用设备 ID 作为 MQTT 客户端 ID。网页用 Web Locks 协调同一设备的连接，在新标签页点「在此页继续」可以转移会话。要同时测试两个账号，请使用两个独立浏览器配置。

[会话存储](src/core/vault.ts) 使用 WASM 的 `initialState` 和 `onState`。网页只保留设备、会话、网关、待确认发送、待处理申请及问候关闭记录。Web Crypto 用 AES-GCM 加密这些数据，密文与不可导出的密钥保存在同源 IndexedDB 中。同源脚本仍能使用该密钥。网页不保存密码、完整历史、附件原文件或预览数据。草稿、收藏、置顶及界面设置只在当前页面有效。

## 图片和文件

在私聊或群聊中，使用输入框上方的图片和文件按钮，也可拖入文件或粘贴截图。支持多选，附件依次发送，文字单独发送。点击图片放大并下载，点击文件卡片下载。聊天详情中也可以查看附件。普通文件按需下载，可见区域内不超过 8 MiB 的常见图片自动加载。更大的图片需点击加载。

上传遵循[媒体服务](../../service/media/README.md)返回的分块大小，单文件需大于 0 且不超过 100 MiB。上传中断时在原页面点「重试」，沿用上传标识从服务端确认的分块继续。未完成上传前刷新页面需重新选择文件。上传完成后，Go 核心的待发送队列只记录资源引用。下载使用原会话目标、消息 ID 和资源 ID，消息撤回后网页关闭预览、释放本地链接。已另存的文件仍留在下载目录。

普通附件使用媒体服务的服务器端加密模式，服务端需配置 `AIRIM_MEDIA_STORAGE_KEY`。当前网页尚未接入端到端加密的私密附件。

## 离线演示

[演示入口](http://127.0.0.1:5173/?demo=1) 使用模拟账号，可预览图片、拖放附件、体验机器人回复。页面不连接聊天服务，刷新后恢复初始数据。`npm run build:offline` 生成单文件 `dist/offline/index.html`，可单独复制并在浏览器中打开。如果两种构建都需要，请最后运行离线构建。

## 验证

```sh
npx playwright install chromium
npm test
```

测试在本机 4174 端口启动 Vite 测试服务。如已有 Chrome，可设置环境变量 `AIRIM_BROWSER_CHANNEL=chrome`。默认验证真实 WASM 启动、本地会话损坏后的恢复、模拟网关拒绝登录时的错误提示和密码清空，以及演示模式的草稿、输入法、搜索、撤回、附件、群聊和窄屏返回。

[双账号联调](tests/live.spec.ts) 默认跳过，会消耗两枚邀请码并在目标服务创建账号、好友关系、群组、消息和媒体资源。请使用独立测试环境，通过进程环境提供 `AIRIM_WEB_GATEWAY` 和 `AIRIM_WEB_LIVE=1`，通过本机凭据存储或 CI 密钥注入 `AIRIM_TEST_INVITATION_CODES`（两个未使用的邀请码，用英文逗号分隔）。运行 `npm test -- live.spec.ts`。在 Linux 上使用 UTF-8 区域设置以保留中文下载文件名。

除测试账号初始化外，联调均在浏览器中操作。覆盖刷新恢复、跨标签页切换、好友申请、私聊和群聊双向收发、图片预览与撤回、分块续传、断网关页后重发和重新登录补拉。下载后逐字节比对图片及文件。测试结束后可销毁独立环境。

## 示例素材

照片随项目本地加载，原图来源见下表，适用 [Unsplash 许可](https://unsplash.com/license)。界面姓名和对话均为虚构。路线 PDF 仅用作演示附件。

| 文件 | 摄影作者与原图 |
| --- | --- |
| meadow.jpg、route.pdf 配图 | [K. K.](https://unsplash.com/photos/YMDNaQPj9ts) |
| forest.jpg | [Domenico Adornato](https://unsplash.com/photos/rR-upADQ-nw) |
| lake.jpg | [Pascal Debrunner](https://unsplash.com/photos/JzlFykB6YBQ) |
| peak.jpg | [Thierry Lemaitre](https://unsplash.com/photos/0mR4RNVEJtU) |
| xia.jpg | [Maccy](https://unsplash.com/photos/BaRPZe7OsFU) |
| che.jpg | [Tai Ngo](https://unsplash.com/photos/N79dTlEtq8A) |
| bai.jpg | [Jarrel Ng](https://unsplash.com/photos/n4yqGznnlME) |
| mu.jpg | [Talha Ahmed](https://unsplash.com/photos/JHjwy-OvxNM) |
| me.jpg | [Long Chung](https://unsplash.com/photos/HlGWFvZOJWY) |
| ke.jpg | [Ali HSFT](https://unsplash.com/photos/ZSn5AoTociY) |
| zhou.jpg | [Ras Jayamaha](https://unsplash.com/photos/Sco_jnyNeU8) |
