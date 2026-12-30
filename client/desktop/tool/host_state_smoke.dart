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
  final library = File(args.single).absolute.path;
  await run(library, false);
  await run(library, true);
}

Future<void> run(String library, bool paged) async {
  final scratch = await Directory.systemTemp.createTemp('airim-host-check-');
  final state = '${scratch.path}/device.pb';
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final url = 'http://127.0.0.1:${server.port}';
  final now = DateTime.now().millisecondsSinceEpoch;
  bool blocked = true;
  int prefs = 0;
  final attempts = <Map<String, dynamic>>[];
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
    await c.invoke('runtime/SetActive', RuntimeActive(active: false));
    return c;
  }

  var core = await open();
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
    stdout.writeln(
      'PASS Flutter SQLite host (paged=$paged), typed rejection, restart, same-ID retry and confirmation',
    );
  } finally {
    await core.close();
    await server.close(force: true);
    await scratch.delete(recursive: true);
  }
}
