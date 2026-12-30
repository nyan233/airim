import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/notification_platform.dart';
import 'package:airim_desktop/core/system_notifications.dart';
import 'package:airim_desktop/generated/call/api.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/call_overlay.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

class _Platform extends NotificationPlatform {
  _Platform(this.isWindows) : super(Directory.systemTemp);
  @override
  final bool isWindows;
  @override
  bool get isAndroid => !isWindows;
}

void main() {
  for (final windows in [false, true]) {
    testWidgets(
      '${windows ? 'Windows card' : 'Android PiP'} tracks AirIM light and dark surfaces',
      (tester) async {
        const channel = MethodChannel('airim/notifications');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final messages = <MethodCall>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          messages.add(call);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final host = _Platform(windows)..inCallPicture.value = !windows;
        final service = SystemNotifications(
          Directory.systemTemp,
          strings: () => defaultStrings,
          restore: () async {},
          avatar: (_) async => null,
          banner: (_, _) {},
          platform: host,
        );
        final core = FakeCore();
        final model = ChatModel(
          core,
          secretStore: TestSecrets(),
          notifications: service,
        );
        model.profiles['2'] = user.Profile(name: '林夏');
        model.calls.current = Call(
          callId: 'local',
          callerId: Int64(2),
          calleeId: Int64.ONE,
          phase: Phase.CONNECTED,
          connectedAtMs: Int64(DateTime.now().millisecondsSinceEpoch - 42000),
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox());
          service.dispose();
          model.dispose();
          await core.close();
        });
        for (final dark in [false, true, false]) {
          final colors = AirColors(dark);
          await tester.pumpWidget(
            MaterialApp(
              theme: airimTheme(),
              darkTheme: airimTheme(brightness: Brightness.dark),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              themeAnimationDuration: Duration.zero,
              builder: (_, child) => CallOverlay(model: model, child: child!),
              home: const SizedBox(),
            ),
          );
          await tester.pump();
          if (windows) {
            expect(messages, isNotEmpty);
            expect(messages.last.method, 'callColors');
            final data = messages.last.arguments;
            expect(data['surface'], colors.surface.toARGB32());
            expect(data['ink'], colors.ink.toARGB32());
            expect(data['button'], colors.soft.toARGB32());
            expect(data['brand'], colors.brand.toARGB32());
          } else {
            final name = find.text('林夏');
            expect(name, findsOneWidget);
            expect(tester.widget<Text>(name).style?.color, colors.ink);
            expect(
              tester
                  .widget<Material>(
                    find
                        .ancestor(of: name, matching: find.byType(Material))
                        .first,
                  )
                  .color,
              colors.surface,
            );
          }
        }
        expect(messages.where((m) => m.method == 'showCall'), isEmpty);
      },
    );
  }
}
