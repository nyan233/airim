# AirIM Web

Vue 3 + TypeScript 网页客户端。正式入口使用已有 AirIM 账号登录。[Web 通信核心](src/core/core.ts) 负责会话、消息队列、同步和通讯录。[网关客户端](src/core/client.ts) 使用生成的 Protobuf 类型和同源 Fetch，保留 64 位 ID、错误来源和状态码。登录后按需加载 [MQTT 连接](src/core/network.ts)，每次重连使用新的设备签名。演示入口使用独立的本地数据。

[群语音](../../docs/GROUP_VOICE.md)需要启用 LiveKit 的 AirIM 服务器和支持 WebRTC 的 HTTPS 安全上下文。加入时按需加载媒体 SDK，默认关麦。浏览器拦截自动播放时，在通话面板中手动启用声音。

## 运行

准备 Node.js 22.12+ 或 24 和带标准 Protobuf 头文件的 `protoc`。在 `client/web/` 中执行。

```sh
npm ci
npm run dev
```

打开终端输出的本地地址，默认使用 [127.0.0.1:5173](http://127.0.0.1:5173)。Vite 将业务接口代理至 `http://127.0.0.1:8080`。如使用其他网关，启动前设置 `AIRIM_WEB_GATEWAY` 为网关根地址，或写入仓库根目录下已忽略的 `env/web/.env.development.local`。浏览器还须能直连登录响应中的 MQTT WebSocket 地址。

开发、测试和构建会先用 [build-core.mjs](scripts/build-core.mjs) 从仓库 `pb/` 生成 TypeScript 类型。新增网关调用时，同步更新 [client-schema.mjs](scripts/client-schema.mjs) 的 `routes` 和 `browser` 清单。生成器只保留所选方法的描述符、消息依赖和浏览器本地协议。修改协议后运行 `npm run core` 重新生成，在完整仓库中运行 `npm run test:schema` 验证兼容性。`src/generated/` 不提交。Web 构建无需 Go 工具链，旧的 `public/runtime/` 缓存也不会进入发布目录。

`npm run build` 检查类型并生成 `dist/`。生产镜像用 `npm run build -- --base=/static/imweb/`。部署时使用 HTTPS，由同源反向代理转发业务 `/api/` 路由到 gateway，并让服务端下发浏览器可达的 `wss://` 地址。JS 和 CSS 随包提供 Brotli 与 gzip 副本，静态服务按浏览器支持的编码返回。Vite 的开发代理配置不会写入静态站点。

如果内外网共用同一份网页，但公网网关会把头像和附件的签名地址改为公网地址，构建时同时设置 `VITE_AIRIM_PUBLIC_IM_ORIGIN` 和 `VITE_AIRIM_PUBLIC_OBJECTS_ORIGIN`。例如分别设置为 `https://im.example.com:35443` 和 `https://s3.example.com:35443`，不带路径或末尾斜杠。使用 Web 镜像构建时可通过同名的 `--build-arg` 传入。只有网页的协议、主机和端口完全匹配时才使用该公网对象地址，其他入口仍沿用页面的 `airim-objects` 配置。公网入口的 CSP 和对象服务的跨域配置也要允许对应地址。

## 登录和聊天

- 用已有账号登录。在「通讯录」中打开「添加朋友与好友申请」，按名字搜索、发送申请。对方可在同一入口同意或拒绝。点击好友开始私聊。
- 点击「+」再点「发起群聊」，选择至少一名好友，可填写群名。打开已有群聊查看成员。支持文字、表情、未读提示、已读同步和撤回。私聊双方都允许共享已读回执时才会显示对方的已读状态。电脑端默认 Enter 发送，Shift + Enter 换行，窄屏可用发送按钮。
- 登录后在「设置」中调整共享已读回执和端到端加密的账号默认值。新好友自动跟随。可在「聊天详情」单独修改或恢复跟随。网页端暂不支持加密发送，开启后会保留草稿并提示使用桌面或手机客户端。
- 会话列表顶部显示实时连接状态，点击可手动同步。网络恢复后核心会重发待确认的消息。明确失败的消息可点「重试」，沿用原消息标识。

## 系统通知

正式登录后，在「设置 → 系统通知」开启提醒。使用 HTTPS 或本机开发地址，允许浏览器发送通知。页面保持联网时，持有设备锁的标签页接收 MQTT，前台在其他会话收到消息时显示应用内横幅，后台由浏览器显示系统通知。B 版每个会话只保留一条，显示最新摘要和实际未读数。已读和撤回会静默校正或移除原通知。新收到的好友申请单独提醒，朋友圈不触发系统通知。

浏览器通过 [Service Worker](src/notifications/worker.ts) 处理通知点击。生产入口为 `/static/imweb/firebase-messaging-sw.js`，作用域为 `/static/imweb/`。Worker 不读取登录凭据，使用独立的 IndexedDB 记录校验登录代次、绑定摘要和去重标识。退出或切换账号后，旧通知失效。演示和临时会话不注册离线提醒。

### 可选的 FCM 兜底

本机通知无需 Firebase 配置。若需页面断开 MQTT 后继续接收提醒，先在服务器配置 [syspush](../../docs/SYSTEM_NOTIFICATIONS.md)，再为 IM Web 构建提供以下公开参数。使用 [Web 镜像](../../infra/deploy/web.Dockerfile) 时传入同名构建参数。

| 构建变量 | 来源 |
| --- | --- |
| `VITE_FIREBASE_PROJECT_ID` | 与服务端一致的 Firebase 项目 ID |
| `VITE_FIREBASE_API_KEY` | Firebase Web 应用的 API key |
| `VITE_FIREBASE_APP_ID` | Firebase Web 应用 ID |
| `VITE_FIREBASE_MESSAGING_SENDER_ID` | Web 应用配置的 messagingSenderId |
| `VITE_FIREBASE_VAPID_KEY` | 项目云消息设置中的 Web Push 公开密钥 |

这些值会进入浏览器脚本。服务账号、私钥和服务端凭据不得放入前端配置。用户选择「离线提醒」后，客户端才加载 [Firebase SDK](src/notifications/firebase.ts)，使用 [FID 注册接口](https://firebase.google.com/docs/cloud-messaging/migrate/tokens-to-fids) 绑定当前安装实例。SDK 和后台接收脚本由本站提供。自定义 CSP 时允许本站的 worker，并允许连接 `https://firebaseinstallations.googleapis.com` 和 `https://fcmregistrations.googleapis.com`。

FCM 使用 data 消息。点击远程聊天通知先核对身份并同步会话列表，点击好友申请进入待处理列表。浏览器完全退出或系统限制后台运行时可能收不到提醒，恢复后按原流程补拉。关闭离线提醒仍可使用在线通知。

运行 `npm test -- notifications.spec.ts` 验证注册、点击、合并与去重。用例使用本机模拟网关、MQTT 和通知接口，不向设备发送真实提醒。

## 保持登录

刷新或重新打开同一站点时，网页会使用原设备会话向服务端核对身份，重新连接 MQTT 并拉取消息和通讯录。网络不可用时可重试。会话失效或点击「设置 → 退出登录」后会清除本地登录记录。共用设备请主动退出。浏览器存储不可用时会提示仅当前页面有效。

同一浏览器配置下，同源的标签页共享一个登录记录。Web 核心使用设备 ID 作为 MQTT 客户端 ID。网页用 Web Locks 协调同一设备的连接，在新标签页点「在此页继续」可以转移会话。要同时测试两个账号，请使用两个独立浏览器配置。

[会话存储](src/core/vault.ts) 沿用原来的 `RuntimeState` 二进制格式，恢复时先向网关核对身份。会话快照只保留设备、会话、网关、待确认发送、待处理申请及问候关闭记录。Web Crypto 用 AES-GCM 加密这些数据，密文与不可导出的密钥保存在同源 IndexedDB 中。同源脚本仍能使用该密钥。会话快照不保存密码、完整历史或附件内容。草稿、收藏、置顶及界面设置只在当前页面有效。

## 资料和设置

头像打开我的资料，齿轮打开设置。宽屏保留主导航和设置目录，窄屏按页面逐层返回。点单聊标题或消息头像看资料，点右上角「…」查看聊天详情。宽度不足时资料占用聊天区域，返回恢复原聊天。未保存的文字草稿只留在当前页面的内存中。

「我的资料 → 更换背景」可以选择配色和图案，也可选择照片，拖动、滚轮或双指缩放后保存。只提交横幅区域的 1500 × 600 PNG。预览图随资料公开，非好友也可能看到。选择「恢复默认」后点「保存并展示」生效。正式登录后还可以出示、保存和刷新个人二维码。换码前会提示旧码失效。

## 图片和文件

点左上角头像进入「个人资料」，窄屏可从「设置」进入。点「更换头像」选择 JPG、PNG、WebP 或 AVIF 图片（最大 20 MiB）。拖动或按方向键调整位置，滑块、滚轮和双指均可缩放。重置会恢复居中取景。确认保存后只上传方框内的 1024×1024 PNG，取消会保留原头像。离线演示中的修改只在当前页面有效。

在私聊或群聊中，使用输入框上方的图片和文件按钮，也可拖入文件或粘贴截图。支持多选，点发送后附件和文字分别出现在聊天里，可立即写下一句。最多同时上传三个附件，文字可以先到。每个附件的半透明圆环按分片回执更新，首片等待期间显示旋转短弧。点圆环可取消该项，重试不会发送输入框里的新草稿。点击图片放大并下载，点击文件卡片下载。聊天详情中也可以查看附件。普通文件按需下载。

会话图片优先显示已下载的原图。没有缓存时，可见区域附近小于 5 MiB 的图片会自动下载原图，达到 5 MiB 的图片需点击加载。下载时缩略图中央显示进度圆环。刷新后仍需恢复登录和同步消息。对于已加载且未撤回的消息，缓存命中时直接在浏览器解密并校验原件，无需请求 `media/Get` 或对象存储。只有缩略图时可以先看预览，点击再下载原图。

「设置 → 媒体缓存」显示图片原图、缩略图、语音与音频、视频和文件的数量与大小。可以多选或全选，确认后清除。清理不会删除聊天记录和已另存的文件。远端文件失效后可能无法重新下载。

IndexedDB 按当前登录保存附件密文、校验与显示信息、仅可用于解密且不可导出的 Web Crypto 密钥，以及公开缩略图。缓存不包含原件明文、签名下载链接或原始密钥字节。同源脚本仍可调用该密钥。只有密文的旧版缓存需要一次成功的 `media/Get` 才能升级。授权已不可用时，旧密文本身无法恢复出原件。

AirIM 不按总容量自动淘汰，实际可用空间受浏览器配额限制。退出、切换登录或登录失效时清理。浏览器不允许持久存储或空间不足时，下载仍可使用，但新内容可能无法缓存。对象存储不允许跨域读取公开缩略图时，页面直接显示远端预览。

上传遵循[媒体服务](../../service/media/README.md)返回的分块大小，单文件需大于 0 且不超过 100 MiB。上传中断时在原页面点「重试」，沿用上传标识从服务端确认的分块继续。未完成上传前刷新页面需重新选择文件。上传完成后，Web 核心的待发送队列只记录资源引用。下载使用原会话目标、消息 ID 和资源 ID，消息撤回后网页关闭预览、释放本地链接。已另存的文件仍留在下载目录。

[文件传输](src/core/transfer.ts) 按照 [Go 分帧协议](../../infra/filetransfer/crypto.go) 使用 Web Crypto 处理 AES-GCM 帧，按 6 MiB 分片直传，下载校验完整文件 SHA-256 后才生成预览或下载链接。对象请求限制到站点配置的源，禁用重定向和 Cookie。普通附件使用媒体服务的服务器端加密模式，服务端需配置 `AIRIM_MEDIA_STORAGE_KEY`。当前网页尚未接入端到端加密的私密附件。

## 离线演示

[演示入口](http://127.0.0.1:5173/?demo=1) 使用模拟账号，可预览图片、拖放附件、体验机器人回复。页面不连接聊天服务，刷新后恢复初始数据。`npm run build:offline` 生成单文件 `dist/offline/index.html`，可单独复制并在浏览器中打开。如果两种构建都需要，请最后运行离线构建。

## 验证

```sh
npx playwright install chromium
npm test
```

测试在本机 4174 端口启动 Vite 测试服务。如已有 Chrome，可设置环境变量 `AIRIM_BROWSER_CHANNEL=chrome`。默认验证 64 位 ID、WebSocket 订阅和断线重连、本地会话损坏后的恢复、模拟网关拒绝登录时的错误提示和密码清空，以及演示模式的草稿、输入法、搜索、撤回、附件、群聊和窄屏返回。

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

[正文推送联调](tests/push.spec.ts) 用私聊和群聊验证实时收件、回读次数及离线撤回恢复。用同样的方式提供独立网关和两枚新邀请码，设置 `AIRIM_TEST_PUSH=1`，运行 `npm test -- tests/push.spec.ts`。该用例会创建账号和群并收发、撤回消息，无需对象存储。
