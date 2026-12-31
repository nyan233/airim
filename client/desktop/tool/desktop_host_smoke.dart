import 'dart:convert';
import 'dart:io';
import 'package:airim_desktop/core/desktop_cache.dart';
import 'package:airim_desktop/core/desktop_core.dart';
import 'package:airim_desktop/generated/client/desktop_ipc.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/storage/avatar_store.dart';
import 'package:airim_desktop/storage/device_database.dart';
import 'package:airim_desktop/storage/private_storage.dart';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:path/path.dart' as p;

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

Future<void> main(List<String> args) async {
  const gateway = 'http://127.0.0.1:1';
  final dir = Platform.environment['AIRIM_SUPPORT_DIR']!;
  final path = Platform.environment['AIRIM_STATE']!;
  if (args.single == 'reopen') {
    final device = DeviceDatabase.open(path);
    try {
      final store = device.openPaged(gateway);
      final chat = store.bootstrap().header.conversations.single;
      check(
        chat.cursor == Int64(2) && chat.messages.isEmpty,
        'old host could not read Go progress',
      );
      check(store.summaries(7, -1).$3.single[3] == 2, 'unread counter changed');
    } finally {
      device.close();
    }
    return;
  }
  final host = await DesktopCore.connect();
  try {
    final scope = sha256.convert(utf8.encode('$gateway/7/test')).toString();
    final legacy = AvatarStore(
      () async => Directory(p.join(dir, 'media-cache', scope)),
    );
    final key = sha256.convert(utf8.encode('avatar')).toString();
    final now = DateTime.now()
        .subtract(const Duration(days: 14))
        .millisecondsSinceEpoch;
    final jpeg = await File(p.join(dir, 'preview.jpg')).readAsBytes();
    await legacy.bind(8, (key: key, file: 'old', updated: 1, confirmed: now));
    await legacy.put(key, jpeg, now);
    await legacy.close();
    await host.attach(DesktopAttach(support: dir, gateway: gateway), path);
    final lock = File('$path.sqlite.writer').openSync(mode: FileMode.append);
    try {
      var denied = false;
      try {
        lock.lockSync(FileLock.exclusive);
      } on FileSystemException {
        denied = true;
      }
      check(denied, 'Dart acquired the Go writer lock');
    } finally {
      lock.closeSync();
    }
    final state = RuntimeState.fromBuffer(
      await host.invoke('runtime/Metadata', Empty()),
    );
    check(
      state.ownerId == Int64(7) &&
          state.session.sessionToken.isNotEmpty &&
          state.session.sessionToken != 'fixture' &&
          state.session.deviceKey.isEmpty,
      'credential projection',
    );
    final scopeKey = privateScope(state);
    await host.privateQuery(
      WritePrivateRecord(scopeKey, 'test/local', Uint8List.fromList([1, 2, 3])),
    );
    final box = await host.privateQuery(
      ReadPrivateRecord(scopeKey, 'test/local'),
    );
    check(box?.length == 3 && box?[1] == 2, 'offline vault IPC');
    await host.privateQuery(WritePrivateRecord(scopeKey, 'test/local', null));
    check(
      await host.privateQuery(ReadPrivateRecord(scopeKey, 'test/local')) ==
          null,
      'vault record removal',
    );
    final result = await host.summaries(7, -1);
    final header = ConversationState.fromBuffer(
      result.$3.single[2] as List<int>,
    );
    check(
      (await host.window(7, header)).$4.messages.single.msgId == Int64.ONE,
      'legacy window',
    );
    final store = DesktopAvatars(DesktopCache(host, scope));
    final lookup = await store.lookup(List.generate(64, (i) => i + 1));
    check(lookup[8]?.key == key, 'legacy binding');
    final row = await store.read(key, now);
    check(
      row?.$2 == now && sha256.convert(row!.$1) == sha256.convert(jpeg),
      'avatar migration',
    );
    await store.clear();
    check(await store.read(key, now) == null, 'avatar clear');
    await store.close();
  } finally {
    await host.close();
  }
}
