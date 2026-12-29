import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/platform_state.dart';
import 'package:airim_desktop/core/social.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/contact_camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/widget_test.dart' show TestSecrets;
import '../tool/social_smoke.dart' show verifySocial;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const camera = MethodChannel('airim/contact_camera');
  testWidgets(
    'optional camera preview on a dedicated test device',
    (tester) async {
      try {
        await camera
            .invokeMethod<void>('start')
            .timeout(const Duration(seconds: 35));
        Uint8List? frame;
        for (var i = 0; i < 50 && frame == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          frame = await camera
              .invokeMethod<Uint8List>('frame')
              .timeout(const Duration(seconds: 8));
        }
        expect(frame?.take(2), [0xff, 0xd8]);
      } finally {
        await camera.invokeMethod<void>('stop');
      }
    },
    skip:
        !const bool.fromEnvironment('AIRIM_TEST_CAMERA') ||
        !(Platform.isAndroid || Platform.isWindows),
  );

  testWidgets('native discovery, profile and bot preview', (tester) async {
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await verifySocial(
      nativeLibraryPath(),
      exerciseUI: (core) async {
        final model = ChatModel(core, secretStore: TestSecrets())
          ..state = RuntimeState.fromBuffer(
            await core.invoke('runtime/Snapshot', Empty()),
          );
        try {
          await tester.pumpWidget(
            AirimApp(model: model, locale: const Locale('zh')),
          );
          await tester.pumpAndSettle();
          await tap(find.byTooltip('添加朋友或创建群聊'));
          await tap(find.text('添加朋友'));
          if (Platform.isAndroid || Platform.isWindows) {
            // Check the platform channel without turning on a real device camera.
            await camera.invokeMethod<void>('stop');
            final png = (await SocialSession(model).qr(false)).image;
            if (Platform.isAndroid &&
                const bool.fromEnvironment('AIRIM_TEST_QR_EXPORT')) {
              // Opt in on a dedicated device and confirm the destination in DocumentsUI.
              expect(
                await saveContactQR(
                  SocialSession(model),
                  Uint8List.fromList(png),
                ),
                isTrue,
              );
              await tester.pumpAndSettle();
            }
            final messenger = TestDefaultBinaryMessengerBinding
                .instance
                .defaultBinaryMessenger;
            final calls = <String>[];
            messenger.setMockMethodCallHandler(camera, (call) async {
              calls.add(call.method);
              if (call.method == 'frame') return Uint8List.fromList(png);
              if (call.method == 'chooseDestination') return true;
              if (call.method == 'save') expect(call.arguments, png);
              return null;
            });
            try {
              if (Platform.isAndroid) {
                await tap(find.text('我的二维码'));
                expect(find.text('分享图片'), findsOneWidget);
                await tap(find.text('保存图片'));
                expect(calls, ['chooseDestination', 'save']);
                calls.clear();
                await tap(find.byTooltip('返回'));
              }
              await tap(find.text('扫一扫'));
              expect(calls, ['start', 'frame', 'stop']);
              expect(find.text('发送好友申请'), findsOneWidget);
              await tap(
                find
                    .byTooltip(
                      Platform.isAndroid || Platform.isIOS ? '返回' : '关闭',
                    )
                    .last,
              );
            } finally {
              messenger.setMockMethodCallHandler(camera, null);
            }
          }
          await tester.enterText(find.byType(TextField).last, '苏木');
          await tap(find.text('搜索'));
          await tap(find.text('周末去看海'));
          expect(find.text('发送好友申请'), findsOneWidget);
          await tap(
            find
                .byTooltip(Platform.isAndroid || Platform.isIOS ? '返回' : '关闭')
                .last,
          );
          await tap(find.byTooltip('关闭'));
          if (Platform.isAndroid) {
            await tap(find.byTooltip('添加朋友或创建群聊'));
            await tap(find.text('机器人'));
          } else {
            await tap(find.byTooltip('机器人'));
          }
          await tap(find.text('翻译助手'));
          expect(find.text('确认添加'), findsOneWidget);
          expect(find.text('读取全部普通消息'), findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          model.dispose();
        }
      },
    );
  }, skip: !Platform.isMacOS && !Platform.isWindows && !Platform.isAndroid);
}
