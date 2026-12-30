import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/storage/avatar_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory root;
  late AvatarStore store;
  final bytes = Uint8List.fromList([1, 2, 3]);
  final start = DateTime.utc(2026, 1, 1).millisecondsSinceEpoch;
  const ttl = 15 * Duration.millisecondsPerDay;
  setUp(() {
    root = Directory.systemTemp.createTempSync('airim-avatar-');
    store = AvatarStore(() async => root);
  });

  test(
    'an invalid checksum is discarded without deleting healthy entries',
    () async {
      await store.put('bad', bytes, start);
      await store.put('ok', bytes, start);
      await store.close();
      final db = sqlite3.open('${root.path}/avatars-v1.sqlite');
      db.execute(
        "UPDATE avatar_image SET content_sha256='broken' WHERE preview_key='bad'",
      );
      db.close();
      store = AvatarStore(() async => root);
      expect(await store.read('bad', start), isNull);
      expect((await store.read('ok', start))?.$1, bytes);
      expect((await store.usage(start)).count, 1);
    },
  );

  test('a corrupt cache database can be rebuilt separately', () async {
    await File(
      '${root.path}/avatars-v1.sqlite',
    ).writeAsString('not a database');
    await expectLater(store.usage(start), throwsA(isA<FileSystemException>()));
    await store.put('a', bytes, start);
    expect((await store.read('a', start))?.$1, bytes);
  });
  tearDown(() async {
    await store.close();
    root.deleteSync(recursive: true);
  });

  test(
    'bindings survive restart, a shared image expires exactly at day 15',
    () async {
      await store.bind(42, (key: 'a', file: 'f', updated: 3, confirmed: start));
      await store.bind(43, (key: 'a', file: 'f', updated: 3, confirmed: start));
      await store.put('a', bytes, start);
      await store.close();
      store = AvatarStore(() async => root);
      final bindings = await store.lookup([42, 43, 44]);
      expect(bindings.keys, unorderedEquals([42, 43]));
      expect(bindings[42]!.key, 'a');
      expect(await store.usage(start), (count: 1, bytes: 3));
      expect((await store.read('a', start + ttl - 1))?.$1, bytes);
      expect(await store.read('a', start + ttl), isNull);
      expect(await store.usage(start + ttl), (count: 0, bytes: 0));
    },
  );

  test(
    'late cleanup keeps renewed photos, clear removes images and bindings',
    () async {
      await store.bind(42, (key: 'a', file: 'f', updated: 3, confirmed: start));
      for (final k in ['a', 'b']) {
        await store.put(k, bytes, start);
      }
      await store.touch({'a': start + ttl - 1});
      await store.prune(start + ttl);
      expect((await store.read('a', start + ttl))?.$1, bytes);
      expect(await store.read('b', start), isNull);
      await store.clear();
      expect(await store.read('a', start), isNull);
      expect(await store.lookup([42]), isEmpty);
    },
  );
}
