import 'dart:io';
import 'package:airim_desktop/storage/device_database.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/client/storage.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

const gateway = 'https://im.example.test';
msg.Entry entry(int id) => msg.Entry(
  msgId: Int64(id),
  senderId: Int64(2),
  kind: msg.Kind.KIND_TEXT,
  content: msg.MessageContent(text: msg.TextContent(text: 'body-$id')),
);
ConversationState chat(int cursor, Iterable<msg.Entry> entries) =>
    ConversationState(
      peerId: Int64(2),
      cursor: Int64(cursor),
      messages: entries,
    );
RuntimeState state(ConversationState c) => RuntimeState(
  gatewayEndpoint: gateway,
  ownerId: Int64.ONE,
  deviceInstanceId: 'local',
  session: user.AuthResponse(
    profile: user.Profile(id: Int64.ONE),
    deviceId: 'device',
    sessionToken: 'fixture',
  ),
  conversations: [c],
);
void main() {
  late Directory dir;
  late String path;
  late DeviceDatabase db;
  late MessageStore store;
  final target = StoreChat(peerId: Int64(2));
  setUp(() {
    dir = Directory.systemTemp.createTempSync('airim-store-');
    path = '${dir.path}/state.pb';
    db = DeviceDatabase.open(path);
  });
  tearDown(() {
    db.close();
    dir.deleteSync(recursive: true);
  });
  void migrate(ConversationState c) {
    db.save(StateChange(state: state(c)));
    store = db.openPaged(gateway);
  }

  ConversationState page([int anchor = 0, int direction = -1]) =>
      ConversationState.fromBuffer(
        store.window(1, target, anchor, direction, 50, 512 * 1024).$4,
      );
  StoreRequest write(ConversationState c) => StoreRequest(
    operation: StoreOperation.STORE_COMMIT,
    epoch: Int64(store.epoch),
    baseRevision: Int64(store.revision),
    txId: Int64(store.revision + 1),
    ownerId: Int64.ONE,
    changes: [c],
  );
  StoreReply commit(StoreRequest req) {
    final bytes = req.writeToBuffer();
    return store.handle(StoreRequest.fromBuffer(bytes), bytes);
  }

  test(
    'migrates a multi-batch snapshot, pages both ways and refuses v1 writes',
    () {
      migrate(chat(10001, [for (var i = 1; i <= 10001; i++) entry(i)]));
      expect(store.bootstrap().header.conversations.single.messages, isEmpty);
      expect(page().messages.first.msgId, Int64(9952));
      expect(page(9952).messages.last.msgId, Int64(9951));
      expect(page(50, 1).messages.first.msgId, Int64(51));
      expect(page(91, 0).messages.any((e) => e.msgId == Int64(91)), true);
      expect(store.summaries(1, -1).$3.single[3], 10001);
      expect(() => store.summaries(2, 0), throwsStateError);
      db.close();
      db = DeviceDatabase.open(path);
      expect(db.initialState, throwsStateError);
      store = db.openPaged(gateway);
      expect(page().messages.last.msgId, Int64(10001));
    },
  );
  test('legacy PB and duplicate tombstones survive restart', () {
    final raw = state(
      chat(2, [entry(2)..revokedAtMs = Int64(3), entry(1), entry(2)]),
    );
    File(path).writeAsBytesSync(raw.writeToBuffer());
    store = db.openPaged(gateway);
    expect(page().messages, hasLength(2));
    expect(page().messages.last.hasContent(), false);
    expect(File(path).readAsBytesSync(), raw.writeToBuffer());
  });
  test('failed migration retains the sole source and supports restart', () {
    db.save(
      StateChange(
        state: state(chat(800, [for (var i = 1; i <= 800; i++) entry(i)])),
      ),
    );
    final inspect = sql.sqlite3.open('$path.sqlite');
    final original = db.initialState();
    expect(() => db.openPaged('https://wrong.example'), throwsStateError);
    expect(db.initialState(), original);
    db.close();
    db = DeviceDatabase.open(path);
    inspect.close();
    store = db.openPaged(gateway);
    expect(page().messages.last.msgId, Int64(800));
  });
  test(
    '100,103, duplicate ticket, commit rollback, prefix fill, revoke, stale body',
    () {
      migrate(chat(100, [for (int n = 1; n <= 100; n++) entry(n)]));
      final push = write(chat(100, [entry(103)]));
      expect(commit(push).revision, Int64.ONE);
      expect(commit(push).revision, Int64.ONE);
      expect(commit(push..txId = Int64(2)).conflict, true);
      expect(page().messages.map((e) => e.msgId.toInt()), [103]);
      expect(page(103).messages, isEmpty);
      final bad = write(chat(102, [entry(101), entry(102)]))
        ..changes.add(chat(99, []));
      expect(() => commit(bad), throwsStateError);
      expect(store.revision, 1);
      expect(store.bootstrap().header.conversations.single.cursor, Int64(100));
      final fill = commit(write(chat(102, [entry(101), entry(102)])));
      expect(fill.progress.single.cursor, Int64(103));
      expect(page().messages, hasLength(50));
      final rev = write(chat(103, []))
        ..revocations.add(
          StoreRevocation(
            chat: target,
            messageId: Int64(103),
            revokedAtMs: Int64(5),
          ),
        );
      commit(rev);
      commit(write(chat(103, [entry(103)])));
      expect(page().messages.last.revokedAtMs, Int64(5));
      expect(page().messages.last.hasContent(), false);
      expect(store.summaries(1, 1).$3.single[3], 102);
    },
  );
  test('a history page and a prior tombstone never acknowledge a gap', () {
    migrate(chat(0, []));
    commit(
      write(chat(0, []))
        ..revocations.add(
          StoreRevocation(
            chat: target,
            messageId: Int64(1000),
            revokedAtMs: Int64(8),
          ),
        ),
    );
    commit(
      write(chat(0, [entry(1000), entry(999)]))
        ..history = true
        ..hasMore = true,
    );
    expect(page().messages.last.hasContent(), false);
    expect(store.bootstrap().header.conversations.single.cursor, Int64.ZERO);
    expect(store.summaries(1, -1).$3.single[3], 0);
  });
}
