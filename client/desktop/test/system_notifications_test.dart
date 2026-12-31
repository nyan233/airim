import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/notification_content.dart';
import 'package:airim_desktop/core/notification_platform.dart';
import 'package:airim_desktop/core/system_notifications.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/infra/mqtt/api.pb.dart' as mqtt;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/notification_settings.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart' show MethodCall, MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Notification;
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

class _Core extends FakeCore {
  final registrations = <user.RegisterPushEndpointRequest>[];

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (input is user.RegisterPushEndpointRequest) {
      registrations.add(input);
      return user.PushEndpointResponse(bindingRef: 'binding-1').writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

class _Android extends NotificationPlatform {
  _Android(super.support);

  @override
  bool get isAndroid => true;
}

class _Host extends NotificationPlatform {
  _Host(super.support);
  @override
  bool isAndroid = false;
  int requests = 0;
  int settingsOpened = 0;
  String? channelLabel;

  @override
  Future<void> syncChannel(AppLocalizations l) async {
    channelLabel = l.notifySharedChannel;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> permissions({bool request = false}) async {
    if (request) {
      requests++;
      allowed = true;
    }
  }

  final current = <String, Notice>{};
  final displays = <({Notice notice, bool silent, String target})>[];
  late void Function(String?) open;

  @override
  Future<void> initialize(
    AppLocalizations l,
    void Function(String?) open,
  ) async {
    ready = allowed = true;
    this.open = open;
  }

  @override
  Future<List<ActiveNotification>> active() async => [
    for (final item in current.values)
      ActiveNotification(
        id: item.id,
        tag: item.ref,
        title: item.title,
        body: item.body,
      ),
  ];

  @override
  Future<void> show(
    Notice n,
    String target, {
    bool silent = false,
    Uint8List? avatar,
  }) async {
    current[n.ref] = n;
    displays.add((notice: n, silent: silent, target: target));
  }

  @override
  Future<void> clear(Notice n) async => current.remove(n.ref);

  @override
  Future<void> clearAll() async => current.clear();
}

msg.Entry _text(int id, String text, {int sender = 2}) => msg.Entry(
  msgId: Int64(id),
  senderId: Int64(sender),
  kind: msg.Kind.KIND_TEXT,
  content: msg.MessageContent(text: msg.TextContent(text: text)),
);

RuntimeEvent _new(int id) => RuntimeEvent(
  kind: EventKind.REALTIME_NOTICE,
  peerId: Int64(2),
  messageId: Int64(id),
);

RuntimeEvent _notification(String event, List<int> payload) => RuntimeEvent(
  kind: EventKind.NOTIFICATION,
  notification: mqtt.Notification(
    eventType: event,
    payload: payload,
    schemaVersion: 1,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Core core;
  late _Host host;
  late ChatModel model;
  late ConversationState chat;
  late SystemNotifications service;
  late Directory directory;
  final banners = <Notice>[];
  final l = defaultStrings;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'airim-notification-test-',
    );
    host = _Host(directory);
    banners.clear();
    service = SystemNotifications(
      directory,
      strings: () => l,
      restore: () async {},
      avatar: (_) async => null,
      banner: (notice, tap) => banners.add(notice),
      platform: host,
    );
    await service.initialize();
    chat = ConversationState(peerId: Int64(2), messages: [_text(1, '第一条')]);
    core = _Core()
      ..snapshot = RuntimeState(
        gatewayEndpoint: 'https://example.test',
        session: user.AuthResponse(
          sessionToken: 'fixture',
          deviceId: 'phone',
          profile: user.Profile(id: Int64.ONE),
        ),
        conversations: [chat],
      );
    model = ChatModel(core, secretStore: TestSecrets(), notifications: service)
      ..state = core.snapshot
      ..contacts = [contact.Contact(peerId: Int64(2), remark: '小林')];
    model.profiles['2'] = user.Profile(name: '昵称');
    model.preferences['p:2'] = user.ConversationPreferences();
    service.snapshot(model);
    await service.delivered;
    await service.endpoint.save();
  });

  tearDown(() async {
    await service.signOut();
    service.dispose();
    await model.shutdown();
    model.dispose();
    await directory.delete(recursive: true);
  });

  test(
    'B rolls up distinct incoming IDs, keeps gaps, and falls back on revoke',
    () {
      chat.messages.addAll([
        _text(8, 'latest  \n   text'),
        _text(7, 'older'),
        _text(7, 'duplicate'),
        _text(9, 'mine', sender: 1),
        _text(10, 'read'),
        _text(11, 'revoked')..revokedAtMs = Int64.ONE,
      ]);
      chat.ownRead = msg.ReadState(
        readThrough: Int64.ONE,
        extra: [msg.ReadRange(first: Int64(10), last: Int64(10))],
      );
      final rollup = chatNotice(model, chat, l, newId: Int64(7))!;
      expect(rollup.title, '小林（2 条未读）');
      expect(rollup.body, 'latest text');
      expect(model.unread(chat), 2);
      expect(chatNotice(model, chat, l, newId: Int64(10)), isNull);
      chat.messages[1].revokedAtMs = Int64.ONE;
      final previous = chatNotice(model, chat, l)!;
      expect(previous.title, '小林');
      expect(previous.body, 'older');
      expect(previous.ref, rollup.ref);
      expect(notificationRef(model, 'g:2'), isNot(rollup.ref));
      expect(notificationLine('👨‍👩‍👦ab', 2), '👨‍👩‍👦…');
    },
  );

  test(
    'a group notification does not fetch a missing sender profile',
    () async {
      model.groups.add(group.Group(groupId: 'work', name: 'Team'));
      model.preferences['g:work'] = user.ConversationPreferences();
      core.snapshot.conversations.add(
        ConversationState(
          groupId: 'work',
          messages: [_text(9, 'hello', sender: 37)],
        ),
      );
      service.realtime(
        model,
        RuntimeEvent(
          kind: EventKind.REALTIME_NOTICE,
          groupId: 'work',
          messageId: Int64(9),
        ),
      );
      await service.delivered;
      expect(core.routes, isNot(contains('user/GetProfile')));
      expect(banners.single.body, 'hello');
      expect(banners.single.avatarUserId, isNull);
    },
  );

  test(
    'group rollup, media labels and plain text do not reveal paths or URLs',
    () {
      model.groups.add(group.Group(groupId: 'work', name: '项目组'));
      model.preferences['g:work'] = user.ConversationPreferences();
      final conversation = ConversationState(
        groupId: 'work',
        messages: [
          _text(1, '旧消息', sender: 3),
          msg.Entry(
            msgId: Int64(2),
            senderId: Int64(2),
            kind: msg.Kind.KIND_FILE,
            content: msg.MessageContent(
              media: msg.MediaContent(
                filename: r'C:\private\会议.pdf',
                resourceId: 'secret',
                caption: 'caption',
              ),
            ),
          ),
        ],
      );
      final n = chatNotice(model, conversation, l)!;
      expect(n.title, '项目组（2 条未读）');
      expect(n.body, '小林：[文件] 会议.pdf');
      model.groups.clear();
      expect(chatNotice(model, conversation, l), isNull);
      final media = msg.MessageContent(
        media: msg.MediaContent(
          caption: '说明',
          filename: 'https://example.test/download',
        ),
      );
      expect(messagePreview(msg.Kind.KIND_FILE, media, l), '[文件]');
      expect(messagePreview(msg.Kind.KIND_VIDEO, media, l), '[视频] 说明');
      expect(messagePreview(msg.Kind.KIND_AUDIO, media, l), '[语音] 说明');
      expect(messagePreview(msg.Kind.KIND_IMAGE, media, l), '[图片] 说明');
      expect(
        messagePreview(
          msg.Kind.KIND_LINK,
          msg.MessageContent(
            link: msg.LinkContent(url: 'https://example.test'),
          ),
          l,
        ),
        '[链接]',
      );
      expect(
        messagePreview(
          msg.Kind.KIND_RICH_TEXT,
          msg.MessageContent(
            richText: msg.RichTextContent(
              nodes: [
                msg.RichTextNode(text: '@小陈'),
                msg.RichTextNode(text: ' 你好'),
              ],
            ),
          ),
          l,
        ),
        '@小陈 你好',
      );
    },
  );

  test(
    'no replay on sync, one alert per chat, silent edits never revive dismissed alerts',
    () async {
      await model.setActive(false);
      expect(host.current, isEmpty);
      service.realtime(model, _new(1));
      service.realtime(model, _new(1));
      await service.delivered;
      expect(host.displays, hasLength(1));
      chat.messages.add(_text(2, '第二条'));
      service.realtime(model, _new(2));
      await service.delivered;
      expect(host.current.values.single.title, '小林（2 条未读）');
      expect(host.current.values.single.body, '第二条');
      chat.messages.last.revokedAtMs = Int64.ONE;
      service.snapshot(model);
      await service.delivered;
      expect(host.current.values.single.body, '第一条');
      expect(host.displays.last.silent, isTrue);
      host.current.clear();
      chat.messages.add(_text(3, '仅同步'));
      service.snapshot(model);
      await service.delivered;
      expect(host.current, isEmpty);
      chat.messages.add(_text(4, '新来信'));
      service.realtime(model, _new(4));
      await service.delivered;
      expect(host.current.values.single.title, '小林（3 条未读）');
      chat.ownRead = msg.ReadState(readThrough: Int64(4));
      service.snapshot(model);
      await service.delivered;
      expect(host.current, isEmpty);
    },
  );

  test(
    'visible, blocked, muted, undecryptable, paused and timeline events stay quiet',
    () async {
      service.visible = (_) => true;
      service.realtime(model, _new(1));
      await service.delivered;
      service.visible = (_) => false;
      chat.messages.add(_text(2, '另一会话'));
      service.realtime(model, _new(2));
      await service.delivered;
      expect(banners.single.body, '另一会话');
      await model.setActive(false);
      model.preferences['p:2']!.muted = true;
      chat.messages.add(_text(3, 'muted'));
      service.realtime(model, _new(3));
      await service.delivered;
      model.preferences['p:2'] = user.ConversationPreferences(blocked: true);
      chat.messages.add(_text(4, 'blocked'));
      service.realtime(model, _new(4));
      await service.delivered;
      model.preferences['p:2'] = user.ConversationPreferences();
      chat.messages.add(
        msg.Entry(
          msgId: Int64(5),
          senderId: Int64(2),
          kind: msg.Kind.KIND_ENCRYPTED,
        ),
      );
      service.realtime(model, _new(5));
      service.realtime(model, _notification('timeline.invalidated', []));
      await service.delivered;
      service.pause(true);
      chat.messages.add(_text(6, 'paused'));
      service.realtime(model, _new(6));
      await service.delivered;
      expect(host.displays, isEmpty);
    },
  );

  test(
    'only the exact inbound application version and well-formed admin test are shown',
    () async {
      await model.setActive(false);
      final hint = contact.NotificationHint(
        peerId: Int64(2),
        applicationVersion: Int64(7),
        appliedAtMs: Int64(123),
      );
      model.state.applications.add(
        contact.Contact(
          peerId: Int64(2),
          requestedBy: Int64(2),
          state: contact.State.STATE_PENDING,
          applicationVersion: Int64(7),
          appliedAtMs: Int64(123),
        ),
      );
      final change = _notification('contact.changed', hint.writeToBuffer());
      service.realtime(model, change);
      service.realtime(model, change);
      hint.applicationVersion = Int64(6);
      service.realtime(
        model,
        _notification('contact.changed', hint.writeToBuffer()),
      );
      service.realtime(
        model,
        _notification('syspush.test', ascii.encode('A8DF92')),
      );
      service.realtime(
        model,
        _notification('syspush.test', ascii.encode('abcdef')),
      );
      await service.delivered;
      expect(host.current.values.map((n) => n.body), [
        '你有新的好友申请',
        '测试编号 A8DF92，无需回复',
      ]);
      expect(model.totalUnread, 1);
      model.state.applications.clear();
      service.snapshot(model);
      await service.delivered;
      expect(host.current.values.single.kind, NoticeKind.test);
      expect(core.routes, isNot(contains('message/MarkRead')));
    },
  );

  test(
    'local-only endpoint reports OS permission without credentials',
    () async {
      final registration = core.registrations.single;
      expect(registration.fid, isEmpty);
      expect(registration.appId, isEmpty);
      expect(registration.permission, isTrue);
      final stored = await File(
        '${directory.path}/notifications.json',
      ).readAsString();
      expect(stored, isNot(contains('fixture')));
      expect(stored, contains(registration.installationId));
      await service.signOut();
      expect(core.routes, contains('user/UnregisterPushEndpoint'));
      expect(host.current, isEmpty);
    },
  );

  test(
    'only a durable realtime candidate prompts after host refresh',
    () async {
      await model.setActive(false);
      core.controller.add(RuntimeEvent(kind: EventKind.MESSAGE_NEW));
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await service.delivered;
      expect(host.displays, isEmpty);
      core.controller.add(_new(1));
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await service.delivered;
      expect(host.displays.single.notice.body, '第一条');
      expect(core.routes, contains('runtime/Snapshot'));
      expect(core.routes, isNot(contains('message/MarkRead')));
    },
  );

  test(
    'taps route only the current account and do not mark messages read',
    () async {
      await model.setActive(false);
      final opened = <ConversationState?>[];
      service.connect((kind, target) => opened.add(target));
      service.realtime(model, _new(1));
      await service.delivered;
      final target = host.displays.single.target;
      expect(target, isNot(contains('第一条')));
      host.open('old-account/chat/${host.displays.single.notice.ref}');
      await service.delivered;
      expect(opened, isEmpty);
      host.open(target);
      await service.delivered;
      expect(opened.single?.peerId, Int64(2));
      expect(core.routes, isNot(contains('message/MarkRead')));
    },
  );

  test('Android asks once when the shell mounts before account sync', () async {
    // Use a real event loop for the endpoint's file writes after each frame.
    Future<void> frame() async {
      WidgetsBinding.instance
        ..handleBeginFrame(null)
        ..handleDrawFrame();
      await Future<void>.delayed(Duration.zero);
    }

    await service.signOut();
    host
      ..isAndroid = true
      ..allowed = false;
    model.timelineSession = Object();
    await service.refresh();
    expect(host.channelLabel, l.notifySharedChannel);
    void open(NoticeKind kind, ConversationState? chat) {}
    service.connect(open);
    await frame();
    expect(host.requests, 0);
    service.snapshot(model, directory: false);
    await frame();
    expect(host.requests, 1);
    service.connect(open);
    await frame();
    expect(host.requests, 1);
  });

  List<MethodCall> recordAndroidCalls() {
    const channel = MethodChannel('airim/notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return calls;
  }

  test(
    'Android shares a channel while keeping tags, taps and prior opt-outs',
    () async {
      final calls = recordAndroidCalls();
      final android = _Android(directory)..allowed = true;
      Future<void> sendAll() async {
        for (final kind in [
          NoticeKind.chat,
          NoticeKind.contact,
          NoticeKind.test,
        ]) {
          await android.show(
            Notice(kind, kind.name, 'title', 'body'),
            'open/${kind.name}',
          );
        }
      }

      await sendAll();
      expect(calls.map((c) => c.method), everyElement('show'));
      expect(
        calls.map((c) => c.arguments['channel']),
        everyElement('airim_chat'),
      );
      expect(calls.map((c) => c.arguments['tag']), ['chat', 'contact', 'test']);
      expect(calls.map((c) => c.arguments['target']), [
        'open/chat',
        'open/contact',
        'open/test',
      ]);
      calls.clear();
      android.disabledChannels.addAll(['airim_contact', 'airim_test']);
      await sendAll();
      expect(calls.single.arguments['tag'], 'chat');
      calls.clear();
      android.disabledChannels
        ..clear()
        ..add('airim_chat');
      await sendAll();
      expect(calls, isEmpty);
    },
  );

  test(
    'call notifications share the channel but use scoped user actions',
    () async {
      final calls = recordAndroidCalls();
      final android = _Android(directory)
        ..ready = true
        ..allowed = true;
      const alert = CallAlert(
        ref: 'call-opaque',
        title: 'Caller',
        body: 'Video call',
        video: true,
        anonymousTitle: 'AirIM',
        hideCaller: true,
        stage: CallStage.incoming,
        actions: {CallAction.reject: 'Decline', CallAction.answer: 'Answer'},
      );
      await android.show(alert, alert.target(CallAction.open));
      final args = calls.single.arguments;
      expect(calls.single.method, 'showCall');
      expect(args['channel'], Notice.androidChannel);
      expect(args['hideCaller'], isTrue);
      expect(args['video'], isTrue);
      expect(args['actions']['reject'].last, alert.target(CallAction.reject));
      expect(args['actions']['answer'].last, alert.target(CallAction.answer));
      await android.clear(alert);
      expect(calls.last.method, 'clearCall');
      expect(calls.last.arguments, alert.id);
      android.disabledChannels.add(Notice.androidChannel);
      await android.show(alert, alert.target(CallAction.open));
      expect(calls, hasLength(2));
    },
  );

  Future<void> openSettings(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: airimTheme(),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showNotificationSettings(context, model),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('通知设置'), findsOneWidget);
    expect(find.text('MQTT'), findsOneWidget);
  }

  testWidgets(
    'Android guide requests once, opens system pages and tests locally',
    (tester) async {
      final calls = recordAndroidCalls();
      final screenshot =
          Platform.environment['AIRIM_MOBILE_SCREENSHOTS'] == '1';
      if (screenshot) await tester.runAsync(loadFonts);
      host
        ..isAndroid = true
        ..allowed = false
        ..fullScreenAllowed = false
        ..xiaomiCallSettings = true
        ..batteryExempt = false;
      await openSettings(tester, const Size(360, 780));
      Future<void> press(String label) async {
        final button = find.text(label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        // The permission callback persists the binding to a real temp file.
        await tester.runAsync(() => tester.tap(button));
        await tester.pumpAndSettle();
      }

      expect(find.text(l.notifyDenied), findsOneWidget);
      await press(l.notifyPreview);
      expect(host.displays, isEmpty);
      await press(l.notifyAllow);
      expect(host.requests, 1);
      expect(find.text(l.notifyPermissionOn), findsOneWidget);
      expect(find.text(l.notifyAllow), findsNothing);
      if (screenshot) {
        await tester.drag(
          find.text(l.notifyPermissionOn),
          const Offset(0, 160),
        );
        await tester.pumpAndSettle();
        await capture(tester, 'notifications-android-guide');
      }
      await press(l.notifyAlerts);
      expect(calls.single.method, 'alertSettings');
      expect(calls.single.arguments['channel'], 'airim_chat');
      expect(find.text(l.notifyLockCallOff), findsOneWidget);
      await press(l.notifyLockCall);
      expect(calls.last.method, 'fullScreenSettings');
      await press(l.notifyXiaomiCalls);
      expect(calls.last.method, 'xiaomiCallSettings');
      host.fullScreenAllowed = true;
      await press(l.notifyBattery);
      expect(calls.last.method, 'batterySettings');
      expect(calls.last.arguments['request'], true);
      host.batteryExempt = true;
      await tester.runAsync(() => service.refresh());
      await tester.pumpAndSettle();
      expect(find.text(l.notifyBatteryExempt), findsOneWidget);
      expect(find.text(l.notifyLockCallOn), findsOneWidget);
      host.quietMode = true;
      await tester.runAsync(() => service.refresh());
      await tester.pumpAndSettle();
      expect(find.text(l.notifyLockCallQuiet), findsOneWidget);
      await press(l.notifyBattery);
      expect(calls.last.arguments['request'], false);
      await press(l.notifyPreview);
      expect(host.displays.single.notice.kind, NoticeKind.test);
      expect(host.displays.single.notice.body, l.notifyPreviewBody);
      expect(host.displays.single.silent, isFalse);
      expect(banners, isEmpty);
      await tester.runAsync(() async {
        service.pause(true);
        await service.endpoint.save();
      });
      await tester.pumpAndSettle();
      await press(l.notifyPreview);
      expect(host.displays, hasLength(1));
      expect(host.requests, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Android links to app settings after a denied prompt', (
    tester,
  ) async {
    host
      ..isAndroid = true
      ..allowed = false;
    service.endpoint.prompted = true;
    await openSettings(tester, const Size(320, 560));
    expect(find.text(l.notifyAllow), findsNothing);
    await tester.tap(find.text(l.notifyOpenSettings));
    await tester.pumpAndSettle();
    expect(host.settingsOpened, 1);
    expect(host.requests, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification settings fit narrow windows', (tester) async {
    await openSettings(tester, const Size(320, 560));
    if (Platform.isWindows) expect(find.text('离线提醒 · FCM'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
