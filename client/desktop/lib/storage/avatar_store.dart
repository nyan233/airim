import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

typedef AvatarBinding = ({String key, String file, int updated, int confirmed});
typedef AvatarUsage = ({int count, int bytes});

/// One worker per open account. Never share a queue with device state acks.
class AvatarStore {
  AvatarStore(this._directory);
  final Future<Directory> Function() _directory;
  static const lifetime = Duration(days: 15);
  static const maxBytes = 1 << 20;
  static const _name = 'avatars-v1.sqlite';

  Future<int> diskBytes() async {
    final dir = await _directory();
    final path = p.join(dir.path, _name);
    var bytes = 0;
    for (final suffix in ['', '-journal', '-wal', '-shm']) {
      final file = File(path + suffix);
      if (await FileSystemEntity.type(file.path, followLinks: false) ==
          FileSystemEntityType.file) {
        bytes += (await file.stat()).size;
      }
    }
    return bytes;
  }

  Future<SendPort>? _port;
  bool _closed = false;

  Future<SendPort> _open() async {
    final folder = await _directory();
    await folder.create(recursive: true);
    final path = p.join(folder.path, _name);
    for (final suffix in ['', '-journal', '-wal', '-shm']) {
      final type = await FileSystemEntity.type(
        path + suffix,
        followLinks: false,
      );
      if (type != FileSystemEntityType.notFound &&
          type != FileSystemEntityType.file) {
        throw const FileSystemException('Invalid avatar cache path');
      }
    }
    final ready = ReceivePort();
    try {
      await Isolate.spawn(_serve, (ready.sendPort, path));
      return await ready.first as SendPort;
    } finally {
      ready.close();
    }
  }

  Future<T> _ask<T>(String op, [Object? arg]) async {
    if (_closed) throw StateError('Avatar cache closed');
    final port = await (_port ??= _open());
    final result = ReceivePort();
    try {
      port.send((result.sendPort, op, arg));
      final response = await result.first;
      if (response is String) throw FileSystemException(response);
      return response as T;
    } finally {
      result.close();
    }
  }

  Future<Map<int, AvatarBinding>> lookup(List<int> ids) => _ask('lookup', ids);
  Future<void> bind(int id, AvatarBinding binding) =>
      _ask('bind', (id, binding));
  Future<(Uint8List, int)?> read(String key, int now) =>
      _ask('read', (key, now));
  Future<void> put(String key, Uint8List bytes, int now) =>
      _ask('put', (key, bytes, now));
  Future<void> remove(String key) => _ask('remove', key);
  Future<void> touch(Map<String, int> times) => _ask('touch', times);
  Future<AvatarUsage> usage(int now) => _ask('usage', now);
  Future<void> clear() => _ask('clear');

  Future<void> prune(int now) async {
    while (!_closed && await _ask<bool>('prune', now)) {
      // Yield the worker between batches so visible avatars take priority.
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> close() async {
    if (_closed) return;
    final port = _port;
    _closed = true;
    if (port == null) return;
    final done = ReceivePort();
    try {
      (await port).send((done.sendPort, 'close', null));
      await done.first;
    } on Exception {
      // A failed open created no worker.
    } finally {
      done.close();
    }
  }
}

Database _openDatabase(String path) {
  final db = sqlite3.open(path);
  try {
    db.execute('''
      PRAGMA busy_timeout=1000;
      PRAGMA cache_size=-256;
      PRAGMA auto_vacuum=INCREMENTAL;
      CREATE TABLE IF NOT EXISTS avatar_binding(
        user_id INTEGER PRIMARY KEY, preview_key TEXT NOT NULL,
        avatar_file_id TEXT NOT NULL, profile_updated_at INTEGER NOT NULL,
        confirmed_at INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS avatar_image(
        preview_key TEXT PRIMARY KEY, encoded_bytes BLOB NOT NULL,
        byte_length INTEGER NOT NULL, content_sha256 TEXT NOT NULL,
        last_used_at INTEGER NOT NULL);
      CREATE INDEX IF NOT EXISTS avatar_expiry ON avatar_image(last_used_at);
    ''');
    return db;
  } catch (_) {
    db.close();
    rethrow;
  }
}

void _serve((SendPort, String) args) {
  final (ready, path) = args;
  Database? db;
  final commands = ReceivePort();
  commands.listen((dynamic message) {
    final (SendPort reply, String op, Object? arg) = message;
    try {
      if (op == 'close') {
        commands.close();
        db?.close();
        reply.send(null);
        return;
      }
      reply.send(_execute(db ??= _openDatabase(path), op, arg));
    } on SqliteException catch (e) {
      // Only a corrupt, disposable avatar database can be rebuilt.
      if (e.resultCode == 11 || e.resultCode == 26) {
        db?.close();
        db = null;
        try {
          File(path).deleteSync();
        } on FileSystemException {
          // A later read can retry.
        }
      }
      reply.send('Avatar cache unavailable');
    } catch (_) {
      reply.send('Avatar cache unavailable');
    }
  });
  ready.send(commands.sendPort);
}

Object? _execute(Database db, String op, Object? arg) {
  final ttl = AvatarStore.lifetime.inMilliseconds;
  switch (op) {
    case 'lookup':
      final ids = arg as List<int>;
      final result = <int, AvatarBinding>{};
      for (var i = 0; i < ids.length; i += 200) {
        final batch = ids.skip(i).take(200).toList();
        final slots = List.filled(batch.length, '?').join(',');
        for (final r in db.select(
          'SELECT * FROM avatar_binding WHERE user_id IN ($slots)',
          batch,
        )) {
          result[r['user_id'] as int] = (
            key: r['preview_key'] as String,
            file: r['avatar_file_id'] as String,
            updated: r['profile_updated_at'] as int,
            confirmed: r['confirmed_at'] as int,
          );
        }
      }
      return result;
    case 'bind':
      final (id, b) = arg as (int, AvatarBinding);
      db.execute(
        '''INSERT INTO avatar_binding VALUES(?,?,?,?,?)
        ON CONFLICT(user_id) DO UPDATE SET
        preview_key=excluded.preview_key, avatar_file_id=excluded.avatar_file_id,
        profile_updated_at=excluded.profile_updated_at, confirmed_at=excluded.confirmed_at
        WHERE excluded.profile_updated_at>=profile_updated_at''',
        [id, b.key, b.file, b.updated, b.confirmed],
      );
    case 'read':
      final (key, now) = arg as (String, int);
      final row = db
          .select(
            '''SELECT * FROM avatar_image WHERE preview_key=?
        AND last_used_at>? AND length(encoded_bytes) BETWEEN 1 AND ?''',
            [key, now - ttl, AvatarStore.maxBytes],
          )
          .firstOrNull;
      if (row == null) return null;
      final data = row['encoded_bytes'] as Uint8List;
      if (data.length == row['byte_length'] &&
          sha256.convert(data).toString() == row['content_sha256']) {
        return (data, row['last_used_at'] as int);
      }
      db.execute('DELETE FROM avatar_image WHERE preview_key=?', [key]);
    case 'put':
      final (key, data, now) = arg as (String, Uint8List, int);
      if (data.isNotEmpty && data.length <= AvatarStore.maxBytes) {
        db.execute('INSERT OR REPLACE INTO avatar_image VALUES(?,?,?,?,?)', [
          key,
          data,
          data.length,
          sha256.convert(data).toString(),
          now,
        ]);
      }
    case 'touch':
      db.execute('BEGIN');
      try {
        for (final e in (arg as Map<String, int>).entries) {
          db.execute(
            'UPDATE avatar_image SET last_used_at=? WHERE preview_key=? AND last_used_at<? AND last_used_at>?',
            [e.value, e.key, e.value, e.value - ttl],
          );
        }
        db.execute('COMMIT');
      } catch (_) {
        db.execute('ROLLBACK');
        rethrow;
      }
    case 'usage':
      final r = db.select(
        'SELECT COUNT(*) AS n, COALESCE(SUM(byte_length),0) AS bytes FROM avatar_image WHERE last_used_at>?',
        [(arg as int) - ttl],
      ).single;
      return (count: r['n'] as int, bytes: r['bytes'] as int);
    case 'remove':
      db.execute('DELETE FROM avatar_image WHERE preview_key=?', [arg]);
    case 'prune':
      db.execute(
        '''DELETE FROM avatar_image WHERE rowid IN (
        SELECT rowid FROM avatar_image WHERE last_used_at<=? LIMIT 64)''',
        [(arg as int) - ttl],
      );
      final more = db.updatedRows == 64;
      db.execute('PRAGMA incremental_vacuum(128)');
      return more;
    case 'clear':
      db.execute('BEGIN');
      try {
        db.execute(
          'DELETE FROM avatar_image; DELETE FROM avatar_binding; COMMIT;',
        );
      } catch (_) {
        db.execute('ROLLBACK');
        rethrow;
      }
      db.execute('VACUUM');
    default:
      throw StateError(op);
  }
  return null;
}
