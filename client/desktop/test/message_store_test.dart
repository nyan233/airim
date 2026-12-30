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
  test(
    'switching owners hides old records and restores only that owner on return',
    () {
      migrate(
        chat(3, [entry(1), entry(2), entry(3)])..confirmedCursor = Int64(3),
      );
      StoreReply activate(int owner) {
        final meta = state(chat(0, []))
          ..conversations.clear()
          ..ownerId = Int64(owner);
        meta.session.profile.id = Int64(owner);
        return commit(
          write(chat(0, []))
            ..changes.clear()
            ..ownerId = Int64(store.owner)
            ..metadata = meta,
        );
      }

      expect(activate(4).restored.conversations, isEmpty);
      expect(() => page(), throwsStateError);
      expect(store.summaries(4, -1).$3, isEmpty);
      final back = activate(1).restored;
      expect(back.hasSession(), false);
      expect(back.conversations.single.messages, isEmpty);
      expect(back.conversations.single.confirmedCursor, Int64.ZERO);
      expect(back.conversations.single.cursor, Int64(3));
      expect(page().messages, hasLength(3));
    },
  );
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
    inspect.execute(
      """CREATE TRIGGER interrupt BEFORE INSERT ON message_row
      WHEN new.msg_id=550 BEGIN SELECT RAISE(ABORT,'simulated storage failure'); END""",
    );
    expect(() => db.openPaged(gateway), throwsA(isA<sql.SqliteException>()));
    expect(
      inspect.select('SELECT COUNT(*) n FROM message_row').single['n'],
      512,
    );
    expect(
      inspect.select('SELECT offset FROM import_progress').single['offset'],
      greaterThan(0),
    );
    expect(db.initialState(), original);
    expect(inspect.userVersion, 0);
    inspect.execute('DROP TRIGGER interrupt');
    db.close();
    db = DeviceDatabase.open(path);
    inspect.close();
    store = db.openPaged(gateway);
    expect(page().messages.last.msgId, Int64(800));
    expect(store.summaries(1, -1).$3.single[3], 800);
  });
  test(
    'a changed legacy source invalidates staging, invalid bytes cannot activate v2',
    () {
      final raw = state(chat(700, [for (var i = 1; i <= 700; i++) entry(i)]));
      db.save(StateChange(state: raw));
      expect(() => db.openPaged('wrong'), throwsStateError);
      final inspect = sql.sqlite3.open('$path.sqlite');
      try {
        inspect.execute("""CREATE TRIGGER interrupt BEFORE INSERT ON message_row
        WHEN new.msg_id=550 BEGIN SELECT RAISE(ABORT,'disk full'); END""");
        expect(
          () => db.openPaged(gateway),
          throwsA(isA<sql.SqliteException>()),
        );
        inspect.execute('DROP TRIGGER interrupt');
        inspect.execute("UPDATE device_state SET snapshot=X'1a80'");
        expect(() => db.openPaged(gateway), throwsFormatException);
        expect(inspect.userVersion, 0);
        db.save(StateChange(state: state(chat(1, [entry(1)]))));
        store = db.openPaged(gateway);
        expect(page().messages.single.msgId, Int64.ONE);
        expect(
          inspect.select('SELECT count(*) n FROM message_row').single['n'],
          1,
        );
      } finally {
        inspect.close();
      }
    },
  );
  test('migration keeps gaps and repairs noncontiguous block tails', () {
    final c = chat(1000, [
      entry(1),
      entry(2),
      entry(999),
      entry(1000)..kind = msg.Kind.KIND_MULTI_BLOCK,
    ]);
    c.blocks.addAll([
      msg.Block(msgId: Int64(1000), blockId: Int64.ZERO, type: 'content'),
      msg.Block(msgId: Int64(1000), blockId: Int64(2), type: 'end'),
    ]);
    migrate(c);
    expect(page().messages.map((e) => e.msgId.toInt()), [999, 1000]);
    expect(page(999).messages, isEmpty);
    expect(store.window(1, target, 999, -1, 50, 2048).$2, isTrue);
    expect(page().blocks.single.blockId, Int64.ZERO);
    final progress = store.bootstrap().header.conversations.single;
    expect(progress.cursor, Int64(1000));
    expect(progress.pendingStreamIds, [Int64(1000)]);
    expect(progress.hasRevocationSeq(), false);
  });
  test(
    'membership, preview, mention and read projections follow committed changes',
    () {
      ConversationState room(int joined) => ConversationState(
        groupId: 'room',
        joinedRevision: Int64(joined),
        cursor: Int64(2),
      );
      final one = entry(1)
        ..content = msg.MessageContent(
          richText: msg.RichTextContent(
            mentionRevision: Int64.ONE,
            nodes: [msg.RichTextNode(mentionUserId: Int64.ONE)],
          ),
        );
      migrate(room(1)..messages.addAll([one, entry(2)]));
      expect(store.summaries(1, -1).$3.single[4], 1);
      expect(store.summaries(1, -1).$3.single[9], 1);
      final old = StoreChat(groupId: 'room', joinedRevision: Int64.ONE);
      expect(store.candidates(1, old, 0, 2), hasLength(2));
      expect(store.previews(1, [(0, 'room', 1)]).single, isNotNull);
      commit(write(room(1)..ownRead = msg.ReadState(readThrough: Int64.ONE)));
      expect(store.summaries(1, 0).$3.single[3], 1);
      expect(store.summaries(1, 0).$3.single[4], 0);
      commit(write(room(2)..messages.add(entry(2))));
      expect(() => store.window(1, old, 0, -1, 50, 2048), throwsStateError);
      expect(store.previews(1, [(0, 'room', 1)]).single, isNull);
      expect(store.summaries(1, 0).$3.single[8], 2);
    },
  );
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
