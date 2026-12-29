// Two real FFI runtimes and SQLite hosts. Only the HTTP services are fixtures.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:fixnum/fixnum.dart';

Future<void> main(List<String> args) async {
  final library = File(args.single).absolute.path;
  final root = await Directory.systemTemp.createTemp('airim-outbox-');
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final origin = 'http://127.0.0.1:${server.port}';
  final put = Completer<void>(), release = Completer<void>();
  final first = Completer<void>(), confirm = Completer<void>();
  final history = <Map<String, dynamic>>[];
  final now = DateTime.now().millisecondsSinceEpoch;
  final key = Random.secure();
  String bytes(int size) =>
      base64Encode(List.generate(size, (_) => key.nextInt(256)));
  final credentials = <int, String>{7: bytes(32), 8: bytes(32)};
  const resource = 'a_0123456789abcdef0123456789abcdef';
  final asset = {
    'resource_id': resource,
    'file_id': resource,
    'size': 4,
    'file_size': 4,
    'chunk_size': 196592,
    'mode': 1,
  };
  server.listen((req) async {
    if (req.method == 'PUT') {
      await req.drain<void>();
      put.complete();
      await release.future;
      req.response.headers.set('ETag', '"fixture"');
      await req.response.close();
      return;
    }
    final text = await utf8.decoder.bind(req).join();
    final data = text.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(text) as Map<String, dynamic>;
    final reply = <String, dynamic>{};
    switch (req.uri.path) {
      case '/api/user/Login':
        final id = int.parse(data['account'] as String);
        reply.addAll({
          'session_token': credentials[id],
          'expires_at': now ~/ 1000 + 3600,
          'profile': {'id': id, 'name': 'user-$id'},
          'device_id': 'fixture-$id',
          'device_key': bytes(32),
          'mqtt_topic': 'fixture',
          'mqtt_url': 'ws://127.0.0.1:${server.port}/mqtt',
        });
      case '/api/user/GetConversationPreferences':
        reply['preferences'] = {'e2ee': false};
      case '/api/media/PreUpload':
        reply.addAll({
          'asset': asset,
          'upload_id': 'fixture',
          'upload_deadline': now ~/ 1000 + 300,
          'expires_at': now ~/ 1000 + 60,
          'aes_key': bytes(32),
          'encryption': {
            'version': 1,
            'plaintext_chunk_size': 196592,
            'nonce_prefix': bytes(8),
            'context_id': bytes(16),
          },
          'parts': [
            {
              'number': 1,
              'size': 20,
              'upload_url':
                  '$origin/part?X-Amz-Signature=test&X-Amz-Algorithm=AWS4-HMAC-SHA256&uploadId=fixture&partNumber=1',
            },
          ],
        });
      case '/api/message/Send':
        final entry = {
          'sender_id': 7,
          'msg_id': history.length + 1,
          'sent_at_ms': now,
          'kind': data['kind'],
          'content': data['content'],
        };
        history.add(entry);
        if (history.length == 1) {
          first.complete();
          await confirm.future;
        }
        reply['message'] = {...entry, 'client_msg_id': data['client_msg_id']};
      case '/api/message/ListConversations':
        if (req.headers.value('IM_SESSION_ID') == credentials[8]) {
          reply['conversations'] = [
            {
              'peer_id': 7,
              'latest_msg_id': history.length,
              'latest_revocation_seq': 0,
            },
          ];
        }
      case '/api/message/Sync':
        reply['messages'] = history
            .skip(int.parse('${data['after'] ?? 0}'))
            .toList();
        reply['cursor'] = history.length;
      case '/api/message/ConfirmSync':
        reply['synced_through'] = data['synced_through'];
    }
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(reply));
    await req.response.close();
  });
  final clients = <NativeCore>[];
  const limit = Duration(seconds: 5);
  try {
    for (final id in credentials.keys) {
      final client = await NativeCore.open(
        library,
        origin,
        '${root.path}/$id.pb',
      );
      clients.add(client);
      await client.invoke('runtime/SetActive', RuntimeActive(active: false));
      await client.invoke(
        'runtime/Login',
        RuntimeCredentials(account: '$id', password: bytes(8)),
      );
    }
    final sender = clients.first, recipient = clients.last;
    final grant = media.BeginUploadRequest(
      requestId: 'upload-test',
      size: Int64(4),
      filename: 'demo.pdf',
      mediaType: 'application/pdf',
      mode: media.Mode.MODE_SERVER_ENCRYPTED,
    );
    await sender.invoke('media/PreUpload', grant);
    final chunk = sender.invoke(
      'media/UploadChunk',
      media.UploadChunkRequest(
        resourceId: resource,
        index: Int64.ZERO,
        data: [1, 2, 3, 4],
      ),
    );
    await Future.any([put.future, chunk]).timeout(limit);
    Future<List<int>> send(String text) => sender.invoke(
      'runtime/Send',
      msg.SendRequest(
        peerId: Int64(8),
        clientMsgId: text,
        kind: msg.Kind.KIND_TEXT,
        content: msg.MessageContent(text: msg.TextContent(text: text)),
      ),
    );
    final a = send('first');
    await Future.any([first.future, a]).timeout(limit);
    await send('second').timeout(limit);
    final meter = UploadProgress.fromBuffer(
      await sender
          .invoke(
            'runtime/ControlUpload',
            UploadControl(
              sessionToken: credentials[7],
              requestId: grant.requestId,
            ),
          )
          .timeout(limit),
    );
    if (meter.transferredBytes != Int64(20) || meter.totalBytes != Int64(20)) {
      throw StateError('Incorrect PUT progress');
    }
    await recipient.invoke('runtime/Sync', Empty()).timeout(limit);
    Future<RuntimeState> snapshot(NativeCore c) async =>
        RuntimeState.fromBuffer(await c.invoke('runtime/Snapshot', Empty()));
    final messages = (await snapshot(recipient)).conversations.single.messages;
    if (messages.map((m) => m.content.text.text).join(',') != 'first,second') {
      throw StateError('Receiver did not see both messages');
    }
    confirm.complete();
    await a.timeout(limit);
    final saved = await snapshot(sender);
    if (saved.pendingSends.isNotEmpty ||
        saved.conversations.single.cursor != Int64(2)) {
      throw StateError('Lost late ack');
    }
    release.complete();
    await chunk.timeout(limit);
    stdout.writeln(
      'PASS two native runtimes: both messages received before slow PUT and first ACK were released',
    );
  } finally {
    if (!confirm.isCompleted) confirm.complete();
    if (!release.isCompleted) release.complete();
    for (final client in clients) {
      await client.close();
    }
    await server.close(force: true);
    await root.delete(recursive: true);
  }
}
