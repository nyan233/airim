// Dedicated Release target. Use only with the isolated synthetic database from
// message_storage_benchmark.dart. No real gateway or live support path.
import 'dart:async';
import 'dart:io';
import 'dart:ui' show FramePhase, FrameTiming;
import 'package:airim_desktop/main.dart' as app;
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/desktop_core.dart';
import 'package:airim_desktop/generated/client/desktop_ipc.pb.dart';
import 'package:airim_desktop/generated/group/api.pb.dart' as room;
import 'package:airim_desktop/ui/app.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

final root = Platform.environment['AIRIM_SUPPORT_DIR']!;
final output = File('$root/tray.samples');
int now() => DateTime.now().microsecondsSinceEpoch;
void record(String phase, [int? t]) => output.writeAsStringSync(
  '$phase $pid ${t ?? now()}\n',
  mode: FileMode.append,
);

Future<void> main() async {
  if (app.buildGateway != 'http://127.0.0.1:1' ||
      !File('$root/synthetic.marker').existsSync() ||
      File(Platform.environment['AIRIM_STATE']!).absolute.path !=
          File('$root/synthetic.pb').absolute.path) {
    exit(2);
  }
  record('dart');
  try {
    await app.main();
    record('engine');
    await measure();
  } catch (e) {
    record('failed-${e.runtimeType}');
    rethrow;
  }
}

Future<void> measure() async {
  final binding = WidgetsBinding.instance;
  ChatModel? model;
  void inspect(Element e) {
    final w = e.widget;
    if (w is AirimApp) {
      model = w.model;
      return;
    }
    e.visitChildren(inspect);
  }

  for (var i = 0; i < 2000 && model == null; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    binding.rootElement?.visitChildren(inspect);
  }
  final m = model!;
  final host = m.core as DesktopCore;
  final count = m.state.conversations.length;
  if ((count != 20 && count != 1000) || m.myId.toInt() != 7 || !m.paged) {
    throw StateError('Unexpected fixture');
  }
  record('headers-$count');
  m.groups = [
    for (int i = 0; i < count; i++) room.Group(groupId: 'g$i', name: '会话 $i'),
  ];
  var index = 0;
  final watch = <int, String>{};
  binding.addTimingsCallback((List<FrameTiming> frames) {
    for (final frame in frames) {
      final finish = frame.timestampInMicroseconds(
        FramePhase.rasterFinishWallTime,
      );
      final tag = watch.remove(frame.frameNumber);
      if (tag != null) record(tag, finish);
    }
  });
  Future<void> select(String phase) async {
    final restoring = phase == 'ready' && m.selected != null;
    final id = restoring ? m.selected!.substring(2) : 'g${index++ % count}';
    if (restoring) {
      // The product restores the selected window. Don't race it with a
      // synthetic switch or count the empty shell as a completed frame.
      for (var i = 0; i < 1000 && m.active?.messages.isNotEmpty != true; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    } else {
      final c = m.state.conversations.firstWhere((e) => e.groupId == id);
      await m.select(c, markAsRead: false);
    }
    if (m.active?.groupId != id || m.active!.messages.isEmpty) {
      throw StateError('Missing window');
    }
    binding.addPostFrameCallback((_) {
      watch[binding.platformDispatcher.frameData.frameNumber] = phase;
      record('$phase-build');
    });
    binding.scheduleFrame();
    await binding.endOfFrame;
  }

  Future<void> run() async {
    while (!await windowManager.isVisible()) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    await select('ready');
    await Future<void>.delayed(const Duration(milliseconds: 80));
    record('input');
    await select('switched');
  }

  host.windows.listen((w) {
    if (w.action == DesktopWindow_Action.SHOW) {
      record('restore');
      unawaited(run());
    }
  });
  await run();
}
