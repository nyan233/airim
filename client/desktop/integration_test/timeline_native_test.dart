import 'dart:io';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/ui/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/widget_test.dart' show TestSecrets;
import '../tool/timeline_smoke.dart' show verifyTimeline;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('timeline through the packaged native client', (tester) async {
    final lib = Platform.isAndroid
        ? 'libairim.so'
        : '${File(Platform.resolvedExecutable).parent.path}/airim.dll';
    await verifyTimeline(
      lib,
      exerciseUI: (core) async {
        // Keep the local HTTP fixture independent from MQTT and background sync.
        await core.invoke('runtime/SetActive', RuntimeActive(active: false));
        final model = ChatModel(core, secretStore: TestSecrets())
          ..state = RuntimeState.fromBuffer(
            await core.invoke('runtime/Snapshot', Empty()),
          );
        try {
          await tester.pumpWidget(
            AirimApp(model: model, gateway: 'http://localhost'),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('朋友圈'));
          await tester.pumpAndSettle();
          expect(find.text('来自原生核心'), findsOneWidget);
          await tester.tap(find.byTooltip('发布动态'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('图文'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), '新动态测试');
          await tester.tap(find.text('发布'));
          await tester.pumpAndSettle();
          expect(find.text('新动态测试'), findsOneWidget);
        } finally {
          await tester.pumpWidget(const SizedBox());
          model.dispose();
        }
      },
    );
  }, skip: !Platform.isAndroid && !Platform.isWindows);
}
