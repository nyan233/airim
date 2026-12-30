import 'dart:io';

import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/storage/device_database.dart';
import 'package:airim_desktop/storage/private_storage.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'device_database_test.dart' show session;

msg.Entry entry(int id) => msg.Entry(
  msgId: Int64(id),
  senderId: Int64(8),
  kind: msg.Kind.KIND_ENCRYPTED,
  content: msg.MessageContent(
    encrypted: msg.EncryptedContent(
      protocol: 'airim-sealed-text-v1',
      envelopes: [
        msg.DeviceEnvelope(deviceId: 'phone', ciphertext: [1, 2, 3, id]),
      ],
    ),
  ),
);

void main() {
  late Directory dir;
  late String path, scope;
  late DeviceDatabase db;
  late RuntimeState state;
  late ConversationState chat;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('airim-privacy-');
    path = '${dir.path}/device';
    state = session();
    state.session.deviceId = 'phone';
    scope = privateScope(state);
    chat = ConversationState(
      peerId: Int64(8),
      cursor: Int64(1),
      messages: [entry(1)],
    );
    state.conversations.add(chat);
    db = DeviceDatabase.open(path);
  });
  tearDown(() {
    db.close();
    dir.deleteSync(recursive: true);
  });
  void save() => db.save(StateChange(state: state));
  PrivateBody? read([String? owner]) => db.query(
    ReadPrivateBodies(owner ?? scope, 8, [privateEntry(chat.messages.first)]),
  )[1];
  void restart() {
    db.close();
    db = DeviceDatabase.open(path);
    state = RuntimeState.fromBuffer(db.initialState());
    chat = state.conversations.single;
  }

  test(
    'cursor and envelope commit together; restart before and after decryption',
    () {
      final raw = sqlite3.open('$path.sqlite');
      raw.execute(
        "CREATE TRIGGER fail BEFORE INSERT ON private_messages BEGIN SELECT RAISE(ABORT,'full'); END",
      );
      expect(save, throwsA(isA<SqliteException>()));
      expect(db.initialState(), isEmpty);
      raw.execute('DROP TRIGGER fail');
      save();
      restart();
      expect(chat.cursor, Int64.ONE);
      expect(chat.messages.single.content.encrypted.envelopes, isEmpty);
      final original = read()!.envelope!;
      final open = OpenPrivateBody(
        scope,
        8,
        1,
        8,
        original,
        'local only',
        null,
      );
      raw.execute(
        "CREATE TRIGGER fail BEFORE UPDATE ON private_messages BEGIN SELECT RAISE(ABORT,'full'); END",
      );
      expect(() => db.query(open), throwsA(isA<SqliteException>()));
      expect(read()!.envelope, original);
      raw.execute('DROP TRIGGER fail');
      raw.close();
      expect(db.query(open), isTrue);
      chat.messages[0] = entry(1);
      save();
      restart();
      expect(read()!.text, 'local only');
      expect(read()!.envelope, isNull);
      expect(chat.messages.single.content.encrypted.envelopes, isEmpty);
      expect(read('other-device'), isNull);
      expect(db.query(open), isFalse);
    },
  );
  test(
    'revocation wins over pending callbacks, stale history and media keys',
    () {
      save();
      final original = read()!.envelope!;
      final open = OpenPrivateBody(
        scope,
        8,
        1,
        8,
        original,
        'local only',
        original,
      );
      expect(db.query(open), isTrue);
      chat.messages[0]
        ..revokedAtMs = Int64(10)
        ..clearContent();
      save();
      chat.messages[0] = entry(1);
      expect(db.query(open), isFalse);
      final row = read()!;
      expect(row.revoked, 10);
      expect([row.envelope, row.text, row.mediaKey], everyElement(isNull));
    },
  );
  test(
    'existing snapshots migrate once and matching echo clears only own seal',
    () {
      final raw = sqlite3.open('$path.sqlite');
      raw.execute('INSERT INTO device_state VALUES(1,?)', [
        state.writeToBuffer(),
      ]);
      raw.close();
      restart();
      expect(chat.messages.single.content.encrypted.envelopes, isEmpty);
      final pending = (input: 'hash', request: read()!.envelope!);
      for (final peer in [8, 9]) {
        db.query(FindSeal(scope, peer, 'same', pending));
      }
      chat.messages[0].clientMsgId = 'same';
      state.pendingSends.add(
        PendingSend(
          peerId: Int64(8),
          clientMsgId: 'same',
          kind: msg.Kind.KIND_ENCRYPTED,
        ),
      );
      save();
      expect(db.query(FindSeal(scope, 8, 'same')), isNotNull);
      chat.messages.add(
        entry(2)
          ..senderId = state.ownerId
          ..clientMsgId = 'same',
      );
      save();
      expect(db.query(FindSeal(scope, 8, 'same')), isNull);
      expect(db.query(FindSeal(scope, 9, 'same')), isNotNull);
      expect(state.pendingSends, isEmpty);
    },
  );
}
