import 'dart:async';
import 'dart:io';
import 'package:airim_desktop/core/call_settings.dart';
import 'package:airim_desktop/core/native_plugins.dart';
import 'package:media_kit/media_kit.dart' show Player;
import 'package:flutter_webrtc/flutter_webrtc.dart' show RTCVideoRenderer;
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/secret_store.dart';
import 'package:airim_desktop/core/platform_state.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/group/api.pb.dart' as room;
import 'package:airim_desktop/ui/app.dart';
import 'package:airim_desktop/ui/conversation_pane.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

// Run only as a dedicated Flutter release target. Each directory is an
// isolated synthetic installation. First run seeds v1 and exits, the next
// measures migration and the subsequent runs measure normal starts.
class Secrets implements SecretStore {
  @override
  Future<String?> read(String key) async => throw StateError('offline');
  @override
  Future<void> write(String key, String value) async =>
      throw StateError('offline');
}

const mobileTag = 'M100K_AIR';
const paged = bool.fromEnvironment('AIRIM_BENCH_PAGED', defaultValue: true);
final mode =
    Platform.environment['AIRIM_BENCH_MODE'] ??
    const String.fromEnvironment('AIRIM_BENCH_MODE', defaultValue: 'many');
final hot = mode == 'hot';
final chats = hot
    ? 1
    : mode == 'wide'
    ? 1000
    : 20;
final length = mode == 'small' ? 1000 : 100000 ~/ chats;
final root = Platform.environment['PROBE'] ?? Directory.systemTemp.path;
final dir = Directory('$root/airim-bench-$mode-${paged ? 'v2' : 'v1'}');
final gateway = 'http://127.0.0.1:1';
final path = '${dir.path}/synthetic.pb';
final ready = File('${dir.path}/ready');
Future<void> wait(int ms) => Future.delayed(Duration(milliseconds: ms));
Future<void> mark(String phase, [String info = '-']) async {
  final line = '$mobileTag $phase $info';
  if (Platform.isAndroid) {
    debugPrintSynchronously(line);
  } else {
    for (var n = 0; n < 5; n++) {
      try {
        File(
          '$root/samples',
        ).writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
        break;
      } on FileSystemException {
        await wait(5);
      }
    }
  }
  await wait(Platform.isAndroid ? 1300 : 450);
}

RuntimeState fixture() => RuntimeState(
  gatewayEndpoint: gateway,
  deviceInstanceId: 'synthetic',
  ownerId: Int64(7),
  session: user.AuthResponse(
    sessionToken: 'fixture',
    deviceId: 'test',
    expiresAt: Int64.ZERO,
    profile: user.Profile(id: Int64(7), name: '测试账号'),
  ),
  conversations: [
    for (int j = 0; j < chats; j++)
      ConversationState(
        groupId: 'g$j',
        cursor: Int64(length),
        confirmedCursor: Int64(length),
        revocationSeq: Int64.ZERO,
        ownRead: msg.ReadState(readThrough: Int64(length)),
        messages: [
          for (int i = 1; i <= length; i++)
            msg.Entry(
              msgId: Int64(i),
              senderId: Int64(7 + i % 2),
              clientMsgId: 'test-$j-$i',
              sentAtMs: Int64(1700000000000 + i * 1500),
              kind: msg.Kind.KIND_TEXT,
              content: msg.MessageContent(
                text: msg.TextContent(text: '对话 $j · 消息 $i'),
              ),
            ),
        ],
      ),
  ],
);
Future<void> main() async {
  try {
    LucideIcons.forceCompileTimeTreeShaking();
    WidgetsFlutterBinding.ensureInitialized();
    if (!{'small', 'many', 'hot', 'wide', 'plugins'}.contains(mode) ||
        hot && !paged) {
      throw StateError('unexpected fixture mode');
    }
    dir.createSync(recursive: true);
    if (!Platform.isAndroid) {
      imageCache.maximumSizeBytes = 24 << 20;
      await windowManager.ensureInitialized();
      await windowManager.waitUntilReadyToShow();
      await windowManager.setSize(const Size(1120, 760));
      await windowManager.setPosition(const Offset(-6000, -4000));
    }
    runApp(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('AirIM 测试'))),
      ),
    );
    if (mode == 'plugins' && Platform.isWindows) {
      await mark('before_plugins');
      await Future.wait([ensureDesktopPlayback(), ensureDesktopPlayback()]);
      final player = Player();
      await player.dispose();
      await mark('playback_ready');
      final settings = CallSettings();
      await Future.wait([
        settings.initializeWebRtc(),
        settings.initializeWebRtc(),
      ]);
      final renderer = RTCVideoRenderer();
      await renderer.initialize();
      await renderer.dispose();
      await mark('rtc_ready');
      exit(0);
    }
    if (!ready.existsSync()) {
      if (File('$path.sqlite').existsSync()) {
        throw StateError('use a fresh fixture directory');
      }
      final db = sql.sqlite3.open('$path.sqlite');
      db.execute(
        'CREATE TABLE IF NOT EXISTS device_state(id INTEGER PRIMARY KEY CHECK(id=1),snapshot BLOB NOT NULL)',
      );
      final payload = fixture().writeToBuffer();
      db.execute('INSERT OR REPLACE INTO device_state VALUES(1,?)', [payload]);
      db.close();
      ready.createSync();
      await mark('seed', 'bytes=${payload.length}');
      exit(0);
    }
    await wait(800);
    await mark('empty');
    final timer = Stopwatch()..start();
    final core = await NativeCore.open(
      nativeLibraryPath(),
      gateway,
      path,
      paged: paged,
    );
    final model = ChatModel(
      core,
      secretStore: Secrets(),
      mediaDirectory: () async => dir,
    );
    await model.refresh();
    model.groups = [
      for (int j = 0; j < chats; j++) room.Group(groupId: 'g$j', name: '会话 $j'),
    ];
    if (model.paged != paged ||
        !model.loggedIn ||
        model.state.conversations.length != chats) {
      throw StateError('invalid start');
    }
    runApp(
      AirimApp(
        model: null,
        startup: (_) => Scaffold(
          body: AnimatedBuilder(
            animation: model,
            builder: (_, _) => Platform.isAndroid
                ? (model.active == null
                      ? const SizedBox.shrink()
                      : ConversationPane(
                          model: model,
                          conversation: model.active!,
                          mobile: true,
                          onInvite: () {},
                          onBack: () {},
                        ))
                : ChatShell(model: model),
          ),
        ),
      ),
    );
    await WidgetsBinding.instance.endOfFrame;
    timer.stop();
    await mark(
      'opened',
      'ms=${timer.elapsedMilliseconds} rows=${model.conversations.fold<int>(0, (n, c) => n + c.messages.length)}',
    );
    final times = <int>[];
    int maxRows = 0;
    if (hot) await model.select(model.conversations.single, markAsRead: false);
    for (var j = 0; j < 60; j++) {
      final id = 'g${j % chats}';
      final chat = model.conversations.firstWhere((e) => e.groupId == id);
      final anchor = Int64(1 + (j * 7919) % length);
      final clock = Stopwatch()..start();
      if (hot) {
        await model.around(chat, anchor);
      } else {
        await model.select(chat, markAsRead: false);
      }
      await WidgetsBinding.instance.endOfFrame;
      times.add(clock.elapsedMicroseconds);
      final active = model.active!;
      final hit = hot
          ? model.messages(active).singleWhere((e) => e.msgId == anchor)
          : model.messages(active).last;
      if (active.groupId != id ||
          hit.msgId != (hot ? anchor : Int64(length)) ||
          hit.content.text.text != '对话 ${j % chats} · 消息 ${hit.msgId}') {
        throw StateError('wrong window $j');
      }
      final rows = model.conversations.fold<int>(
        0,
        (n, c) => n + c.messages.length,
      );
      if (paged &&
          (rows > (Platform.isAndroid ? 30 : 50) ||
              model.state.conversations.any((c) => c.messages.isNotEmpty))) {
        throw StateError('oversized window');
      }
      if (rows > maxRows) maxRows = rows;
      if (j % 20 == 19) {
        await mark(
          'pass${j ~/ 20 + 1}',
          'us=${times.reduce((a, b) => a + b)} rows=$rows',
        );
      }
    }
    times.sort();
    await wait(2800);
    await mark(
      'idle',
      'total_us=${times.reduce((a, b) => a + b)} p50=${times[29]} p95=${times[56]} rows=$maxRows',
    );
    await model.shutdown();
    model.dispose();
    exit(0);
  } catch (e, s) {
    await mark('failed', '$e $s');
    exit(1);
  }
}
