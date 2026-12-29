import 'dart:io';

import 'package:airim_desktop/core/notification_platform.dart';
import 'package:airim_desktop/core/push_endpoint.dart';
import 'package:airim_desktop/core/system_notifications.dart';
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/notification_tray.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tray_manager/tray_manager.dart';

class _Host extends NotificationPlatform {
  _Host(super.support);

  bool iconPresent = true;

  @override
  Future<bool> hasTrayIcon() async => iconPresent;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory support;

  setUp(() async {
    support = await Directory.systemTemp.createTemp('airim-tray-');
  });
  tearDown(() => support.delete(recursive: true));

  Future<PushEndpoint> loadSettings() async {
    final endpoint = PushEndpoint(support, (_, _) {});
    addTearDown(endpoint.dispose);
    await endpoint.load();
    return endpoint;
  }

  test('closing to the tray is on by default, even without alerts', () async {
    final settings = await loadSettings();
    expect(settings.resident, isTrue);
    settings.update(pause: true);
    await settings.save();
    final saved = await File(
      '${support.path}/notifications.json',
    ).readAsString();
    expect(saved, isNot(contains('closeToTray')));
    final restored = await loadSettings();
    expect(restored.paused, isTrue);
    expect(restored.resident, isTrue);
  });

  test(
    'upgrade replaces the old automatic default but remembers opt-outs',
    () async {
      await File(
        '${support.path}/notifications.json',
      ).writeAsString('{"resident":false,"paused":true,"prompted":true}');
      final settings = await loadSettings();
      expect(settings.resident, isTrue);
      expect(settings.paused, isTrue);
      expect(settings.prompted, isTrue);
      settings.setResident(false);
      await settings.save();
      final restored = await loadSettings();
      expect(restored.resident, isFalse);
      restored.setResident(true);
      await restored.save();
      expect((await loadSettings()).resident, isTrue);
    },
  );

  test('tray offers restore and explicit quit even before login', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('tray_manager');
    late List items;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setContextMenu') {
        items = call.arguments['menu']['items'] as List;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final actions = <String>[];
    final host = _Host(support);
    final service = SystemNotifications(
      support,
      platform: host,
      strings: () => defaultStrings,
      restore: () async => actions.add('open'),
      avatar: (_) async => null,
      banner: (_, _) {},
    );
    addTearDown(service.dispose);
    final tray = NotificationTray(
      service,
      () async => actions.add('quit'),
      () async {},
    );
    addTearDown(tray.close);
    await service.endpoint.load();
    expect(await tray.canHideWindow(), isFalse);
    await tray.initialize();
    expect(service.trayReady, isTrue);
    host.iconPresent = false;
    expect(await tray.canHideWindow(), isFalse);
    host.iconPresent = true;
    expect(await tray.canHideWindow(), isTrue);
    expect(
      items.singleWhere((item) => item['key'] == 'stay')['checked'],
      isTrue,
    );
    for (final key in ['open', 'quit']) {
      final item = items.singleWhere((item) => item['key'] == key);
      expect(item['disabled'], isFalse);
      tray.onTrayMenuItemClick(MenuItem(key: key));
    }
    expect(actions, ['open', 'quit']);
  });

  testWidgets('no tray offers taskbar minimize, cancel and explicit quit', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));
    for (final minimize in [true, null, false]) {
      final choice = showTrayUnavailableDialog(context);
      await tester.pumpAndSettle();
      if (minimize == null) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else {
        await tester.tap(
          find.text(
            minimize
                ? defaultStrings.notifyMinimize
                : defaultStrings.notifyQuit,
          ),
        );
      }
      await tester.pumpAndSettle();
      expect(await choice, minimize);
    }
  });
}
