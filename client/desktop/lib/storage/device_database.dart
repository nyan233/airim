import 'dart:ffi';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:ffi/ffi.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:sqlite3/sqlite3.dart';
import '../core/failed_messages.dart';
import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/client/storage.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import 'private_storage.dart';

part 'message_store.dart';
part 'message_migration.dart';

/// The Flutter host owns this schema and the legacy device.pb import.
class DeviceDatabase {
  final Database _db;
  final String _legacyPath;

  factory DeviceDatabase.open(String path) {
    if (path.isEmpty) return DeviceDatabase._(sqlite3.openInMemory(), '');
    final file = File('$path.sqlite');
    file.createSync(recursive: true);
    // Restrict access before writing any credential-bearing pages.
    if (!Platform.isWindows) {
      final chmod = DynamicLibrary.process()
          .lookupFunction<
            Int32 Function(Pointer<Utf8>, Uint32),
            int Function(Pointer<Utf8>, int)
          >('chmod');
      final name = file.path.toNativeUtf8();
      try {
        if (chmod(name, 0x180) != 0) {
          // 0600
          throw FileSystemException('Cannot protect local state', file.path);
        }
      } finally {
        calloc.free(name);
      }
    }
    return DeviceDatabase._(sqlite3.open(file.path), path);
  }

  DeviceDatabase._(this._db, this._legacyPath) {
    try {
      _db.execute('PRAGMA busy_timeout=4000');
      createPrivateTables(_db);
      _db.execute('''CREATE TABLE IF NOT EXISTS device_state(
          id INTEGER PRIMARY KEY CHECK (id=1), snapshot BLOB NOT NULL)''');
      _db.execute('''CREATE TABLE IF NOT EXISTS failed_messages (
        gateway TEXT NOT NULL, owner_id INTEGER NOT NULL,
        peer_id INTEGER NOT NULL, group_id TEXT NOT NULL, client_msg_id TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL, kind INTEGER NOT NULL, content BLOB NOT NULL,
        error_source TEXT NOT NULL, error_code INTEGER NOT NULL, error_message TEXT NOT NULL,
        blocked_by_me INTEGER NOT NULL,
        PRIMARY KEY (gateway,owner_id,peer_id,group_id,client_msg_id))''');
    } catch (_) {
      _db.close();
      rethrow;
    }
  }

  RandomAccessFile? _writer;
  void close() {
    try {
      _db.close();
    } finally {
      _writer?.closeSync();
    }
  }

  bool get paged => _db.userVersion == 2;

  MessageStore openPaged(String gateway) {
    if (_writer != null) throw StateError('Device database is already open');
    if (_legacyPath.isNotEmpty) {
      final file = File(
        '$_legacyPath.sqlite.writer',
      ).openSync(mode: FileMode.append);
      try {
        file.lockSync(FileLock.exclusive);
        _writer = file;
      } catch (_) {
        file.closeSync();
        throw StateError('Device database is already in use');
      }
    }
    try {
      _db.execute(
        'PRAGMA journal_mode=WAL; PRAGMA synchronous=FULL; PRAGMA cache_size=-1024',
      );
      return MessageStore._(this, gateway);
    } catch (_) {
      _writer?.closeSync();
      _writer = null;
      rethrow;
    }
  }

  T query<T>(PrivateQuery<T> request) => request.run(_db);

  Uint8List initialState() {
    if (paged) throw StateError('Device requires paged storage');
    final row = _db
        .select('SELECT snapshot FROM device_state WHERE id=1')
        .firstOrNull;
    if (row != null) {
      final bytes = row['snapshot'] as Uint8List;
      final state = RuntimeState.fromBuffer(bytes);
      // Upgrade old snapshots before handing them back to the runtime.
      // A logged-out snapshot is migrated on its next authenticated save.
      if (state.session.deviceId.isNotEmpty &&
          state.conversations.any(
            (c) =>
                c.messages.any((e) => e.content.encrypted.envelopes.isNotEmpty),
          )) {
        save(StateChange(state: state));
        return state.writeToBuffer();
      }
      return bytes;
    }
    if (_legacyPath.isEmpty || !File(_legacyPath).existsSync()) {
      return Uint8List(0);
    }
    final bytes = File(_legacyPath).readAsBytesSync();
    if (bytes.isEmpty) return bytes;
    final state = RuntimeState.fromBuffer(bytes);
    // A crash in the old two-file layout could leave a stale pending request.
    final failed = _keys(state);
    state.pendingSends.removeWhere(
      (p) => failed.contains((p.peerId.toInt(), p.groupId, p.clientMsgId)),
    );
    if (state.hasTimeline()) state.timeline.clearFeed();
    save(StateChange(state: state));
    return state.writeToBuffer();
  }

  void save(StateChange change) {
    if (paged) throw StateError('Cannot overwrite paged storage');
    final state = change.state;
    _db.execute('BEGIN IMMEDIATE');
    try {
      if (change.event.kind == EventKind.SEND_FAILED) {
        _reject(state, change.event);
      }
      _reconcile(state);
      separateEnvelopes(_db, state);
      _db.execute(
        'INSERT OR REPLACE INTO device_state(id,snapshot) VALUES(1,?)',
        [state.writeToBuffer()],
      );
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  List<Object?> _scope(RuntimeState state) => [
    state.gatewayEndpoint,
    state.ownerId.toInt(),
  ];

  void _reject(RuntimeState state, RuntimeEvent event) {
    final p = event.send;
    final e = event.error;
    final key = [..._scope(state), p.peerId.toInt(), p.groupId, p.clientMsgId];
    final forbidden =
        e.source == 'message' &&
        e.code == msg.ErrorCode.MESSAGE_FORBIDDEN.value;
    final existing = _db.select(
      '''SELECT content,kind FROM failed_messages
        WHERE gateway=? AND owner_id=? AND peer_id=? AND group_id=? AND client_msg_id=?''',
      key,
    ).firstOrNull;
    if (existing == null && !forbidden) return;
    if (existing != null &&
        (p.kind.value != existing['kind'] ||
            msg.MessageContent.fromBuffer(existing['content'] as Uint8List) !=
                p.content)) {
      throw StateError('Cannot change the body of a failed message');
    }
    // -1 asks the host to check its block preference after this transaction.
    _db.execute(
      '''INSERT INTO failed_messages
      (gateway,owner_id,peer_id,group_id,client_msg_id,created_at_ms,kind,content,
       error_source,error_code,error_message,blocked_by_me)
      VALUES (?,?,?,?,?,?,?,?,?,?,?,?)
      ON CONFLICT(gateway,owner_id,peer_id,group_id,client_msg_id)
      DO UPDATE SET error_source=excluded.error_source,error_code=excluded.error_code,
        error_message=excluded.error_message,blocked_by_me=excluded.blocked_by_me''',
      [
        ...key,
        DateTime.now().millisecondsSinceEpoch,
        p.kind.value,
        p.content.writeToBuffer(),
        e.source,
        e.code,
        e.message,
        forbidden && p.peerId > Int64.ZERO ? -1 : 0,
      ],
    );
  }

  Set<(int, String, String)> _keys(RuntimeState state) => {
    for (final row in _db.select(
      '''SELECT peer_id,group_id,client_msg_id FROM failed_messages
      WHERE gateway=? AND owner_id=?''',
      _scope(state),
    ))
      (
        row['peer_id'] as int,
        row['group_id'] as String,
        row['client_msg_id'] as String,
      ),
  };

  void _reconcile(RuntimeState state) {
    final failed = _keys(state);
    if (failed.isEmpty) return;
    for (final chat in state.conversations) {
      for (final e in chat.messages) {
        if (e.senderId != state.ownerId || e.msgId <= Int64.ZERO) continue;
        final key = (chat.peerId.toInt(), chat.groupId, e.clientMsgId);
        if (!failed.remove(key)) continue;
        _db.execute(
          '''DELETE FROM failed_messages WHERE gateway=? AND owner_id=?
          AND peer_id=? AND group_id=? AND client_msg_id=?''',
          [..._scope(state), key.$1, key.$2, key.$3],
        );
        if (failed.isEmpty) return;
      }
    }
  }

  List<Map<String, Object?>> failures(String gateway, int owner) => [
    for (final row in _db.select(
      '''SELECT peer_id,group_id,client_msg_id,created_at_ms,kind,content,
      error_source,error_code,error_message,blocked_by_me FROM failed_messages
      WHERE gateway=? AND owner_id=? ORDER BY created_at_ms,rowid''',
      [gateway, owner],
    ))
      Map<String, Object?>.of(row),
  ];

  void resolveBlocked(String gateway, int owner, int peer, bool blocked) {
    _db.execute(
      '''UPDATE failed_messages SET blocked_by_me=?
      WHERE gateway=? AND owner_id=? AND peer_id=? AND blocked_by_me=-1''',
      [blocked ? 1 : 0, gateway, owner, peer],
    );
  }

  static FailedSend decode(Map<String, Object?> row) => FailedSend(
    send: PendingSend(
      peerId: row['peer_id'] == 0 ? null : Int64(row['peer_id'] as int),
      groupId: row['group_id'] == '' ? null : row['group_id'] as String,
      clientMsgId: row['client_msg_id'] as String,
      kind: msg.Kind.valueOf(row['kind'] as int),
      content: msg.MessageContent.fromBuffer(row['content'] as Uint8List),
    ),
    createdAtMs: Int64(row['created_at_ms'] as int),
    error: ServiceError(
      source: row['error_source'] as String,
      code: row['error_code'] as int,
      message: row['error_message'] as String,
    ),
    blockedByMe: row['blocked_by_me'] == 1,
  );
}
