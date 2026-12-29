import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/media_cache.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/infra/gateway/api.pbenum.dart'
    as gateway;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/main.dart' show buildGateway;
import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/language.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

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
          CoreException(
            'gateway',
            gateway.ErrorCode.GATEWAY_UNAUTHENTICATED.value,
            _diagnostic,
            httpStatus: 401,
          ),
        ),
        strings.sessionExpired,
      );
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

  testWidgets('Login follows the system and re-translates in place', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final core = FakeCore()
      ..authError = CoreException(
        'user',
        user.ErrorCode.USER_UNAUTHENTICATED.value,
        _diagnostic,
      );
    await _mount(tester, core, const Size(760, 560));
    expect(find.text('Sign in to AirIM'), findsOneWidget);
    expect(find.textContaining('http'), findsNothing);
    expect(find.byIcon(Icons.dns_outlined), findsNothing);
    await _tap(tester, 'Sign in');
    expect(find.text('Enter your account.'), findsOneWidget);
    await _tap(tester, 'Language');
    await _tap(tester, '简体中文');
    expect(find.text('请输入账号'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'alice');
    await tester.enterText(find.byType(TextField).last, 'example');
    await _tap(tester, '登录');
    expect(find.text(_zh.badCredentials), findsOneWidget);
    expect(find.textContaining(_diagnostic), findsNothing);
    await _tap(tester, '语言');
    await _tap(tester, '跟随系统');
    expect(find.text(_en.badCredentials), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'alice',
    );
    expect(core.credentials, hasLength(1));
    await capture(tester, 'login-en');
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.windows}));

  testWidgets('Registration in English fits above a small phone keyboard', (
    tester,
  ) async {
    final core = FakeCore();
    await _mount(
      tester,
      core,
      const Size(320, 640),
      locale: const Locale('en'),
    );
    await _tap(tester, 'New to AirIM? Create an account');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await _tap(tester, 'Create account and sign in');
    expect(find.text('Enter your invitation code.'), findsOneWidget);
    expect(core.credentials, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English discovery, bot and profile actions fit a narrow phone', (
    tester,
  ) async {
    final core = FakeCore();
    core.snapshot.session = user.AuthResponse(
      sessionToken: 'fixture',
      profile: user.Profile(id: Int64(7), name: '林间'),
    );
    await _mount(
      tester,
      core,
      const Size(320, 640),
      locale: const Locale('en'),
    );
    addTearDown(tester.view.resetViewInsets);
    Future<void> open(String title) async {
      await tester.tap(find.byTooltip(_en.newContactOrGroup));
      await tester.pumpAndSettle();
      await _tap(tester, title);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    Future<void> close() async {
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(_en.close));
      await tester.pumpAndSettle();
    }

    await open(_en.addFriend);
    expect(find.text(_en.scanImage), findsOneWidget);
    await close();
    await open(_en.bots);
    expect(find.text(_en.invitationCode), findsOneWidget);
    await close();
    await _tap(tester, _en.me);
    await _tap(tester, '林间');
    await _tap(tester, _en.profileEdit);
    expect(find.text(_en.changeAvatar), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('profile-name')), 'Alex');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(_en.saveProfile));
    expect(tester.takeException(), isNull);
  });

  for (final mobile in [false, true]) {
    final platform = mobile ? TargetPlatform.android : TargetPlatform.windows;
    testWidgets('Open media cache from account settings on ${platform.name}', (
      t,
    ) async {
      final dir = Directory.systemTemp.createTempSync('airim-cache-settings-');
      addTearDown(() => dir.deleteSync(recursive: true));
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => dir.path,
      );
      final core = FakeCore()
        ..snapshot = RuntimeState(
          session: user.AuthResponse(
            sessionToken: 'fixture',
            profile: user.Profile(id: Int64(7), name: '林间'),
          ),
        );
      final l = mobile ? _zh : _en;
      final model = await _mount(
        t,
        core,
        mobile ? const Size(320, 640) : const Size(760, 560),
        locale: Locale(l.localeName),
      );
      await t.runAsync(() async {
        final file = await model.media.cache.original(
          'a_0123456789abcdef0123456789abcdef',
          '.png',
          CacheKind.image,
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(File('assets/airim.png').readAsBytesSync());
      });
      if (mobile) {
        await _tap(t, l.me);
        await _tap(t, l.settings);
      } else {
        await t.tap(find.byTooltip('Settings'));
        await t.pumpAndSettle();
      }
      final menu = find.text(l.mediaCache);
      await t.ensureVisible(menu);
      await t.pumpAndSettle();
      await t.tap(menu);
      for (
        var i = 0;
        i < 100 && find.text(l.cacheImages).evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await t.pump(const Duration(milliseconds: 20));
      }
      expect(find.text(l.cacheImages), findsOneWidget);
      await t.pumpAndSettle();
      await t.tap(find.text(l.cacheImages));
      await t.pumpAndSettle();
      await capture(t, 'cache-${platform.name}');
      await t.tap(find.byTooltip(mobile ? l.back : l.close));
      await t.pumpAndSettle();
      expect(find.text(l.cacheImages), findsNothing);
      expect(t.takeException(), isNull);
    }, variant: TargetPlatformVariant({platform}));
  }

  for (final size in [
    const Size(760, 560),
    const Size(1120, 760),
    const Size(320, 640),
    const Size(390, 844),
  ]) {
    testWidgets(
      'Live errors and drafts survive language changes at $size',
      (tester) async {
        final mobile = size.width < 700;
        final core = FakeCore();
        final peer = Int64(42);
        core.snapshot = RuntimeState(
          session: user.AuthResponse(
            sessionToken: 'fixture',
            profile: user.Profile(id: Int64(7), name: '林间'),
          ),
          conversations: [ConversationState(peerId: peer)],
        );
        final model = await _mount(
          tester,
          core,
          size,
          locale: const Locale('en'),
        );
        if (mobile) {
          await _tap(tester, 'User 42');
        }
        final input = find.byKey(const ValueKey('message-input'));
        await tester.enterText(input, '设计稿 v2');
        await tester.pumpAndSettle();
        core.controller.add(
          RuntimeEvent(
            kind: EventKind.ERROR,
            detail: _diagnostic,
            error: ServiceError(
              source: 'message',
              code: msg.ErrorCode.MESSAGE_FORBIDDEN.value,
              message: _diagnostic,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(_en.sendDenied), findsOneWidget);
        expect(find.textContaining(_diagnostic), findsNothing);
        if (mobile) {
          await tester.tap(find.byTooltip('Back to chats'));
          await tester.pumpAndSettle();
          await _tap(tester, 'Me');
          await _tap(tester, 'Settings');
        } else {
          await tester.tap(find.byTooltip('Settings'));
          await tester.pumpAndSettle();
        }
        await _tap(tester, 'Language');
        await _tap(tester, '简体中文');
        await tester.tap(find.byTooltip(mobile ? _zh.back : _zh.close));
        await tester.pumpAndSettle();
        expect(find.text(_zh.sendDenied), findsOneWidget);
        if (mobile) {
          await _tap(tester, '聊天', last: true);
          await _tap(tester, '用户 42');
        }
        expect(tester.widget<TextField>(input).controller!.text, '设计稿 v2');
        expect(model.error, isA<CoreException>());
        core.controller.add(
          RuntimeEvent(kind: EventKind.ERROR, detail: _diagnostic),
        );
        await tester.pumpAndSettle();
        expect(find.text(_zh.requestFailed), findsOneWidget);
        expect(find.textContaining(_diagnostic), findsNothing);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        size.width < 700 ? TargetPlatform.android : TargetPlatform.windows,
      }),
    );
  }
}

Future<void> _tap(WidgetTester tester, String text, {bool last = false}) async {
  final finder = last ? find.text(text).last : find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<ChatModel> _mount(
  WidgetTester tester,
  FakeCore core,
  Size size, {
  Locale? locale,
}) async {
  await tester.runAsync(loadFonts);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final model = ChatModel(core, secretStore: TestSecrets())
    ..state = core.snapshot;
  if (model.loggedIn) model.selected = 'p:42';
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('capture'),
      child: StatefulBuilder(
        builder: (_, update) => AirimApp(
          model: model,
          locale: locale,
          switchAccount: () async {},
          onLocaleChanged: (next) => update(() => locale = next),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return model;
}
