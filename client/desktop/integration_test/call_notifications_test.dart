import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/notification_content.dart';
import 'package:airim_desktop/core/notification_platform.dart';
import 'package:airim_desktop/l10n/strings.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Dedicated test device only. The notifications use synthetic data and never
// invoke WebRTC, the native chat core or a remote account.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const actions = bool.fromEnvironment('AIRIM_TEST_CALL_ACTIONS');
  testWidgets(
    'native incoming, ongoing, finished and removed call',
    (tester) async {
      final support = await Directory.systemTemp.createTemp(
        'airim-call-alert-',
      );
      final host = NotificationPlatform(support);
      final taps = StreamController<String>.broadcast();
      final l = defaultStrings;
      final now = DateTime.now().millisecondsSinceEpoch;
      final incoming = CallAlert(
        ref: 'call-native-test',
        title: 'AirIM Test',
        body: l.callVoiceInvitation,
        stage: CallStage.incoming,
        video: false,
        anonymousTitle: l.notifyCallTitle,
        actions: {
          CallAction.reject: l.callReject,
          CallAction.answer: l.callPickUp,
        },
        expiresAt: now + 90000,
      );
      final ongoing = CallAlert(
        ref: incoming.ref,
        title: incoming.title,
        body: l.callVoiceOngoing,
        stage: CallStage.ongoing,
        mediaReady: const bool.fromEnvironment('AIRIM_TEST_CALL_SERVICE'),
        video: false,
        anonymousTitle: l.notifyCallTitle,
        connectedAt: now,
        actions: {CallAction.hangup: l.callHangup},
      );
      final ended = CallAlert(
        ref: incoming.ref,
        title: incoming.title,
        body: l.callPeerCancelled,
        stage: CallStage.finished,
        video: false,
        anonymousTitle: l.notifyCallTitle,
        actions: const {},
      );
      Future<void> check(bool visible) async {
        for (var i = 0; i < 30; i++) {
          if (await host.callVisible(incoming) == visible) return;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        fail('Expected one call notification: $visible');
      }

      Future<void> show(CallAlert n, [CallAction? action]) async {
        final target = n.target(CallAction.open);
        await host.show(
          n,
          target,
          silent: Platform.isWindows || n.stage != CallStage.incoming,
        );
        await check(true);
        if (actions && action != null) {
          debugPrint('Waiting for the ${action.name} button');
          expect(
            await taps.stream.first.timeout(const Duration(seconds: 80)),
            n.target(action),
          );
        }
      }

      try {
        await tester.pumpWidget(const SizedBox.expand());
        void tapped(String? target) {
          if (target != null && !taps.isClosed) {
            debugPrint('Received ${target.split('/').last}');
            taps.add(target);
          }
        }

        if (Platform.isWindows) {
          // Avoid changing the installed client's AUMID and COM activator.
          host.listenForActions(tapped);
          host.ready = host.allowed = true;
        } else {
          await host.initialize(l, tapped);
        }
        if (!host.allowed) await host.permissions(request: true);
        expect(host.allowed, isTrue);
        await show(incoming, CallAction.answer);
        await show(ongoing, CallAction.hangup);
        await show(incoming, CallAction.reject);
        await show(ended);
        await host.clear(ended);
        await check(false);
      } finally {
        await host.clear(incoming);
        await taps.close();
        await support.delete(recursive: true);
      }
    },
    skip:
        !const bool.fromEnvironment('AIRIM_TEST_CALL_NOTIFICATIONS') ||
        !(Platform.isAndroid || Platform.isWindows),
  );
}
