import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:airim_desktop/ui/platform_playback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart' as native;

void main() {
  // Render Flutter frames while native playback waits for the video surface
  // and advances the playback clock.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!usesMobilePlayback) MediaKit.ensureInitialized();
  late String directory;
  setUpAll(() async {
    final fixtures =
        jsonDecode(
              utf8.decode(
                gzip.decode(
                  base64Decode(
                    const String.fromEnvironment('MEDIA_FIXTURES_DATA'),
                  ),
                ),
              ),
            )
            as Map<String, dynamic>;
    directory = (await Directory.systemTemp.createTemp(
      'airim-playback-test-',
    )).path;
    for (final entry in fixtures.entries) {
      await File(
        '$directory/${entry.key}',
      ).writeAsBytes(base64Decode(entry.value as String));
    }
  });
  testWidgets('Native images decode and GIF has multiple frames', (
    tester,
  ) async {
    expect(
      directory,
      isNotEmpty,
      reason: 'Pass --dart-define-from-file=/path/to/fixtures.defines.json',
    );
    for (final extension in ['png', 'jpg', 'webp', 'gif']) {
      final codec = await ui.instantiateImageCodec(
        await File('$directory/sample.$extension').readAsBytes(),
      );
      expect(codec.frameCount, extension == 'gif' ? greaterThan(1) : 1);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0));
      frame.image.dispose();
      codec.dispose();
    }
  });
  for (final extension in ['mp4', 'wav']) {
    testWidgets('Native $extension plays, pauses and seeks', (tester) async {
      final file = File('$directory/sample.$extension');
      if (usesMobilePlayback) {
        await _testMobilePlayback(tester, file, isVideo: extension == 'mp4');
        return;
      }
      final player = Player(
        configuration: const PlayerConfiguration(logLevel: MPVLogLevel.debug),
      );
      final controller = VideoController(player);
      final errors = <String>[];
      final subscription = player.stream.error.listen(errors.add);
      final logs = <String>[];
      final logSubscription = player.stream.log.listen((entry) {
        logs.add(entry.toString());
        if (logs.length > 40) logs.removeAt(0);
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Video(controller: controller)),
        ),
      );
      try {
        debugPrint('Playback $extension: opening');
        await player.setVolume(0);
        await player.open(Media(file.uri.toString()));
        debugPrint('Playback $extension: awaiting position');
        await player.stream.position
            .firstWhere((p) => p > const Duration(milliseconds: 200))
            .timeout(
              const Duration(seconds: 20),
              onTimeout: () => throw StateError(
                'Playback $extension: ${player.state.duration} / ${player.state.position}, '
                'playing: ${player.state.playing}, buffering: ${player.state.buffering}, '
                'errors: $errors, logs: $logs',
              ),
            );
        expect(player.state.duration, greaterThan(const Duration(seconds: 2)));
        debugPrint('Playback $extension: pausing');
        await player.pause();
        expect(player.state.playing, isFalse);
        await player.seek(const Duration(seconds: 1));
        debugPrint('Playback $extension: resuming after seek');
        await player.play();
        await player.stream.position
            .firstWhere((p) => p >= const Duration(seconds: 1))
            .timeout(const Duration(seconds: 10));
      } finally {
        debugPrint('Playback $extension: disposing');
        await tester.pumpWidget(const SizedBox());
        await subscription.cancel();
        await logSubscription.cancel();
        await player.dispose();
      }
    });
  }
}

Future<void> _testMobilePlayback(
  WidgetTester tester,
  File file, {
  required bool isVideo,
}) async {
  final controller = createMobilePlaybackController(file);
  try {
    await controller.initialize().timeout(const Duration(seconds: 20));
    expect(controller.value.duration, greaterThan(const Duration(seconds: 2)));
    if (isVideo) expect(controller.value.size.width, greaterThan(0));

    if (isVideo) {
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: native.VideoPlayer(controller))),
      );
    }
    await controller.play();
    await _waitForPosition(controller, const Duration(milliseconds: 200));

    await controller.pause();
    expect(controller.value.isPlaying, isFalse);
    final paused = await controller.position;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final stillPaused = await controller.position;
    expect((stillPaused! - paused!).inMilliseconds.abs(), lessThan(100));

    await controller.seekTo(const Duration(seconds: 1));
    await controller.play();
    await _waitForPosition(controller, const Duration(milliseconds: 1200));
  } finally {
    await tester.pumpWidget(const SizedBox());
    await controller.dispose();
  }
}

Future<void> _waitForPosition(
  native.VideoPlayerController controller,
  Duration target,
) async {
  final timeout = Stopwatch()..start();
  while (timeout.elapsed < const Duration(seconds: 15)) {
    final value = controller.value;
    if (value.hasError) throw StateError(value.errorDescription!);
    if ((await controller.position ?? Duration.zero) >= target) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  throw StateError('Playback did not reach $target: ${controller.value}');
}
