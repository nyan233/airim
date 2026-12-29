import 'dart:typed_data';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:airim_desktop/ui/user_settings.dart';
import 'package:file_selector/file_selector.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart';

import 'avatar_editor_test.dart' show avatarSource, savePhoto;
import 'widget_test.dart' show FakeCore, TestSecrets;

class AvatarCore extends FakeCore {
  UploadAvatarRequest? upload;
  bool failUpload = true;

  @override
  Future<List<int>> invoke(String route, GeneratedMessage input) async {
    if (route != 'runtime/UploadAvatar') return super.invoke(route, input);
    upload = UploadAvatarRequest.fromBuffer(input.writeToBuffer());
    if (failUpload) throw StateError('上传失败');
    final profile = snapshot.session.profile;
    profile.avatarUrl = 'https://example.com/new-avatar.png';
    return user.ProfileResponse(profile: profile).writeToBuffer();
  }
}

class SettingsModel extends ChatModel {
  SettingsModel() : super(FakeCore(), secretStore: TestSecrets()) {
    state.session = user.AuthResponse(
      profile: user.Profile(id: Int64(9), name: '原昵称'),
    );
    profiles['17'] = user.Profile(id: Int64(17), name: '已删除的好友');
  }
  bool fail = true;
  String? saved;
  Uint8List? uploadedAvatar;
  int avatarUploads = 0;

  @override
  Future<void> uploadAvatar(Uint8List png) async {
    avatarUploads++;
    if (fail) throw StateError('测试上传失败');
    uploadedAvatar = png;
    state.session.profile.avatarUrl = 'https://example.com/avatar.png';
  }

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
    String mood, {
    user.Profile? original,
  }) async {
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
  test(
    'Avatar upload updates the session and profile cache on success',
    () async {
      final core = AvatarCore();
      core.snapshot.session = user.AuthResponse(
        profile: user.Profile(
          id: Int64(9),
          name: '原昵称',
          avatarUrl: 'https://example.com/old.png',
        ),
      );
      final model = ChatModel(core, secretStore: TestSecrets());
      addTearDown(model.shutdown);
      await model.refresh();
      final png = Uint8List.fromList([1, 2, 3]);
      await expectLater(model.uploadAvatar(png), throwsStateError);
      expect(model.state.session.profile.avatarUrl, endsWith('/old.png'));

      core.failUpload = false;
      await model.uploadAvatar(png);
      expect(core.upload!.data, png);
      expect(
        model.state.session.profile.avatarUrl,
        endsWith('/new-avatar.png'),
      );
      expect(model.profiles['9']!.avatarUrl, endsWith('/new-avatar.png'));
      expect(model.state.session.profile.name, '原昵称');
    },
  );

  testWidgets('English profile fits a 320dp phone with the default test font', (
    tester,
  ) async {
    final model = SettingsModel();
    addTearDown(model.shutdown);
    var picked = false;
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ProfileEditor(
              model: model,
              pickAvatar: () async {
                picked = true;
                return null;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Avatar)), const Size.square(80));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(
      tester.getSize(find.text(en.accountLabel('demo'))).width,
      greaterThan(0),
    );
    await tester.tap(find.text(en.changeAvatar));
    await tester.pumpAndSettle();
    expect(picked, isTrue);
  });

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
  testWidgets('Cancelling the file picker leaves profile edits intact', (
    tester,
  ) async {
    final model = SettingsModel();
    addTearDown(model.shutdown);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileEditor(model: model, pickAvatar: () async => null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final name = find.byKey(const ValueKey('profile-name'));
    expect(tester.getSize(find.byType(Avatar)), const Size.square(80));
    await tester.enterText(name, '未保存的昵称');
    await tester.tap(find.text('更换头像'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.widget<TextField>(name).controller!.text, '未保存的昵称');
    expect(model.avatarUploads, 0);
  });

  testWidgets('Failed avatar uploads can retry without losing profile edits', (
    tester,
  ) async {
    final source = await tester.runAsync(avatarSource);
    final model = SettingsModel();
    addTearDown(model.shutdown);
    var picks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileEditor(
            model: model,
            pickAvatar: () async => picks++ == 0
                ? XFile.fromData(source!, name: 'photo.png')
                : null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final name = find.byKey(const ValueKey('profile-name'));
    await tester.enterText(name, '未保存的昵称');
    await tester.tap(find.text('更换头像'));
    final preview = find.byKey(const ValueKey('avatar-preview'));
    await tester.runAsync(() async {
      await tester.pump();
      for (var i = 0; i < 100 && preview.evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    final zoom = tester.widget<Slider>(find.byType(Slider)).value;
    expect(zoom, greaterThan(1));
    await tester.tap(find.text('换一张'));
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    await savePhoto(tester);
    expect(find.textContaining('头像保存失败'), findsOneWidget);
    expect(find.textContaining('测试上传失败'), findsNothing);
    expect(preview, findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).value, zoom);
    expect(model.avatarUploads, 1);
    model.fail = false;
    await savePhoto(tester);
    expect(preview, findsNothing);
    expect(model.avatarUploads, 2);
    expect(model.uploadedAvatar, isNotNull);
    expect(tester.widget<TextField>(name).controller!.text, '未保存的昵称');
    expect(
      tester.widget<Avatar>(find.byType(Avatar)).url,
      contains('/avatar.png'),
    );
    expect(find.text('头像已保存'), findsOneWidget);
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
