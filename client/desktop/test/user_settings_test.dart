import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/user_settings.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'widget_test.dart' show FakeCore, TestSecrets;

class SettingsModel extends ChatModel {
  SettingsModel() : super(FakeCore(), secretStore: TestSecrets()) {
    state.session = user.AuthResponse(
      profile: user.Profile(id: Int64(9), name: '原昵称'),
    );
    profiles['17'] = user.Profile(id: Int64(17), name: '已删除的好友');
  }
  bool fail = true;
  String? saved;
  final removed = <Int64>[];
  @override
  Future<void> refresh({bool directory = false}) async {}
  @override
  Future<user.MyProfileResponse> myProfile() async =>
      user.MyProfileResponse(account: 'demo', profile: state.session.profile);
  @override
  Future<void> updateProfile(
    String name,
    String gender,
    String signature,
    String mood,
  ) async {
    if (fail) throw StateError('保存失败');
    saved = name;
  }

  @override
  Future<List<Int64>> blockedUsers() async => [Int64(17)];
  @override
  Future<void> setBlocked(Int64 peer, bool blocked) async {
    removed.add(peer);
  }
}

void main() {
  testWidgets('Profile save failure retains edits and can retry', (
    tester,
  ) async {
    final model = SettingsModel();
    addTearDown(model.shutdown);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileEditor(model: model)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('profile-name')), '新昵称');
    await tester.ensureVisible(find.text('保存资料'));
    await tester.tap(find.text('保存资料'));
    await tester.pumpAndSettle();
    expect(find.textContaining('保存失败'), findsOneWidget);
    expect(find.text('新昵称'), findsOneWidget);
    model.fail = false;
    await tester.ensureVisible(find.text('保存资料'));
    await tester.tap(find.text('保存资料'));
    await tester.pumpAndSettle();
    expect(model.saved, '新昵称');
    expect(find.text('个人资料已保存'), findsOneWidget);
  });
  testWidgets('Blacklist includes removed contacts and supports unblock', (
    tester,
  ) async {
    final model = SettingsModel();
    addTearDown(model.shutdown);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BlacklistEditor(model: model)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已删除的好友'), findsOneWidget);
    await tester.tap(find.text('解除拉黑'));
    await tester.pumpAndSettle();
    expect(model.removed, [Int64(17)]);
    expect(find.text('黑名单为空'), findsOneWidget);
  });
}
