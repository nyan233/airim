import 'dart:convert';
import 'dart:io';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/timeline/api.pb.dart' as pb;

/// Exercise the packaged Go library and JSON wire format without a real account.
Future<void> verifyTimeline(
  String library, {
  Future<void> Function(ClientCore)? exerciseUI,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final post = <String, dynamic>{
    'post_id': 'demo',
    'author_id': 7,
    'published_at_ms': 1000,
    'version': 1,
    'content': {
      'image_text': {
        'text': '来自原生核心',
        'image_ids': ['one', 'two'],
      },
    },
  };
  bool sent = false;
  server.listen((req) async {
    final route = req.uri.path;
    final raw = await utf8.decoder.bind(req).join();
    final result = <String, dynamic>{};
    if (route == '/api/user/Login') {
      result.addAll({
        'session_token': 'fixture',
        'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
        'profile': {'id': 7, 'name': '小林'},
        'device_id': 'demo',
        'device_key': 'demo',
        'mqtt_topic': 'demo',
        'mqtt_url': 'ws://127.0.0.1:${server.port}/mqtt',
      });
    } else if (route.startsWith('/api/timeline/') &&
        req.headers.value('IM_SESSION_ID') == 'fixture') {
      if (route.endsWith('/ListFeed')) result['posts'] = [post];
      if (route.endsWith('/PublishPost')) {
        final data = jsonDecode(raw);
        sent =
            data['request_id'] == 'publish-once' &&
            data['content']?['image_text']?['text'] == '来自原生核心' &&
            !data.containsKey('session_token');
        result['post'] = post;
        post['content'] = data['content'];
      }
      if (route.endsWith('/GetPost')) {
        result['status'] = {
          'source': 'timeline',
          'code': 10001,
          'message': 'post unavailable',
        };
      }
    }
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(result));
    await req.response.close();
  });
  try {
    final core = await NativeCore.open(
      library,
      'http://127.0.0.1:${server.port}',
      '',
    );
    try {
      await core.invoke(
        'runtime/Login',
        RuntimeCredentials(account: 'demo', password: 'fixture'),
      );
      final feed = pb.FeedResponse.fromBuffer(
        await core.invoke('timeline/ListFeed', pb.ListFeedRequest()),
      );
      if (feed.posts.single.content.imageText.imageIds.join(',') != 'one,two') {
        throw StateError('Bad feed');
      }
      await core.invoke(
        'timeline/PublishPost',
        pb.PublishPostRequest(
          requestId: 'publish-once',
          content: feed.posts.single.content,
        ),
      );
      if (!sent) throw StateError('Bad publish payload');
      if (exerciseUI != null) {
        post['content'] = {
          'image_text': {'text': '来自原生核心'},
        };
        await exerciseUI(core);
      }
      try {
        await core.invoke(
          'timeline/GetPost',
          pb.GetPostRequest(postId: 'gone'),
        );
        throw StateError('Missing timeline status');
      } on CoreException catch (e) {
        if (e.source != 'timeline' ||
            e.code != pb.ErrorCode.TIMELINE_POST_UNAVAILABLE.value) {
          rethrow;
        }
      }
    } finally {
      await core.close();
    }
  } finally {
    await server.close(force: true);
  }
}

Future<void> main(List<String> args) async {
  await verifyTimeline(File(args.single).absolute.path);
  stdout.writeln('PASS: timeline session, feed, publish and typed error');
}
