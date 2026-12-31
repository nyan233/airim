import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/client/storage.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:fixnum/fixnum.dart';

void check(bool condition, String reason) {
  if (!condition) throw StateError(reason);
}

Future<void> main(List<String> args) async {
  final library = File(args.first).absolute.path;
  await run(library, false);
  await run(library, true);
  if (args.length >= 2) await upgrade(library, File(args[1]).absolute.path);
  if (args.length >= 3) {
    await run(File(args[2]).absolute.path, true, expectMetadata: false);
  }
}

Future<void> upgrade(String library, String previous) async {
  final scratch = await Directory.systemTemp.createTemp('airim-compat-');
  const gateway = 'http://127.0.0.1:1';
  final path = '${scratch.path}/state.pb';
  Future<NativeCore> open(String lib) =>
      NativeCore.open(lib, gateway, path, paged: true);
  try {
    final old = await open(previous);
    check(old.pages == null, 'old ABI was not negotiated');
    final before = RuntimeState.fromBuffer(
      await old.invoke('runtime/Snapshot', Empty()),
    );
    await old.close();
    final current = await open(library);
    final after = RuntimeState.fromBuffer(
      await current.invoke('runtime/Header', Empty()),
    );
    check(
      before.deviceInstanceId.isNotEmpty &&
          before.deviceInstanceId == after.deviceInstanceId,
      'identity changed across upgrade',
    );
    await current.close();
    var refused = false;
    try {
      final stale = await open(previous);
      await stale.close();
    } on StateError {
      refused = true;
    }
    check(refused, 'allowed old runtime to take over a migrated database');
    final reopened = await open(library);
    final finalState = RuntimeState.fromBuffer(
      await reopened.invoke('runtime/Header', Empty()),
    );
    check(
      finalState.deviceInstanceId == before.deviceInstanceId,
      'legacy reader clobbered the active device',
    );
    await reopened.close();
    stdout.writeln(
      'PASS old ABI fallback, migration, downgrade refusal and reopen',
    );
  } finally {
    await scratch.delete(recursive: true);
  }
}

Future<void> run(
  String library,
  bool paged, {
  bool expectMetadata = true,
}) async {
  final scratch = await Directory.systemTemp.createTemp('airim-host-check-');
  final state = '${scratch.path}/device.pb';
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final url = 'http://127.0.0.1:${server.port}';
  final now = DateTime.now().millisecondsSinceEpoch;
  bool blocked = true;
  int prefs = 0;
  final attempts = <Map<String, dynamic>>[];
  late NativeCore core;
  var catchUp = false, pages = 0, confirmed = 0, reads = 0;
  final scope = StoreChat(peerId: Int64(8));
  Map<String, Object> incoming(int id) => {
    'sender_id': 8,
    'msg_id': id,
    'sent_at_ms': now + id,
    'kind': msg.Kind.KIND_TEXT.value,
    'content': {
      'text': {'text': 'row-$id'},
    },
  };
  server.listen((req) async {
    final data = await utf8.decoder.bind(req).join();
    final body = data.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(data) as Map<String, dynamic>;
    final reply = <String, dynamic>{};
    switch (req.uri.path) {
      case '/api/user/Login':
        reply.addAll({
          'session_token': 'demo-token',
          'expires_at': now ~/ 1000 + 3600,
          'profile': {'id': 7, 'name': '林叶'},
          'device_id': 'fixture-d',
          'device_key': 'fixture-key',
          'mqtt_topic': 'tmp',
          'mqtt_url': 'ws://127.0.0.1:${server.port}/mqtt',
        });
      case '/api/user/GetConversationPreferences':
        prefs++;
        reply['preferences'] = {'blocked': blocked};
      case '/api/message/ListConversations':
        if (catchUp) {
          reply['conversations'] = [
            {
              'id': 1,
              'peer_id': 8,
              'latest_msg_id': 1001,
              'latest_revocation_seq': 0,
            },
          ];
        }
      case '/api/message/GetReadState':
        reads++;
        reply['own'] = {'read_through': 0};
      case '/api/message/MarkRead':
        reply['own'] = {'read_through': 500};
      case '/api/message/Sync':
        final after = int.parse(body['after'].toString());
        if (after < 1001) {
          check(after == 1 + 50 * pages, 'unexpected sync position');
          pages++;
          reply['messages'] = [
            for (var i = after + 1; i <= after + 50; i++) incoming(i),
          ];
          reply['cursor'] = after + 50;
          reply['has_more'] = after + 50 < 1001;
        }
      case '/api/message/ConfirmSync':
        final through = int.parse(body['synced_through'].toString());
        final stored = await core.pages!.read(
          7,
          StoreRequest(
            operation: StoreOperation.STORE_MESSAGE,
            chat: scope,
            messageId: Int64(through),
          ),
        );
        check(
          stored.entries.single.msgId == Int64(through),
          'confirmation before host commit',
        );
        confirmed = through;
        reply['synced_through'] = through;
      case '/api/message/History':
        reply['messages'] = [incoming(1051), incoming(1050)];
        reply['cursor'] = 1050;
        reply['has_more'] = true;
      case '/api/message/Send':
        if (req.headers.value('IM_SESSION_ID') != 'demo-token' ||
            body.containsKey('session_token')) {
          throw StateError('wrong session boundary');
        }
        attempts.add(body);
        if (blocked) {
          reply['status'] = {
            'source': 'message',
            'code': msg.ErrorCode.MESSAGE_FORBIDDEN.value,
            'message': 'sending to this user is not allowed',
          };
        } else {
          reply['message'] = {
            'sender_id': 7,
            'msg_id': 1,
            'sent_at_ms': now + 20,
            'client_msg_id': body['client_msg_id'],
            'kind': body['kind'],
            'content': body['content'],
          };
        }
    }
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(reply));
    await req.response.close();
  });
  Future<NativeCore> open() async {
    final c = await NativeCore.open(library, url, state, paged: paged);
    check((c.pages != null) == paged, 'storage mode');
    if (paged) {
      check(
        c.pages!.incremental == expectMetadata,
        'paged feature negotiation',
      );
    }
    await c.invoke('runtime/SetActive', RuntimeActive(active: false));
    return c;
  }

  core = await open();
  Future<RuntimeState> snapshot() async => RuntimeState.fromBuffer(
    await core.invoke(paged ? 'runtime/Header' : 'runtime/Snapshot', Empty()),
  );
  final send = msg.SendRequest(
    peerId: Int64(8),
    clientMsgId: '000abc00001234567890abcd12345678',
    kind: msg.Kind.KIND_TEXT,
    content: msg.MessageContent(text: msg.TextContent(text: '试发内容，仅供本地测试')),
  );
  Future<void> deny() async {
    try {
      await core.invoke(
        attempts.isEmpty ? 'runtime/Send' : 'runtime/SendOnce',
        send,
      );
      throw StateError('accepted while blocked');
    } on CoreException catch (e) {
      check(
        e.source == 'message' &&
            e.code == msg.ErrorCode.MESSAGE_FORBIDDEN.value,
        'incorrect status $e',
      );
    }
    final s = await snapshot();
    final failure = (await core.failedFor(s)).single;
    check(
      s.pendingSends.isEmpty &&
          s.conversations.isEmpty &&
          failure.blockedByMe &&
          failure.send.clientMsgId == send.clientMsgId,
      'rejected snap',
    );
  }

  try {
    await core.invoke(
      'runtime/Login',
      RuntimeCredentials(account: 'fixture', password: 'fixture'),
    );
    await deny();
    final f = (await core.failedFor(await snapshot())).single;
    check(File('$state.sqlite').existsSync(), 'missing sqlite file');
    await core.close();
    core = await open();
    check(
      (await core.failedFor(await snapshot())).single.send == f.send,
      'lost local failure across restart',
    );
    await deny();
    check(
      (await core.failedFor(await snapshot())).single.createdAtMs ==
          f.createdAtMs,
      'moved local row',
    );
    // Sending and classifying a rejection both read preferences. Only a new
    // request during sync would indicate an automatic retry here.
    final prefsBeforeSync = prefs;
    blocked = false;
    await core.invoke('runtime/Sync', Empty());
    check(
      prefs == prefsBeforeSync && attempts.length == 2,
      'unwanted auto retry',
    );
    await core.invoke('runtime/SendOnce', send);
    check(
      attempts.length == 3 &&
          attempts.every((r) => jsonEncode(r) == jsonEncode(attempts.first)),
      'altered retry payload',
    );
    await core.close();
    core = await open();
    final s = await snapshot();
    final chat = s.conversations.single;
    final entries = paged
        ? (await core.pages!.window(7, chat)).$4.messages
        : chat.messages;
    if (paged) {
      check(
        chat.messages.isEmpty && chat.cursor == Int64.ONE,
        'compact header',
      );
      final row = await core.pages!.read(
        7,
        StoreRequest(
          operation: StoreOperation.STORE_ECHO,
          chat: StoreChat(peerId: chat.peerId),
          clientMsgId: send.clientMsgId,
        ),
      );
      check(row.entries.single.msgId == Int64.ONE, 'indexed echo');
    }
    check(
      (await core.failedFor(s)).isEmpty &&
          s.pendingSends.isEmpty &&
          entries.single.clientMsgId == f.send.clientMsgId,
      'bad final state',
    );
    if (paged && expectMetadata) {
      catchUp = true;
      await core.invoke('runtime/Sync', Empty());
      check(pages == 20 && confirmed == 1001, 'incomplete reconnect');
      await core.invoke(
        'message/History',
        msg.HistoryRequest(
          peerId: scope.peerId,
          beforeMsgId: Int64(1052),
          limit: 2,
        ),
      );
      await core.close();
      core = await open();
      final latest = (await snapshot()).conversations.single;
      check(
        latest.cursor == Int64(1001) &&
            latest.confirmedCursor == Int64(1001) &&
            latest.messages.isEmpty,
        'historical page advanced progress',
      );
      final view = await core.pages!.window(7, latest);
      check(
        view.$4.messages.length == 2 &&
            view.$4.messages.first.msgId == Int64(1050) &&
            view.$2,
        'missing gap',
      );
      check(
        (await core.pages!.summaries(7, -1)).$3.single[3] == 1000,
        'historical records became unread',
      );
      await core.invoke('runtime/Sync', Empty());
      check(pages == 20, 'reconnect downloaded unchanged history');
      final count = reads;
      final metadata = RuntimeState.fromBuffer(
        await core.invoke('runtime/Metadata', Empty()),
      );
      check(
        core.pages!.incremental &&
            metadata.conversations.isEmpty &&
            metadata.ownerId == Int64(7),
        'unexpected metadata',
      );
      final rev = (await core.pages!.summaries(7, -1)).$1;
      await core.invoke(
        'message/MarkRead',
        msg.MarkReadRequest(peerId: scope.peerId, readThrough: Int64(500)),
      );
      await core.invoke('runtime/Sync', Empty());
      final delta = await core.pages!.summaries(7, rev);
      check(
        reads == count &&
            !delta.$2 &&
            delta.$3.length == 1 &&
            delta.$3.single[3] == 501,
        'idle sweep or stale mark',
      );
      final updated = ConversationState.fromBuffer(
        delta.$3.single[2] as List<int>,
      );
      check(
        updated.ownRead.readThrough == Int64(500) && updated.messages.isEmpty,
        'bad header delta',
      );
      check(
        (await core.pages!.summaries(7, delta.$1)).$3.isEmpty,
        'unchanged header returned',
      );
      stdout.writeln(
        'PASS incremental header, immediate MarkRead result and no idle read queries',
      );
      stdout.writeln(
        'PASS 1,000 incoming rows, durable confirmations, history gap and reconnect',
      );
    }
    stdout.writeln(
      'PASS Flutter SQLite host (paged=$paged), typed rejection, restart, same-ID retry and confirmation',
    );
  } finally {
    await core.close();
    await server.close(force: true);
    await scratch.delete(recursive: true);
  }
}
