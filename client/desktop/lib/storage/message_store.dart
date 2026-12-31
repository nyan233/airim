part of 'device_database.dart';

/// Owned by StateHost. No object here escapes to the UI isolate.
class MessageStore {
  final DeviceDatabase device;
  final String gateway;
  Database get db => device._db;
  late RuntimeState _meta;
  late int revision;
  final int epoch = Random.secure().nextInt(1 << 31) + 1;
  int get owner => _meta.ownerId.toInt();

  MessageStore._(this.device, this.gateway) {
    if (db.userVersion != 0 && !device.paged) {
      throw StateError('Unknown storage version');
    }
    _schema();
    if (!device.paged) _migrate(this);
    _maintainCounters();
    final row = db
        .select('SELECT header,rev FROM local_device WHERE id=1')
        .single;
    _meta = RuntimeState.fromBuffer(row['header'] as Uint8List);
    revision = row['rev'] as int;
    if (_meta.gatewayEndpoint != gateway) {
      throw StateError('Device gateway mismatch');
    }
  }

  void _schema() {
    db.execute('''
    CREATE TABLE IF NOT EXISTS local_device(
      id INTEGER PRIMARY KEY CHECK(id=1), header BLOB NOT NULL, rev INTEGER NOT NULL,
      epoch INTEGER, tx INTEGER, digest TEXT, reply BLOB);
    CREATE TABLE IF NOT EXISTS chat(
      id INTEGER PRIMARY KEY AUTOINCREMENT, owner INTEGER NOT NULL,
      peer INTEGER NOT NULL, room TEXT NOT NULL, joined INTEGER NOT NULL,
      floor INTEGER NOT NULL, progress BLOB NOT NULL,
      version INTEGER NOT NULL, latest INTEGER NOT NULL DEFAULT 0,
      activity INTEGER NOT NULL DEFAULT 0, unread INTEGER NOT NULL DEFAULT 0,
      mentions INTEGER NOT NULL DEFAULT 0, preview BLOB,
      UNIQUE(owner,peer,room), CHECK((peer>0 AND room='') OR (peer=0 AND room<>'')));
    CREATE INDEX IF NOT EXISTS chat_order ON chat(owner,activity DESC,id DESC);
    CREATE TABLE IF NOT EXISTS message_row(
      chat_id INTEGER NOT NULL, msg_id INTEGER NOT NULL CHECK(msg_id>0),
      sender_id INTEGER NOT NULL, client_msg_id TEXT NOT NULL, sent_at_ms INTEGER NOT NULL,
      kind INTEGER NOT NULL, revoked_at_ms INTEGER NOT NULL, received INTEGER NOT NULL,
      unread INTEGER NOT NULL, mention INTEGER NOT NULL, entry_pb BLOB NOT NULL,
      PRIMARY KEY(chat_id,msg_id)) WITHOUT ROWID;
    CREATE UNIQUE INDEX IF NOT EXISTS message_echo ON message_row(chat_id,sender_id,client_msg_id)
      WHERE client_msg_id<>'';
    CREATE INDEX IF NOT EXISTS unread_idx ON message_row(chat_id,msg_id) WHERE unread=1;
    CREATE INDEX IF NOT EXISTS mention_idx ON message_row(chat_id,msg_id) WHERE unread=1 AND mention=1;
    CREATE TABLE IF NOT EXISTS message_block(
      chat_id INTEGER NOT NULL, msg_id INTEGER NOT NULL, block_id INTEGER NOT NULL,
      ended INTEGER NOT NULL, data BLOB NOT NULL, PRIMARY KEY(chat_id,msg_id,block_id)) WITHOUT ROWID;
    CREATE TABLE IF NOT EXISTS revoked_message(
      chat_id INTEGER NOT NULL, msg_id INTEGER NOT NULL, revoked_at_ms INTEGER NOT NULL,
      PRIMARY KEY(chat_id,msg_id)) WITHOUT ROWID;
    CREATE TABLE IF NOT EXISTS coverage(
      chat_id INTEGER NOT NULL, delivery INTEGER NOT NULL,
      lo INTEGER NOT NULL, hi INTEGER NOT NULL, PRIMARY KEY(chat_id,delivery,lo)) WITHOUT ROWID;
    CREATE TABLE IF NOT EXISTS local_change(
      rev INTEGER NOT NULL, peer INTEGER NOT NULL, room TEXT NOT NULL,
      PRIMARY KEY(rev,peer,room)) WITHOUT ROWID;
    CREATE TABLE IF NOT EXISTS send_queue(
      ordinal INTEGER PRIMARY KEY AUTOINCREMENT,owner INTEGER NOT NULL,peer INTEGER NOT NULL,room TEXT NOT NULL,
      client_id TEXT NOT NULL, data BLOB NOT NULL, UNIQUE(owner,peer,room,client_id));
    ''');
  }

  // The import computes counts once per chat. Subsequently even a cursor-only
  // acknowledgement must be independent of the number of unread messages.
  void _maintainCounters() {
    db.execute('''
      CREATE TRIGGER IF NOT EXISTS count_received AFTER INSERT ON message_row
      WHEN new.unread=1 BEGIN
        UPDATE chat SET unread=unread+1,mentions=mentions+new.mention WHERE id=new.chat_id;
      END;
      CREATE TRIGGER IF NOT EXISTS count_changed AFTER UPDATE OF unread,mention ON message_row
      WHEN old.unread<>new.unread OR old.mention<>new.mention BEGIN
        UPDATE chat SET unread=unread+new.unread-old.unread,
          mentions=mentions+new.unread*new.mention-old.unread*old.mention WHERE id=new.chat_id;
      END;
    ''');
  }

  T _transaction<T>(T Function() action) {
    db.execute('BEGIN IMMEDIATE');
    try {
      final result = action();
      db.execute('COMMIT');
      return result;
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  int? _id(int peer, String group, {int? joined}) {
    final row = db.select(
      'SELECT id,joined FROM chat WHERE owner=? AND peer=? AND room=?',
      [owner, peer, group],
    ).firstOrNull;
    if (row == null) return null;
    if (joined != null && joined != row['joined']) {
      throw StateError('Stale group membership');
    }
    return row['id'] as int;
  }

  ConversationState _progress(int id) => ConversationState.fromBuffer(
    db.select('SELECT progress FROM chat WHERE id=?', [id]).single['progress']
        as Uint8List,
  );

  int _ensure(ConversationState c) {
    final id = _id(c.peerId.toInt(), c.groupId);
    if (id != null) {
      final old = _progress(id);
      if (old.joinedRevision == c.joinedRevision) return id;
      if (old.joinedRevision > c.joinedRevision) {
        throw StateError('Stale group membership');
      }
      if (old.joinedRevision != Int64.ZERO || c.firstVisibleMsgId > Int64.ONE) {
        _drop(id, old);
      } else {
        db.execute('UPDATE chat SET joined=? WHERE id=?', [
          c.joinedRevision.toInt(),
          id,
        ]);
        return id;
      }
    }
    db.execute(
      'INSERT INTO chat(owner,peer,room,joined,floor,progress,version) VALUES(?,?,?,?,?,?,?)',
      [
        owner,
        c.peerId.toInt(),
        c.groupId,
        c.joinedRevision.toInt(),
        max(1, c.firstVisibleMsgId.toInt()),
        c.writeToBuffer(),
        revision + 1,
      ],
    );
    return db.lastInsertRowId;
  }

  void _drop(int id, ConversationState c) {
    for (final table in [
      'message_row',
      'message_block',
      'revoked_message',
      'coverage',
    ]) {
      db.execute('DELETE FROM $table WHERE chat_id=?', [id]);
    }
    db.execute('DELETE FROM send_queue WHERE owner=? AND peer=? AND room=?', [
      owner,
      c.peerId.toInt(),
      c.groupId,
    ]);
    db.execute(
      'DELETE FROM failed_messages WHERE gateway=? AND owner_id=? AND peer_id=? AND group_id=?',
      [gateway, owner, c.peerId.toInt(), c.groupId],
    );
    db.execute('DELETE FROM chat WHERE id=?', [id]);
  }

  // 0 is a proven browsing interval; 1 is a delivered interval beyond cursor.
  void _cover(int id, int delivery, int lo, int hi) {
    if (lo <= 0 || hi < lo) return;
    final ranges = db.select(
      '''SELECT lo,hi FROM coverage WHERE chat_id=? AND delivery=?
      AND lo<=? AND hi>=?''',
      [id, delivery, hi == 0x7fffffffffffffff ? hi : hi + 1, lo - 1],
    );
    for (final row in ranges) {
      lo = min(lo, row['lo'] as int);
      hi = max(hi, row['hi'] as int);
    }
    if (ranges.isNotEmpty) {
      db.execute(
        'DELETE FROM coverage WHERE chat_id=? AND delivery=? AND lo BETWEEN ? AND ?',
        [id, delivery, lo, hi],
      );
    }
    db.execute('INSERT INTO coverage VALUES(?,?,?,?)', [id, delivery, lo, hi]);
  }

  void _advance(int id, ConversationState c) {
    final cursor = c.cursor.toInt();
    final next =
        db.select(
              'SELECT max(hi) AS hi FROM coverage WHERE chat_id=? AND delivery=1 AND lo<=?',
              [id, cursor == 0x7fffffffffffffff ? cursor : cursor + 1],
            ).single['hi']
            as int?;
    if (next != null) {
      c.cursor = Int64(max(next, cursor));
      db.execute(
        'DELETE FROM coverage WHERE chat_id=? AND delivery=1 AND hi<=?',
        [id, c.cursor.toInt()],
      );
    }
    if (c.confirmedCursor > c.cursor) {
      throw StateError('Invalid local delivery cursor');
    }
  }

  void _removePending(int peer, String room, String clientId) {
    db.execute(
      'DELETE FROM send_queue WHERE owner=? AND peer=? AND room=? AND client_id=?',
      [owner, peer, room, clientId],
    );
  }

  void _queue(PendingSend pending) {
    db.execute(
      'INSERT OR IGNORE INTO send_queue(owner,peer,room,client_id,data) VALUES(?,?,?,?,?)',
      [
        owner,
        pending.peerId.toInt(),
        pending.groupId,
        pending.clientMsgId,
        pending.writeToBuffer(),
      ],
    );
  }

  bool _seen(ConversationState c, Int64 id) =>
      id <= c.ownRead.readThrough ||
      c.ownRead.extra.any((r) => r.first <= id && r.last >= id);

  void _put(
    int id,
    ConversationState c,
    msg.Entry e, {
    required bool received,
    bool importing = false,
    PreparedStatement? insert,
  }) {
    final mid = e.msgId.toInt();
    if (mid < max(1, c.firstVisibleMsgId.toInt())) return;
    final old = insert != null
        ? null
        : db.select(
            'SELECT received,revoked_at_ms,client_msg_id FROM message_row WHERE chat_id=? AND msg_id=?',
            [id, mid],
          ).firstOrNull;
    if (old != null) {
      received = received || old['received'] == 1;
      if (e.clientMsgId.isEmpty && old['client_msg_id'] != '') {
        e.clientMsgId = old['client_msg_id'] as String;
      }
    }
    final tombstone = insert != null
        ? null
        : db.select(
            'SELECT revoked_at_ms FROM revoked_message WHERE chat_id=? AND msg_id=?',
            [id, mid],
          ).firstOrNull;
    final revoked =
        tombstone?['revoked_at_ms'] as int? ??
        old?['revoked_at_ms'] as int? ??
        0;
    if (revoked > 0) e.revokedAtMs = Int64(revoked);
    if (e.revokedAtMs > Int64.ZERO) {
      e.clearContent();
      _revoke(id, c, mid, e.revokedAtMs.toInt(), replace: false);
    }
    if (c.peerId > Int64.ZERO &&
        _meta.session.deviceId.isNotEmpty &&
        e.kind == msg.Kind.KIND_ENCRYPTED &&
        e.content.encrypted.envelopes.isNotEmpty) {
      stagePrivateEntry(
        db,
        privateScope(_meta),
        c.peerId.toInt(),
        privateEntry(e),
      );
      e.content.encrypted.envelopes.clear();
    }
    final mine = e.senderId.toInt() == owner;
    final unread =
        received && !mine && e.revokedAtMs == Int64.ZERO && !_seen(c, e.msgId);
    final mention =
        c.joinedRevision > Int64.ZERO &&
        e.msgId > c.joinedAfterMsgId &&
        e.content.hasRichText() &&
        e.content.richText.mentionRevision >= c.joinedRevision &&
        e.content.richText.nodes.any((n) => n.mentionUserId.toInt() == owner);
    final values = <Object?>[
      id,
      mid,
      e.senderId.toInt(),
      e.clientMsgId,
      e.sentAtMs.toInt(),
      e.kind.value,
      e.revokedAtMs.toInt(),
      received ? 1 : 0,
      unread ? 1 : 0,
      mention ? 1 : 0,
      e.writeToBuffer(),
    ];
    if (insert != null) {
      insert.execute(values);
      return;
    }
    db.execute(
      '''INSERT INTO message_row VALUES(?,?,?,?,?,?,?,?,?,?,?)
     ON CONFLICT(chat_id,msg_id) DO UPDATE SET
     sender_id=excluded.sender_id, client_msg_id=excluded.client_msg_id, sent_at_ms=excluded.sent_at_ms,
     kind=excluded.kind,revoked_at_ms=excluded.revoked_at_ms,received=excluded.received,
     unread=excluded.unread,mention=excluded.mention,entry_pb=excluded.entry_pb''',
      values,
    );
    if (!importing && mine && e.clientMsgId.isNotEmpty) {
      _removePending(c.peerId.toInt(), c.groupId, e.clientMsgId);
      db.execute(
        'DELETE FROM failed_messages WHERE gateway=? AND owner_id=? AND peer_id=? AND group_id=? AND client_msg_id=?',
        [gateway, owner, c.peerId.toInt(), c.groupId, e.clientMsgId],
      );
    }
  }

  void _revoke(
    int id,
    ConversationState c,
    int mid,
    int at, {
    bool replace = true,
  }) {
    if (at <= 0 || mid < max(1, c.firstVisibleMsgId.toInt())) return;
    if (c.peerId > Int64.ZERO && _meta.session.deviceId.isNotEmpty) {
      db.execute(
        'UPDATE private_messages SET revoked=?,envelope=NULL,plaintext=NULL,media_key=NULL WHERE scope=? AND peer=? AND id=? AND revoked=0',
        [at, privateScope(_meta), c.peerId.toInt(), mid],
      );
    }
    db.execute('INSERT OR IGNORE INTO revoked_message VALUES(?,?,?)', [
      id,
      mid,
      at,
    ]);
    db.execute('DELETE FROM message_block WHERE chat_id=? AND msg_id=?', [
      id,
      mid,
    ]);
    c.pendingStreamIds.remove(Int64(mid));
    if (replace) {
      final e = _message(id, mid);
      if (e != null && e.revokedAtMs == Int64.ZERO) {
        e
          ..revokedAtMs = Int64(at)
          ..clearContent();
        db.execute(
          'UPDATE message_row SET entry_pb=?,revoked_at_ms=?,unread=0,mention=0 WHERE chat_id=? AND msg_id=?',
          [e.writeToBuffer(), at, id, mid],
        );
      }
    }
  }

  void _block(int id, msg.Block b) {
    final mid = b.msgId.toInt();
    if (db.select(
      'SELECT 1 FROM revoked_message WHERE chat_id=? AND msg_id=?',
      [id, mid],
    ).isNotEmpty) {
      return;
    }
    db.execute('INSERT OR IGNORE INTO message_block VALUES(?,?,?,?,?)', [
      id,
      mid,
      b.blockId.toInt(),
      b.type == 'end' ? 1 : 0,
      b.writeToBuffer(),
    ]);
  }

  msg.Entry? _message(int id, int mid) {
    final row = db.select(
      'SELECT entry_pb FROM message_row WHERE chat_id=? AND msg_id=?',
      [id, mid],
    ).firstOrNull;
    return row == null
        ? null
        : msg.Entry.fromBuffer(row['entry_pb'] as Uint8List);
  }

  void _readUpdate(int id, ConversationState c) {
    final through = c.ownRead.readThrough.toInt();
    db.execute(
      'UPDATE message_row SET unread=0 WHERE chat_id=? AND unread=1 AND msg_id<=?',
      [id, through],
    );
    for (final r in c.ownRead.extra) {
      db.execute(
        'UPDATE message_row SET unread=0 WHERE chat_id=? AND unread=1 AND msg_id BETWEEN ? AND ?',
        [id, r.first.toInt(), r.last.toInt()],
      );
    }
  }

  // Store only a short, non-secret projection for the conversation list.
  msg.Entry _preview(msg.Entry e) {
    final v = msg.Entry(
      msgId: e.msgId,
      senderId: e.senderId,
      clientMsgId: e.clientMsgId,
      kind: e.kind,
      sentAtMs: e.sentAtMs,
      revokedAtMs: e.revokedAtMs,
    );
    if (e.revokedAtMs != Int64.ZERO || e.kind == msg.Kind.KIND_ENCRYPTED) {
      return v;
    }
    String short(String s) => String.fromCharCodes(s.runes.take(128));
    if (e.content.hasText()) {
      v.content = msg.MessageContent(
        text: msg.TextContent(text: short(e.content.text.text)),
      );
    } else if (e.content.hasRichText()) {
      v.content = msg.MessageContent(
        text: msg.TextContent(
          text: short(e.content.richText.nodes.map((n) => n.text).join()),
        ),
      );
    } else if (e.content.hasLink()) {
      v.content = msg.MessageContent(
        link: msg.LinkContent(
          title: short(e.content.link.title),
          url: short(e.content.link.url),
        ),
      );
    } else if (e.content.hasCall() || e.content.hasContactCard()) {
      v.content = e.content;
    }
    return v;
  }

  void _finish(
    int id,
    ConversationState c, {
    bool importing = false,
    bool messagesChanged = true,
  }) {
    if (importing) {
      db.execute(
        '''UPDATE chat SET
        unread=(SELECT count(*) FROM message_row WHERE chat_id=? AND unread=1),
        mentions=(SELECT count(*) FROM message_row WHERE chat_id=? AND unread=1 AND mention=1)
        WHERE id=?''',
        [id, id, id],
      );
    }
    db.execute('UPDATE chat SET progress=?,version=? WHERE id=?', [
      c.writeToBuffer(),
      revision + 1,
      id,
    ]);
    if (messagesChanged) {
      final row = db.select(
        'SELECT entry_pb FROM message_row WHERE chat_id=? ORDER BY msg_id DESC LIMIT 1',
        [id],
      ).firstOrNull;
      final last = row == null
          ? null
          : _preview(msg.Entry.fromBuffer(row['entry_pb'] as Uint8List));
      db.execute('UPDATE chat SET latest=?, activity=?, preview=? WHERE id=?', [
        last?.msgId.toInt() ?? 0,
        last?.sentAtMs.toInt() ?? 0,
        last?.writeToBuffer(),
        id,
      ]);
    }
    db.execute('INSERT OR IGNORE INTO local_change VALUES(?,?,?)', [
      revision + 1,
      c.peerId.toInt(),
      c.groupId,
    ]);
  }

  PagedOpen bootstrap() {
    final state = RuntimeState.fromBuffer(_meta.writeToBuffer());
    for (final r in db.select('SELECT progress FROM chat WHERE owner=?', [
      owner,
    ])) {
      state.conversations.add(
        ConversationState.fromBuffer(r['progress'] as Uint8List),
      );
    }
    for (final r in db.select(
      'SELECT peer,room,client_id FROM send_queue WHERE owner=? ORDER BY ordinal',
      [owner],
    )) {
      state.pendingSends.add(
        PendingSend(
          peerId: Int64(r['peer'] as int),
          groupId: r['room'] as String,
          clientMsgId: r['client_id'] as String,
        ),
      );
    }
    return PagedOpen(
      version: 2,
      epoch: Int64(epoch),
      revision: Int64(revision),
      header: state,
    );
  }

  StoreReply handle(StoreRequest request, Uint8List wire) {
    if (request.epoch.toInt() != epoch) return StoreReply(conflict: true);
    if (request.operation != StoreOperation.STORE_COMMIT) return _read(request);
    final digest = sha256.convert(wire).toString();
    final saved = _meta;
    try {
      final reply = _transaction(() {
        final row = db
            .select(
              'SELECT rev,epoch,tx,digest,reply FROM local_device WHERE id=1',
            )
            .single;
        if (row['epoch'] == epoch && row['tx'] == request.txId.toInt()) {
          if (row['digest'] != digest) return StoreReply(conflict: true);
          return StoreReply.fromBuffer(row['reply'] as Uint8List);
        }
        if (request.baseRevision.toInt() != revision ||
            row['rev'] != revision ||
            request.ownerId.toInt() != owner) {
          return StoreReply(conflict: true);
        }
        if (request.hasMetadata()) {
          final header = request.metadata;
          if (header.gatewayEndpoint != gateway ||
              header.hasSession() &&
                  header.session.profile.id != header.ownerId ||
              header.conversations.isNotEmpty ||
              header.pendingSends.isNotEmpty ||
              (_meta.deviceInstanceId.isNotEmpty &&
                  header.deviceInstanceId != _meta.deviceInstanceId)) {
            throw StateError('Incompatible device header');
          }
          _meta = header;
        }
        final reply = StoreReply(revision: Int64(revision + 1));
        if (saved.ownerId != _meta.ownerId) {
          _check(owner);
          if (request.changes.isNotEmpty ||
              request.removed.isNotEmpty ||
              request.queued.isNotEmpty ||
              request.completed.isNotEmpty) {
            throw StateError('An account change cannot include chat mutations');
          }
          final previous = bootstrap().header;
          final restored = RuntimeState(ownerId: _meta.ownerId);
          for (final c in previous.conversations) {
            // A newly authenticated device must confirm its own cursor.
            if (c.confirmedCursor != Int64.ZERO) {
              c.confirmedCursor = Int64.ZERO;
              db.execute(
                'UPDATE chat SET progress=? WHERE owner=? AND peer=? AND room=?',
                [c.writeToBuffer(), owner, c.peerId.toInt(), c.groupId],
              );
            }
            restored.conversations.add(c);
          }
          restored.pendingSends.addAll(previous.pendingSends);
          reply.restored = restored;
        }
        for (final ref in request.removed) {
          final id = _id(
            ref.peerId.toInt(),
            ref.groupId,
            joined: ref.joinedRevision.toInt(),
          );
          if (id != null) _drop(id, _progress(id));
          db.execute('INSERT OR IGNORE INTO local_change VALUES(?,?,?)', [
            revision + 1,
            ref.peerId.toInt(),
            ref.groupId,
          ]);
        }
        for (final p in request.queued) {
          _queue(p);
        }
        for (final p in request.completed) {
          _removePending(p.peerId.toInt(), p.groupId, p.clientMsgId);
        }
        if (request.hasFailure()) device._reject(_meta, request.failure);
        for (final delta in request.changes) {
          final rows = delta.messages.toList();
          final blocks = delta.blocks.toList();
          delta.messages.clear();
          delta.blocks.clear();
          final id = _ensure(delta);
          final previous = _progress(id);
          final c = request.history ? previous : delta;
          if (!request.history && c.cursor < previous.cursor) {
            throw StateError('Regressing message position');
          }
          for (final e in rows) {
            _put(id, c, e, received: !request.history);
            final mid = e.msgId.toInt();
            if (mid < c.firstVisibleMsgId.toInt()) continue;
            _cover(id, 0, mid, mid);
            if (!request.history && mid > c.cursor.toInt()) {
              _cover(id, 1, mid, mid);
            }
          }
          if (request.history) {
            final end = request.beforeId.toInt();
            if (rows.isNotEmpty) {
              final ids = rows.map((m) => m.msgId.toInt());
              _cover(
                id,
                0,
                max(
                  1,
                  request.hasMore
                      ? ids.reduce(min)
                      : c.firstVisibleMsgId.toInt(),
                ),
                end > 0 ? end - 1 : ids.reduce(max),
              );
            } else if (!request.hasMore && end > 0) {
              _cover(id, 0, max(1, c.firstVisibleMsgId.toInt()), end - 1);
            }
          } else {
            if (c.cursor > previous.cursor) {
              _cover(
                id,
                0,
                max(c.firstVisibleMsgId.toInt(), previous.cursor.toInt() + 1),
                c.cursor.toInt(),
              );
            }
            _advance(id, c);
          }
          for (final v in request.revocations) {
            if (v.chat.peerId == c.peerId &&
                v.chat.groupId == c.groupId &&
                v.chat.joinedRevision == c.joinedRevision) {
              _revoke(id, c, v.messageId.toInt(), v.revokedAtMs.toInt());
            }
          }
          for (final b in blocks) {
            if (b.msgId >= c.firstVisibleMsgId) _block(id, b);
          }
          if (c.ownRead != previous.ownRead) _readUpdate(id, c);
          _finish(
            id,
            c,
            messagesChanged: rows.isNotEmpty || request.revocations.isNotEmpty,
          );
          reply.progress.add(c);
        }
        db.execute('DELETE FROM local_change WHERE rev<=?', [
          revision + 1 - 512,
        ]);
        db.execute(
          'UPDATE local_device SET rev=?,epoch=?,tx=?,digest=?,reply=? WHERE id=1',
          [
            revision + 1,
            epoch,
            request.txId.toInt(),
            digest,
            reply.writeToBuffer(),
          ],
        );
        if (request.hasMetadata()) {
          db.execute('UPDATE local_device SET header=? WHERE id=1', [
            _meta.writeToBuffer(),
          ]);
        }
        return reply;
      });
      if (!reply.conflict) revision = reply.revision.toInt();
      return reply;
    } catch (_) {
      _meta = saved;
      rethrow;
    }
  }

  StoreReply query(int user, StoreRequest request) {
    _check(user);
    request.ownerId = Int64(user);
    return _read(request);
  }

  StoreReply _read(StoreRequest r) {
    if (r.ownerId.toInt() != owner || !_meta.hasSession()) {
      return StoreReply(rejected: true);
    }
    final ref = r.chat;
    final peer = ref.peerId.toInt();
    final response = StoreReply(revision: Int64(revision));
    if (r.operation == StoreOperation.STORE_PENDING) {
      final row = db.select(
        'SELECT data FROM send_queue WHERE owner=? AND peer=? AND room=? AND client_id=?',
        [owner, peer, ref.groupId, r.clientMsgId],
      ).firstOrNull;
      if (row != null) {
        response.pending = PendingSend.fromBuffer(row['data'] as Uint8List);
      }
      return response;
    }
    final id = _id(peer, ref.groupId, joined: ref.joinedRevision.toInt());
    if (id == null) return response;
    final mid = r.messageId.toInt();
    List<Row> rows = const [];
    switch (r.operation) {
      case StoreOperation.STORE_MESSAGE:
        rows = mid == 0
            ? db.select(
                'SELECT entry_pb FROM message_row WHERE chat_id=? ORDER BY msg_id DESC LIMIT 1',
                [id],
              )
            : db.select(
                'SELECT entry_pb FROM message_row WHERE chat_id=? AND msg_id=?',
                [id, mid],
              );
      case StoreOperation.STORE_BASELINE:
        rows = db.select(
          'SELECT msg_id,revoked_at_ms FROM message_row WHERE chat_id=? AND msg_id>=? ORDER BY msg_id LIMIT 100',
          [id, r.afterId.toInt()],
        );
        for (final row in rows) {
          response.entries.add(
            msg.Entry(
              msgId: Int64(row['msg_id'] as int),
              revokedAtMs: Int64(row['revoked_at_ms'] as int),
            ),
          );
        }
        return response;
      case StoreOperation.STORE_BLOCKS:
        final last = db.select(
          'SELECT block_id,ended FROM message_block WHERE chat_id=? AND msg_id=? ORDER BY block_id DESC LIMIT 1',
          [id, mid],
        ).firstOrNull;
        response.lastBlockId = Int64(last?['block_id'] as int? ?? -1);
        response.ended = last?['ended'] == 1;
        if (r.afterId.toInt() >= 0) {
          for (final row in db.select(
            'SELECT data FROM message_block WHERE chat_id=? AND msg_id=? AND block_id>=? ORDER BY block_id LIMIT 50',
            [id, mid, r.afterId.toInt()],
          )) {
            response.blocks.add(msg.Block.fromBuffer(row['data'] as Uint8List));
          }
        }
        return response;
      case StoreOperation.STORE_ECHO:
        rows = db.select(
          "SELECT entry_pb FROM message_row WHERE chat_id=? AND sender_id=? AND client_msg_id=? AND client_msg_id<>''",
          [id, owner, r.clientMsgId],
        );
      case StoreOperation.STORE_NOTICE:
        rows = db.select(
          'SELECT entry_pb FROM message_row WHERE chat_id=? AND unread=1 AND msg_id>? AND msg_id<=? ORDER BY msg_id DESC LIMIT 1',
          [id, r.afterId.toInt(), mid],
        );
      default:
        throw StateError('Unknown store query');
    }
    for (final row in rows) {
      response.entries.add(msg.Entry.fromBuffer(row['entry_pb'] as Uint8List));
    }
    return response;
  }

  void _check(int user) {
    if (!_meta.hasSession() ||
        _meta.session.sessionToken.isEmpty ||
        user != owner ||
        owner <= 0) {
      throw StateError('Inactive account');
    }
  }

  // A revision gap is recoverable by reading summaries again, never history.
  (int, bool, List<List<Object?>>) summaries(int user, int after) {
    _check(user);
    final reset = after < 0 || after > revision || revision - after > 512;
    final rows = <List<Object?>>[];
    final columns =
        """h.progress,h.unread,h.mentions,h.version,h.latest,h.activity,h.joined,
      (SELECT min(msg_id) FROM message_row WHERE chat_id=h.id AND unread=1 AND mention=1) AS first_mention""";
    final records = reset
        ? db.select(
            'SELECT h.peer,h.room,$columns FROM chat h WHERE h.owner=? ORDER BY activity DESC,id DESC',
            [owner],
          )
        : db.select(
            '''SELECT c.peer,c.room,$columns FROM
        (SELECT DISTINCT peer,room FROM local_change WHERE rev>?) c
        LEFT JOIN chat h ON h.peer=c.peer AND h.room=c.room AND h.owner=?''',
            [after, owner],
          );
    for (final r in records) {
      rows.add([
        r['peer'],
        r['room'],
        r['progress'],
        r['unread'],
        r['mentions'],
        r['version'],
        r['latest'],
        r['activity'],
        r['joined'],
        r['first_mention'],
      ]);
    }
    return (revision, reset, rows);
  }

  List<Uint8List?> previews(int user, List<(int, String, int)> keys) {
    _check(user);
    if (keys.length > 100) throw ArgumentError('Too many previews');
    final stmt = db.prepare(
      'SELECT preview FROM chat WHERE owner=? AND peer=? AND room=? AND joined=?',
    );
    try {
      return [
        for (final k in keys)
          stmt.select([user, k.$1, k.$2, k.$3]).firstOrNull?['preview']
              as Uint8List?,
      ];
    } finally {
      stmt.close();
    }
  }

  List<(int, int)> candidates(
    int user,
    StoreChat target,
    int after,
    int through,
  ) {
    _check(user);
    final id = _id(
      target.peerId.toInt(),
      target.groupId,
      joined: target.joinedRevision.toInt(),
    );
    if (id == null) return [];
    return [
      for (final r in db.select(
        'SELECT msg_id,kind FROM message_row WHERE chat_id=? AND received=1 AND msg_id>? AND msg_id<=? ORDER BY msg_id LIMIT 500',
        [id, after, through],
      ))
        (r['msg_id'] as int, r['kind'] as int),
    ];
  }

  (int, bool, bool, Uint8List) window(
    int user,
    StoreChat target,
    int anchor,
    int direction,
    int count,
    int budget,
  ) {
    _check(user);
    final id = _id(
      target.peerId.toInt(),
      target.groupId,
      joined: target.joinedRevision.toInt(),
    );
    final page = ConversationState(
      peerId: target.peerId,
      groupId: target.groupId,
    );
    if (id == null) return (revision, false, false, page.writeToBuffer());
    final progress = _progress(id);
    final floor = max(1, progress.firstVisibleMsgId.toInt());
    final head =
        db.select('SELECT latest FROM chat WHERE id=?', [id]).single['latest']
            as int;
    final cursor = anchor == 0 ? head : anchor;
    if (cursor < floor) return (revision, false, false, page.writeToBuffer());
    final range = db.select(
      'SELECT lo,hi FROM coverage WHERE chat_id=? AND delivery=0 AND lo<=? AND hi>=? ORDER BY lo DESC LIMIT 1',
      [id, cursor, cursor],
    ).firstOrNull;
    if (range == null) return (revision, true, true, page.writeToBuffer());
    final lo = max(floor, range['lo'] as int), hi = range['hi'] as int;
    final ids = <int>[];
    var size = 0;
    bool select(int start, int end, int limit, bool desc) {
      if (start > end) return false;
      for (final r in db.select(
        'SELECT msg_id,length(entry_pb) AS n FROM message_row WHERE chat_id=? AND msg_id BETWEEN ? AND ? ORDER BY msg_id ${desc ? 'DESC' : 'ASC'} LIMIT ?',
        [id, start, end, limit + 1],
      )) {
        final n = r['n'] as int;
        if (limit-- <= 0 || ids.isNotEmpty && size + n > budget) return true;
        ids.add(r['msg_id'] as int);
        size += n;
      }
      return false;
    }

    bool earlier = lo > floor, later = hi < head;
    if (direction == 0 && anchor > 0) {
      earlier = select(lo, cursor, count ~/ 2 + 1, true) || earlier;
      if (cursor < hi) {
        later = select(cursor + 1, hi, count - ids.length, false) || later;
      }
    } else if (direction > 0) {
      if (cursor < hi) later = select(cursor + 1, hi, count, false) || later;
      earlier = cursor > floor;
    } else {
      earlier =
          select(
            lo,
            anchor == 0
                ? hi
                : direction == -2
                ? cursor
                : cursor - 1,
            count,
            true,
          ) ||
          earlier;
      later = cursor < head;
    }
    if (ids.isNotEmpty) {
      final slots = List.filled(ids.length, '?').join(',');
      for (final r in db.select(
        'SELECT entry_pb FROM message_row WHERE chat_id=? AND msg_id IN ($slots) ORDER BY msg_id',
        [id, ...ids],
      )) {
        final e = msg.Entry.fromBuffer(r['entry_pb'] as Uint8List);
        page.messages.add(e);
        if (e.kind == msg.Kind.KIND_MULTI_BLOCK &&
            e.revokedAtMs == Int64.ZERO) {
          for (final b in db.select(
            'SELECT data FROM message_block WHERE chat_id=? AND msg_id=? ORDER BY block_id LIMIT 50',
            [id, e.msgId.toInt()],
          )) {
            final data = b['data'] as Uint8List;
            if (size + data.length > budget && page.blocks.isNotEmpty) break;
            page.blocks.add(msg.Block.fromBuffer(data));
            size += data.length;
          }
        }
      }
    } else if (direction < 0 && lo == floor) {
      earlier = false;
    }
    return (revision, earlier, later, page.writeToBuffer());
  }
}
