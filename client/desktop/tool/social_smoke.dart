import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/generated/bot/api.pb.dart' as bot;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:fixnum/fixnum.dart';

void check(bool condition, String reason) {
  if (!condition) throw StateError(reason);
}

/// Exercise Dart -> packaged C ABI -> Go -> a loopback fixture, with no real account.
Future<void> verifySocial(
  String library, {
  Future<void> Function(ClientCore)? exerciseUI,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final profile = {'id': 12, 'name': '苏木', 'signature': '周末去看海'};
  final proof = base64Encode(List.generate(32, (i) => (251 + i) % 256));
  final relation = {
    'peer_id': 12,
    'requested_by': 7,
    'application_version': 1,
    'state': 2,
    'accepted_at_ms': now * 1000,
    'can_greet': true,
  };
  var applied = false, scanned = false, authorized = false;
  server.listen((req) async {
    final raw = await utf8.decoder.bind(req).join();
    final body = raw.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final response = <String, dynamic>{};
    final session = req.headers.value('IM_SESSION_ID') == 'fixture';
    switch (req.uri.path) {
      case '/api/user/Login':
        response.addAll({
          'session_token': 'fixture',
          'expires_at': now + 3600,
          'profile': {'id': 7, 'name': '林叶'},
          'device_id': 'demo',
          'device_key': 'demo',
          'mqtt_topic': 'demo',
          'mqtt_url': 'ws://127.0.0.1:${server.port}/mqtt',
          'contact_issuer': 'fixture-server',
        });
      case '/api/user/IssueContactQR':
        response['code'] = {
          'version': 1,
          'purpose': 'airim.contact',
          'issuer': 'fixture-server',
          'user_id': 12,
          'generated_at': now,
          'expires_at': now + 300,
          'proof': proof,
        };
      case '/api/user/ResolveContactQR':
        scanned = session && body['code']['proof'] == proof;
        response['profile'] = profile;
      case '/api/user/SearchProfiles':
        response['profiles'] = [profile];
      case '/api/user/GetProfile':
        response['profile'] = profile;
      case '/api/contact/Apply':
        applied =
            session &&
            body['contact_id'] == 12 &&
            body['request_id'].toString().length >= 16;
        response['contact'] = {'peer_id': 12, 'state': 1};
      case '/api/contact/List':
        if (body['state'] == 2) response['contacts'] = [relation];
      case '/api/bot/GetBot':
        response['bot'] = {
          'bot_id': 'test',
          'name': '翻译助手',
          'username': 'translate',
          'merchant': '测试商户',
        };
      case '/api/bot/ListMarket':
        authorized =
            session &&
            body['query'] == '翻译' &&
            !body.containsKey('session_token');
        response['bots'] = [
          {'bot_id': 'test', 'name': '翻译助手', 'username': 'translate'},
        ];
      case '/api/message/ListBlocks':
        response['last_block_id'] = 1;
        response['blocks'] = [
          {
            'msg_id': 28,
            'block_id': 0,
            'type': 'content',
            'kind': 1,
            'content': {
              'text': {'text': '你好'},
            },
          },
          {'msg_id': 28, 'block_id': 1, 'type': 'end'},
        ];
    }
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(response));
    await req.response.close();
  });
  try {
    final core = await NativeCore.open(
      library,
      'http://127.0.0.1:${server.port}',
      '',
    );
    try {
      await core.invoke('runtime/SetActive', RuntimeActive(active: false));
      await core.invoke(
        'runtime/Login',
        RuntimeCredentials(account: 'demo', password: 'fixture'),
      );
      final qr = RuntimeContactImage.fromBuffer(
        await core.invoke('runtime/ContactQR', user.IssueContactQRRequest()),
      );
      check(qr.image.isNotEmpty && qr.image.first == 137, 'missing PNG');
      final empty = user.ProfileResponse.fromBuffer(
        await core.invoke(
          'runtime/ScanContactFrame',
          RuntimeContactImage(image: [1, 2]),
        ),
      );
      check(!empty.hasProfile() && !scanned, 'unreadable frame was submitted');
      final camera = user.ProfileResponse.fromBuffer(
        await core.invoke('runtime/ScanContactFrame', qr),
      );
      check(scanned && camera.profile.id == Int64(12), 'binary camera QR');
      scanned = false;
      final resolved = user.ProfileResponse.fromBuffer(
        await core.invoke('runtime/ScanContactQR', qr),
      );
      check(
        scanned && resolved.profile.name == '苏木',
        'binary contact QR round trip',
      );
      final target = RuntimeContactTarget(ownerId: Int64(7), peerId: Int64(12));
      final preview = RuntimeContactPreview.fromBuffer(
        await core.invoke('runtime/ContactProfile', target),
      );
      check(
        preview.profile.signature == '周末去看海' && !applied,
        'preview must be read-only',
      );
      final result = contact.ContactResponse.fromBuffer(
        await core.invoke('runtime/ApplyContact', target),
      );
      check(
        applied && result.contact.state == contact.State.STATE_PENDING,
        'apply',
      );
      await core.invoke('runtime/RefreshContacts', Empty());
      Future<RuntimeState> snapshot() async => RuntimeState.fromBuffer(
        await core.invoke('runtime/Snapshot', Empty()),
      );
      check(
        (await snapshot()).greetings.single.peerId == target.peerId,
        'missing greeting',
      );
      await core.invoke('runtime/OpenPrivateChat', target);
      check(
        (await snapshot()).greetings.isEmpty,
        'greeting persisted after opening chat',
      );
      final bots = bot.BotsResponse.fromBuffer(
        await core.invoke('bot/ListMarket', bot.MarketRequest(query: '翻译')),
      );
      check(
        authorized && bots.bots.single.username == 'translate',
        'bot gateway route',
      );
      final read = msg.BlocksResponse.fromBuffer(
        await core.invoke(
          'runtime/ReadBlocks',
          msg.MessageRequest(peerId: Int64(9), msgId: Int64(28)),
        ),
      );
      check(
        read.blocks.first.content.text.text == '你好' &&
            read.blocks.last.type == 'end',
        'stream content',
      );
      check(
        (await snapshot()).conversations.single.blocks.length == 2,
        'missing snapshot blocks',
      );
      if (exerciseUI != null) await exerciseUI(core);
    } finally {
      await core.close();
    }
  } finally {
    await server.close(force: true);
  }
}

Future<void> main(List<String> args) async {
  await verifySocial(File(args.single).absolute.path);
  stdout.writeln(
    'PASS: binary QR, contact preview, application, greeting, bot market and streamed history',
  );
}
