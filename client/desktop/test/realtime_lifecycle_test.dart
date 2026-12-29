import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart' as binding;
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/common/error.pbenum.dart' as common;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/app.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

class _SyncCore extends FakeCore {
  final modes = <binding.RealtimeMode>[];
  String? failingRoute;
  VoidCallback? duringSync;

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (input is binding.RuntimeRealtimeMode) modes.add(input.mode);
    if (route == 'runtime/Sync') duringSync?.call();
    if (route == failingRoute) {
      throw CoreException('user', common.ErrorCode.SYSTEM_ERROR.value, '');
    }
    return super.invoke(route, input);
  }
}

Future<void> lifecycle(WidgetTester tester, AppLifecycleState state) async {
  tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/lifecycle',
    const StringCodec().encodeMessage(state.toString()),
    (_) {},
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'a successful sync retries failed chat settings without sending the draft',
    (tester) async {
      final peer = Int64(42);
      final core = _SyncCore()
        ..defaultE2ee = true
        ..failingRoute = 'user/GetConversationPreferences'
        ..snapshot = RuntimeState(
          session: user.AuthResponse(
            sessionToken: 'fixture',
            profile: user.Profile(id: Int64(7)),
          ),
          conversations: [ConversationState(peerId: peer)],
        );
      final model = ChatModel(core, secretStore: TestSecrets())
        ..state = core.snapshot.deepCopy()
        ..selected = conversationKey(peer, '');
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(model.shutdown);
        model.dispose();
      });
      await tester.pumpWidget(
        AirimApp(model: model, locale: const Locale('zh')),
      );
      await tester.pumpAndSettle();
      if (defaultTargetPlatform == TargetPlatform.android) {
        await tester.tap(find.text('用户 42'));
        await tester.pumpAndSettle();
      }
      expect(find.text('重试'), findsOneWidget);
      final field = find.byKey(const ValueKey('message-input'));
      await tester.enterText(field, '草稿');
      core.failingRoute = null;
      await model.refresh();
      await tester.pumpAndSettle();
      expect(find.text('重试'), findsOneWidget);
      await model.sync();
      await tester.pumpAndSettle();
      expect(find.text('重试'), findsNothing);
      expect(find.text('单聊 · 私密发送'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, '草稿');
      expect(core.sends, isEmpty);
      await model.sync();
      await tester.pumpAndSettle();
      expect(
        core.routes.where((r) => r == 'user/GetConversationPreferences'),
        hasLength(1),
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Android clears the offline banner only when its connection recovers',
    (tester) async {
      final core = _SyncCore();
      core.snapshot = RuntimeState(
        session: user.AuthResponse(
          sessionToken: 'fixture',
          profile: user.Profile(id: Int64(7)),
        ),
      );
      final model = ChatModel(core, secretStore: TestSecrets())
        ..state = core.snapshot.deepCopy();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(model.shutdown);
        model.dispose();
      });
      await tester.pumpWidget(
        AirimApp(model: model, locale: const Locale('zh')),
      );
      await tester.pumpAndSettle();
      final warning = find.text('连接失败，请检查网络后重试。');
      void fail(String route) {
        core.controller.add(
          RuntimeEvent(
            kind: EventKind.ERROR,
            failedRoute: route,
            error: ServiceError(
              source: 'client',
              code: common.ErrorCode.SYSTEM_ERROR.value,
            ),
          ),
        );
      }

      Future<void> flush() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
      }

      void reconnect() =>
          core.controller.add(RuntimeEvent(kind: EventKind.CONNECTED));

      // HTTP fallback and cache refresh do not restore the MQTT subscription.
      core.controller.add(RuntimeEvent(kind: EventKind.DISCONNECTED));
      fail('runtime/Connect');
      await flush();
      expect(warning, findsOneWidget);
      await model.sync();
      await tester.pump();
      expect(warning, findsOneWidget);
      reconnect();
      await tester.idle();
      expect(model.online, isTrue);
      expect(model.error, isNull);
      await tester.pump();
      expect(warning, findsNothing);
      await flush();

      // An outage can also fail the catch-up HTTP requests. Retry promptly,
      // without waiting for the 30-second foreground timer.
      core.controller.add(RuntimeEvent(kind: EventKind.DISCONNECTED));
      fail('runtime/Sync');
      fail('runtime/RefreshContacts');
      fail('runtime/HTTP');
      fail('runtime/Connect');
      await flush();
      expect(warning, findsOneWidget);
      core.routes.clear();
      reconnect();
      await flush();
      expect(core.routes.where((r) => r == 'runtime/Sync'), hasLength(1));
      expect(warning, findsNothing);

      // HTTP can fail independently while MQTT stays connected.
      fail('runtime/HTTP');
      await flush();
      expect(warning, findsOneWidget);
      await model.sync();
      await tester.pump();
      expect(warning, findsNothing);

      final action = CoreException('message', 10002, 'failed action');
      model.reportError(action);
      fail('runtime/Connect');
      await flush();
      reconnect();
      await flush();
      expect(model.error, same(action));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'the next full sync clears only the recovered sync banner',
    (tester) async {
      final core = _SyncCore();
      core.snapshot = RuntimeState(
        session: user.AuthResponse(
          sessionToken: 'fixture',
          profile: user.Profile(id: Int64(7)),
        ),
      );
      final model = ChatModel(core, secretStore: TestSecrets())
        ..state = core.snapshot.deepCopy();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(model.shutdown);
        model.dispose();
      });
      await tester.pumpWidget(
        AirimApp(model: model, locale: const Locale('zh')),
      );
      await tester.pumpAndSettle();
      final banner = find.text('服务暂时不可用，请稍后重试。');
      Future<void> tick() async {
        await tester.pump(const Duration(seconds: 30));
        await tester.pumpAndSettle();
      }

      core.failingRoute = 'runtime/Sync';
      await tick();
      expect(banner, findsOneWidget);
      await model.refresh();
      await tester.pump();
      expect(banner, findsOneWidget);
      core.failingRoute = 'runtime/RefreshContacts';
      await tick();
      expect(banner, findsOneWidget);
      core.failingRoute = null;
      await tick();
      expect(banner, findsNothing);

      for (final route in ['runtime/Sync', 'runtime/RefreshContacts', '']) {
        core.controller.add(
          RuntimeEvent(
            kind: EventKind.ERROR,
            failedRoute: route,
            error: ServiceError(
              source: 'user',
              code: common.ErrorCode.SYSTEM_ERROR.value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        await tick();
        expect(banner, route.isEmpty ? findsOneWidget : findsNothing);
      }
      model.dismissError();
      core.failingRoute = 'runtime/Sync';
      await tick();
      core.failingRoute = null;
      final original = model.error;
      core.duringSync = () => core.controller.add(
        RuntimeEvent(
          kind: EventKind.ERROR,
          failedRoute: 'runtime/Sync',
          error: ServiceError(
            source: 'user',
            code: common.ErrorCode.SYSTEM_ERROR.value,
          ),
        ),
      );
      await tick();
      expect(banner, findsOneWidget);
      expect(model.error, isNot(same(original)));
      final newer = CoreException(
        'user',
        common.ErrorCode.SYSTEM_ERROR.value,
        '',
      );
      core.duringSync = () => model.reportError(newer);
      await tick();
      expect(model.error, same(newer));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'desktop blur keeps MQTT subscribed but defers marking messages read',
    (tester) async {
      final peer = Int64(9);
      final core = FakeCore();
      core.snapshot = RuntimeState(
        session: user.AuthResponse(
          sessionToken: 'fixture',
          profile: user.Profile(id: Int64(7)),
        ),
        conversations: [ConversationState(peerId: peer)],
      );
      final model = ChatModel(core, secretStore: TestSecrets())
        ..state = core.snapshot.deepCopy()
        ..selected = conversationKey(peer, '');
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await lifecycle(tester, AppLifecycleState.resumed);
        await tester.runAsync(model.shutdown);
        model.dispose();
      });
      await tester.pumpWidget(
        AirimApp(model: model, locale: const Locale('zh')),
      );
      await tester.pumpAndSettle();
      await lifecycle(tester, AppLifecycleState.inactive);
      expect(core.routes, isNot(contains('runtime/SetActive')));
      expect(model.inForeground, isFalse);

      core.snapshot.conversations.single.messages.add(
        msg.Entry(
          msgId: Int64.ONE,
          senderId: peer,
          kind: msg.Kind.KIND_TEXT,
          content: msg.MessageContent(text: msg.TextContent(text: '新消息')),
        ),
      );
      core.controller.add(RuntimeEvent(kind: EventKind.MESSAGE_NEW));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(model.totalUnread, 1);
      expect(core.routes, isNot(contains('message/MarkRead')));

      await lifecycle(tester, AppLifecycleState.resumed);
      expect(model.inForeground, isTrue);
      expect(core.routes, contains('message/MarkRead'));
      expect(core.routes, isNot(contains('runtime/SetActive')));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'background keeps MQTT, only iOS suspension stops it',
    (tester) async {
      final core = _SyncCore();
      final model = ChatModel(core, secretStore: TestSecrets());
      addTearDown(() async {
        await tester.runAsync(model.shutdown);
        model.dispose();
      });
      await model.setActive(false);
      await model.setActive(false);
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      if (ios) await model.setActive(false, suspend: true);
      await model.setActive(true);
      expect(core.modes, [
        binding.RealtimeMode.BACKGROUND,
        if (ios) binding.RealtimeMode.SUSPENDED,
        binding.RealtimeMode.FOREGROUND,
      ]);
      expect(core.routes, everyElement('runtime/SetRealtimeMode'));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );
}
