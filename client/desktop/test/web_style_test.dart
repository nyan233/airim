import 'dart:io';

import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/appearance.dart';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

void main() {
  test(
    'Appearance follows system until explicitly changed and persists last selection',
    () async {
      final dir = await Directory.systemTemp.createTemp('airim-mode');
      addTearDown(() => dir.delete(recursive: true));
      final setting = AppearancePreference(dir);
      expect(await setting.load(), ThemeMode.system);
      await Future.wait([
        setting.save(ThemeMode.light),
        setting.save(ThemeMode.dark),
      ]);
      expect(await AppearancePreference(dir).load(), ThemeMode.dark);
      await setting.file.writeAsString('invalid');
      expect(await setting.load(), ThemeMode.system);
    },
  );
  testWidgets('Login keeps the credentials form across appearance changes', (
    tester,
  ) async {
    final model = ChatModel(FakeCore(), secretStore: TestSecrets());
    var mode = ThemeMode.light;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, update) => AirimApp(
          model: model,
          locale: const Locale('en'),
          themeMode: mode,
          onThemeChanged: (value) => update(() => mode = value),
        ),
      ),
    );
    final account = find.byType(TextField).first;
    await tester.enterText(account, 'sample');
    await tester.tap(find.byTooltip('Dark mode'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(account)).brightness, Brightness.dark);
    expect(tester.widget<TextField>(account).controller!.text, 'sample');
    expect(find.byTooltip('Light mode'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(model.shutdown);
    model.dispose();
  });
}
