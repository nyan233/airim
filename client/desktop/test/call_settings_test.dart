import 'dart:io';

import 'package:airim_desktop/core/call_media.dart';
import 'package:airim_desktop/core/call_settings.dart';
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/call_settings_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show WebRTC;
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'settings survive restart and malformed preferences fall back',
    () async {
      final dir = await Directory.systemTemp.createTemp('airim-call-test-');
      addTearDown(() => dir.delete(recursive: true));
      final first = CallSettings(dir);
      await first.load();
      expect(first.preset.constraints['frameRate'], {'ideal': 30});
      expect(first.zeroPlayoutDelay, isTrue);
      await first.save(zeroPlayoutDelay: false, preset: VideoPreset.smooth);
      final second = CallSettings(dir);
      await second.load();
      expect(second.zeroPlayoutDelay, isFalse);
      expect(second.activeZeroPlayoutDelay, isNull);
      expect(second.preset, VideoPreset.smooth);
      await dir.listSync().whereType<File>().single.writeAsString('{');
      final third = CallSettings(dir);
      await third.load();
      expect(third.preset, VideoPreset.hd);
      expect(third.zeroPlayoutDelay, isTrue);
    },
  );

  for (final initial in [true, false]) {
    testWidgets(
      'first media initialization uses zeroPlayoutDelay=$initial, even for audio',
      (tester) async {
        final methods = <MethodCall>[];
        final channel = tester.binding.defaultBinaryMessenger;
        var registrations = 0;
        channel.setMockMethodCallHandler(const MethodChannel('airim/plugins'), (
          m,
        ) async {
          expect(m.method, 'rtc');
          expect(methods, isEmpty);
          registrations++;
          return null;
        });
        channel.setMockMethodCallHandler(
          const MethodChannel('FlutterWebRTC.Event'),
          (_) async => null,
        );
        channel.setMockMethodCallHandler(
          const MethodChannel('FlutterWebRTC.Method'),
          (m) async {
            methods.add(m);
            // Stop at the boundary without requesting real device permissions.
            if (m.method == 'getUserMedia') {
              throw PlatformException(code: 'test');
            }
            return null;
          },
        );
        addTearDown(() => WebRTC.initialized = false);
        final settings = CallSettings();
        await settings.save(
          zeroPlayoutDelay: initial,
          preset: VideoPreset.previous,
        );

        Future<void> open(bool video) async {
          final media = WebRtcMedia((_) {}, (_) {}, () {});
          await expectLater(
            media.open(video, [], settings),
            throwsA(contains('getUserMedia')),
          );
          await media.close();
        }

        await open(false);
        await settings.save(
          zeroPlayoutDelay: !initial,
          preset: VideoPreset.smooth,
        );
        await open(true);
        expect(registrations, Platform.isWindows ? 1 : 0);
        expect(methods.map((m) => m.method), [
          'initialize',
          'getUserMedia',
          'getUserMedia',
        ]);
        expect(methods.first.arguments['options']['zeroPlayoutDelay'], initial);
        expect(settings.activeZeroPlayoutDelay, initial);
        expect(settings.zeroPlayoutDelay, !initial);
        expect(methods[1].arguments['constraints']['video'], isFalse);
        expect(methods.last.arguments['constraints']['video'], {
          'facingMode': 'user',
          'width': {'ideal': 960},
          'height': {'ideal': 540},
          'frameRate': {'ideal': 30},
        });
      },
    );
  }

  testWidgets(
    'save and cancel respect the active playback mode at mobile width',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final settings = CallSettings();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('airim/plugins'),
        (_) async => null,
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('FlutterWebRTC.Method'),
        (_) async => null,
      );
      addTearDown(() => WebRTC.initialized = false);
      await settings.initializeWebRtc();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showCallSettings(context, settings),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      final l = defaultStrings;
      await tap(find.text('open'));
      expect(find.text(l.callRestart), findsNothing);
      await tap(find.byType(Switch));
      expect(find.text(l.callRestart), findsOneWidget);
      await tap(find.text(l.cancel));
      expect(settings.zeroPlayoutDelay, isTrue);
      await tap(find.text('open'));
      await tap(find.byType(DropdownButton<VideoPreset>));
      await tap(find.text(VideoPreset.previous.label).last);
      await tap(find.byType(Switch));
      await tap(find.text(l.ok));
      expect(settings.zeroPlayoutDelay, isFalse);
      expect(settings.activeZeroPlayoutDelay, isTrue);
      expect(settings.preset, VideoPreset.previous);
      expect(find.text(l.callRestart), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
