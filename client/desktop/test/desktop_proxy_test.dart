import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/desktop_proxy.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/app.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'widget_test.dart' show FakeCore, TestSecrets, capture, loadFonts;

class _Core extends FakeCore {
  final applied = <String>[];
  final probes = <String>[];
  bool reject = false;
  bool failProbe = false;
  Completer<void>? pending;
  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (input is RuntimeProxy) {
      switch (route) {
        case 'runtime/TestProxy':
          probes.add(input.address);
          if (pending != null) await pending!.future;
          if (failProbe) throw StateError('private diagnostic');
        case 'runtime/SetProxy':
          if (reject) throw StateError('private diagnostic');
          applied.add(input.address);
        default:
          throw StateError(route);
      }
      return [];
    }
    return super.invoke(route, input);
  }
}

class _Store extends DesktopProxy {
  final WidgetTester tester;
  Future<void>? writing;
  _Store(super.directory, this.tester);

  @override
  Future<void> save(ProxySettings next, ClientCore? core) =>
      writing = _save(next, core);

  Future<void> _save(ProxySettings next, ClientCore? core) async {
    Object? failure;
    await tester.runAsync(() async {
      try {
        await super.save(next, core);
      } catch (error) {
        failure = error;
      }
    });
    if (failure != null) throw failure!;
  }
}

void main() {
  late Directory support;
  late _Core core;
  late _Store store;
  setUp(() {
    support = Directory.systemTemp.createTempSync('airim-proxy-');
    core = _Core();
  });
  tearDown(() => support.deleteSync(recursive: true));

  test('SOCKS5 takes only valid hosts and ports, including IPv6', () {
    expect(ProxySettings.manual(' [::1] ', ' 1080 ').address, '[::1]:1080');
    expect(
      ProxySettings.manual('Proxy.Example', '65535').address,
      'proxy.example:65535',
    );
    for (final host in [
      '',
      'example:80',
      'http://proxy',
      'socks5://proxy',
      '@host',
      'foo/bar',
      '127.0.0.999',
      '0.0.0.0',
      '::',
      'no space',
      'host..org',
    ]) {
      expect(ProxySettings.parseHost(host), isNull, reason: host);
    }
    for (final port in ['0', '65536', '-1', '+2', '', '0x10', '1.2']) {
      expect(ProxySettings.parsePort(port), isNull, reason: port);
    }
  });

  test(
    'Save, reject and disable preserve the correct preference on restart',
    () async {
      final proxy = DesktopProxy(support);
      await proxy.load();
      expect(proxy.value.address, isEmpty);
      await proxy.save(ProxySettings.manual('example.org', '8001'), core);
      core.reject = true;
      await expectLater(
        proxy.save(ProxySettings.manual('other.test', '8080'), core),
        throwsStateError,
      );
      final restored = DesktopProxy(support);
      await restored.load();
      expect(restored.value.address, 'example.org:8001');
      expect(proxy.value.address, restored.value.address);
      core.reject = false;
      await restored.save(restored.value.disabled(), core);
      await proxy.load();
      expect(proxy.value.enabled, isFalse);
      expect(proxy.value.host, 'example.org');
      expect(core.applied, ['example.org:8001', '']);
      expect(support.listSync(), hasLength(1));
    },
  );

  test(
    'An unreadable preference can be repaired without opening a connection',
    () async {
      final file = File('${support.path}/proxy.json');
      await file.writeAsString(
        '{"enabled":true,"host":"bad/path","port":1080}',
      );
      final proxy = DesktopProxy(support);
      await expectLater(proxy.load(), throwsA(ClientIssue.proxyReadFailed));
      await proxy.save(const ProxySettings.off(), null);
      await proxy.load();
      expect(proxy.value.enabled, isFalse);
    },
  );

  test('A failed preference replacement restores the previous route', () async {
    final proxy = DesktopProxy(support);
    // A directory cannot be replaced by a settings file.
    await Directory('${support.path}/proxy.json').create();
    await expectLater(
      proxy.save(ProxySettings.manual('localhost', '1080'), core),
      throwsA(isA<FileSystemException>()),
    );
    expect(core.applied, ['localhost:1080', '']);
    expect(proxy.value.enabled, isFalse);
    expect(support.listSync(), hasLength(1));
  });

  Future<_Store> mount(
    WidgetTester tester,
    Size size, {
    bool signedIn = false,
    String language = 'zh',
  }) async {
    await tester.runAsync(loadFonts);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final proxy = store = _Store(support, tester);
    if (signedIn) {
      core.snapshot = RuntimeState(
        session: user.AuthResponse(
          sessionToken: 'fixture',
          profile: user.Profile(id: Int64(7), name: '小林'),
        ),
        conversations: [ConversationState(peerId: Int64(42))],
      );
    }
    final model = ChatModel(core, secretStore: TestSecrets())
      ..state = core.snapshot;
    if (signedIn) model.selected = 'p:42';
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(model.shutdown);
      model.dispose();
      proxy.dispose();
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: AirimApp(
          model: model,
          locale: Locale(language),
          onLocaleChanged: (_) {},
          switchAccount: () async {},
          proxy: proxy,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return proxy;
  }

  Future<void> tap(WidgetTester tester, Finder find) async {
    await tester.ensureVisible(find);
    await tester.tap(find);
    await store.writing?.catchError((Object _) {});
    store.writing = null;
    await tester.pumpAndSettle();
  }

  final host = find.byKey(const ValueKey('proxy-host'));
  final port = find.byKey(const ValueKey('proxy-port'));
  final toggle = find.byType(Switch);
  testWidgets(
    'Login validates, tests without applying and reports save errors',
    (tester) async {
      final proxy = await mount(tester, const Size(760, 560));
      await tester.enterText(find.byType(TextField).first, 'alice');
      await tap(tester, find.text('代理'));
      await tap(tester, toggle);
      await tester.enterText(host, 'socks5://invalid');
      await tester.enterText(port, '66666');
      await tap(tester, find.text('保存'));
      expect(find.text(defaultStrings.proxyInvalidHost), findsOneWidget);
      expect(find.text(defaultStrings.proxyInvalidPort), findsOneWidget);
      expect(core.applied, isEmpty);
      await tester.enterText(host, '127.0.0.1');
      await tester.enterText(port, '1080');
      core.failProbe = true;
      await tap(tester, find.text('测试连接'));
      expect(find.text(defaultStrings.proxyFailed), findsOneWidget);
      expect(find.textContaining('private diagnostic'), findsNothing);
      core.failProbe = false;
      await tap(tester, find.text('测试连接'));
      expect(find.text(defaultStrings.proxyPassed), findsOneWidget);
      expect(core.probes, ['127.0.0.1:1080', '127.0.0.1:1080']);
      expect(core.applied, isEmpty);
      await capture(tester, 'proxy-login');
      await tester.enterText(port, '1081');
      await tester.pumpAndSettle();
      expect(find.text(defaultStrings.proxyPassed), findsNothing);
      core.reject = true;
      await tap(tester, find.text('保存'));
      expect(find.text(defaultStrings.proxySaveFailed), findsOneWidget);
      expect(proxy.value.enabled, isFalse);
      expect(find.text('1081'), findsOneWidget);
      core.reject = false;
      await tap(tester, find.text('保存'));
      expect(core.applied, ['127.0.0.1:1081']);
      expect(find.text('alice'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.windows}),
  );

  testWidgets(
    'Settings change the live route without clearing the conversation draft',
    (tester) async {
      await mount(
        tester,
        const Size(1120, 760),
        signedIn: true,
        language: 'en',
      );
      final input = find.byKey(const ValueKey('message-input'));
      await tester.enterText(input, 'draft');
      Future<void> open() async {
        await tap(tester, find.byTooltip('Settings'));
        await tap(tester, find.widgetWithText(ListTile, 'Proxy server'));
      }

      await open();
      await tap(tester, toggle);
      await tester.enterText(host, 'proxy.example');
      await tap(tester, find.text('Save'));
      expect(core.applied, ['proxy.example:1080']);
      await open();
      expect(find.text('proxy.example'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await capture(tester, 'proxy-settings-en');
      await tap(tester, toggle);
      await tap(tester, find.text('Save'));
      expect(core.applied, ['proxy.example:1080', '']);
      expect(tester.widget<TextField>(input).controller!.text, 'draft');
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }),
  );

  testWidgets(
    'A dismissed test cannot apply settings or report a late result',
    (tester) async {
      await mount(tester, const Size(760, 560), language: 'en');
      await tap(tester, find.text('Proxy'));
      await tap(tester, toggle);
      core.pending = Completer<void>();
      await tester.tap(find.text('Test connection'));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNull,
      );
      await tap(tester, find.text('Cancel'));
      core.pending!.complete();
      await tester.pumpAndSettle();
      expect(core.applied, isEmpty);
      expect(find.text('Proxy server'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.windows}),
  );

  testWidgets(
    'Mobile login has no proxy option even with a desktop preference',
    (tester) async {
      await mount(tester, const Size(320, 640));
      expect(find.text('代理'), findsNothing);
      expect(find.byIcon(Icons.lan_outlined), findsNothing);
      expect(find.text('语言'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
  testWidgets(
    'Mobile account settings do not expose the desktop proxy',
    (tester) async {
      await mount(tester, const Size(390, 844), signedIn: true);
      await tap(tester, find.text('我'));
      await tap(tester, find.text('设置'));
      expect(find.text('语言'), findsOneWidget);
      expect(find.text('代理服务器'), findsNothing);
      expect(find.text('代理'), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
