import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;

// The same scope as the original OS key-store entry. Never share a history
// between accounts, gateways or different registered devices.
String privateScope(RuntimeState state) =>
    'airim-private-v1-${sha256.convert(utf8.encode('${state.gatewayEndpoint}/${state.session.profile.id}/${state.session.deviceId}'))}';

abstract interface class PrivateStorage {
  Future<T> privateQuery<T>(PrivateQuery<T> query);
}

// Only these typed operations cross the StateHost isolate boundary. Neither
// device private keys nor decrypted attachment keys enter the database worker.
sealed class PrivateQuery<T> {
  T run(Database db);
}

void createPrivateTables(Database db) {
  db.execute('''CREATE TABLE IF NOT EXISTS private_messages(
    scope TEXT NOT NULL, peer INTEGER NOT NULL, id INTEGER NOT NULL,
    sender INTEGER NOT NULL, revoked INTEGER NOT NULL DEFAULT 0,
    envelope BLOB, plaintext TEXT, media_key BLOB,
    PRIMARY KEY(scope, peer, id),
    CHECK ((revoked > 0 AND envelope IS NULL AND plaintext IS NULL) OR
      (revoked = 0 AND (envelope IS NULL) != (plaintext IS NULL))),
    CHECK (media_key IS NULL OR plaintext IS NOT NULL))''');
  db.execute('''CREATE TABLE IF NOT EXISTS private_records(
    scope TEXT NOT NULL, name TEXT NOT NULL, value BLOB NOT NULL,
    PRIMARY KEY(scope, name))''');
  db.execute('''CREATE TABLE IF NOT EXISTS private_seals(
    scope TEXT NOT NULL, peer INTEGER NOT NULL, client_id TEXT NOT NULL,
    input_hash TEXT NOT NULL, request BLOB NOT NULL,
    PRIMARY KEY(scope, peer, client_id))''');
}

typedef PrivateEntry = ({int id, int sender, int revoked, Uint8List? envelope});
typedef PrivateBody = ({
  int sender,
  int revoked,
  Uint8List? envelope,
  String? text,
  Uint8List? mediaKey,
});

PrivateEntry privateEntry(msg.Entry e) => (
  id: e.msgId.toInt(),
  sender: e.senderId.toInt(),
  revoked: e.revokedAtMs.toInt(),
  envelope: e.content.encrypted.envelopes.isEmpty
      ? null
      : e.content.encrypted.writeToBuffer(),
);

// INSERT OR IGNORE preserves both already-opened rows and tombstones when an
// old history page, snapshot, or MQTT delivery is processed a second time.
void stagePrivateEntry(Database db, String scope, int peer, PrivateEntry e) {
  if (e.revoked > 0) {
    db.execute(
      '''INSERT INTO private_messages(scope,peer,id,sender,revoked)
      VALUES(?,?,?,?,?) ON CONFLICT(scope,peer,id) DO UPDATE SET
      revoked=excluded.revoked,envelope=NULL,plaintext=NULL,media_key=NULL
      WHERE revoked=0''',
      [scope, peer, e.id, e.sender, e.revoked],
    );
  } else if (e.envelope != null) {
    db.execute(
      '''INSERT INTO private_messages(scope,peer,id,sender,envelope)
      VALUES(?,?,?,?,?) ON CONFLICT(scope,peer,id) DO NOTHING''',
      [scope, peer, e.id, e.sender, e.envelope],
    );
  }
}

// Called inside the same transaction that saves the sync cursor. The host
// owns this decoded snapshot, not the Go state or an outstanding Send RPC.
void separateEnvelopes(Database db, RuntimeState state) {
  if (state.session.deviceId.isEmpty) return;
  final scope = privateScope(state);
  final outstanding = {
    for (final row in db.select(
      'SELECT peer,client_id FROM private_seals WHERE scope=?',
      [scope],
    ))
      (row['peer'] as int, row['client_id'] as String),
    for (final p in state.pendingSends)
      if (p.kind == msg.Kind.KIND_ENCRYPTED) (p.peerId.toInt(), p.clientMsgId),
  };
  final confirmed = <(int, String)>{};
  for (final chat in state.conversations) {
    if (chat.groupId.isNotEmpty) continue;
    final peer = chat.peerId.toInt();
    for (final e in chat.messages) {
      if (e.msgId.toInt() <= 0) continue;
      if (e.revokedAtMs.toInt() > 0 ||
          (e.kind == msg.Kind.KIND_ENCRYPTED &&
              e.content.encrypted.envelopes.isNotEmpty)) {
        stagePrivateEntry(db, scope, peer, privateEntry(e));
        if (e.content.hasEncrypted()) e.content.encrypted.envelopes.clear();
      }
      if (outstanding.isNotEmpty &&
          e.senderId == state.ownerId &&
          outstanding.remove((peer, e.clientMsgId))) {
        confirmed.add((peer, e.clientMsgId));
        ForgetSeal(scope, peer, e.clientMsgId).run(db);
      }
    }
  }
  if (confirmed.isNotEmpty) {
    state.pendingSends.removeWhere(
      (p) =>
          p.kind == msg.Kind.KIND_ENCRYPTED &&
          confirmed.contains((p.peerId.toInt(), p.clientMsgId)),
    );
  }
}

// Also stage entries obtained outside the state callback by message/History.
final class ReadPrivateBodies extends PrivateQuery<Map<int, PrivateBody>> {
  final String scope;
  final int peer;
  final List<PrivateEntry> entries;
  ReadPrivateBodies(this.scope, this.peer, this.entries);
  @override
  Map<int, PrivateBody> run(Database db) {
    if (entries.isEmpty) return {};
    for (final e in entries) {
      stagePrivateEntry(db, scope, peer, e);
    }
    final marks = List.filled(entries.length, '?').join(',');
    final rows = db.select(
      '''SELECT * FROM private_messages
      WHERE scope=? AND peer=? AND id IN ($marks)''',
      [scope, peer, ...entries.map((e) => e.id)],
    );
    return {
      for (final row in rows)
        row['id'] as int: (
          sender: row['sender'] as int,
          revoked: row['revoked'] as int,
          envelope: row['envelope'] as Uint8List?,
          text: row['plaintext'] as String?,
          mediaKey: row['media_key'] as Uint8List?,
        ),
    };
  }
}

// One conditional UPDATE is the entire transaction. A concurrent revocation
// or replacement must win, even if OpenText already returned to the UI.
final class OpenPrivateBody extends PrivateQuery<bool> {
  final String scope;
  final int peer;
  final int id;
  final int sender;
  final Uint8List original;
  final String text;
  final Uint8List? mediaKey;
  OpenPrivateBody(
    this.scope,
    this.peer,
    this.id,
    this.sender,
    this.original,
    this.text,
    this.mediaKey,
  );
  @override
  bool run(Database db) {
    db.execute(
      '''UPDATE private_messages SET envelope=NULL,plaintext=?,media_key=?
      WHERE scope=? AND peer=? AND id=? AND sender=? AND revoked=0 AND envelope=?''',
      [text, mediaKey, scope, peer, id, sender, original],
    );
    return db.updatedRows == 1;
  }
}

// Authenticated records are encoded by the client before crossing the port.
final class ReadPrivateRecord extends PrivateQuery<Uint8List?> {
  final String scope, name;
  ReadPrivateRecord(this.scope, this.name);
  @override
  Uint8List? run(Database db) =>
      db.select('SELECT value FROM private_records WHERE scope=? AND name=?', [
            scope,
            name,
          ]).firstOrNull?['value']
          as Uint8List?;
}

final class WritePrivateRecord extends PrivateQuery<void> {
  final String scope, name;
  final Uint8List? value;
  WritePrivateRecord(this.scope, this.name, this.value);
  @override
  void run(Database db) {
    if (value == null) {
      db.execute('DELETE FROM private_records WHERE scope=? AND name=?', [
        scope,
        name,
      ]);
    } else {
      db.execute('INSERT OR REPLACE INTO private_records VALUES(?,?,?)', [
        scope,
        name,
        value,
      ]);
    }
  }
}

typedef PendingSeal = ({String input, Uint8List request});

// The exact request is kept until Send or a matching sync echo confirms it.
// Repeated calls with the same ID, including concurrent ones, reuse the winner.
final class FindSeal extends PrivateQuery<PendingSeal?> {
  final String scope, id;
  final int peer;
  final PendingSeal? insert;
  FindSeal(this.scope, this.peer, this.id, [this.insert]);
  @override
  PendingSeal? run(Database db) {
    final key = [scope, peer, id];
    if (insert case final data?) {
      db.execute('INSERT OR IGNORE INTO private_seals VALUES(?,?,?,?,?)', [
        ...key,
        data.input,
        data.request,
      ]);
    }
    final row = db
        .select(
          'SELECT input_hash,request FROM private_seals WHERE scope=? AND peer=? AND client_id=?',
          key,
        )
        .firstOrNull;
    return row == null
        ? null
        : (
            input: row['input_hash'] as String,
            request: row['request'] as Uint8List,
          );
  }
}

final class ForgetSeal extends PrivateQuery<void> {
  final String scope, id;
  final int peer;
  ForgetSeal(this.scope, this.peer, this.id);
  @override
  void run(Database db) => db.execute(
    'DELETE FROM private_seals WHERE scope=? AND peer=? AND client_id=?',
    [scope, peer, id],
  );
}
