# 一对一通话的换网恢复与中继管理

HTTP 和 MQTT 负责信令。音视频走 WebRTC 直连或 TURN/UDP。信令通畅只说明能交换状态。验收必须检查双方的声音、动态画面和选中路径。

## 恢复流程

1. [Flutter 控制器](../client/desktop/lib/core/call_recovery.dart)监听 ICE、PeerConnection 和媒体计数。Android 额外监听系统默认网络变化，其他原生平台使用 WebRTC 事件、前台恢复及实时连接通知。换网后立即同步，短暂抖动允许自行恢复。持续断连约 3 秒或预期有媒体但约 5 秒没有新包时请求修复。静音、关摄像头和统计缺失会影响判断。
2. 双方在 Invite、Accept 声明恢复能力。任一端都可以通过 Sync 上报当前代的恢复请求，服务端合并同时发生的请求，向参与设备发出 `call.recovery`。双方确认同一轮后，由主叫调用 `restartIce()` 并核对新 Offer 的 ICE 凭据是否变化。协商中的凭据、SDP 和候选地址不得进入日志。
3. [call 服务](../service/call/calls.go)接受下一代 Offer 后保留原接通时间，重置两个方向的序号和存活标记。丢失响应时客户端先 Sync，再重送原序号和原内容。约 8 秒仍未双向接通时允许一次重建，沿用首轮 20 秒截止时间。无法应用新配置或重启无效时可以直接重建。重用本地采集，保持静音、镜头和摄像头开关。结束后释放资源。
4. 只有视频异常时，保留语音并显示提示。发现解码进度领先于显示时尝试重绑远端渲染器。持续停顿时接收端通过 Sync 报告，服务端定向提醒发送端重新挂接当前视频轨道。同一发送端 20 秒内最多尝试一次。视频压缩、带宽自适应与选择性补包仍由原生 WebRTC 处理。
5. 旧端未声明支持时保留主叫发 Offer 的兼容流程。先升级 call 的全部副本，再更新 admin、AdminWeb 和 Flutter 客户端，避免混用不认识新协议的服务端。单次恢复不创建新邀请或第二条通话记录。

## UDP 中继

通用部署见 [call 说明](../service/call/README.md)。单节点限制对端的拓扑可使用 [UDP 配置模板](../infra/deploy/turnserver.udp.conf.example)。以下是模板约定，示例中的保留地址和域名必须替换。

- 建立独立域名指向可达的公网 IPv6，在宿主机和入口防火墙开放 UDP 35443。TCP 同号端口可继续承载 HTTPS 和 WSS。TURN 不经过 HTTP 路由。前缀变化后核实 DNS 和 coturn 监听地址是否同时更新。IPv4 客户端需要额外的可达入口。
- 为 coturn 分配独立的本机中继地址。模板仅允许向这个中继地址发包。双方都要从同一节点取得中继候选，节点在本地 UDP 49160–49191 范围内转发。用宿主机防火墙将这些中继套接字的出口限制到该地址和端口范围，隔离主机上的其他服务。此模式不支持单端中继直接向公网对端转发。先在目标平台强制两端走中继验证，再用于公网。策略限制 IP，不能证明两个分配属于同一通话。
- 在受保护的私有文件中配置 `static-auth-secret`，与 call 的 TURN 密钥保持一致。设置 `AIRIM_ICE_URLS=stun:turn.example.invalid:35443,turn:turn.example.invalid:35443?transport=udp`。默认只提供 UDP 中继，完全封锁 UDP 时可能无法通话。
- 只有原主叫设备和成功接听的设备在通话建立中或已连接时可以领取凭据。默认有效期 600 秒。匿名授权标识在同一通话同一端的续期期间保持稳定。剩余时间超过 60 秒时重用凭据，重新签发时按账号和设备分别限额，默认每分钟 12 次。额度耗尽时保留 STUN 和直连能力。挂断停止签发，已发凭据及已创建的分配遵循各自的过期规则。

## 启用 Admin 管理

「服务管理 → 通话中继」只用于查看、刷新和调整配置。由 admin 校验 `admin.call.read`、`admin.call.write` 后调用 call 的内部 RPC。配置由 call 条件写入 metakv 的 `config/call/relay_policy`。每次保存携带读取时的版本和变更原因。版本冲突后重新读取再提交。保存成功表示策略已写入 metakv，实际生效版本和用量在 [Prometheus](../infra/metrics/README.md#通话中继指标) 中查看。

### 部署节点管理程序

默认部署无需启用管理控制台。要让 Admin 的配额和带宽实际作用于 coturn，另行部署 call 镜像里的 `relay-agent`。程序每 5 秒向私网 call RPC 上报签名状态并拉取策略。它只连接本机管理接口，不接受远程管理命令。

1. 为 call 和节点管理程序准备同一份独立随机密钥文件，至少 32 字节，不能复用 TURN 密钥或管理员凭据。Compose 在主栈叠加 [compose.relay-key.yaml](../infra/deploy/compose.relay-key.yaml)，指定 `AIRIM_RELAY_AGENT_KEY_FILE`。Swarm 预先创建名为 `relay_agent` 的外部 Secret，叠加 [stack.relay-key.yaml](../infra/deploy/stack.relay-key.yaml)。仅给需要的容器用户读取权限。
2. 在 coturn 的私有配置中移除 `no-cli`，设置 `cli`、`cli-ip=127.0.0.1`、`cli-port=5766` 和独立的强随机 `cli-password`。将同一管理密码存入节点管理程序只读文件，至少 16 字节。管理接口只能在回环地址监听，禁止公网或 LAN 转发。保留 `use-auth-secret` 和对端限制。
3. 在中继主机指定 `AIRIM_TURN_CONFIG`、`AIRIM_CALL_IMAGE`、`AIRIM_RELAY_NODE`（节点唯一名称）、`AIRIM_CALL_ADDR`（可从该主机访问的私网 call RPC 地址，默认端口 6635）、`AIRIM_RELAY_AGENT_KEY_FILE`、`AIRIM_COTURN_CLI_PASSWORD_FILE`。私网 RPC 不得对公网发布。密钥和管理密码均通过文件提供。时钟偏差须小于 30 秒。
4. 在仓库根目录用以下命令验证合并后的服务名。若宿主机已运行其他 coturn，请在维护期切换，避免争用监听端口。

```sh
docker compose -p airim-turn -f infra/deploy/compose.turn.yaml -f infra/deploy/compose.turn-managed.yaml config --services
docker compose -p airim-turn -f infra/deploy/compose.turn.yaml -f infra/deploy/compose.turn-managed.yaml up -d
```

### 判断策略是否生效

- 版本 0 保留 coturn 文件默认值。首次保存会发布完整策略，请核对当前本机限制，避免意外放宽。call 副本通过 metakv 订阅应用签发策略。没有节点管理程序时，Admin 仍能调整凭据，但无法控制实际转发配额和带宽。
- 管理程序仅写入 `user-quota`、`total-quota`、`max-bps` 和 `bps-capacity` 四个数值。单会话及节点容量在页面以 Mbps 展示，策略按十进制 kbit/s 保存，下发时换算为 B/s，收发分别计算。0 表示不限。节点预算限制 coturn 可分配的容量，不保证网卡瞬时总流量。单个用户配额按 TURN 身份计，双端中继通常至少占两份分配。换网时应预留新旧分配短暂共存的空间。
- 节点回读默认值和当前认证域确认一致后才上报已生效。适用于独立的单认证域节点，避免同时用数据库覆盖同一组限制。重启后管理程序重新对齐。某项失败时已写入的其余值可能先行生效，管理程序会重试。回滚时使用当前版本提交上一次有效的完整策略。需要中止管理时先停管理程序，再在维护期恢复本地文件配置。
- 核对各 call 副本加载的版本、每个中继节点最后确认的版本及节点状态。只有节点处于 `applied` 且版本与已保存版本一致时，才确认该节点已生效。核对预期副本数，已上报节点不代表所有部署实例。已建立的分配不承诺立刻改变带宽，新限额用新分配验证。

## 验收

- Android 分别作主叫与被叫，与另一台手机或桌面端互通。语音和视频分别测试移动数据关开 1、3、10 秒，Wi-Fi 切蜂窝及切回。确认双向声音和动态画面恢复、挂断即时可用、计时连续、静音和关摄像头状态保持、最终只有一条摘要。
- 只中断媒体，保留信令，分别检查双向停流、单向异常和只有视频停顿。仅视频异常时语音应连续。检查同时换网、恢复中挂断、重复通知和连续多次换网。
- 限制直连后核对两个端点均选中中继且使用 UDP。在隔离环境验证限制分配数和带宽，调低配额后已有通话应保持，新申请应受限。检查节点断开、回报延迟、过期凭据、管理权限不足与并发保存冲突。
- `go -C service/call test ./...` 默认跳过真实 coturn 测试。仅在一次性隔离节点上同时设置 `AIRIM_TEST_ISOLATED_COTURN=1` 和 `AIRIM_COTURN_CLI_PASSWORD_FILE` 后运行 `go -C service/call test -count=1 -v ./cmd/relay-agent`。该用例会修改该节点的实际限额，禁止对正在服务的节点运行。
