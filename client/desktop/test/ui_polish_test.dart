import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/group/api.pb.dart' as group;
import 'package:airim_desktop/generated/key/api.pb.dart' as keys;
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/app.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

final _me = Int64(7);
final _peer = Int64(42);
const _linkUrl = 'https://example.test/design/client-review';
const _filename = '桌面端会话交互与窄窗口布局验收记录及补充说明.txt';

class _PolishCore extends FakeCore {
  bool failProfile = false;
  final memberRequests = <group.ListMembersRequest>[];

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    final profile = snapshot.session.profile;
    switch (route) {
      case 'group/ListMembers':
        memberRequests.add(input as group.ListMembersRequest);
        return group.MembersResponse(
          members: [
            for (final id in [7, 17, 21, 42]) group.Member(userId: Int64(id)),
          ],
          nextUserId: Int64(42),
        ).writeToBuffer();
      case 'user/GetMyProfile':
        return user.MyProfileResponse(
          account: 'linjian',
          profile: profile,
        ).writeToBuffer();
      case 'user/UpdateProfile':
        if (failProfile) throw CoreException('user', 10002, '资料暂时无法保存');
        final request = input as user.UpdateProfileRequest;
        if (request.hasName()) profile.name = request.name;
        if (request.hasGender()) profile.gender = request.gender;
        if (request.hasSignature()) profile.signature = request.signature;
        if (request.hasMood()) profile.mood = request.mood;
        return user.ProfileResponse(profile: profile).writeToBuffer();
      case 'local/PreviewLink':
        throw CoreException('message', 10002, '网页预览暂时不可用');
      case 'media/Get':
        return media.AssetResponse(
          asset: media.Asset(
            resourceId: (input as media.DownloadRequest).resourceId,
            fileId: input.resourceId,
            fileSize: Int64(2048),
            fileContentType: 'text/plain',
            filename: _filename,
            mediaType: 'text/plain',
            size: Int64(2048),
            mode: media.Mode.MODE_SERVER_ENCRYPTED,
            ready: true,
          ),
        ).writeToBuffer();
      case 'key/List':
        if ((input as keys.ListRequest).userId != _peer) return [];
        return keys.ListResponse(
          bundles: [
            keys.Bundle(userId: _peer, deviceId: 'macbook-air', online: true),
            keys.Bundle(userId: _peer, deviceId: 'desktop-pc'),
          ],
        ).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

Future<void> _prepareArtifacts() async {
  await loadFonts();
  await Directory('test-artifacts/oil-ui').create(recursive: true);
}

msg.Entry _entry(int id, Int64 sender, String text) => msg.Entry(
  msgId: Int64(id),
  senderId: sender,
  kind: msg.Kind.KIND_TEXT,
  sentAtMs: Int64(DateTime(2026, 11, 18, 14, id).millisecondsSinceEpoch),
  content: msg.MessageContent(text: msg.TextContent(text: text)),
);

Future<_PolishCore> _mount(WidgetTester tester, {bool compact = false}) async {
  await tester.runAsync(_prepareArtifacts);
  tester.view.physicalSize = compact
      ? const Size(760, 560)
      : const Size(1120, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final core = _PolishCore();
  final linkTitle = compact ? '桌面端评审文档与会话列表交互设计方案及完整验收记录' : '桌面端交互评审文档';
  final chat = ConversationState(
    peerId: _peer,
    ownRead: msg.ReadState(readThrough: Int64(14)),
    messages: [
      _entry(9, _peer, '下午有空一起过一下桌面端的交互吗？'),
      _entry(10, _me, '可以，我把评审记录整理到文档里了。'),
      msg.Entry(
        msgId: Int64(11),
        senderId: _me,
        kind: msg.Kind.KIND_LINK,
        sentAtMs: Int64(DateTime(2026, 11, 18, 14, 11).millisecondsSinceEpoch),
        content: msg.MessageContent(
          link: msg.LinkContent(
            url: compact
                ? 'https://desktop-client-design-review-and-acceptance.example.test/details'
                : _linkUrl,
            title: linkTitle,
            description: '会话列表、聊天窗口和发送区的调整，附录中包含窄窗口下的验收记录。',
          ),
        ),
      ),
      _entry(12, _peer, '收到！我会先看一遍，三点一起讨论。'),
      if (compact) _entry(13, _peer, '这是缩小窗口后仍应完整换行的消息。' * 6),
      if (compact)
        msg.Entry(
          msgId: Int64(14),
          senderId: _peer,
          kind: msg.Kind.KIND_FILE,
          content: msg.MessageContent(
            media: msg.MediaContent(resourceId: 'fixture-file'),
          ),
          sentAtMs: Int64(
            DateTime(2026, 11, 18, 14, 14).millisecondsSinceEpoch,
          ),
        ),
    ],
  );
  core.snapshot = RuntimeState(
    session: user.AuthResponse(
      sessionToken: 'fixture-only',
      deviceId: 'fixture-desktop',
      profile: user.Profile(
        id: _me,
        name: '林间',
        gender: 'other',
        signature: '把日常交流做得更顺手。',
        mood: '下午开会',
      ),
    ),
    conversations: [
      chat,
      ConversationState(
        groupId: 'studio',
        messages: [
          _entry(7, Int64(17), '陈柚：周五见！'),
          _entry(8, Int64(17), '我已更新项目进度。'),
        ],
      ),
      ConversationState(
        peerId: Int64(17),
        messages: [_entry(6, Int64(17), '照片已经整理好了。')],
      ),
      ConversationState(
        groupId: 'books',
        ownRead: msg.ReadState(readThrough: Int64(5)),
        messages: [_entry(5, Int64(17), '这周读到第三章。')],
      ),
    ],
  );
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot
    ..selected = 'p:42'
    ..online = true
    ..contacts = [
      for (final id in [42, 17, 21])
        contact.Contact(peerId: Int64(id), state: contact.State.STATE_ACCEPTED),
      contact.Contact(
        peerId: Int64(23),
        requestedBy: Int64(23),
        state: contact.State.STATE_PENDING,
      ),
      contact.Contact(
        peerId: Int64(31),
        requestedBy: _me,
        state: contact.State.STATE_PENDING,
      ),
    ]
    ..groups = [
      group.Group(groupId: 'studio', name: '产品工作室', memberCount: Int64(6)),
      group.Group(groupId: 'books', name: '周末读书会'),
    ];
  model.profiles.addAll({
    '42': user.Profile(id: _peer, name: compact ? '南方雨季与长名字换行验收联系人小雨' : '小雨'),
    '17': user.Profile(id: Int64(17), name: '陈柚'),
    '21': user.Profile(id: Int64(21), name: '阿禾'),
    '23': user.Profile(id: Int64(23), name: '许星'),
    '31': user.Profile(id: Int64(31), name: '孟舟'),
  });
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('capture'),
      child: AirimApp(model: model, locale: const Locale('zh')),
    ),
  );
  await tester.pumpAndSettle();
  return core;
}

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  testWidgets(
    'conversation rows stay dense on desktop and keep mobile touch sizes',
    (t) async {
      await _mount(t);
      final mobile = defaultTargetPlatform == TargetPlatform.android;
      for (final width in [1120.0, 760.0]) {
        t.view.physicalSize = Size(width, 760);
        await t.pumpAndSettle();
        for (final id in ['p:42', 'g:studio']) {
          final row = _key('chat-$id');
          final avatar = find.descendant(
            of: row,
            matching: find.byType(Avatar),
          );
          expect(t.getSize(avatar), Size.square(mobile ? 54 : 36));
          expect(t.getSize(row).height, mobile ? 80 : 65);
        }
        expect(t.takeException(), isNull);
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );
  testWidgets(
    'wide group header requests at most four members once and leaves out self',
    (t) async {
      final core = await _mount(t);
      final model = t.widget<AirimApp>(find.byType(AirimApp)).model!;
      model.selected = 'g:studio';
      await t.enterText(_key('shell-search'), '产品');
      await t.pumpAndSettle();
      expect(find.text('6 位成员'), findsOneWidget);
      expect(find.text('+3'), findsOneWidget);
      await t.enterText(_key('message-input'), '草稿');
      await t.pumpAndSettle();
      expect(core.memberRequests.single.limit, 4);
      expect(core.memberRequests.single.groupId, 'studio');
    },
    variant: const TargetPlatformVariant({TargetPlatform.windows}),
  );
  testWidgets(
    'Filters use unread conversations and pins without opening or marking chats',
    (t) async {
      final core = await _mount(t);
      final m = t.widget<AirimApp>(find.byType(AirimApp)).model!;
      m.preferences['g:studio'] = user.ConversationPreferences(pinned: true);
      await t.tap(_key('filter-unread'));
      await t.pumpAndSettle();
      expect(_key('chat-p:42'), findsNothing);
      expect(_key('chat-p:17'), findsOneWidget);
      expect(find.text('产品工作室'), findsOneWidget);
      expect(find.text('周末读书会'), findsNothing);
      await t.tap(_key('filter-groups'));
      await t.pumpAndSettle();
      expect(find.text('周末读书会'), findsOneWidget);
      expect(find.text('陈柚'), findsNothing);
      await t.tap(find.byTooltip('只看置顶'));
      await t.pumpAndSettle();
      expect(find.text('产品工作室'), findsOneWidget);
      expect(find.text('周末读书会'), findsNothing);
      await t.enterText(_key('shell-search'), '陈柚');
      await t.pumpAndSettle();
      expect(_key('chat-p:17'), findsOneWidget);
      expect(core.routes, isNot(contains('message/MarkRead')));
      expect(m.selected, 'p:42');
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );

  testWidgets('Desktop chat search, contacts and keyboard send', (
    tester,
  ) async {
    final core = await _mount(tester);
    expect(find.text('桌面端交互评审文档'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/chat');

    final search = _key('shell-search');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
    await tester.enterText(search, '产品');
    await tester.pumpAndSettle();
    expect(find.text('产品工作室'), findsOneWidget);
    expect(find.text('周末读书会'), findsNothing);
    await tester.enterText(search, '无匹配的查询');
    await tester.pumpAndSettle();
    expect(find.text('产品工作室'), findsNothing);
    expect(find.text('没有匹配的会话'), findsOneWidget);
    await tester.tap(_key('shell-clear-search'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, isEmpty);
    expect(find.text('周末读书会'), findsOneWidget);

    await tester.tap(find.byTooltip('通讯录'));
    await tester.pumpAndSettle();
    expect(find.text('许星'), findsOneWidget);
    expect(find.text('陈柚'), findsOneWidget);
    expect(find.text('接受'), findsOneWidget);
    expect(find.text('等待对方通过'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/contacts');

    await tester.tap(find.byTooltip('聊天'));
    await tester.pumpAndSettle();
    expect(find.text('产品工作室'), findsOneWidget);
    expect(find.text('陈柚'), findsOneWidget);
    final input = _key('message-input');
    final send = _key('send-message');
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.tap(send, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(core.sends, isEmpty);

    await tester.enterText(input, '键盘发送');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(core.sends, isEmpty);
    expect(tester.widget<TextField>(input).controller!.text, '键盘发送');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(core.sends.single.content.text.text, '键盘发送');
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets('Compact chat fits long content and sends a manual link', (
    tester,
  ) async {
    final core = await _mount(tester, compact: true);
    expect(find.text(_filename), findsOneWidget);
    expect(find.byTooltip('另存为').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/chat-compact');

    await tester.drag(find.byType(ListView).last, const Offset(0, 240));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('桌面端评审文档与会话列表交互设计方案及完整验收记录')),
      alignment: .35,
    );
    await tester.pumpAndSettle();
    expect(find.text('桌面端评审文档与会话列表交互设计方案及完整验收记录'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/chat-compact-link');

    await tester.tap(_key('media-menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('网页链接'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    final fields = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, _linkUrl);
    await tester.tap(find.text('获取网页预览'));
    await tester.pumpAndSettle();
    expect(find.textContaining('获取预览失败'), findsOneWidget);
    await tester.enterText(fields.at(1), '手动填写的标题');
    await tester.tap(find.descendant(of: dialog, matching: find.text('发送')));
    await tester.pumpAndSettle();
    expect(core.sends.single.kind, msg.Kind.KIND_LINK);
    expect(core.sends.single.content.link.url, _linkUrl);
    expect(core.sends.single.content.link.title, '手动填写的标题');
    expect(dialog, findsNothing);
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets('Profile retains failed edits and reads saved data on reopen', (
    tester,
  ) async {
    final core = await _mount(tester);
    Future<void> openProfile() async {
      await tester.tap(find.byTooltip('我的资料'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();
    }

    await openProfile();
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/profile');

    final name = _key('profile-name');
    core.failProfile = true;
    await tester.enterText(name, '林间工作室');
    final save = find.text('保存资料');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('找不到该用户'), findsOneWidget);
    expect(find.textContaining('资料暂时无法保存'), findsNothing);
    expect(tester.widget<TextField>(name).controller!.text, '林间工作室');

    core.failProfile = false;
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('个人资料已保存'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await openProfile();
    expect(tester.widget<TextField>(name).controller!.text, '林间工作室');
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets(
    'Chat defaults update the open chat and overrides reset independently',
    (tester) async {
      final core = await _mount(tester, compact: true);
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('设置'));
      expect(
        find.byKey(const ValueKey('read-receipts-switch')),
        findsOneWidget,
      );
      await tap(_key('read-receipts-switch'));
      await tap(_key('e2ee-switch'));
      expect(core.share, isTrue);
      expect(core.defaultE2ee, isTrue);
      expect(core.routes, isNot(contains('user/SetConversationPreferences')));
      await capture(tester, 'oil-ui/chat-defaults');
      await tap(find.byTooltip('关闭'));
      expect(find.text('单聊 · 私密发送'), findsOneWidget);
      await tap(find.byTooltip('会话与隐私'));
      await tap(_key('read-receipts-switch'));
      await tap(_key('e2ee-switch'));
      expect(core.receiptOverrides[_peer], isFalse);
      expect(core.encryptionOverrides[_peer], isFalse);
      await tap(_key('inherit-e2ee'));
      expect(core.encryptionOverrides, isEmpty);
      expect(core.receiptOverrides[_peer], isFalse);
      await tap(_key('inherit-receipts'));
      await tap(find.byTooltip('关闭'));
      expect(core.receiptOverrides, isEmpty);
      expect(find.text('单聊 · 私密发送'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets('Private settings show online and offline devices', (
    tester,
  ) async {
    await _mount(tester);
    await tester.tap(find.byTooltip('会话与隐私'));
    await tester.pumpAndSettle();
    expect(_key('read-receipts-switch'), findsOneWidget);
    expect(find.text('macbook-air'), findsOneWidget);
    expect(find.text('desktop-pc'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/private-settings');
    await tester.tap(find.text('macbook-air'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('使用所选设备私密发送'));
    await tester.pumpAndSettle();
    expect(find.text('单聊 · 私密发送'), findsOneWidget);
    expect(
      find.descendant(
        of: _key('privacy-mode-toggle'),
        matching: find.text('私密发送'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await capture(tester, 'oil-ui/private-chat');
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  testWidgets('Login validates credentials and toggles password visibility', (
    tester,
  ) async {
    await tester.runAsync(_prepareArtifacts);
    tester.view.physicalSize = const Size(1120, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final core = FakeCore();
    final model = ChatModel(core, secretStore: TestSecrets());
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(model.shutdown);
      model.dispose();
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: AirimApp(model: model, locale: const Locale('zh')),
      ),
    );
    await tester.pumpAndSettle();
    await capture(tester, 'oil-ui/login');

    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    expect(find.text('请输入账号'), findsOneWidget);
    expect(find.text('请输入密码'), findsOneWidget);
    expect(core.routes, isEmpty);

    final password = find.byType(TextField).last;
    await tester.enterText(password, 'fixture-password');
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    await tester.tap(find.byTooltip('显示密码'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText, isFalse);
    await tester.tap(find.byTooltip('隐藏密码'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    expect(
      tester.widget<TextField>(password).controller!.text,
      'fixture-password',
    );
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
}
