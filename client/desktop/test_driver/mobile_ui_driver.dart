import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final output = Directory(
    Platform.environment['AIRIM_SCREENSHOT_DIR'] ??
        'test-artifacts/mobile-native',
  );
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      if (bytes.isEmpty) return false;
      await output.create(recursive: true);
      await File('${output.path}/$name.png').writeAsBytes(bytes);
      return true;
    },
    responseDataCallback: null,
  );
}
