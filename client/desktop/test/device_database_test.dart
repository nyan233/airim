import 'dart:io';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/storage/device_database.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const endpoint = 'https://example.invalid';
final me = Int64(7), peer = Int64(8);
RuntimeState session() => RuntimeState(
  gatewayEndpoint: endpoint,
  deviceInstanceId: 'fixture-device',
  ownerId: me,
  session: user.AuthResponse(
    sessionToken: 'test-session',
    profile: user.Profile(id: me),
  ),
);
PendingSend text() => PendingSend(
  peerId: peer,
  clientMsgId: 'id',
  kind: msg.Kind.KIND_TEXT,
  content: msg.MessageContent(text: msg.TextContent(text: 'local message')),
);
StateChange rejected(RuntimeState state, PendingSend p) => StateChange(
  state: state,
  event: RuntimeEvent(
    kind: EventKind.SEND_FAILED,
    send: p,
    error: ServiceError(
      source: 'message',
      code: msg.ErrorCode.MESSAGE_FORBIDDEN.value,
      message: 'denied',
    ),
  ),
);

void main() {
  test('revocation progress and tombstones survive a device restart', () {
    final folder = Directory.systemTemp.createTempSync('airim-revoke-');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = '${folder.path}/device.pb';
    final db = DeviceDatabase.open(path);
    final state = session();
    final chat = ConversationState(
      peerId: peer,
      cursor: Int64.ONE,
      revocationSeq: Int64.ZERO,
      messages: [msg.Entry(msgId: Int64.ONE, content: text().content)],
    );
    state.conversations.add(chat);
    db.save(StateChange(state: state));
    final initial = RuntimeState.fromBuffer(db.initialState());
    expect(initial.conversations.single.hasRevocationSeq(), isTrue);
    chat.messages.single
      ..clearContent()
      ..revokedAtMs = Int64(42);
    chat.revocationSeq = Int64.ONE;
    db.save(StateChange(state: state));
    db.close();
    final reopened = DeviceDatabase.open(path);
    addTearDown(reopened.close);
    final saved = RuntimeState.fromBuffer(reopened.initialState());
    expect(saved.conversations.single, chat);
    expect(saved.conversations.single.messages.single.hasContent(), isFalse);
  });

  test('Flutter imports the previous PB and failed_messages schema once', () {
    final folder = Directory.systemTemp.createTempSync('airim-old-');
    final path = '${folder.path}/device.pb';
    final p = text();
    final state = session()..pendingSends.add(p);
    final original = state.writeToBuffer();
    File(path).writeAsBytesSync(original);
    final legacy = sqlite3.open('$path.sqlite');
    legacy.execute('''CREATE TABLE failed_messages(
        gateway TEXT NOT NULL, owner_id INTEGER NOT NULL, peer_id INTEGER NOT NULL,
        group_id TEXT NOT NULL, client_msg_id TEXT NOT NULL, created_at_ms INTEGER NOT NULL,
        kind INTEGER NOT NULL,content BLOB NOT NULL,error_source TEXT NOT NULL,error_code INTEGER NOT NULL,
        error_message TEXT NOT NULL,blocked_by_me INTEGER NOT NULL,
        PRIMARY KEY(gateway,owner_id,peer_id,group_id,client_msg_id))''');
    legacy.execute(
      'INSERT INTO failed_messages VALUES(?,?,?,?,?,?,?,?,?,?,?,?)',
      [
        endpoint,
        7,
        8,
        '',
        p.clientMsgId,
        10,
        p.kind.value,
        p.content.writeToBuffer(),
        'message',
        msg.ErrorCode.MESSAGE_FORBIDDEN.value,
        'denied',
        1,
      ],
    );
    legacy.close();
    final db = DeviceDatabase.open(path);
    final migrated = RuntimeState.fromBuffer(db.initialState());
    expect(migrated.pendingSends, isEmpty);
    expect(migrated.session, state.session);
    expect(migrated.deviceInstanceId, 'fixture-device');
    final f = DeviceDatabase.decode(db.failures(endpoint, 7).single);
    expect(f.send, p);
    expect(f.blockedByMe, isTrue);
    expect(f.createdAtMs, Int64(10));
    expect(db.failures(endpoint, 11), isEmpty);
    expect(db.failures('https://other.invalid', 7), isEmpty);
    migrated.clearSession();
    db.save(StateChange(state: migrated));
    db.close();
    final next = DeviceDatabase.open(path);
    addTearDown(next.close);
    expect(RuntimeState.fromBuffer(next.initialState()).hasSession(), isFalse);
    expect(File(path).readAsBytesSync(), original);
    if (!Platform.isWindows) {
      expect(File('$path.sqlite').statSync().mode & 0x3f, 0);
    }
  });

  test(
    'retry retains the original row until the same sender and chat confirm it',
    () {
      final db = DeviceDatabase.open('');
      addTearDown(db.close);
      final p = text();
      final state = session();
      final change = rejected(state, p);
      db.save(change);
      db.resolveBlocked(endpoint, 7, 8, true);
      final first = DeviceDatabase.decode(db.failures(endpoint, 7).single);
      expect(first.blockedByMe, isTrue);
      change.event.error = ServiceError(
        source: 'client',
        code: -1,
        message: 'offline',
      );
      db.save(change);
      final updated = DeviceDatabase.decode(db.failures(endpoint, 7).single);
      expect(updated.send, first.send);
      expect(updated.createdAtMs, first.createdAtMs);
      expect(updated.error.message, 'offline');
      expect(updated.blockedByMe, isFalse);
      final wrong = msg.Entry(
        clientMsgId: p.clientMsgId,
        msgId: Int64.ONE,
        senderId: peer,
      );
      state.conversations.add(
        ConversationState(peerId: peer, messages: [wrong]),
      );
      state.conversations.add(
        ConversationState(
          peerId: Int64(9),
          messages: [
            msg.Entry(
              clientMsgId: p.clientMsgId,
              msgId: Int64.ONE,
              senderId: me,
            ),
          ],
        ),
      );
      db.save(StateChange(state: state));
      expect(db.failures(endpoint, 7), hasLength(1));
      wrong.senderId = me;
      db.save(StateChange(state: state));
      expect(db.failures(endpoint, 7), isEmpty);
    },
  );

  test(
    'an invalid replacement rolls back the whole state and preserves ciphertext',
    () {
      final db = DeviceDatabase.open('');
      addTearDown(db.close);
      final p = text()
        ..kind = msg.Kind.KIND_ENCRYPTED
        ..content = msg.MessageContent(
          encrypted: msg.EncryptedContent(
            protocol: 'sealed',
            envelopes: [
              msg.DeviceEnvelope(deviceId: 'other', ciphertext: [8, 19, 20]),
            ],
          ),
        );
      final state = session();
      db.save(rejected(state, p));
      final before = db.initialState();
      state.deviceInstanceId = 'must-not-commit';
      expect(() => db.save(rejected(state, text())), throwsStateError);
      expect(db.initialState(), before);
      expect(DeviceDatabase.decode(db.failures(endpoint, 7).single).send, p);
    },
  );
}
