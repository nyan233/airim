# AirIM 来电与通话通知

**Android 和 Windows 客户端已接入。** 登录后允许系统通知，保持客户端在线。在后台或托盘收到一对一语音、视频来电时，可以直接接听、拒接。接通后同一条通知提供挂断。**主叫取消时，被叫停响并移除接听按钮**，原通知仍可见时短暂显示「对方已取消」后收起。无需更新服务端。

## 先试原型

下载或在本地打开 [通话通知交互原型](call-notifications.prototype.html)，无需启动服务。手机和电脑模拟同一被叫账号，窄屏用顶部设备选择器切换。可直接进入 [视频来电](call-notifications.prototype.html?type=video)、[锁屏隐藏身份](call-notifications.prototype.html?private=1)、[主叫拨出](call-notifications.prototype.html?direction=out) 或 [电脑通话中](call-notifications.prototype.html?scene=connected&device=windows)。

![Android 与 Windows 的来电、接通和主叫取消通知对照](images/call-notifications.png)

图中两行分别展示在对应设备接听的效果。右列是接听前对方取消的分支。实际一次通话只能有一台被叫设备接通。

| 想看什么 | 在原型里怎么试 | 预期结果 |
| --- | --- | --- |
| 手机接听，电脑停响 | 在手机通知点「接听」，等计时开始后点「挂断」 | 电脑撤掉操作，短暂显示「已在其他设备接听」。手机从连接中进入计时，挂断后显示通话时长 |
| 对方收回呼叫 | 点「重新来电」→「对方取消来电」 | 两端同时失去接听和拒接按钮。3 秒后通知消失，可点「重看结束提示」 |
| 只想关掉电脑提醒 | 点 Windows 通知右上角 ×，再到手机接听 | 电脑收起本机提醒，手机仍能接听。若改点「拒接」，这次呼叫在所有设备结束 |
| 自己取消拨出 | 选「我拨出」，再点通知里的「取消呼叫」 | 只有发起设备可取消。也可先模拟「对方接听」，对比连接中和通话中的「挂断」 |
| 边接听边取消 | 刚点「接听」就点「对方取消来电」 | 模拟取消先到达服务端。迟到的接听结果不会让来电重新出现 |

原型复用[系统通知原型](syspush.prototype.html)里的示例联系人和壁纸，静默运行。切换类型或视角会重开演示。响铃停留到手动操作，通过「30 秒无人接听」模拟超时。演示假设解锁和媒体授权已通过，只展示通知及简化通话页，不请求系统通知、麦克风或摄像头权限。

## 用户会看到什么

**一通电话在每台设备上最多保留一条通话通知。** 标题优先用本机备注，其次用昵称，取不到时显示「AirIM 通话」。只用缓存头像，缺失时立即显示占位图。语音和视频用文字及图标区分，不在锁屏或通知中心展示实时画面。

| 时机 | 通知文案与动作 | 结束或切换条件 |
| --- | --- | --- |
| 被叫响铃 | 「语音来电」或「视频来电」，提供「拒接」「接听」 | 点正文只打开通话页。明确接听才允许建立媒体连接 |
| 主叫等待 | 「等待对方接听」，提供「取消呼叫」 | 只在发起设备显示。对方接听后改为「正在连接」 |
| 正在接听 | 立即停止本机铃声，显示「正在接听…」 | 本机不再接受第二次提交。其他设备等服务端裁决，仍可能先接听 |
| 正在连接 | 参与设备显示「正在连接…」和「挂断」 | 接听成功不代表已经接通。双方报告连接成功后才开始计时 |
| 通话中 | 「语音通话中 · 00:42」或「视频通话中 · 00:42」，保留「挂断」 | 点正文返回通话页。Windows 预览另有「返回通话」。静音和摄像头控制留在应用内 |
| 对方取消或其他设备先接 | 「对方已取消」或「已在其他设备接听」 | 立即停响，移除通话操作，静默显示约 3 秒后清除。已收起时不重弹 |
| 拒接、超时、挂断 | 按双方视角显示「已拒接」「对方已拒接」「未接来电」「无人接听」或通话时长 | 释放资源，结束提示不带可执行的通话按钮。未接记录留在原会话，不另建一条聊天消息 |

**关闭提醒只影响本机。** 在系统允许关闭时，划走通知或点 × 不调用拒接或挂断。当前来电不因重复邀请、头像加载或轮询再次弹出。通话中关闭提醒也不结束通话，仍可回应用操作。系统不允许划走时不额外模拟关闭。

**前后台只响一次。** 前台使用原有通话浮层，Windows 退到后台时使用通话卡片，Android 使用通知栏。来回切换交接提醒，同一时刻只保留一个响铃来源。暂停通知、系统未授权或提醒类别被关闭时不发后台提醒。用户主动通话后，平台要求保留的通话指示按系统规则展示。

**小窗外观。** Windows 通话卡片和 Android 语音小窗跟随 AirIM 主界面的浅色或深色。视频有画面时，姓名和时长仍使用带阴影背景的浅色文字。系统通知栏和系统模板由设备决定外观。

**Windows 通话卡片。** 桌面右下角的卡片靠近任务栏，显示头像、姓名、语音或视频类型。来电左侧拒接、右侧接听，接通后改为返回通话和挂断。显示卡片不会激活主窗口。点击右上角 × 收起，计时和主题更新不会把它重新弹出。系统专注模式、高对比度或读屏需要时交给系统通知模板。

**Android 在主屏收到来电。** 亮屏解锁时，来电横幅保留红色拒接和绿色接听按钮。接听、拒接、对方取消、其他设备接听或到达服务端响铃期限后撤掉来电操作，最长 30 秒。系统可能允许用户提前收起。未弹出时，检查「通知设置」中的「消息与提醒」类别，以及手机系统的[应用悬浮通知开关](https://www.mi.com/global/support/article/KA-33183/)。通知显示与接通后的画中画是两个独立设置。

小米、Redmi 和 POCO 的通知栏正文和操作交给系统绘制，顶部横幅使用 AirIM 自定义布局。在 HyperOS 3 真机上，给折叠状态也指定自定义布局会使整条来电提醒被折叠。保留标准正文后可以显示自定义横幅。系统拒绝增强提醒时，退回到相同通道上的普通操作通知。

**Android 回主屏。** 在支持并允许[画中画](https://developer.android.com/develop/ui/views/picture-in-picture)的 Android 8 及以上设备，发起呼叫或确认接听后回主屏，可拖动通话小窗。语音显示联系人、静音状态和计时，视频优先展示对方画面。点小窗可展开或挂断，通知栏仍保留原操作。仅收到邀请或普通聊天时不会自动打开小窗。系统未允许画中画时可在系统设置的应用特殊权限里为 AirIM 开启。

**Android 锁屏和息屏。** 当进程仍在线且系统允许全屏来电时，系统可以唤醒屏幕并显示[独立来电页](../client/desktop/android/app/src/main/kotlin/io/github/nyan233/airim/IncomingCallActivity.kt)。来电页使用独立任务，不显示聊天、不出现在最近任务列表中，也不会自动解锁。打开「通知设置 → 锁屏隐藏通话联系人」后，来电页和通知均隐藏姓名和头像。

| 操作 | 结果 |
| --- | --- |
| 拒接 | 结束本次邀请，手机仍然锁定 |
| 接听语音 | 已授权麦克风时，点接听后复核原来电，保持锁定并显示连接状态、计时和挂断。若未授权，先解锁再进入应用授权 |
| 接听视频 | 先完成系统解锁，再核对来电并接听。取消解锁不打开摄像头 |
| 对方取消、其他设备先接或到期 | 收起来电页，不展示聊天。旧的解锁结果不能接听下一通电话 |

在 Android 14 及以上的「通知设置 → 锁屏来电」中查看全屏通知授权状态。小米、Redmi 和 POCO 可点「小米锁屏权限」，检查[锁屏显示和后台弹出界面](https://www.mi.com/global/support/faq/details/KA-497760/)。系统勿扰可能单独禁止亮屏和全屏显示。AirIM 不修改这些设置。

**其他授权。** Windows 启用聊天代理时，通知接听先打开带直连风险提示的通话页，需再次确认接听。权限被拒时释放已取得的资源并提示检查权限。

## 接入现有客户端

[Go 核心](../client/core/call.go)独立分发通话事件。[ChatModel](../client/desktop/lib/core/chat_model.dart) 把 `call.*` 交给 [CallController](../client/desktop/lib/core/calls.dart)，[通话浮层](../client/desktop/lib/ui/call_overlay.dart)和[通话通知](../client/desktop/lib/core/call_notifications.dart)共用它接听和结束通话。通知通过[系统通知桥](../client/desktop/lib/core/system_notifications.dart)绑定当前账号，独立于聊天摘要的处理队列，复用[现有 PB](../pb/call/api.proto)和[通话服务](../service/call/calls.go)。

| 用户动作或事件 | 复用的信令 | 客户端必须核对的结果 |
| --- | --- | --- |
| 接听 | 被叫在 `RINGING` 调用 `Accept` | 以服务返回的阶段和 `answered_elsewhere` 为准。只有被选中的设备进入连接流程 |
| 拒接 | 被叫响铃时调用 `Reject` | `ENDED / DECLINED`，所有设备停响 |
| 取消呼叫 | 发起设备在响铃时调用 `Hangup` | `ENDED / CANCELLED`。被叫从 `call.ended` 或 `Sync` 得知取消，无需反向再挂断 |
| 挂断 | 原主叫设备或成功接听设备调用 `Hangup` | 首次连接尚未成功时结果为 `FAILED`，已有接通时间时为 `COMPLETED`。本机立即停止采集，不等待网络回包 |
| 无人接听 | 响铃按服务端 `expires_at_ms` 到期 | 最长 30 秒，服务确认 `MISSED` 后才标为未接。连接建立窗口为 20 秒。[超时处理](../service/call/store.go) |

### 实现中最容易出错的地方

1. **通知跟随通话状态。** 在账号绑定时监听同一个控制器，切换账号、退出或销毁时解绑。沿用单一 MQTT 连接。通知保留上一份通话状态和主被叫方向，控制器单独标明主叫取消、其他设备接听和被叫未接。通话中使用原始接通时间，换网重连不会重新计时。
2. **按钮只能操作原来那通电话。** 通知按服务器、账号、设备及 `call_id` 隔离，使用独立于聊天的通知标识。按钮携带不透明引用和明确的动作，校验登录会话、通话 ID、角色、有效期与当前阶段后再执行。旧的「拒接」不能在接通后误变成 `end()` 产生的挂断。进程重启、状态不明或解锁返回时，用原 ID 调 `Sync`。旧登录、找不到通话、已在他处接听或已结束时清除旧通知，不自动打开音视频设备。
3. **事件可能乱序。** 同一通话的旧版本不能覆盖新状态，终态先到也要拦住迟到的邀请。收到 [多端接听通知](../service/call/delivery.go)后先撤销其他设备上的操作。若接听与取消竞争，检查回包中的 `ENDED`，遇到来源为 `call` 的 `CALL_CONFLICT` 先同步。重复点击只提交一次。仅允许以同一通话重试，结果未知时先查状态。
4. **清除和显示要按通话隔离。** 取消到达时停止声音、振动、计时和待显示任务。异步显示完成后再次检查归属，旧通知的延迟清除不能删掉下一通来电。断线、`call.resync`、重连或回到前台后核对 `Sync`。到截止时间先撤销失效的按钮，不能因重复邀请重新获得 30 秒。无法静默替换时直接撤掉旧通知。
5. **避免重复提醒。** 通话通知独立管理，不放进按未读会话或好友申请清理的列表。沿用 [RecordCall](../service/message/call.go) 的唯一历史摘要。同一设备已经提醒过的通话，其 `KIND_CALL` 记录只更新历史、未读和已有聊天摘要，不再次响铃。离线设备之后收到的普通「[通话]」摘要不生成接听按钮。

### 平台边界

| 平台 | 处理方式 | 需要真机验证 |
| --- | --- | --- |
| Android | [原生通知](../client/desktop/android/app/src/main/kotlin/io/github/nyan233/airim/CallNotifications.kt)复用「消息与提醒」类别。系统模板与[自定义布局](../client/desktop/android/app/src/main/res/layout/incoming_call.xml)共用相同的操作和权限。拒接、取消和挂断发给非导出的接收器。媒体就绪后启动[麦克风和摄像头前台服务](https://developer.android.com/develop/background-work/services/fgs/service-types)，语音只声明麦克风类型。通话中使用系统 [CallStyle](https://developer.android.com/develop/ui/compose/notifications/call-style) 和计时器，挂断即停止服务 | 锁屏解锁、通知权限、厂商限制、后台持续通话。系统限制后台启动服务时仍保留挂断入口，音视频可用性受系统影响 |
| Android 画中画 | [Activity 适配](../client/desktop/android/app/src/main/kotlin/io/github/nyan233/airim/CallPicture.kt)在用户离开前设置动作，Android 12 起启用自动进入，旧版由 Home 回调进入。[Flutter 浮层](../client/desktop/lib/ui/call_overlay.dart)复用原通话和视频渲染器，退出小窗时保留聊天页 | 从主屏拖动、展开、挂断、对方挂断、系统禁用画中画及通话结束后再离开应用 |
| Windows | [原生卡片](../client/desktop/windows/runner/call_popup.cpp)按窗口 DPI 和显示器工作区放置。通过[通知通道](../client/desktop/windows/runner/notification_settings.cpp)把每个操作交给现有实例。依据[系统通知状态](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/nf-shellapi-shqueryusernotificationstate)和[专注模式](https://learn.microsoft.com/en-us/uwp/api/windows.ui.notifications.toastnotificationmanagerforuser.notificationmode)选择卡片或系统模板 | 托盘驻留、不同缩放和多显示器、系统通知回退、关闭和重复激活 |
| 其他客户端 | iOS、macOS、Linux 后续各自验证系统通话入口。浏览器和 TUI 暂无完整通话界面，首版不展示接听按钮 | 能力不足时保留已有应用内处理路径，不展示不可用动作 |

Android 声明 `USE_FULL_SCREEN_INTENT`，只为首次到达、尚未过期的实时来电设置[高优先级来电入口](https://developer.android.com/reference/android/app/Notification.Builder#setFullScreenIntent(android.app.PendingIntent,%20boolean))。系统决定显示横幅还是启动来电页。该入口只展示来电，不授予接听同意。原生页面根据本进程中对应的通话引用和 `expires_at_ms` 校验有效性，过期或进程重启时直接退出。Android 14 起，系统即使[不允许全屏启动](https://source.android.com/docs/core/permissions/fsi-limits)，仍可展示限时悬浮通知。静默更新、去电、通话中和结束提示不设置全屏入口。响铃时不启动采集或保活服务，不申请「显示在其他应用上层」权限。

**范围限于进程仍可接收实时信令的设备。** [系统推送](SYSTEM_NOTIFICATIONS.md)的聊天和好友申请兜底不承担来电唤醒。应用被系统冻结、被杀或设备离线时，不保证来电及时送达。进程重启后旧的操作引用失效，重新同步有效来电，不自动打开麦克风或摄像头。

## 验收重点

| 场景 | 通过条件 |
| --- | --- |
| 小米手机先回主屏，再收到来电 | 亮屏解锁、允许悬浮提醒、关闭勿扰的测试环境中，第 10 秒、第 27 秒仍能在主屏看到接听和拒接。另测中途取消后立即撤掉两个按钮。仅有通知栏记录不足以通过 |
| 切换主界面浅色、深色和跟随系统 | 卡片背景、文字和按钮同步更新，计时延续，不重新响铃 |
| 一名主叫，两台被叫设备同时接听 | 只有一台开始采集和计时，另一台的旧按钮无法挂断已接通的通话 |
| 对方在响铃、接听请求途中、解锁时取消 | 以服务端结果为准。已取消时立即去掉操作，迟到的邀请或接听回包不能重新打开设备 |
| 熄屏后收到语音和视频来电 | 检查屏幕由来电唤醒、来电页位于锁屏之上、隐藏联系人生效，未主动接听前麦克风和摄像头未打开。分别检查允许和拒绝全屏通知、勿扰模式 |
| 重复邀请、网络断开、错过结束事件 | 不重复响铃，不延长有效期。恢复后核对状态，不把历史摘要当来电 |
| 切账号、收到下一通来电、点击旧通知 | 不误接、不误挂，不清除新来电或同一联系人的聊天提醒 |
| 关闭通知、禁用权限、拒绝媒体授权 | 单机收起不影响他端。无权限时仍可回到应用，媒体失败后无残留采集或计时 |
| 语音、视频分别从通知接听并挂断 | 双向媒体可用，挂断后释放麦克风和摄像头，两端各看到同一条通话记录 |

在 `client/desktop` 下运行以下检查。第二条用于已允许通知的专用测试设备，替换设备编号。测试只发送本机示例通知，不拨号或采集音视频。

```sh
flutter test test/call_colors_test.dart test/call_notifications_test.dart test/system_notifications_test.dart test/calls_test.dart
flutter test -d emulator-5618 --dart-define=AIRIM_TEST_CALL_NOTIFICATIONS=true integration_test/call_notifications_test.dart
flutter test -d emulator-5618 --dart-define=AIRIM_TEST_CALL_NOTIFICATIONS=true --dart-define=AIRIM_TEST_RINGING=true integration_test/call_notifications_test.dart
flutter test -d emulator-5618 --dart-define=AIRIM_TEST_CALL_NOTIFICATIONS=true --dart-define=AIRIM_TEST_LOCKED_CALL=true integration_test/call_notifications_test.dart
flutter test -d emulator-5618 --dart-define=AIRIM_TEST_CALL_NOTIFICATIONS=true --dart-define=AIRIM_TEST_LOCKED_VIDEO=true integration_test/call_notifications_test.dart
flutter test -d windows --dart-define=AIRIM_TEST_CALL_NOTIFICATIONS=true --dart-define=AIRIM_TEST_CALL_ACTIONS=true integration_test/call_notifications_test.dart
flutter test -d emulator-5618 --dart-define=AIRIM_TEST_CALL_PICTURE=true integration_test/call_picture_test.dart
```

加上 `--dart-define=AIRIM_TEST_CALL_ACTIONS=true` 后，按顺序在系统通知中点接听、挂断和拒接。Android 测试设备已授予麦克风权限时，可再加 `--dart-define=AIRIM_TEST_CALL_SERVICE=true` 检查前台服务。锁屏、系统休眠、双向音视频及硬件释放仍需真实设备联合验收。

长响铃用例单独运行。看到回主屏提示后 6 秒内按 Home，保持亮屏，不触碰通知。用例检查通知记录在响铃期间存续且到期清除。另在第 10 秒和第 27 秒观察顶部横幅，或核对 SystemUI 中该通知是否仍在 HeadsUp 分组。普通横幅收起后仍有通知记录，两项需要分别确认。

锁屏用例需要专用设备允许全屏通知和麦克风权限。在提示后 7 秒内熄屏。语音用例检查匿名来电，点接听和挂断，再次熄屏后拒接第二通。视频用例点接听后按系统要求解锁，检查未走锁屏语音的接听路径。两项只模拟信令，实际媒体仍需双端验证。

画中画测试使用模拟通话。出现通话界面后上滑回主屏，拖动小窗，点开小窗再点挂断。测试检查姓名在可见区域、聊天内容已隐藏，并且只产生一次挂断。
