// Offline upgrade rehearsal. Never open the original database for writing.
// Print counts only. The source must be closed and checkpointed.
import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/storage/device_database.dart';
import 'package:airim_desktop/storage/private_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

void check(bool ok, String cause) {
  if (!ok) throw StateError(cause);
}

void main(List<String> args) {
  final original = File(args.single);
  check(
    original.existsSync() && !File('${original.path}-wal').existsSync(),
    'Close and checkpoint the source first',
  );
  final root = Directory.systemTemp.createTempSync('airim-upgrade-');
  final base = '${root.path}/device.pb';
  try {
    original.copySync('$base.sqlite');
    final d = DeviceDatabase.open(base);
    late RuntimeState before;
    int opened = 0, keys = 0, expected = 0;
    try {
      final bytes = d.initialState();
      before = RuntimeState.fromBuffer(bytes);
      final store = d.openPaged(before.gatewayEndpoint);
      final after = store.bootstrap().header;
      check(
        before.deviceInstanceId == after.deviceInstanceId &&
            before.session == after.session &&
            before.ownerId == after.ownerId,
        'identity mismatch',
      );
      check(
        before.conversations.length == after.conversations.length,
        'missing chat',
      );
      for (final c in before.conversations) {
        final progress = after.conversations.singleWhere(
          (p) => p.groupId == c.groupId && p.peerId == c.peerId,
        );
        check(
          progress.cursor == c.cursor &&
              progress.confirmedCursor == c.confirmedCursor &&
              progress.ownRead == c.ownRead,
          'progress changed',
        );
        for (final e in c.messages) {
          if (e.msgId.toInt() <= 0 || e.msgId < c.firstVisibleMsgId) continue;
          expected++;
          final b =
              store.db.select(
                    'SELECT entry_pb FROM message_row m JOIN chat h ON m.chat_id=h.id WHERE h.owner=? AND h.peer=? AND h.room=? AND m.msg_id=?',
                    [
                      before.ownerId.toInt(),
                      c.peerId.toInt(),
                      c.groupId,
                      e.msgId.toInt(),
                    ],
                  ).single['entry_pb']
                  as Uint8List;
          final v = msg.Entry.fromBuffer(b);
          if (e.revokedAtMs.toInt() > 0) e.clearContent();
          if (e.kind == msg.Kind.KIND_ENCRYPTED && e.content.hasEncrypted()) {
            e.content.encrypted.envelopes.clear();
            final body = store.db.select(
              'SELECT sender,revoked,plaintext IS NOT NULL opened,media_key IS NOT NULL attachment FROM private_messages WHERE scope=? AND peer=? AND id=?',
              [privateScope(after), c.peerId.toInt(), v.msgId.toInt()],
            ).firstOrNull;
            if (body != null && body['opened'] == 1) {
              check(
                body['sender'] == v.senderId.toInt() &&
                    body['revoked'] == 0 &&
                    v.content.hasEncrypted(),
                'private body mismatch',
              );
              opened++;
              if (body['attachment'] == 1) keys++;
            }
          }
          check(v == e, 'entry changed');
        }
      }
      final size = store.db
          .select('SELECT count(*) n FROM message_row')
          .single['n'];
      check(expected == size, 'row count changed');
      final snapshot =
          store.db
                  .select('SELECT snapshot FROM legacy_device_state WHERE id=1')
                  .single['snapshot']
              as Uint8List;
      check(
        sha256.convert(bytes) == sha256.convert(snapshot),
        'legacy recovery copy changed',
      );
      check(
        store.db.select('PRAGMA quick_check').single.values.first == 'ok',
        'database check failed',
      );
      stdout.writeln(
        'Verified ${after.conversations.length} chats, $expected messages, $opened opened private rows, $keys protected attachment keys, cursors and recovery snapshot.',
      );
    } finally {
      d.close();
    }
    final db = sqlite3.open('$base.sqlite', mode: OpenMode.readOnly);
    try {
      check(db.userVersion == 2, 'failed to reopen');
    } finally {
      db.close();
    }
  } finally {
    root.deleteSync(recursive: true);
  }
}
