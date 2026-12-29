import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'user_settings_test.dart' show SettingsModel;
import 'widget_test.dart' show loadFonts, capture;

void main() {
  testWidgets(
    'Returning keeps only changed fields, discard reloads the profile',
    (tester) async {
      final model = SettingsModel();
      addTearDown(model.shutdown);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProfileEditor(model: model)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('profile-name')),
        '我的草稿',
      );
      expect(model.profileDraft!.hasSignature(), false);
      await tester.pumpWidget(const SizedBox());
      model.state.session.profile.signature = '另一台设备改了签名';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProfileEditor(model: model)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('我的草稿'), findsOneWidget);
      expect(find.text('另一台设备改了签名'), findsOneWidget);
      await tester.ensureVisible(find.text('放弃修改'));
      await tester.tap(find.text('放弃修改'));
      await tester.pumpAndSettle();
      expect(model.profileDraft, isNull);
      expect(find.text('原昵称'), findsOneWidget);
    },
  );
  testWidgets(
    'Phone profile stays editable above keyboard and retains failed edits',
    (tester) async {
      await tester.runAsync(loadFonts);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final model = SettingsModel();
      addTearDown(model.shutdown);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: airimTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => showUserSettings(context, model),
                    child: const Text('打开设置'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开设置'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileEditor), findsOneWidget);
      await capture(tester, 'mobile/profile');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('profile-name')),
        '手机端昵称',
      );
      await tester.ensureVisible(find.text('保存资料'));
      await tester.tap(find.text('保存资料'));
      await tester.pumpAndSettle();
      expect(find.textContaining('保存失败'), findsOneWidget);
      expect(find.text('手机端昵称'), findsOneWidget);
      model.fail = false;
      await tester.ensureVisible(find.text('保存资料'));
      await tester.tap(find.text('保存资料'));
      await tester.pumpAndSettle();
      expect(model.saved, '手机端昵称');
      expect(find.text('个人资料已保存'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('打开设置'), findsOneWidget);
    },
  );

  testWidgets('Small phone login scrolls with keyboard and validates input', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final model = SettingsModel();
    addTearDown(model.shutdown);
    await tester.pumpWidget(
      MaterialApp(
        theme: airimTheme(),
        home: LoginPage(model: model),
      ),
    );
    final submit = find.widgetWithText(FilledButton, '登录');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('请输入账号'), findsOneWidget);
    expect(find.text('请输入密码'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
