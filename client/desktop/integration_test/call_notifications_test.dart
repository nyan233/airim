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
  const checkRinging = bool.fromEnvironment('AIRIM_TEST_RINGING');
  const checkLock = bool.fromEnvironment('AIRIM_TEST_LOCKED_CALL');
  const checkVideo = bool.fromEnvironment('AIRIM_TEST_LOCKED_VIDEO');
  testWidgets(
    'native incoming, ongoing, finished and removed call',
    (tester) async {
      final support = await Directory.systemTemp.createTemp(
        'airim-call-alert-',
      );
      final host = NotificationPlatform(support);
      final taps = StreamController<String>.broadcast();
      final l = defaultStrings;
      late final incoming = CallAlert(
        ref: 'call-native-test',
        title: 'AirIM Test',
        body: checkVideo ? l.callVideoInvitation : l.callVoiceInvitation,
        stage: CallStage.incoming,
        video: checkVideo,
        anonymousTitle: l.notifyCallTitle,
        hideCaller: checkLock,
        unlockHint: checkVideo ? l.callUnlockVideo : l.callUnlockMic,
        actions: {
          CallAction.reject: l.callReject,
          CallAction.answer: l.callPickUp,
        },
        expiresAt:
            DateTime.now().millisecondsSinceEpoch +
            (checkRinging ? 30000 : 90000),
      );
      late final ongoing = CallAlert(
        ref: incoming.ref,
        title: incoming.title,
        body: l.callVoiceOngoing,
        stage: CallStage.ongoing,
        mediaReady: const bool.fromEnvironment('AIRIM_TEST_CALL_SERVICE'),
        hideCaller: checkLock,
        video: false,
        anonymousTitle: l.notifyCallTitle,
        connectedAt: DateTime.now().millisecondsSinceEpoch,
        actions: {CallAction.hangup: l.callHangup},
      );
      late final ended = CallAlert(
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
        if ((checkLock || checkVideo) && Platform.isAndroid) {
          expect(host.fullScreenAllowed, isNot(false));
          debugPrint(
            'Lock the test device now, then answer the incoming call.',
          );
          await Future<void>.delayed(const Duration(seconds: 7));
          final answer = Completer<String>();
          host.onLockedVoiceAnswer = (target) {
            if (!answer.isCompleted) answer.complete(target);
          };
          if (checkVideo) {
            final open = taps.stream.first;
            await show(incoming);
            expect(
              await open.timeout(const Duration(seconds: 55)),
              incoming.target(CallAction.answer),
            );
            expect(answer.isCompleted, isFalse);
            return;
          }
          await show(incoming);
          expect(
            await answer.future.timeout(const Duration(seconds: 55)),
            incoming.target(CallAction.answer),
          );
          final hangup = taps.stream.first;
          await show(ongoing);
          expect(
            await hangup.timeout(const Duration(seconds: 40)),
            ongoing.target(CallAction.hangup),
          );
          await host.clear(ongoing);
          await check(false);
          debugPrint('Lock again and reject the second invitation.');
          await Future<void>.delayed(const Duration(seconds: 7));
          final reject = taps.stream.first;
          await show(incoming);
          expect(
            await reject.timeout(const Duration(seconds: 45)),
            incoming.target(CallAction.reject),
          );
          await show(ended);
          await host.clear(ended);
          await check(false);
          return;
        }
        if (checkRinging && Platform.isAndroid) {
          // A notification can still be in the shade when the banner has
          // disappeared. Check heads-up separately on the device at both
          // checkpoints, not just the active notification ID.
          debugPrint('Go Home now. A simulated call will ring for 30 seconds.');
          await Future<void>.delayed(const Duration(seconds: 6));
          await show(incoming);
          for (final seconds in [10, 27]) {
            await Future<void>.delayed(
              Duration(
                milliseconds:
                    (incoming.expiresAt -
                            (30 - seconds) * 1000 -
                            DateTime.now().millisecondsSinceEpoch)
                        .clamp(0, 30000),
              ),
            );
            await check(true);
            debugPrint('Check the heads-up banner at ${seconds}s');
          }
          await Future<void>.delayed(const Duration(seconds: 4));
          await check(false);
          return;
        }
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
