part of 'device_database.dart';

// The legacy snapshot is a single BLOB. Scan length-delimited fields twice:
// first the headers, then a bounded group of bodies per transaction. Unknown
// metadata fields pass through the generated decoders unchanged.
typedef _WireField = ({int tag, int start, int body, int end});

class _LegacyInput {
  _LegacyInput(this.length, this.read);
  final int length;
  final Uint8List Function(int, int) read;
  static const chunk = 256 * 1024;
  int _offset = -1;
  Uint8List _data = Uint8List(0);
  Uint8List bytes(int start, int end) {
    if (start < 0 || end < start || end > length) {
      throw const FormatException('Invalid snapshot range');
    }
    if (end - start > chunk) return read(start, end - start);
    if (_offset < 0 || start < _offset || end > _offset + _data.length) {
      _offset = start;
      _data = read(start, min(length - start, chunk));
    }
    return Uint8List.sublistView(_data, start - _offset, end - _offset);
  }

  Iterable<_WireField> fields(int from, int end) sync* {
    var pos = from;
    int number() {
      var value = 0;
      for (var shift = 0; shift < 70; shift += 7) {
        if (pos >= end) throw const FormatException('Truncated snapshot');
        final byte = bytes(pos, pos + 1)[0];
        pos++;
        value |= (byte & 127) << shift;
        if (byte < 128) return value;
      }
      throw const FormatException('Invalid varint');
    }

    while (pos < end) {
      final start = pos;
      final key = number();
      var body = pos;
      switch (key & 7) {
        case 0:
          number();
        case 1:
          pos += 8;
        case 2:
          final size = number();
          body = pos;
          if (size < 0 || size > end - pos) {
            throw const FormatException('Invalid snapshot field');
          }
          pos += size;
        case 5:
          pos += 4;
        default:
          throw const FormatException('Unsupported snapshot wire type');
      }
      if (key < 8 || pos > end) {
        throw const FormatException('Malformed snapshot');
      }
      yield (tag: key, start: start, body: body, end: pos);
    }
  }

  String fingerprint() {
    final digests = BytesBuilder();
    for (var i = 0; i < length; i += chunk) {
      digests.add(sha256.convert(read(i, min(chunk, length - i))).bytes);
    }
    return sha256.convert(digests.toBytes()).toString();
  }
}

void _migrate(MessageStore store) {
  final db = store.db;
  final path = store.device._legacyPath;
  final size =
      db
              .select(
                'SELECT length(snapshot) AS n FROM device_state WHERE id=1',
              )
              .firstOrNull?['n']
          as int?;
  RandomAccessFile? file;
  try {
    if (size == null && path.isNotEmpty && File(path).existsSync()) {
      file = File(path).openSync();
    }
    final source = _LegacyInput(size ?? file?.lengthSync() ?? 0, (
      offset,
      count,
    ) {
      if (size != null) {
        return db.select(
              'SELECT substr(snapshot,?,?) AS data FROM device_state WHERE id=1',
              [offset + 1, count],
            ).single['data']
            as Uint8List;
      }
      file!.setPositionSync(offset);
      final bytes = file.readSync(count);
      if (bytes.length != count) {
        throw const FormatException('Legacy file changed');
      }
      return bytes;
    });
    final fingerprint = source.fingerprint();
    final header = RuntimeState();
    for (final f in source.fields(0, source.length)) {
      if (f.tag != 26 && f.tag != 34) {
        header.mergeFromBuffer(source.bytes(f.start, f.end));
      }
    }
    if (source.length == 0) header.gatewayEndpoint = store.gateway;
    if (header.ownerId == Int64.ZERO &&
        header.session.profile.id > Int64.ZERO) {
      header.ownerId = header.session.profile.id;
    }
    if (header.gatewayEndpoint != store.gateway ||
        header.hasSession() && header.ownerId != header.session.profile.id) {
      throw StateError('Legacy account or gateway mismatch');
    }
    if (header.hasTimeline()) header.timeline.clearFeed();
    store._meta = header;
    store.revision = 0;
    db.execute(
      'CREATE TABLE IF NOT EXISTS import_progress(id INTEGER PRIMARY KEY, source TEXT NOT NULL, offset INTEGER NOT NULL)',
    );
    var resume = db
        .select('SELECT * FROM import_progress WHERE id=1')
        .firstOrNull;
    if (resume == null || resume['source'] != fingerprint) {
      store._transaction(() {
        for (final t in [
          'chat',
          'message_row',
          'message_block',
          'coverage',
          'send_queue',
          'revoked_message',
          'local_change',
        ]) {
          db.execute('DELETE FROM $t');
        }
        db.execute('INSERT OR REPLACE INTO import_progress VALUES(1,?,0)', [
          fingerprint,
        ]);
      });
      resume = null;
    }
    final through = resume?['offset'] as int? ?? 0;
    final failed = store.device._keys(header);
    for (final field in source.fields(0, source.length)) {
      if (field.tag == 34) {
        final pending = PendingSend.fromBuffer(
          source.bytes(field.body, field.end),
        );
        if (!failed.contains((
          pending.peerId.toInt(),
          pending.groupId,
          pending.clientMsgId,
        ))) {
          store._queue(pending);
        }
      }
      if (field.tag != 26 || field.end <= through) continue;
      final chat = ConversationState();
      for (final f in source.fields(field.body, field.end)) {
        if (f.tag != 42 && f.tag != 66 && f.tag != 82 && f.tag != 80) {
          chat.mergeFromBuffer(source.bytes(f.start, f.end));
        }
      }
      if (header.ownerId <= Int64.ZERO ||
          chat.confirmedCursor > chat.cursor ||
          chat.cursor < Int64.ZERO) {
        throw StateError('Invalid legacy chat progress');
      }
      final id = store._ensure(chat);
      var count = 0;
      var last = 0;
      var sorted = true;
      final batch = <_WireField>[];
      void save(int offset, {bool done = false}) {
        store._transaction(() {
          final insert = sorted
              ? db.prepare(
                  'INSERT INTO message_row VALUES(?,?,?,?,?,?,?,?,?,?,?)',
                )
              : null;
          try {
            for (final f in batch) {
              final bytes = source.bytes(f.body, f.end);
              if (f.tag == 42) {
                final e = msg.Entry.fromBuffer(bytes);
                if (e.msgId < chat.firstVisibleMsgId || e.msgId <= Int64.ZERO) {
                  continue;
                }
                store._put(
                  id,
                  chat,
                  e,
                  received: true,
                  importing: true,
                  insert: insert,
                );
              } else {
                final b = msg.Block.fromBuffer(bytes);
                if (b.msgId >= chat.firstVisibleMsgId) store._block(id, b);
              }
            }
          } finally {
            insert?.close();
          }
          if (done) {
            final info = db.select(
              'SELECT count(*) AS n,max(msg_id) AS last FROM message_row WHERE chat_id=?',
              [id],
            ).single;
            if (sorted &&
                ((info['n'] as int) != count || (info['last'] ?? 0) != last)) {
              throw StateError('Incomplete chat import');
            }
            // A legacy sync cursor proves delivery, not that the file still
            // contains every earlier body. Only join consecutive stored IDs.
            db.execute(
              '''INSERT INTO coverage(chat_id,delivery,lo,hi)
              SELECT ?,0,min(msg_id),max(msg_id) FROM (
                SELECT msg_id,msg_id-row_number() OVER(ORDER BY msg_id) AS span
                FROM message_row WHERE chat_id=?
              ) GROUP BY span''',
              [id, id],
            );
            db.execute(
              '''INSERT INTO coverage(chat_id,delivery,lo,hi)
              SELECT chat_id,1,max(lo,?+1),hi FROM coverage
              WHERE chat_id=? AND delivery=0 AND hi>?''',
              [chat.cursor.toInt(), id, chat.cursor.toInt()],
            );
            // An incomplete stream is safe to resume only through its
            // contiguous prefix. Never let a later "end" hide a missing block.
            db.execute(
              '''DELETE FROM message_block AS b WHERE chat_id=? AND
              (NOT EXISTS(SELECT 1 FROM message_row m WHERE m.chat_id=b.chat_id
                AND m.msg_id=b.msg_id AND m.kind=? AND m.revoked_at_ms=0)
              OR (msg_id,block_id) IN (
                SELECT msg_id,block_id FROM (
                  SELECT msg_id,block_id,row_number() OVER(PARTITION BY msg_id ORDER BY block_id)-1 AS expected,
                    min(CASE WHEN ended=1 THEN block_id END) OVER(PARTITION BY msg_id) AS terminal
                  FROM message_block WHERE chat_id=?
                ) WHERE block_id<>expected OR block_id>terminal
              ))''',
              [id, msg.Kind.KIND_MULTI_BLOCK.value, id],
            );
            for (final r in db.select(
              '''SELECT m.msg_id FROM message_row m
              WHERE m.chat_id=? AND m.kind=? AND m.revoked_at_ms=0 AND NOT EXISTS(
                SELECT 1 FROM message_block b WHERE b.chat_id=m.chat_id AND b.msg_id=m.msg_id AND b.ended=1)''',
              [id, msg.Kind.KIND_MULTI_BLOCK.value],
            )) {
              chat.pendingStreamIds.add(Int64(r['msg_id'] as int));
            }
            store._finish(id, chat, importing: true);
          }
          db.execute('UPDATE import_progress SET offset=? WHERE id=1', [
            offset,
          ]);
        });
        batch.clear();
      }

      for (final f in source.fields(field.body, field.end)) {
        if (f.tag != 42 && f.tag != 66) continue;
        if (f.tag == 42) {
          final mid = msg.Entry.fromBuffer(
            source.bytes(f.body, f.end),
          ).msgId.toInt();
          if (mid >= max(1, chat.firstVisibleMsgId.toInt())) {
            sorted = sorted && mid > last;
            count++;
            last = mid;
          }
        }
        if (f.end > through) batch.add(f);
        if (batch.length == 512 && f.end < field.end) save(f.end);
      }
      save(field.end, done: true);
    }
    store._transaction(() {
      final currentSize = db
          .select('SELECT length(snapshot) AS n FROM device_state WHERE id=1')
          .firstOrNull?['n'];
      if (size != currentSize ||
          file != null && file.lengthSync() != source.length ||
          source.fingerprint() != fingerprint) {
        throw StateError('Legacy state changed during migration');
      }
      db.execute(
        '''DELETE FROM send_queue AS q WHERE EXISTS (
        SELECT 1 FROM chat c JOIN message_row m ON m.chat_id=c.id
        WHERE c.owner=q.owner AND c.peer=q.peer AND c.room=q.room AND
          m.sender_id=q.owner AND m.client_msg_id=q.client_id AND m.client_msg_id<>'')''',
      );
      db.execute(
        '''DELETE FROM failed_messages AS f WHERE f.gateway=? AND EXISTS (
        SELECT 1 FROM chat c JOIN message_row m ON m.chat_id=c.id
        WHERE c.owner=f.owner_id AND c.peer=f.peer_id AND c.room=f.group_id AND
          m.sender_id=f.owner_id AND m.client_msg_id=f.client_msg_id AND m.client_msg_id<>'')''',
        [store.gateway],
      );
      db.execute('INSERT INTO local_device(id,header,rev) VALUES(1,?,0)', [
        header.writeToBuffer(),
      ]);
      // Legacy readers issue SELECT snapshot FROM device_state. Leave a
      // version gate instead of letting them resurrect an obsolete snapshot.
      db.execute('''DROP TABLE import_progress;
        DELETE FROM local_change;
        UPDATE chat SET version=0;
        ALTER TABLE device_state RENAME TO legacy_device_state;
        CREATE TABLE device_state(id INTEGER PRIMARY KEY, storage_format INTEGER NOT NULL);
        INSERT INTO device_state VALUES(1,2);
        PRAGMA user_version=2;''');
    });
  } finally {
    file?.closeSync();
  }
}
