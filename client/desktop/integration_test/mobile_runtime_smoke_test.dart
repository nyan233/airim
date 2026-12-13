import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../tool/native_smoke.dart' as smoke;
import '../tool/media_smoke.dart' as media;
import '../tool/avatar_smoke.dart' as avatar;

// Opt-in: uses isolated accounts, preserves fixtures and never contacts existing users.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('AIRIM_MOBILE_LIVE_TESTS');
  const configured = String.fromEnvironment('AIRIM_TEST_GATEWAY');
  final gateway = configured.isNotEmpty
      ? configured
      : (Platform.isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080');
  final library = Platform.isIOS ? '' : 'libairim.so';
  testWidgets(
    'Mobile Go runtime talks to live services with isolated accounts',
    (_) async {
      await smoke.main([library, gateway]);
    },
    skip: !enabled || (!Platform.isAndroid && !Platform.isIOS),
    timeout: const Timeout(Duration(minutes: 3)),
  );
  const encodedFixtures = String.fromEnvironment('MEDIA_FIXTURES_DATA');
  testWidgets(
    'Mobile encrypted attachments and animated avatars use live services',
    (_) async {
      smoke.testInvitationCodes(5);
      final fixtures =
          jsonDecode(utf8.decode(gzip.decode(base64Decode(encodedFixtures))))
              as Map<String, dynamic>;
      final directory = await Directory.systemTemp.createTemp(
        'airim-mobile-media-fixtures-',
      );
      for (final entry in fixtures.entries) {
        await File(
          '${directory.path}/${entry.key}',
        ).writeAsBytes(base64Decode(entry.value as String));
      }
      await media.runMediaSmoke([
        library,
        directory.path,
        gateway,
      ], invitationOffset: 2);
      await avatar.runAvatarSmoke([
        library,
        '${directory.path}/sample.gif',
        gateway,
      ], invitationOffset: 4);
    },
    skip:
        !enabled ||
        encodedFixtures.isEmpty ||
        (!Platform.isAndroid && !Platform.isIOS),
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
