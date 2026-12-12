import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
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
  testWidgets('Native video and audio play, pause and seek', (tester) async {
    for (final extension in ['mp4', 'wav']) {
      final player = Player();
      final controller = VideoController(player);
      final errors = <String>[];
      final subscription = player.stream.error.listen(errors.add);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Video(controller: controller)),
        ),
      );
      try {
        await player.setVolume(0);
        await player.open(
          Media(File('$directory/sample.$extension').uri.toString()),
        );
        await player.stream.position
            .firstWhere((p) => p > const Duration(milliseconds: 200))
            .timeout(
              const Duration(seconds: 20),
              onTimeout: () => throw StateError(
                'Playback $extension: ${player.state.duration} / ${player.state.position}, errors: $errors',
              ),
            );
        expect(player.state.duration, greaterThan(const Duration(seconds: 2)));
        await player.pause();
        expect(player.state.playing, isFalse);
        await player.seek(const Duration(seconds: 1));
        await player.play();
        await player.stream.position
            .firstWhere((p) => p >= const Duration(seconds: 1))
            .timeout(const Duration(seconds: 10));
      } finally {
        await tester.pumpWidget(const SizedBox());
        await subscription.cancel();
        await player.dispose();
      }
    }
  });
}
