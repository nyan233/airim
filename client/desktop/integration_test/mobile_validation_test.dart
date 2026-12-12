import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'media_playback_test.dart' as media;
import 'mobile_native_core_test.dart' as native;
import 'mobile_runtime_smoke_test.dart' as live;
import 'secure_storage_test.dart' as storage;

// Run platform checks in one installed test application. Live services and
// playback fixtures remain opt-in through their existing dart defines.
void main() {
  group('Packaged mobile client', () {
    native.main();
    storage.main();
    live.main();
    if (const String.fromEnvironment('MEDIA_FIXTURES_DATA').isNotEmpty) {
      media.main();
    }
  }, skip: !Platform.isAndroid && !Platform.isIOS);
}
