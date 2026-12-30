import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'avatar lookup follows account, gateway and device; logout forgets the cache',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'airim-avatar-session-',
      );
      final model = ChatModel(
        FakeCore(),
        secretStore: TestSecrets(),
        mediaDirectory: () async => dir,
      );
      addTearDown(() async {
        await model.shutdown();
        model.dispose();
        await dir.delete(recursive: true);
      });
      void select({
        int owner = 1,
        String device = 'phone',
        String gateway = 'https://im.example.test',
      }) {
        model.state = RuntimeState(
          gatewayEndpoint: gateway,
          session: user.AuthResponse(
            sessionToken: 'test',
            deviceId: device,
            profile: user.Profile(id: Int64(owner)),
          ),
        );
      }

      select();
      final repo = model.images!;
      final profile = user.Profile(
        id: Int64(42),
        updatedAt: Int64(1),
        avatarFileId: 'file',
        avatarUrl: 'https://objects.example.test/a',
      );
      await repo.confirm(profile);
      final ref = (await repo.resolve(userId: 42))!;
      await repo.load(
        ref,
        (_) => File('../web/src/demo/bai.jpg').readAsBytes(),
      );
      select(owner: 2);
      expect(await model.images!.resolve(userId: 42), isNull);
      expect(repo.current(ref), false);
      select(device: 'pc');
      expect(await model.images!.resolve(userId: 42), isNull);
      select(gateway: 'https://another.test');
      expect(await model.images!.resolve(userId: 42), isNull);
      select();
      final reopened = model.images!;
      final offline = (await reopened.resolve(userId: 42))!;
      expect(
        await reopened.load(
          offline,
          (_) => throw StateError('network'),
          cacheOnly: true,
        ),
        isNotEmpty,
      );
      await model.logout();
      select();
      expect(await model.images!.resolve(userId: 42), isNull);
      expect((await model.images!.usage()).count, 0);
    },
  );
}
