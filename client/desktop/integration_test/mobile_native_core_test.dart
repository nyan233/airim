import 'dart:io';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/main.dart' as app;
import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/proxy_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Packaged mobile ABI opens and serves an offline snapshot', (
    _,
  ) async {
    final library = Platform.isIOS ? '' : 'libairim.so';
    const gateway = 'http://127.0.0.1:8080';
    final core = await NativeCore.open(library, gateway, '');
    addTearDown(core.close);

    final snapshot = RuntimeState.fromBuffer(
      await core.invoke('runtime/Snapshot', Empty()),
    );
    expect(snapshot.gatewayEndpoint, gateway);
    expect(snapshot.deviceInstanceId, isNotEmpty);
    expect(snapshot.hasSession(), isFalse);
    expect(core.httpDNSImageOrigin, isEmpty);
  }, skip: !Platform.isAndroid && !Platform.isIOS);

  for (final (name, token, dohUrl) in [
    ('Tencent HTTPDNS', 'fixture-only', ''),
    ('DoH', '', 'https://resolver.example.org/dns-query'),
  ]) {
    testWidgets(
      '$name routes only AirIM public images through the native core',
      (tester) async {
        final core = await NativeCore.open(
          Platform.isIOS ? '' : 'libairim.so',
          'https://im.example.com',
          '',
          tencentHTTPDNSToken: token,
          dohUrl: dohUrl,
        );
        addTearDown(core.close);
        expect(core.httpDNSImageOrigin, 'https://objects.example.com');
        await tester.pumpWidget(
          ProxyScope(notifier: null, core: core, child: const SizedBox()),
        );
        final context = tester.element(find.byType(SizedBox));
        ImageProvider? image(String url) =>
            ProxyScope.publicImage(context, url, Uri.parse(url));
        expect(
          image('https://objects.example.com/avatar'),
          isA<ProxyAvatarImage>(),
        );
        expect(
          image('https://external.example.com/avatar'),
          isA<NetworkImage>(),
        );
        expect(ProxyScope.of(context), isNull);
      },
      skip: !Platform.isAndroid && !Platform.isIOS,
    );
  }

  testWidgets('Mobile bootstrap opens its state and reaches the application', (
    tester,
  ) async {
    await app.main();
    try {
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byType(LoginPage).evaluate().isNotEmpty ||
            find.byType(ChatShell).evaluate().isNotEmpty ||
            find.text('客户端启动失败').evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.text('客户端启动失败'), findsNothing);
      expect(
        find.byType(LoginPage).evaluate().isNotEmpty ||
            find.byType(ChatShell).evaluate().isNotEmpty,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
    }
  }, skip: !Platform.isAndroid && !Platform.isIOS);
}
