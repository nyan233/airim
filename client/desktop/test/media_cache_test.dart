import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/core/client_issue.dart';
import 'package:airim_desktop/core/media_cache.dart';
import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/ui/media_cache_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'media_transfers_test.dart' show MediaCore, fileId;

void main() {
  late Directory support;
  late RuntimeState state;
  late MediaTransfers media;
  late MediaCache cache;

  setUp(() {
    support = Directory.systemTemp.createTempSync('airim-cache-test-');
    state = RuntimeState(gatewayEndpoint: 'first');
    media = MediaTransfers(MediaCore(), () => state, () async => support);
    cache = media.cache;
  });
  tearDown(() => support.deleteSync(recursive: true));

  Future<File> save(CacheKind kind, String suffix, int bytes) async {
    final file = await cache.original(fileId, suffix, kind);
    await file.parent.create(recursive: true);
    return file.writeAsBytes(Uint8List(bytes));
  }

  test(
    'counts completed downloads, preserves legacy copies and leaves other files alone',
    () async {
      final audio = await save(CacheKind.audio, '.bin', 21);
      final image = await save(CacheKind.image, '.png', 42);
      final video = await save(CacheKind.video, '.mp4', 30);
      final file = await save(CacheKind.file, '.jpg', 12);
      final dir = file.parent;
      final old = await File.fromUri(
        dir.uri.resolve('$fileId.jpeg'),
      ).writeAsBytes([1, 2]);
      expect(
        (await cache.original(fileId, '.jpeg', CacheKind.image)).path,
        old.path,
      );
      final part = await File('${audio.path}.upload.part').create();
      final unknown = await File('${dir.path}/export.png').create();
      final stateFile = await File('${support.path}/device.pb.sqlite').create();

      const url = 'https://objects.example/preview.jpg';
      await cache.saveThumbnail(url, Uint8List(6), 0);
      expect(await cache.readThumbnail(url), hasLength(6));
      expect(await cache.usage(), {
        CacheKind.image: (count: 2, bytes: 44),
        CacheKind.thumbnail: (count: 1, bytes: 6),
        CacheKind.audio: (count: 1, bytes: 21),
        CacheKind.video: (count: 1, bytes: 30),
        CacheKind.file: (count: 1, bytes: 12),
        CacheKind.avatar: (count: 0, bytes: 0),
      });
      expect(await cache.clear({CacheKind.image, CacheKind.audio}), 0);
      expect(await image.exists(), false);
      expect(await old.exists(), false);
      expect(await audio.exists(), false);
      for (final keep in [part, unknown, video, file, stateFile]) {
        expect(await keep.exists(), true);
      }
      expect(await cache.readThumbnail(url), hasLength(6));
      expect(await cache.clear(CacheKind.values.toSet()), 0);
      await cache.saveThumbnail(url, Uint8List(7), 0);
      expect(await cache.readThumbnail(url), isNull);
      expect((await cache.usage()).values.every((v) => v.count == 0), true);
      expect(await unknown.exists(), true);
      expect(await part.exists(), true);
      expect(await stateFile.exists(), true);
    },
  );

  test('avatar usage and clear are separate from chat previews', () async {
    final scoped = MediaCache(
      () async => support,
      'a' * 64,
      () => true,
      avatarGateway: 'https://im.example.test',
    );
    final repo = scoped.images!;
    addTearDown(repo.close);
    const url = 'https://objects.example.test/photo.jpg';
    final ref = (await repo.resolve(hint: url))!;
    final data = File('../web/src/demo/bai.jpg').readAsBytesSync();
    await repo.load(ref, (_) async => data);
    await scoped.saveThumbnail(url, data, 0);
    final report = await scoped.usage();
    expect(report[CacheKind.avatar], (count: 1, bytes: data.length));
    expect(scoped.avatarDiskBytes, greaterThan(data.length));
    expect(await scoped.clear({CacheKind.avatar}), 0);
    expect((await scoped.usage())[CacheKind.avatar]!.count, 0);
    expect(await scoped.readThumbnail(url), data);
    expect(repo.current(ref), isFalse);
  });

  test('stale account confirmation cannot clear either device', () async {
    final file = await save(CacheKind.file, '.pdf', 3);
    state.gatewayEndpoint = 'second';
    final other = media.cache;
    expect((await other.usage())[CacheKind.file]!.count, 0);
    await expectLater(
      cache.clear({CacheKind.file}),
      throwsA(ClientIssue.accountSwitched),
    );
    await other.clear(CacheKind.values.toSet());
    expect(await file.exists(), true);
    await expectLater(
      other.original('../outside', '.bin', CacheKind.file),
      throwsA(ClientIssue.invalidMetadata),
    );
  });

  testWidgets(
    'narrow cache dialog confirms a selection and refreshes its size',
    (t) async {
      t.view.physicalSize = const Size(320, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final image = await t.runAsync(() => save(CacheKind.image, '.jpg', 17));
      final file = await t.runAsync(() => save(CacheKind.file, '.pdf', 25));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showMediaCache(context, cache),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      Future<void> waitFor(String label) async {
        for (var i = 0; i < 100 && find.text(label).evaluate().isEmpty; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await t.pump(const Duration(milliseconds: 20));
        }
        expect(find.text(label), findsOneWidget);
        await t.pumpAndSettle();
      }

      await t.tap(find.text('open'));
      await waitFor('42 B');
      await t.tap(find.text('图片原图'));
      await t.pumpAndSettle();
      await t.tap(find.text('清理 17 B'));
      await t.pumpAndSettle();
      expect(find.textContaining('可能无法重新下载'), findsOneWidget);
      await t.tap(find.text('取消'));
      await t.pumpAndSettle();
      expect(image!.existsSync(), true);
      await t.tap(find.text('清理 17 B'));
      await t.pumpAndSettle();
      await t.tap(find.text('清理 17 B'));
      await waitFor('已清理 17 B');
      expect(image.existsSync(), false);
      expect(file!.existsSync(), true);
      await t.ensureVisible(find.text('全选'));
      await t.pumpAndSettle();
      await t.tap(find.text('全选'));
      await t.pumpAndSettle();
      await t.tap(find.text('清理 25 B'));
      await t.pumpAndSettle();
      await t.tap(find.text('清理 25 B'));
      await waitFor('暂无媒体缓存');
      expect(file.existsSync(), false);
      expect(t.takeException(), isNull);
    },
  );
}
