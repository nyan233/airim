import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/profile_card.dart';
import 'package:airim_desktop/ui/profile_background.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

class _MobileCore extends FakeCore {
  Completer<List<int>>? pendingProfile;
  user.UpdateProfileRequest? lastEdit;
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) {
    if (route == 'runtime/ContactProfile' && pendingProfile != null) {
      return pendingProfile!.future;
    }
    if (route == 'user/UpdateProfile') {
      final patch = input as user.UpdateProfileRequest;
      lastEdit = patch;
      if (patch.hasBackground()) {
        snapshot.session.profile.background = patch.background;
      }
      return Future.value(
        user.ProfileResponse(profile: snapshot.session.profile).writeToBuffer(),
      );
    }
    if (route == 'message/MarkRead') {
      final request = input as msg.MarkReadRequest;
      final conversation = snapshot.conversations.singleWhere(
        (c) => c.peerId == request.peerId && c.groupId == request.groupId,
      );
      conversation.ownRead = msg.ReadState(
        readThrough: request.ranges.last.last,
      );
    }
    return super.invoke(route, input);
  }

  int get markCalls =>
      routes.where((route) => route == 'message/MarkRead').length;
}

final _peer = Int64(9);
final _myId = Int64(7);
const _chatBadge = ValueKey('chat-unread-badge');
const _contactBadge = ValueKey('contact-unread-badge');
const _input = ValueKey('message-input');

msg.Entry _message(int id) => msg.Entry(
  msgId: Int64(id),
  senderId: _peer,
  kind: msg.Kind.KIND_TEXT,
  content: msg.MessageContent(text: msg.TextContent(text: '消息 $id')),
);

Future<ChatModel> _start(
  WidgetTester tester,
  _MobileCore core, {
  double width = 390,
  String accountName = '手机用户',
  Future<void> Function()? switchAccount,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  core.snapshot = RuntimeState(
    session: user.AuthResponse(
      sessionToken: 'mobile-test',
      profile: user.Profile(id: _myId, name: accountName),
    ),
    conversations: [
      ConversationState(peerId: _peer, messages: [_message(1)]),
    ],
  );
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot.deepCopy()
    ..contacts = [
      contact.Contact(peerId: _peer, state: contact.State.STATE_ACCEPTED),
      contact.Contact(
        peerId: Int64(11),
        requestedBy: Int64(11),
        state: contact.State.STATE_PENDING,
      ),
    ];
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('capture'),
      child: AirimApp(
        model: model,
        locale: const Locale('zh'),
        switchAccount: switchAccount,
        onLocaleChanged: (_) {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  return model;
}

void _seedScreenshots(_MobileCore core, ChatModel model) {
  final now = DateTime.now();
  core.snapshot.session.profile
    ..signature = '最近在学胶片摄影，喜欢晴天和山。'
    ..mood = '在路上'
    ..background = user.ProfileBackground(palette: 'mint', pattern: 'bubbles');
  Int64 time(int minutesAgo) =>
      Int64(now.subtract(Duration(minutes: minutesAgo)).millisecondsSinceEpoch);

  core.snapshot.conversations
    ..clear()
    ..addAll([
      ConversationState(
        peerId: _peer,
        messages: [
          msg.Entry(
            msgId: Int64.ONE,
            senderId: _myId,
            kind: msg.Kind.KIND_TEXT,
            sentAtMs: time(18),
            content: msg.MessageContent(
              text: msg.TextContent(text: '下午三点可以，我到时候带上设计稿。'),
            ),
          ),
          msg.Entry(
            msgId: Int64(2),
            senderId: _peer,
            kind: msg.Kind.KIND_TEXT,
            sentAtMs: time(15),
            content: msg.MessageContent(
              text: msg.TextContent(text: '好，那我们会议室见。'),
            ),
          ),
        ],
      ),
      ConversationState(
        groupId: 'design',
        ownRead: msg.ReadState(readThrough: Int64.ONE),
        messages: [
          msg.Entry(
            msgId: Int64.ONE,
            senderId: Int64(11),
            kind: msg.Kind.KIND_TEXT,
            sentAtMs: time(79),
            content: msg.MessageContent(
              text: msg.TextContent(text: '新版原型已经更新，欢迎试用。'),
            ),
          ),
        ],
      ),
      ConversationState(peerId: Int64(12)),
    ]);
  model.profiles.addAll({
    '9': user.Profile(id: _peer, name: '林舟'),
    '11': user.Profile(id: Int64(11), name: '周雨宁'),
    '12': user.Profile(id: Int64(12), name: '陈晓'),
  });
  model.contacts.add(
    contact.Contact(peerId: Int64(12), state: contact.State.STATE_ACCEPTED),
  );
  model.groups.add(group.Group(groupId: 'design', name: 'AirIM 设计讨论'));
}

void main() {
  testWidgets('Delayed profile never blocks edge back or consumes the draft', (
    tester,
  ) async {
    final core = _MobileCore()..pendingProfile = Completer<List<int>>();
    final model = await _start(tester, core);
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_input), '保留草稿');
    await tester.tap(find.text('用户 9').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ProfileCard), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    core.snapshot.conversations.single.messages.add(_message(2));
    await model.refresh();
    await tester.pump();
    expect(core.markCalls, 1);
    await tester.dragFrom(const Offset(2, 260), const Offset(340, 0));
    await tester.pumpAndSettle();
    expect(find.text('保留草稿'), findsOneWidget);
    expect(core.markCalls, 2);
    core.pendingProfile!.complete(
      RuntimeContactPreview(
        profile: user.Profile(id: _peer, name: '新昵称'),
      ).writeToBuffer(),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProfileCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Saving profile background changes only the header, reset keeps the account',
    (tester) async {
      final core = _MobileCore();
      final model = await _start(tester, core);
      await tester.tap(find.widgetWithText(NavigationDestination, '我'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('个人背景'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('薄荷'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('气泡'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存并展示'));
      await tester.pumpAndSettle();
      expect(core.lastEdit!.hasName(), isFalse);
      expect(core.lastEdit!.hasSignature(), isFalse);
      expect(model.state.session.profile.background.pattern, 'bubbles');
      expect(model.myName, '手机用户');
      await tester.tap(find.text('个人背景'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('恢复默认'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存并展示'));
      await tester.pumpAndSettle();
      expect(model.state.session.profile.background.palette, 'default');
    },
  );
  testWidgets('phone chat defaults apply without writing a friend preference', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final core = _MobileCore();
    await _start(tester, core, width: 320);
    await tester.tap(find.widgetWithText(NavigationDestination, '我'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('私聊默认设置'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('read-receipts-switch')), findsOneWidget);
    final toggle = find.byKey(const ValueKey('e2ee-switch'));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(core.defaultE2ee, isTrue);
    await capture(tester, 'mobile/chat-defaults-320');
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsOneWidget);
    await tester.dragFrom(const Offset(2, 240), const Offset(275, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '聊天'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('消息 1'));
    await tester.pumpAndSettle();
    expect(find.text('单聊 · 私密发送'), findsOneWidget);
    expect(core.routes, isNot(contains('user/SetConversationPreferences')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mobile list badges, visible conversation and saved draft', (
    tester,
  ) async {
    final core = _MobileCore();
    final model = await _start(tester, core);
    expect(find.image(const AssetImage('assets/airim.png')), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.widget<Badge>(find.byKey(_chatBadge)).isLabelVisible, isTrue);
    expect(
      tester.widget<Badge>(find.byKey(_contactBadge)).isLabelVisible,
      isTrue,
    );
    expect(core.markCalls, 0);

    await tester.tap(find.text('用户 9'));
    await tester.pump();
    expect(core.markCalls, 0);
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(core.markCalls, 1);

    await tester.enterText(find.byKey(_input), '等会儿继续编辑');
    await tester.tap(find.byTooltip('返回会话列表'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Badge>(find.byKey(_chatBadge)).isLabelVisible,
      isFalse,
    );

    core.snapshot.conversations.single.messages.add(_message(2));
    await model.refresh();
    await tester.pumpAndSettle();
    expect(tester.widget<Badge>(find.byKey(_chatBadge)).isLabelVisible, isTrue);
    expect(core.markCalls, 1);

    expect(find.textContaining('[草稿]'), findsOneWidget);
    expect(find.text('等会儿继续编辑'), findsNothing);
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();
    expect(find.text('等会儿继续编辑'), findsOneWidget);
    expect(core.markCalls, 2);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Mobile marks incoming messages after resuming visible chat', (
    tester,
  ) async {
    final core = _MobileCore();
    final model = await _start(tester, core);
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'flutter/lifecycle',
          const StringCodec().encodeMessage('AppLifecycleState.paused'),
          (_) {},
        );
    await tester.pumpAndSettle();

    core.snapshot.conversations.single.messages.add(_message(2));
    await model.refresh();
    await tester.pumpAndSettle();
    expect(core.markCalls, 1);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'flutter/lifecycle',
          const StringCodec().encodeMessage('AppLifecycleState.resumed'),
          (_) {},
        );
    await tester.pumpAndSettle();
    expect(core.markCalls, 2);
  });

  testWidgets('320px contacts and account tabs open without overflow', (
    tester,
  ) async {
    final core = _MobileCore();
    int accountSwitches = 0;
    await _start(
      tester,
      core,
      width: 320,
      switchAccount: () async => accountSwitches++,
    );

    await tester.tap(find.widgetWithText(NavigationDestination, '通讯录'));
    await tester.pumpAndSettle();
    expect(find.text('好友申请'), findsOneWidget);
    expect(find.text('接受'), findsOneWidget);
    expect(find.text('忽略'), findsOneWidget);

    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('返回会话列表'));
    await tester.pumpAndSettle();
    expect(find.text('好友申请'), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, '我'));
    await tester.pumpAndSettle();
    final account = find.widgetWithText(ProfileCard, '手机用户');
    expect(account, findsOneWidget);
    expect(find.text('ID $_myId'), findsNothing);
    await tester.tap(
      find.descendant(of: account, matching: find.byType(Avatar)),
    );
    await tester.pumpAndSettle();
    expect(find.text('我的资料'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    final image = find.descendant(
      of: find.byType(ProfileCard),
      matching: find.byType(Avatar),
    );
    expect(
      tester.getTopLeft(image).dy -
          tester.getBottomLeft(find.byType(ProfileBanner)).dy,
      16,
    );
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('黑名单管理'), findsOneWidget);
    expect(find.text('退出登录'), findsOneWidget);
    await tester.ensureVisible(find.text('切换账号'));
    await tester.tap(find.text('切换账号'));
    await tester.pumpAndSettle();
    expect(accountSwitches, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Returning from a conversation preserves the list offset', (
    tester,
  ) async {
    final core = _MobileCore();
    final model = await _start(tester, core);
    core.snapshot.conversations.addAll([
      for (var i = 10; i < 40; i++)
        ConversationState(
          peerId: Int64(i),
          messages: [
            msg.Entry(
              msgId: Int64.ONE,
              senderId: _myId,
              sentAtMs: Int64(41 - i),
              kind: msg.Kind.KIND_TEXT,
            ),
          ],
        ),
    ]);
    await model.refresh();
    await tester.pumpAndSettle();
    final lastConversation = find.text('用户 39');
    final list = find.byKey(const PageStorageKey('conversations'));
    final scrollable = find.descendant(
      of: list,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      lastConversation,
      400,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(offset, greaterThan(0));

    await tester.tap(lastConversation);
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsOneWidget);
    await tester.tap(find.byTooltip('返回会话列表'));
    await tester.pumpAndSettle();

    expect(tester.state<ScrollableState>(scrollable).position.pixels, offset);
  });

  testWidgets('A dialog covering the conversation delays read receipts', (
    tester,
  ) async {
    final core = _MobileCore();
    final model = await _start(tester, core);
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();

    for (final useRootNavigator in [false, true]) {
      final messageId = useRootNavigator ? 3 : 2;
      final ctx = tester.element(find.byKey(_input));
      unawaited(
        showDialog<void>(
          context: ctx,
          useRootNavigator: useRootNavigator,
          builder: (_) => const AlertDialog(title: Text('确认')),
        ),
      );
      await tester.pumpAndSettle();
      core.snapshot.conversations.single.messages.add(_message(messageId));
      await model.refresh();
      await tester.pumpAndSettle();
      expect(core.markCalls, messageId - 1);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(core.markCalls, messageId);
    }
  });

  testWidgets('Replacing the session discards open routes and saved drafts', (
    tester,
  ) async {
    await _start(tester, _MobileCore());
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_input), '旧账号草稿');

    await _start(tester, _MobileCore(), accountName: '新账号');
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsOneWidget);
    expect(find.text('旧账号草稿'), findsNothing);
  });

  testWidgets('Logging out removes the nested conversation route', (
    tester,
  ) async {
    final core = _MobileCore();
    final model = await _start(tester, core);
    await tester.tap(find.text('用户 9'));
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsOneWidget);

    await model.logout();
    await tester.pumpAndSettle();
    expect(find.byKey(_input), findsNothing);
    expect(find.text('还没有账号？立即注册'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Capture the 390px mobile screens', (tester) async {
    await tester.runAsync(loadFonts);
    await tester.runAsync(
      () => Directory('test-artifacts/mobile').create(recursive: true),
    );
    final core = _MobileCore();
    final model = await _start(
      tester,
      core,
      accountName: '苏曼',
      switchAccount: () async {},
    );
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    const safeInsets = FakeViewPadding(top: 47, bottom: 34);
    tester.view.viewPadding = safeInsets;
    tester.view.padding = safeInsets;
    _seedScreenshots(core, model);
    await model.refresh();
    await tester.pumpAndSettle();
    await capture(tester, 'mobile/chats');

    await tester.tap(find.text('林舟'));
    await tester.pumpAndSettle();
    await capture(tester, 'mobile/conversation');

    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    addTearDown(tester.view.resetViewInsets);
    await tester.enterText(find.byKey(_input), '移动端输入测试');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await capture(tester, 'mobile/conversation-with-keyboard-inset');
    tester.view.resetViewInsets();

    await tester.tap(find.byTooltip('返回会话列表'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '通讯录'));
    await tester.pumpAndSettle();
    await capture(tester, 'mobile/contacts');

    await tester.tap(find.widgetWithText(NavigationDestination, '我'));
    await tester.pumpAndSettle();
    await capture(tester, 'mobile/account');
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    await capture(tester, 'mobile/settings');
  }, skip: Platform.environment['AIRIM_MOBILE_SCREENSHOTS'] != '1');
}
