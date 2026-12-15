import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/app.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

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
        AirimApp(model: model, gateway: 'http://localhost'),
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
    'mobile still suspends and resumes the runtime',
    (tester) async {
      final core = FakeCore();
      final model = ChatModel(core, secretStore: TestSecrets());
      addTearDown(() async {
        await tester.runAsync(model.shutdown);
        model.dispose();
      });
      await model.setActive(false);
      await model.setActive(true);
      expect(core.routes, ['runtime/SetActive', 'runtime/SetActive']);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
