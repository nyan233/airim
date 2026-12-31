import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/core/image_repository.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/storage/avatar_store.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

const url = 'https://objects.example.test/avatar.jpg';
user.Profile profile(String link, {int stamp = 3, String file = 'v1'}) =>
    user.Profile(
      id: Int64(42),
      updatedAt: Int64(stamp),
      avatarFileId: link.isEmpty ? '' : file,
      avatarUrl: link,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late ImageRepository repo;
  late int now;
  final bytes = File('../web/src/demo/bai.jpg').readAsBytesSync();
  int hits = 0;
  Future<Uint8List> fetch(String _) async {
    hits++;
    return bytes;
  }

  ImageRepository open() => ImageRepository(
    AvatarStore(() async => dir),
    'https://im.example.test',
    clock: () => now,
  );
  setUp(() {
    dir = Directory.systemTemp.createTempSync('avatar-test-');
    now = DateTime.utc(2026).millisecondsSinceEpoch;
    hits = 0;
    repo = open();
  });
  tearDown(() async {
    await repo.close();
    dir.deleteSync(recursive: true);
  });
  Future<AvatarSource> source() => repo.resolve(userId: 42).then((s) => s!);

  test(
    'same user across screens and sizes shares one fetch, including after restart',
    () async {
      await repo.confirm(profile(url));
      final s = await source();
      expect((await repo.resolve(userId: 42, hint: ''))!.key, s.key);
      final copies = await Future.wait([
        for (var i = 0; i < 12; i++) repo.load(s, fetch),
      ]);
      expect(copies.every((v) => v != null), isTrue);
      expect(hits, 1);
      expect(repo.stats.downloads, 1);
      expect(repo.stats.bytesReceived, bytes.length);
      expect(repo.stats.coalesced, greaterThan(0));
      expect(await repo.usage(), (count: 1, bytes: bytes.length));
      await repo.close();
      repo = open();
      final local = await source();
      expect(local.url, isNull);
      expect(await repo.load(local, fetch, cacheOnly: true), bytes);
      expect(repo.stats.diskHits, 1);
      expect(repo.stats.downloads, 0);
      expect(hits, 1);
    },
  );

  test(
    'only display renews 15 days, even an in-memory version expires',
    () async {
      await repo.confirm(profile(url));
      final s = await source();
      await repo.load(s, fetch);
      now += const Duration(days: 14).inMilliseconds;
      repo.displayed(s);
      await repo.prune();
      await repo.close();
      repo = open();
      now += const Duration(days: 14).inMilliseconds;
      final last = await source();
      expect(await repo.load(last, fetch, cacheOnly: true), bytes);
      now += const Duration(days: 1).inMilliseconds;
      await repo.confirm(profile(url));
      final next = await source();
      expect(repo.current(last), isFalse);
      expect(await repo.load(next, fetch, cacheOnly: true), isNull);
      expect(await repo.load(next, fetch), bytes);
      expect(hits, 2);
    },
  );

  test(
    'roster hints never override a profile, old cards stay snapshots',
    () async {
      await repo.confirm(profile(url));
      final old = await source();
      await repo.load(old, fetch);
      await repo.confirm(profile('$url-v2', file: 'v2', stamp: 4));
      await repo.confirm(profile(url));
      expect((await repo.resolve(userId: 42, hint: url))!.url, '$url-v2');
      expect(repo.takeRechecks(), {42});
      expect((await repo.resolve(hint: url))!.key, old.key);
      await repo.confirm(profile('', stamp: 5));
      await repo.close();
      repo = open();
      expect(await repo.resolve(userId: 42, hint: url), isNull);
      expect(await repo.load((await repo.resolve(hint: url))!, fetch), bytes);
      expect(hits, 1);
    },
  );

  test(
    'a new foreground view restores a binding after a manual clear',
    () async {
      await repo.confirm(profile(url));
      final old = await source();
      await repo.load(old, fetch);
      await repo.clear();
      expect(await repo.resolve(userId: 42, cacheOnly: true), isNull);
      final next = (await repo.resolve(
        userId: 42,
        knownProfile: profile(url),
      ))!;
      await repo.load(next, fetch);
      expect(hits, 2);
      await repo.close();
      repo = open();
      expect(await repo.load(await source(), fetch, cacheOnly: true), bytes);
      expect(hits, 2);
    },
  );

  test(
    'a disk miss after proxy change uses the new route immediately',
    () async {
      await repo.confirm(profile(url));
      final old = await source();
      final started = Completer<void>(), done = Completer<Uint8List>();
      final late = repo.load(old, (_) {
        started.complete();
        return done.future;
      });
      await started.future;
      repo.changeProxy('proxy:1080');
      final next = await source();
      expect(identical(next.version, old.version), isFalse);
      expect(await repo.load(next, fetch), bytes);
      done.complete(bytes);
      await expectLater(late, throwsStateError);
      expect(hits, 1);
    },
  );

  for (final action in ['clear', 'proxy', 'close', 'change']) {
    test('late bytes cannot be published after $action', () async {
      await repo.confirm(profile(url));
      final s = await source();
      final started = Completer<void>(), gate = Completer<Uint8List>();
      final pending = repo.load(s, (_) {
        started.complete();
        return gate.future;
      });
      await started.future;
      switch (action) {
        case 'clear':
          await repo.clear();
        case 'proxy':
          repo.changeProxy('proxy:1080');
        case 'close':
          await repo.close();
        case 'change':
          await repo.confirm(profile(url, file: 'new'));
      }
      gate.complete(bytes);
      await expectLater(pending, throwsStateError);
      if (action == 'close') repo = open();
      expect((await repo.usage()).count, 0);
    });
  }

  test(
    'partial unknown images do not establish bindings or persist bytes',
    () async {
      final hint = await repo.resolve(
        userId: 42,
        hint: 'https://other.test/p.jpg',
      );
      expect(await repo.load(hint!, fetch), bytes);
      expect(await repo.resolve(userId: 42), isNull);
      expect(await repo.resolve(hint: '$url?signature=x'), isNull);
      expect((await repo.usage()).count, 0);
    },
  );
  test(
    'at most four concurrent downloads and a failed download can retry',
    () async {
      var busy = 0, peak = 0;
      final gate = Completer<void>();
      final started = Completer<void>();
      final all = Future.wait([
        for (var i = 0; i < 12; i++)
          () async {
            final s = (await repo.resolve(hint: '$url-$i'))!;
            await repo.load(s, (_) async {
              busy++;
              if (busy > peak) peak = busy;
              if (busy == 4 && !started.isCompleted) started.complete();
              await gate.future;
              busy--;
              return bytes;
            });
          }(),
      ]);
      await started.future;
      gate.complete();
      await all;
      expect(peak, 4);
      final s = (await repo.resolve(hint: url))!;
      await expectLater(
        repo.load(s, (_) async => throw const HttpException('offline')),
        throwsA(isA<HttpException>()),
      );
      expect(await repo.load(s, fetch), bytes);
    },
  );
}
