import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/main.dart' show buildGateway;
import 'package:airim_desktop/ui/language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Every locale supplies the same resource keys', () {
    Set<String> keys(String code) {
      final json =
          jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync()) as Map;
      return json.keys.cast<String>().where((k) => !k.startsWith('@')).toSet();
    }

    for (final locale in AppLocalizations.supportedLocales) {
      expect(keys(locale.languageCode), keys('en'));
    }
  });

  test('Language persists independently of obsolete server settings', () async {
    final dir = await Directory.systemTemp.createTemp('airim-locale-');
    addTearDown(() => dir.delete(recursive: true));
    final preference = LanguagePreference(dir);
    await File(
      '${dir.path}/settings.json',
    ).writeAsString('{"gateway":"https://obsolete.invalid"}');
    const configured = String.fromEnvironment('AIRIM_GATEWAY');
    expect(
      buildGateway,
      configured.isNotEmpty ? configured : 'http://localhost:8080',
    );
    expect(await preference.load(), isNull);
    await preference.save(const Locale('en'));
    expect(await LanguagePreference(dir).load(), const Locale('en'));
    await preference.save(null);
    expect(await preference.load(), isNull);
    await preference.file.writeAsString('unknown');
    expect(await preference.load(), isNull);
    expect(buildGateway, isNot(contains('obsolete.invalid')));
  });
}
