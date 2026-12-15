import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/platform_state.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/ui/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/widget_test.dart' show TestSecrets;
import '../tool/social_smoke.dart' show verifySocial;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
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
            AirimApp(model: model, gateway: 'http://localhost'),
          );
          await tester.pumpAndSettle();
          await tap(find.byTooltip('添加朋友或创建群聊'));
          await tap(find.text('添加朋友'));
          await tester.enterText(find.byType(TextField).last, '苏木');
          await tap(find.text('搜索'));
          await tap(find.text('周末去看海'));
          expect(find.text('发送好友申请'), findsOneWidget);
          await tap(find.byTooltip('关闭').last);
          await tap(find.byTooltip('关闭'));
          await tap(find.byTooltip('机器人'));
          await tap(find.text('翻译助手'));
          expect(find.text('确认添加'), findsOneWidget);
          expect(find.text('读取全部普通消息'), findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          model.dispose();
        }
      },
    );
  }, skip: !Platform.isMacOS && !Platform.isWindows);
}
