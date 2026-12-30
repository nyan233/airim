import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/system_notifications.dart';
import 'package:airim_desktop/generated/call/api.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/call_overlay.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/widget_test.dart' show FakeCore, TestSecrets;

// Run on a test device. Go Home, drag the picture, tap it and use Hang up.
// Test doubles replace both the network and capture. The activity is real.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'Android Home enters PiP and its action ends only the active call',
    (tester) async {
      final dir = await Directory.systemTemp.createTemp('airim-picture-');
      final service = SystemNotifications(
        dir,
        strings: () => defaultStrings,
        restore: () async {},
        avatar: (_) async => null,
        banner: (_, _) {},
      );
      final core = FakeCore();
      final model = ChatModel(
        core,
        secretStore: TestSecrets(),
        notifications: service,
      )..state = core.snapshot;
      try {
        await service.initialize();
        model.state.session = user.AuthResponse(
          sessionToken: 'fixture',
          deviceId: 'test',
          profile: user.Profile(id: Int64.ONE),
        );
        model.profiles['2'] = user.Profile(name: '林夏');
        model.calls.bind(model.myId, model.state.session.sessionToken);
        model.calls.current = Call(
          callId: 'fixture',
          callerId: Int64.ONE,
          calleeId: Int64(2),
          phase: Phase.CONNECTED,
          generation: 1,
          connectedAtMs: Int64(DateTime.now().millisecondsSinceEpoch - 12000),
        );
        service.snapshot(model);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            builder: (context, child) =>
                CallOverlay(model: model, child: child!),
            home: const Scaffold(body: Text('Conversation')),
          ),
        );
        Future<void> waitUntil(bool Function() ok) async {
          for (var i = 0; i < 1200 && !ok(); i++) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
          expect(ok(), isTrue);
        }

        await waitUntil(() => service.platform.inCallPicture.value);
        await waitUntil(() => tester.view.physicalSize.aspectRatio > 1.2);
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('林夏'), findsOneWidget);
        expect(
          tester.getRect(find.text('林夏')).center.dy,
          lessThan(
            tester.view.physicalSize.height / tester.view.devicePixelRatio,
          ),
        );
        expect(find.text('Conversation'), findsNothing);
        await waitUntil(() => model.calls.current == null);
        expect(core.routes.where((s) => s == 'call/Hangup'), hasLength(1));
      } finally {
        await service.signOut();
        service.dispose();
        await model.shutdown();
        model.dispose();
        await dir.delete(recursive: true);
      }
    },
    skip:
        !Platform.isAndroid ||
        !const bool.fromEnvironment('AIRIM_TEST_CALL_PICTURE'),
  );
}
