import 'dart:async';
import 'dart:io';

import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/image_repository.dart';
import 'package:airim_desktop/storage/avatar_store.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/ui/avatar_image.dart';
import 'package:airim_desktop/ui/notification_banner.dart';
import 'package:airim_desktop/ui/proxy_scope.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeCore, TestSecrets;

class _PendingBindings extends AvatarStore {
  _PendingBindings()
    : super(() async => throw StateError('Unexpected disk access'));
  final waiting = Completer<Map<int, AvatarBinding>>();

  @override
  Future<void> prune(int now) async {}

  @override
  Future<Map<int, AvatarBinding>> lookup(List<int> ids) => waiting.future;
}

void main() {
  testWidgets(
    'Skip transient initials on a fast lookup, keep them for slow and missing avatars',
    (t) async {
      final store = _PendingBindings();
      final repo = ImageRepository(store, 'https://im.example.test');
      addTearDown(repo.close);
      Widget picture(int id) => MaterialApp(
        home: Center(
          child: SizedBox.square(
            dimension: 44,
            child: AvatarPicture(
              repository: repo,
              userId: id,
              url: null,
              edge: 128,
              fallback: const Text('A'),
            ),
          ),
        ),
      );
      await t.pumpWidget(picture(42));
      expect(find.text('A'), findsNothing);
      await t.pump(const Duration(milliseconds: 250));
      expect(find.text('A'), findsOneWidget);
      await t.pumpWidget(picture(43));
      store.waiting.complete({});
      await t.pump();
      await t.pump();
      expect(find.text('A'), findsOneWidget);
      expect(repo.stats.downloads, 0);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Roster, contact and large photo resolve offline and follow the same user',
    (t) async {
      final dir = Directory.systemTemp.createTempSync('airim-avatar-ui-');
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.resetDevicePixelRatio);
      ChatModel open() =>
          ChatModel(
              FakeCore(),
              secretStore: TestSecrets(),
              mediaDirectory: () async => dir,
            )
            ..state = RuntimeState(
              gatewayEndpoint: 'https://im.example.test',
              session: user.AuthResponse(
                sessionToken: 'fixture',
                deviceId: 'fixture',
                profile: user.Profile(id: Int64(7)),
              ),
            );
      const url = 'https://objects.example.test/person.jpg';
      final uid = Int64(42);
      late ChatModel model;
      await t.runAsync(() async {
        model = open();
        final images = model.images!;
        await images.confirm(
          user.Profile(
            id: uid,
            avatarFileId: 'fixture',
            avatarUrl: url,
            updatedAt: Int64.ONE,
          ),
        );
        final ref = (await images.resolve(userId: 42))!;
        await images.load(
          ref,
          (_) => File('../web/src/demo/bai.jpg').readAsBytes(),
        );
        await model.shutdown();
        model.dispose();
        model = open();
      });
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await t.runAsync(model.shutdown);
        model.dispose();
        dir.deleteSync(recursive: true);
      });

      await t.runAsync(() async {
        await t.pumpWidget(
          ProxyScope(
            model: model,
            core: model.core,
            notifier: null,
            child: const MaterialApp(home: SizedBox.shrink()),
          ),
        );
        final context = t.element(find.byType(MaterialApp));
        expect(
          await cachedNotificationAvatar(context, '', userId: 42),
          isNotEmpty,
        );
        expect(await cachedNotificationAvatar(context, '', userId: 88), isNull);
        expect(await cachedNotificationAvatar(context, '$url-missing'), isNull);
        await t.pumpWidget(
          ProxyScope(
            model: model,
            core: model.core,
            notifier: null,
            child: MaterialApp(
              home: Scaffold(
                body: Row(
                  children: [
                    Avatar('contact', userId: uid, url: url, size: 36),
                    Avatar('member', userId: uid, size: 44),
                    Avatar('profile', userId: uid, size: 92),
                    const Avatar('card', url: url, size: 44),
                  ],
                ),
              ),
            ),
          ),
        );
        for (var i = 0; i < 150; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 8));
          await t.pump();
          if (t
                  .widgetList<RawImage>(find.byType(RawImage))
                  .where((i) => i.image != null)
                  .length ==
              4) {
            break;
          }
        }
      });
      final frames = t
          .widgetList<RawImage>(find.byType(RawImage))
          .map((w) => w.image!)
          .toList();
      expect(frames, hasLength(4));
      expect(frames[0].isCloneOf(frames[1]), isTrue);
      expect(frames[0].isCloneOf(frames[2]), isFalse);
      expect(frames[0].isCloneOf(frames[3]), isTrue);
      expect(model.images!.stats.displayed, 4);
      expect(model.images!.stats.firstFrameMicros, greaterThan(0));
      expect(model.images!.stats.downloads, 0);
      expect(model.images!.stats.decodes, lessThan(5));
      await t.runAsync(
        () => model.images!.confirm(user.Profile(id: uid, updatedAt: Int64(2))),
      );
      await t.pumpAndSettle();
      expect(t.widget<Image>(find.byType(Image)).image, isA<AvatarImage>());
      expect(
        find.byType(RawImage),
        findsOneWidget,
        reason: 'only the historical snapshot remains',
      );
      await t.runAsync(model.images!.clear);
      await t.pumpAndSettle();
      expect(find.byType(RawImage), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.windows,
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
