import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/infra/gateway/api.pbenum.dart'
    as gateway;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/main.dart' show buildGateway;
import 'package:airim_desktop/ui/language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _diagnostic = 'private server diagnostic';
final _en = lookupAppLocalizations(const Locale('en'));
final _zh = lookupAppLocalizations(const Locale('zh'));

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

  test('Errors use the source, code and operation, never diagnostic text', () {
    final code = msg.ErrorCode.MESSAGE_FORBIDDEN.value;
    expect(code, user.ErrorCode.USER_NOT_FOUND.value);
    final auth = CoreException(
      'user',
      user.ErrorCode.USER_UNAUTHENTICATED.value,
      _diagnostic,
    );
    for (final strings in [_zh, _en]) {
      expect(
        strings.errorText(CoreException('message', code, _diagnostic)),
        strings.sendDenied,
      );
      expect(
        strings.errorText(CoreException('user', code, _diagnostic)),
        strings.userNotFound,
      );
      expect(
        strings.errorText(CoreException('unknown', code, _diagnostic)),
        strings.requestFailed,
      );
      expect(
        strings.errorText(auth, action: ErrorAction.login),
        strings.badCredentials,
      );
      expect(strings.errorText(auth), strings.sessionExpired);
      expect(
        strings.errorText(
          const CoreException('client', -1, 'invalid contact QR'),
        ),
        strings.networkError,
      );
      expect(
        strings.errorText(
          const CoreException('client', -1, _diagnostic),
          action: ErrorAction.scan,
        ),
        strings.invalidQr,
      );
      expect(
        strings.errorText(const CoreException('user', 19999, _diagnostic)),
        strings.requestFailed,
      );
      expect(strings.errorText(StateError(_diagnostic)), strings.requestFailed);
      expect(
        strings.errorText(const CoreException('user', -1, _diagnostic)),
        strings.serviceUnavailable,
      );
    }
    expect(_en.errorText(auth), isNot(_zh.errorText(auth)));
    expect(auth.message, _diagnostic);
  });

  test(
    'Rate limit uses only a positive retry delay and locale plural rules',
    () {
      String message(String delay) => _en.errorText(
        CoreException(
          'gateway',
          gateway.ErrorCode.GATEWAY_RATE_LIMITED.value,
          _diagnostic,
          retryAfter: delay,
        ),
      );
      expect(message('1'), 'Too many requests. Try again in 1 second.');
      expect(message('3'), 'Too many requests. Try again in 3 seconds.');
      for (final invalid in ['', '-1', '0', _diagnostic]) {
        expect(message(invalid), _en.tooFrequent);
      }
    },
  );
}
