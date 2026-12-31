import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/key/api.pb.dart' as keys;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/conversation_pane.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

const _ownMessage = '我把这周的讨论记录发给你。';
final _input = find.byKey(const ValueKey('message-input'));
final _send = find.byKey(const ValueKey('send-message'));

class _MobileCore extends FakeCore {
  final reads = <msg.MarkReadRequest>[];
  bool recipientOnline = true;
  bool hasDevices = true;
  int fingerprint = 1;

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (route == 'message/MarkRead') {
      final request = input as msg.MarkReadRequest;
      reads.add(request);
      snapshot.conversations.single.ownRead.extra.addAll(request.ranges);
    }
    if (route == 'local/SealText') {
      final request = input as SealTextRequest;
      return SealedText(
        envelopes: [for (final _ in request.recipients) SealedEnvelope()],
      ).writeToBuffer();
    }
    if (route == 'key/List' &&
        (input as keys.ListRequest).userId == Int64(42)) {
      if (!hasDevices) return keys.ListResponse().writeToBuffer();
      return keys.ListResponse(
        bundles: [
          keys.Bundle(
            userId: Int64(42),
            deviceId: 'peer-phone',
            online: recipientOnline,
            fingerprint: [fingerprint],
          ),
          keys.Bundle(userId: Int64(42), deviceId: 'offline'),
        ],
      ).writeToBuffer();
    }
    return super.invoke(route, input);
  }
}

class _ChatFixture {
  final core = _MobileCore();
  final draft = ConversationDraftController();
  final visible = ValueNotifier(true);
  late final ChatModel model;
  late final ConversationState chat;

  _ChatFixture({bool group = false}) {
    final peer = Int64(group ? 0 : 42);
    final self = Int64(7);
    chat = ConversationState(
      peerId: peer,
      groupId: group ? 'design' : '',
      ownRead: msg.ReadState(readThrough: Int64(3)),
      messages: [
        msg.Entry(
          msgId: Int64(1),
          senderId: peer,
          kind: msg.Kind.KIND_TEXT,
          content: msg.MessageContent(
            text: msg.TextContent(text: '这是一条在窄屏上需要自动换行的消息。' * 5),
          ),
        ),
        msg.Entry(
          msgId: Int64(2),
          senderId: peer,
          kind: msg.Kind.KIND_LINK,
          content: msg.MessageContent(
            link: msg.LinkContent(
              title: '移动端长标题和附件消息布局验收记录',
              url: 'https://mobile-chat-layout-acceptance.example.test/doc',
            ),
          ),
        ),
        msg.Entry(
          msgId: Int64(3),
          senderId: self,
          kind: msg.Kind.KIND_TEXT,
          content: msg.MessageContent(text: msg.TextContent(text: _ownMessage)),
        ),
      ],
    );
    core.snapshot = RuntimeState(
      session: user.AuthResponse(
        sessionToken: 'fixture',
        profile: user.Profile(id: self, name: '林间'),
      ),
      conversations: [chat],
    );
    model = ChatModel(core, secretStore: TestSecrets())..state = core.snapshot;
    model.profiles['$peer'] = user.Profile(id: peer, name: '移动端会话顶部的长名称应该省略');
  }

  Future<void> mount(
    WidgetTester tester, {
    required double width,
    bool mobile = true,
    VoidCallback? onInvite,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(model.shutdown);
      model.dispose();
      visible.dispose();
      draft.dispose();
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: airimTheme(),
          home: Scaffold(
            body: SafeArea(
              child: ValueListenableBuilder<bool>(
                valueListenable: visible,
                builder: (_, open, _) => open
                    ? ConversationPane(
                        model: model,
                        conversation: chat,
                        mobile: mobile,
                        draftController: draft,
                        onBack: () => visible.value = false,
                        onInvite: onInvite ?? () {},
                      )
                    : Center(
                        child: TextButton(
                          onPressed: () => visible.value = true,
                          child: const Text('打开会话'),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _prepare(WidgetTester tester) => tester.runAsync(() async {
  await loadFonts();
  await Directory('test-artifacts/mobile').create(recursive: true);
});

void main() {
  testWidgets(
    'a decrypted private row must be visible before sending a receipt',
    (tester) async {
      final fixture = _ChatFixture();
      final chat = fixture.chat;
      for (var i = 4; i < 45; i++) {
        final e = msg.Entry(
          msgId: Int64(i),
          senderId: chat.peerId,
          kind: msg.Kind.KIND_ENCRYPTED,
          content: msg.MessageContent(
            encrypted: msg.EncryptedContent(protocol: 'airim-sealed-text-v1'),
          ),
        );
        chat.messages.add(e);
        if (i != 43) {
          fixture.model.privacy.cleartext[fixture.model.privacy.cacheKey(
                chat,
                e,
              )] =
              'private $i';
        }
      }
      await fixture.model.markRead(chat);
      expect(fixture.core.reads, isEmpty);
      await fixture.mount(tester, width: 390);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      final read = fixture.core.reads.expand((r) => r.ranges).toList();
      bool seen(int id) =>
          read.any((r) => r.first <= Int64(id) && r.last >= Int64(id));
      expect(seen(44), isTrue);
      expect(seen(43), isFalse);
      expect(seen(4), isFalse);
    },
  );

  testWidgets(
    'grouping keeps each message and splits read, time and recall boundaries',
    (tester) async {
      final fixture = _ChatFixture();
      final chat = fixture.chat;
      final rows = chat.messages;
      for (var i = 0; i < rows.length; i++) {
        rows[i].sentAtMs = Int64(60000 + i);
      }
      rows.add(rows.last.deepCopy()..msgId = Int64(4));
      chat.peerRead = msg.ReadState(readThrough: Int64(3));
      await fixture.mount(tester, width: 390);
      final avatars = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Avatar),
      );
      expect(avatars, findsNWidgets(3));
      expect(find.byIcon(LucideIcons.checkCheck), findsOneWidget);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
      expect(
        tester.widget<Icon>(find.byIcon(LucideIcons.checkCheck)).semanticLabel,
        '已读',
      );
      expect(
        tester.widget<Icon>(find.byIcon(LucideIcons.check)).semanticLabel,
        '已发送',
      );
      expect(find.text('已读'), findsNothing);
      expect(find.text('已发送'), findsNothing);
      expect(find.text(_ownMessage), findsNWidgets(2));
      Future<void> reopen() async {
        fixture.visible.value = false;
        await tester.pumpAndSettle();
        fixture.visible.value = true;
        await tester.pumpAndSettle();
      }

      chat.peerRead.readThrough = Int64(4);
      await reopen();
      expect(avatars, findsNWidgets(2));
      expect(find.byIcon(LucideIcons.checkCheck), findsOneWidget);
      expect(find.byIcon(LucideIcons.check), findsNothing);
      rows.last.sentAtMs = Int64(120000);
      await reopen();
      expect(avatars, findsNWidgets(3));
      rows.first.revokedAtMs = Int64(150000);
      await reopen();
      expect(avatars, findsNWidgets(3));
      expect(find.byKey(ValueKey(Int64(2))), findsOneWidget);
    },
  );

  testWidgets(
    'private marks follow each message, checks follow peer ranges only',
    (tester) async {
      final fixture = _ChatFixture();
      final chat = fixture.chat;
      final rows = chat.messages;
      rows[0].content.text.text = '普通消息';
      rows.add(rows.last.deepCopy()..msgId = Int64(4));
      for (final entry in rows) {
        entry.sentAtMs = Int64(60001);
        if (entry.msgId.isEven) {
          entry.kind = msg.Kind.KIND_ENCRYPTED;
          entry.content = msg.MessageContent(
            encrypted: msg.EncryptedContent(protocol: 'airim-sealed-text-v1'),
          );
        }
      }
      chat.peerRead = msg.ReadState(
        extra: [msg.ReadRange(first: Int64(4), last: Int64(4))],
      );
      await fixture.mount(tester, width: 320);
      Finder icon(int id, IconData data) => find.descendant(
        of: find.byKey(ValueKey(Int64(id))),
        matching: find.byIcon(data),
      );
      expect(find.byIcon(LucideIcons.lockKeyhole), findsNWidgets(2));
      expect(
        tester.widget<Icon>(icon(2, LucideIcons.lockKeyhole)).semanticLabel,
        '私密',
      );
      expect(find.text('私密'), findsNothing);
      expect(icon(2, LucideIcons.lockKeyhole), findsOneWidget);
      expect(icon(3, LucideIcons.check), findsOneWidget);
      expect(icon(4, LucideIcons.lockKeyhole), findsOneWidget);
      final receipt = icon(4, LucideIcons.checkCheck);
      expect(tester.widget<Icon>(receipt).semanticLabel, '已读');
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
      expect(find.byIcon(LucideIcons.checkCheck), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a confirmed group message only shows a sent check', (
    tester,
  ) async {
    final fixture = _ChatFixture(group: true);
    fixture.chat.peerRead = msg.ReadState(readThrough: Int64(3));
    await fixture.mount(tester, width: 760, mobile: false);
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
    expect(find.byIcon(LucideIcons.checkCheck), findsNothing);
  });

  testWidgets(
    'reversed history scrolled away from the bottom can jump to the latest row',
    (tester) async {
      final fixture = _ChatFixture();
      final rows = fixture.chat.messages;
      for (var id = 4; id < 50; id++) {
        rows.add(rows.last.deepCopy()..msgId = Int64(id));
      }
      await fixture.mount(tester, width: 390);
      final newest = find.byKey(ValueKey(Int64(49)));
      expect(newest.hitTestable(), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(newest.hitTestable(), findsNothing);
      await tester.tap(find.byIcon(LucideIcons.arrowDown));
      await tester.pumpAndSettle();
      expect(newest.hitTestable(), findsOneWidget);
      expect(find.byIcon(LucideIcons.arrowDown), findsNothing);
    },
  );
  testWidgets('320dp chat fits above keyboard and sends multiline text', (
    tester,
  ) async {
    await _prepare(tester);
    final fixture = _ChatFixture();
    await fixture.mount(tester, width: 320);
    expect(find.text('移动端长标题和附件消息布局验收记录'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'mobile/chat-320');

    await tester.tap(_input);
    tester.view.viewInsets = const FakeViewPadding(bottom: 310);
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(_input);
    expect(field.focusNode!.hasFocus, isTrue);
    expect(find.byKey(const ValueKey('media-menu')), findsOneWidget);
    expect(field.textInputAction, TextInputAction.newline);
    expect(field.maxLines, 4);
    final singleLineHeight = tester.getSize(_input).height;

    const body = '第一行\n第二行\n第三行';
    await tester.enterText(_input, body);
    await tester.pumpAndSettle();
    expect(tester.getSize(_input).height, greaterThan(singleLineHeight));
    expect(tester.getBottomLeft(_send).dy, lessThanOrEqualTo(330));
    expect(tester.getSize(_send).shortestSide, greaterThanOrEqualTo(44));
    expect(fixture.core.sends, isEmpty);
    expect(tester.takeException(), isNull);
    await capture(tester, 'mobile/chat-keyboard-320');

    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(fixture.core.sends.single.content.text.text, body);
    expect(fixture.draft.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'expanding the composer preserves the draft and shortcut targets',
    (tester) async {
      final fixture = _ChatFixture();
      await fixture.mount(tester, width: 320);
      final expand = find.byKey(const ValueKey('expand-composer'));
      for (final key in [
        'attach-file',
        'attach-media',
        'media-menu',
        'expand-composer',
      ]) {
        expect(
          tester.getSize(find.byKey(ValueKey(key))).shortestSide,
          greaterThanOrEqualTo(44),
        );
      }
      await tester.enterText(_input, '编辑中的草稿');
      final original = tester.getSize(_input);
      await tester.tap(expand);
      await tester.pumpAndSettle();
      expect(tester.getSize(_input).height, greaterThan(original.height));
      expect(tester.widget<TextField>(_input).controller!.text, '编辑中的草稿');
      await tester.tap(expand);
      await tester.pumpAndSettle();
      expect(tester.getSize(_input), original);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('390dp chat retains failed draft and request ID on reopening', (
    tester,
  ) async {
    final fixture = _ChatFixture();
    await fixture.mount(tester, width: 390);
    const text = '会话草稿';
    await tester.enterText(_input, text);
    await tester.pumpAndSettle();
    fixture.core.fail = true;
    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(
      fixture.model.error,
      isA<CoreException>()
          .having((e) => e.source, 'source', 'message')
          .having((e) => e.code, 'code', msg.ErrorCode.MESSAGE_FORBIDDEN.value),
    );
    expect(fixture.draft.text, text);
    final id = fixture.core.sends.single.clientMsgId;

    await tester.tap(find.byTooltip('返回会话列表'));
    await tester.pumpAndSettle();
    expect(_input, findsNothing);
    await tester.tap(find.text('打开会话'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_input).controller!.text, text);

    fixture.core.fail = false;
    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(fixture.core.sends, hasLength(2));
    expect(fixture.core.sends.last.clientMsgId, id);
    expect(fixture.draft.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'mobile long-press opens actions and emoji sheet scrolls at 390dp',
    (tester) async {
      await _prepare(tester);
      final fixture = _ChatFixture();
      await fixture.mount(tester, width: 390);
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.longPress(find.text(_ownMessage));
      await tester.pumpAndSettle();
      expect(find.text('撤回'), findsOneWidget);
      await capture(tester, 'mobile/chat-actions-390');
      await tester.tap(find.text('复制'));
      await tester.pumpAndSettle();
      expect(clipboard, _ownMessage);

      await tester.tap(find.byTooltip('表情'));
      await tester.pumpAndSettle();
      final grid = find.byKey(const ValueKey('emoji-grid'));
      final first = find.widgetWithText(InkWell, '😀');
      expect(tester.getSize(first).shortestSide, greaterThanOrEqualTo(44));
      expect(tester.getSize(grid).width, lessThanOrEqualTo(390));
      await capture(tester, 'mobile/chat-emoji-390');

      await tester.drag(grid, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🦊'));
      await tester.pumpAndSettle();
      expect(fixture.draft.text, '🦊');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'inherited E2EE includes offline devices and keeps unsealable drafts',
    (tester) async {
      final fixture = _ChatFixture();
      fixture.core.defaultE2ee = true;
      await fixture.mount(tester, width: 320);
      expect(find.text('单聊 · 私密发送'), findsOneWidget);
      expect(
        fixture.core.routes,
        isNot(contains('user/SetConversationPreferences')),
      );
      await tester.enterText(_input, '离线也接收');
      await tester.pumpAndSettle();
      await tester.tap(_send);
      await tester.pumpAndSettle();
      final sent = fixture.core.sends.single;
      expect(sent.kind, msg.Kind.KIND_ENCRYPTED);
      expect(sent.content.encrypted.envelopes.map((v) => v.deviceId), [
        '',
        'peer-phone',
        'offline',
      ]);
      fixture.core.hasDevices = false;
      await fixture.model.privacy.forgetDevices(Int64(42));
      await tester.enterText(_input, '保持加密');
      await tester.pumpAndSettle();
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(fixture.core.sends, hasLength(1));
      expect(fixture.model.error, ClientIssue.noRecipients);
      expect(fixture.draft.text, '保持加密');
      fixture.core.hasDevices = true;
      fixture.core.fingerprint++;
      await tester.tap(_send);
      await tester.pumpAndSettle();
      expect(fixture.core.sends, hasLength(1));
      expect(fixture.model.error, ClientIssue.verifyAgain);
      expect(fixture.draft.text, '保持加密');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('privacy read failure never sends a regular message', (
    tester,
  ) async {
    final fixture = _ChatFixture();
    fixture.core.fail = true;
    fixture.core.defaultE2ee = true;
    await fixture.mount(tester, width: 390);
    await tester.enterText(_input, '草稿');
    await tester.pumpAndSettle();
    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(fixture.core.sends, isEmpty);
    expect(fixture.draft.text, '草稿');
    fixture.core.fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('单聊 · 私密发送'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'selecting only an offline device survives leaving and reopening the chat',
    (tester) async {
      final fixture = _ChatFixture();
      await fixture.mount(tester, width: 390);
      await tester.tap(find.byTooltip('会话操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('会话与隐私'));
      await tester.pumpAndSettle();
      final device = find.text('offline');
      await tester.ensureVisible(device);
      await tester.tap(device);
      await tester.pumpAndSettle();
      await tester.tap(find.text('使用所选设备私密发送'));
      await tester.pumpAndSettle();
      expect(find.text('单聊 · 私密发送'), findsOneWidget);
      await tester.enterText(_input, '这是一条私密消息');
      await tester.tap(find.byTooltip('返回会话列表'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开会话'));
      await tester.pumpAndSettle();
      expect(find.text('单聊 · 私密发送'), findsOneWidget);

      fixture.core.recipientOnline = false;
      await tester.tap(_send);
      await tester.pumpAndSettle();
      final sent = fixture.core.sends.single;
      expect(sent.kind, msg.Kind.KIND_ENCRYPTED);
      expect(sent.content.encrypted.envelopes.map((e) => e.deviceId), [
        '',
        'offline',
      ]);
      expect(fixture.draft.text, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('group conversation menu uses the existing invite action', (
    tester,
  ) async {
    final fixture = _ChatFixture(group: true);
    var invites = 0;
    await fixture.mount(tester, width: 320, onInvite: () => invites++);
    await tester.tap(find.byTooltip('会话操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('邀请成员'));
    await tester.pumpAndSettle();
    expect(invites, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop Enter still sends and selectable text stays available', (
    tester,
  ) async {
    final fixture = _ChatFixture();
    await fixture.mount(tester, width: 760, mobile: false);
    expect(find.byType(SelectableText), findsWidgets);
    expect(find.byTooltip('返回会话列表'), findsNothing);
    expect(find.byTooltip('会话与隐私'), findsOneWidget);
    final bubbleText = find.widgetWithText(SelectableText, _ownMessage);
    await tester.tapAt(
      tester.getTopLeft(bubbleText) + const Offset(-5, 6),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.text('撤回'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.enterText(_input, '桌面键盘发送');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(fixture.core.sends.single.content.text.text, '桌面键盘发送');
    expect(tester.takeException(), isNull);
  });
}
