import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:airim_app/core/chat_model.dart';
import 'package:airim_app/core/native_core.dart';
import 'package:airim_app/core/privacy.dart';
import 'package:airim_app/generated/client/bindings.pb.dart';
import 'package:airim_app/generated/client/protocol.pb.dart';
import 'package:airim_app/generated/client/runtime.pb.dart';
import 'package:airim_app/generated/infra/gateway/api.pbenum.dart'
    as gateway;
import 'package:airim_app/generated/message/api.pb.dart' as msg;
import 'package:airim_app/generated/user/api.pb.dart' as user;
import 'package:airim_app/ui/app.dart';
import 'package:airim_app/ui/emoji_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

class TestSecrets implements SecretStore {
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> write(String key, String value) async {}
}

class FakeCore implements ClientCore {
  final controller = StreamController<RuntimeEvent>.broadcast();
  final List<String> routes = [];
  final List<msg.SendRequest> sends = [];
  final credentials = <RuntimeCredentials>[];
  CoreException? authError;
  RuntimeState snapshot = RuntimeState();
  bool fail = false;
  bool share = false;
  bool defaultE2ee = false;
  final receiptOverrides = <Int64, bool>{};
  final encryptionOverrides = <Int64, bool>{};
  @override
  Stream<RuntimeEvent> get events => controller.stream;
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    routes.add(route);
    if (route == 'runtime/Send') {
      sends.add(msg.SendRequest.fromBuffer(input.writeToBuffer()));
    }
    if (route == 'runtime/Login' || route == 'runtime/Register') {
      credentials.add(RuntimeCredentials.fromBuffer(input.writeToBuffer()));
      final error = authError;
      if (error != null) throw error;
    }
    if (fail) throw CoreException('message', 10002, '无法发送消息');
    if (route == 'user/SetChatDefaults') {
      final r = input as user.SetChatDefaultsRequest;
      if (r.hasE2ee()) defaultE2ee = r.e2ee;
      if (r.hasShareReadReceipts()) share = r.shareReadReceipts;
    }
    if (route == 'user/GetChatDefaults' || route == 'user/SetChatDefaults') {
      return user.ChatDefaultsResponse(
        defaults: user.ChatDefaults(
          shareReadReceipts: share,
          e2ee: defaultE2ee,
        ),
      ).writeToBuffer();
    }
    if (route == 'user/SetConversationPreferences') {
      final r = input as user.SetConversationPreferencesRequest;
      if (r.hasShareReadReceipts()) {
        receiptOverrides[r.peerId] = r.shareReadReceipts;
      }
      if (r.hasE2ee()) encryptionOverrides[r.peerId] = r.e2ee;
      if (r.inheritShareReadReceipts || receiptOverrides[r.peerId] == share) {
        receiptOverrides.remove(r.peerId);
      }
      if (r.inheritE2ee || encryptionOverrides[r.peerId] == defaultE2ee) {
        encryptionOverrides.remove(r.peerId);
      }
    }
    if (route == 'user/GetConversationPreferences' ||
        route == 'user/SetConversationPreferences') {
      final peer = input is user.GetConversationPreferencesRequest
          ? input.peerId
          : (input as user.SetConversationPreferencesRequest).peerId;
      return user.PreferencesResponse(
        preferences: user.ConversationPreferences(
          shareReadReceipts: receiptOverrides[peer] ?? share,
          e2ee: encryptionOverrides[peer] ?? defaultE2ee,
          shareReadReceiptsOverridden: receiptOverrides.containsKey(peer),
          e2eeOverridden: encryptionOverrides.containsKey(peer),
        ),
      ).writeToBuffer();
    }
    if (route == 'runtime/Snapshot') return snapshot.writeToBuffer();
    return [];
  }

  @override
  Future<void> close() => controller.close();
}

Future<void> loadFonts() async {
  final icons = await rootBundle.load(
    'packages/lucide_icons_flutter/assets/lucide.ttf',
  );
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(Future.value(icons));
  await lucide.load();
  final fonts = <String, String>{
    'Roboto': Platform.isWindows
        ? 'C:/Windows/Fonts/segoeui.ttf'
        : '/System/Library/Fonts/Supplemental/Arial.ttf',
    if (Platform.isWindows) ...{
      'Microsoft YaHei UI':
          Platform.environment['AIRIM_TEST_UI_FONT'] ??
          'C:/Windows/Fonts/msyh.ttc',
      'Segoe UI': 'C:/Windows/Fonts/segoeui.ttf',
      for (final family in ['Noto Sans SC', 'Noto Sans CJK SC'])
        family:
            Platform.environment['AIRIM_TEST_CJK_FONT'] ??
            'C:/Windows/Fonts/NotoSansSC-VF.ttf',
    },
    if (Platform.isMacOS) ...{
      '.AppleSystemUIFont': '/System/Library/Fonts/SFNS.ttf',
      'Segoe UI': '/System/Library/Fonts/Supplemental/Arial.ttf',
    },
    'PingFang SC':
        Platform.environment['AIRIM_TEST_CJK_FONT'] ??
        '/System/Library/Fonts/PingFang.ttc',
    'MaterialIcons': Platform.environment['AIRIM_TEST_ICON_FONT'] ?? '',
  };
  for (final entry in fonts.entries) {
    if (entry.value.isNotEmpty && File(entry.value).existsSync()) {
      final loader = FontLoader(entry.key);
      loader.addFont(
        Future.value(ByteData.sublistView(File(entry.value).readAsBytesSync())),
      );
      await loader.load();
    }
  }
}

Future<void> capture(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('capture')),
  );
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final data = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.png),
  );
  await tester.runAsync(() async {
    final target = File('test-artifacts/$name.png');
    await target.parent.create(recursive: true);
    await target.writeAsBytes(data!.buffer.asUint8List());
  });
  image.dispose();
}

void main() {
  testWidgets('Login and registration fit minimum desktop width', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(760, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final core = FakeCore();
    final model = ChatModel(core, secretStore: TestSecrets());
    await tester.pumpWidget(AirimApp(model: model, locale: const Locale('zh')));
    expect(find.image(const AssetImage('assets/airim.png')), findsOneWidget);
    await tester.tap(find.text('还没有账号？立即注册'));
    await tester.pumpAndSettle();
    expect(find.text('创建你的账号'), findsOneWidget);
    expect(find.image(const AssetImage('assets/airim.png')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  for (final width in [320.0, 390.0]) {
    testWidgets('Registration validates invitation with keyboard at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final core = FakeCore();
      final model = ChatModel(core, secretStore: TestSecrets());
      await tester.pumpWidget(
        AirimApp(model: model, locale: const Locale('zh')),
      );

      Finder field(String label) => find.widgetWithText(TextFormField, label);
      Future<void> enter(String label, String value) async {
        final target = field(label);
        await tester.ensureVisible(target);
        await tester.enterText(target, value);
        await tester.pumpAndSettle();
      }

      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      expect(field('邀请码'), findsNothing);
      await tap('还没有账号？立即注册');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await enter('账号', 'alice');
      await enter('密码', 'test-password');
      await enter('昵称（可选）', 'Alice');
      await tap('注册并登录');
      expect(find.text('请输入邀请码'), findsOneWidget);
      expect(core.credentials, isEmpty);

      await enter('邀请码', 'not-hexadecimal!');
      await tap('注册并登录');
      expect(find.text('邀请码须为 16 位十六进制字符'), findsOneWidget);
      expect(core.credentials, isEmpty);

      const invitation = ' ABCDEF0123456789 ';
      await enter('邀请码', invitation);
      for (final (code, message) in [
        (user.ErrorCode.USER_INVITATION_CODE_INVALID, '邀请码无效，请核对后重试。'),
        (user.ErrorCode.USER_INVITATION_CODE_USED, '邀请码已使用，请向管理员获取新的邀请码。'),
        (user.ErrorCode.USER_INVITATION_CODE_DISABLED, '邀请码已停用，请向管理员获取新的邀请码。'),
      ]) {
        core.authError = CoreException('user', code.value, 'raw server error');
        await tap('注册并登录');
        expect(find.text(message), findsOneWidget);
        expect(core.routes.last, 'runtime/Register');
        final credentials = core.credentials.last;
        expect(credentials.account, 'alice');
        expect(credentials.password, 'test-password');
        expect(credentials.name, 'Alice');
        expect(credentials.invitationCode, 'abcdef0123456789');
        expect(
          tester.widget<TextFormField>(field('邀请码')).controller!.text,
          invitation,
        );
      }

      core.authError = CoreException(
        'other',
        user.ErrorCode.USER_INVITATION_CODE_USED.value,
        'unrelated error',
      );
      await tap('注册并登录');
      expect(find.textContaining('unrelated error'), findsNothing);
      expect(find.text('操作未完成，请稍后重试。'), findsOneWidget);
      await tap('已有账号？返回登录');
      expect(field('邀请码'), findsNothing);
      core.authError = null;
      await tap('登录');
      expect(core.routes, contains('runtime/Login'));
      expect(core.credentials.last.hasInvitationCode(), isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(model.shutdown);
      model.dispose();
    });
  }
  testWidgets('Login displays gateway rate limits without retrying', (
    tester,
  ) async {
    final core = FakeCore();
    final model = ChatModel(core, secretStore: TestSecrets());
    await tester.pumpWidget(AirimApp(model: model, locale: const Locale('zh')));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, '账号'), 'alice');
    await tester.enterText(
      find.widgetWithText(TextFormField, '密码'),
      'test-password',
    );
    for (final (code, httpStatus, retryAfter, message) in [
      (gateway.ErrorCode.GATEWAY_RATE_LIMITED, 429, '3', '请求过于频繁，请在 3 秒后重试。'),
      (gateway.ErrorCode.GATEWAY_RATE_LIMITED, 429, '', '请求过于频繁，请稍后重试。'),
      (
        gateway.ErrorCode.GATEWAY_LIMITER_UNAVAILABLE,
        503,
        '',
        '服务暂时不可用，请稍后重试。',
      ),
    ]) {
      final status = ServiceError(
        source: 'gateway',
        code: code.value,
        message: 'raw gateway response',
        httpStatus: httpStatus,
        requestId: 'req-123',
        retryAfter: retryAfter,
      );
      final error = CoreException.fromStatus(
        ServiceError.fromBuffer(status.writeToBuffer()),
      );
      expect(error.httpStatus, httpStatus);
      expect(error.requestId, 'req-123');
      expect(error.retryAfter, retryAfter);
      core.authError = error;
      final previousAttempts = core.credentials.length;
      await tester.tap(find.text('登录').last);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      expect(find.textContaining('raw gateway response'), findsNothing);
      expect(core.credentials.length, previousAttempts + 1);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });

  testWidgets('Chat sends via runtime and preserves draft on failure', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(1120, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final core = FakeCore();
    final peer = Int64(42);
    final c = ConversationState(
      peerId: peer,
      ownRead: msg.ReadState(readThrough: Int64(3)),
      messages: [
        msg.Entry(
          msgId: Int64(1),
          senderId: peer,
          sentAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
          content: msg.MessageContent(
            text: msg.TextContent(text: '下午一起讨论一下新的客户端？'),
          ),
        ),
        msg.Entry(
          msgId: Int64(2),
          senderId: Int64(7),
          sentAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
          content: msg.MessageContent(
            text: msg.TextContent(text: '好呀，桌面端已经可以聊天了。'),
          ),
        ),
        msg.Entry(
          msgId: Int64(3),
          senderId: peer,
          sentAtMs: Int64(DateTime.now().millisecondsSinceEpoch),
          content: msg.MessageContent(
            text: msg.TextContent(text: '收到！我们三点见 😊'),
          ),
        ),
      ],
    );
    core.snapshot = RuntimeState(
      session: user.AuthResponse(
        sessionToken: 'fixture-only',
        profile: user.Profile(id: Int64(7), name: '林间'),
      ),
      conversations: [c],
    );
    final model = ChatModel(core, secretStore: TestSecrets())
      ..state = core.snapshot
      ..selected = 'p:42'
      ..online = true;
    model.profiles['42'] = user.Profile(id: peer, name: '小雨');
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: AirimApp(model: model, locale: const Locale('zh')),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.image(const AssetImage('assets/airim.png')), findsOneWidget);
    await capture(tester, 'chat');
    final input = find.byType(TextField).last;
    await tester.enterText(input, '测试发送');
    await tester.pump();
    await tester.tap(find.text('发送'));
    await tester.pumpAndSettle();
    expect(core.routes, contains('runtime/Send'));
    expect((tester.widget<TextField>(input)).controller!.text, isEmpty);
    core.fail = true;
    await tester.enterText(input, '保留草稿');
    await tester.pump();
    await tester.tap(find.text('发送'));
    await tester.pumpAndSettle();
    expect((tester.widget<TextField>(input)).controller!.text, '保留草稿');
    expect(model.error, isA<CoreException>());
    expect(find.textContaining('聊天权限'), findsOneWidget);
    expect(find.textContaining('message / 10002'), findsNothing);
    final retryId = core.sends.last.clientMsgId;
    await tester.tap(find.text('发送'));
    await tester.pumpAndSettle();
    expect(core.sends.last.clientMsgId, retryId);
    core.fail = false;
    tester.view.physicalSize = const Size(760, 560);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  testWidgets('Unread badges, receipt switch and matrix emoji selector', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1120, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final core = FakeCore();
    final c = ConversationState(
      peerId: Int64(9),
      messages: [
        msg.Entry(
          msgId: Int64.ONE,
          senderId: Int64(9),
          content: msg.MessageContent(text: msg.TextContent(text: 'unread')),
        ),
      ],
    );
    core.snapshot = RuntimeState(
      session: user.AuthResponse(
        sessionToken: 'test',
        profile: user.Profile(id: Int64(7), name: 'Tester'),
      ),
      conversations: [c],
    );
    final model = ChatModel(core, secretStore: TestSecrets())
      ..state = core.snapshot;
    await tester.pumpWidget(AirimApp(model: model, locale: const Locale('zh')));
    expect(
      tester
          .widget<Badge>(find.byKey(const ValueKey('chat-unread-badge')))
          .isLabelVisible,
      isTrue,
    );
    expect(
      (tester
                  .widget<Badge>(
                    find.byKey(const ValueKey('chat-unread-badge')),
                  )
                  .label!
              as Text)
          .data,
      '1',
    );
    c.ownRead = msg.ReadState(readThrough: Int64.ONE);
    await model.select(c);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Badge>(find.byKey(const ValueKey('chat-unread-badge')))
          .isLabelVisible,
      isFalse,
    );
    await tester.tap(find.byTooltip('表情'));
    await tester.pumpAndSettle();
    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('emoji-grid')),
    );
    expect(
      (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      8,
    );
    expect(emojiChoices.length, 64);
    await tester.tap(find.text('😀'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      '😀',
    );
    await tester.tap(find.byTooltip('会话与隐私'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('read-receipts-switch')),
          )
          .value,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('read-receipts-switch')));
    await tester.pumpAndSettle();
    expect(core.receiptOverrides[c.peerId], isTrue);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('read-receipts-switch')),
          )
          .value,
      isTrue,
    );
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  testWidgets('Desktop login visual', (tester) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(1120, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final core = FakeCore();
    final model = ChatModel(core, secretStore: TestSecrets());
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: AirimApp(model: model, locale: const Locale('zh')),
      ),
    );
    await tester.pumpAndSettle();
    await capture(tester, 'login');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
}
