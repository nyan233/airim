// Run with a matching shared library. No production account or server needed.
import 'dart:io';
import 'package:airim_desktop/core/chat_model.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/secret_store.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/google/protobuf/empty.pb.dart';
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:airim_desktop/storage/device_database.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

class _Offline implements SecretStore {
  @override
  Future<String?> read(String key) async => throw StateError('offline');
  @override
  Future<void> write(String key, String value) async =>
      throw StateError('offline');
}

const _gateway = 'http://127.0.0.1:1';
RuntimeState fixture() => RuntimeState(
  gatewayEndpoint: _gateway,
  deviceInstanceId: 'fixture',
  ownerId: Int64.ONE,
  session: user.AuthResponse(
    profile: user.Profile(id: Int64.ONE),
    deviceId: 'local',
    sessionToken: 'fixture',
  ),
  conversations: [
    for (final peer in [2, 3])
      ConversationState(
        peerId: Int64(peer),
        cursor: Int64(600),
        messages: [
          for (var i = 1; i <= 600; i++)
            msg.Entry(
              msgId: Int64(i),
              senderId: Int64(peer),
              kind: msg.Kind.KIND_TEXT,
              content: msg.MessageContent(
                text: msg.TextContent(text: '$peer/$i'),
              ),
            ),
        ],
      ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final mobile in [false, true]) {
    test('native SQLite paging, mobile=$mobile', () async {
      final dir = Directory.systemTemp.createTempSync('airim-pages-');
      final path = '${dir.path}/state.pb';
      addTearDown(() => dir.deleteSync(recursive: true));
      final old = DeviceDatabase.open(path);
      old.save(StateChange(state: fixture()));
      old.close();
      final lib = File(
        const String.fromEnvironment(
          'AIRIM_PAGED_LIBRARY',
          defaultValue: 'native/airim.dll',
        ),
      ).absolute.path;
      final core = await NativeCore.open(lib, '$_gateway/', path, paged: true);
      await core.invoke('runtime/SetActive', RuntimeActive(active: false));
      final m = ChatModel(
        core,
        mobile: mobile,
        secretStore: _Offline(),
        mediaDirectory: () async => dir,
      );
      addTearDown(() async {
        await m.shutdown();
        m.dispose();
      });
      await m.refresh();
      expect(m.paged, isTrue);
      expect(m.totalUnread, 1200);
      expect(m.state.conversations.expand((c) => c.messages), isEmpty);
      await expectLater(
        core.invoke('runtime/Snapshot', Empty()),
        throwsA(anything),
      );
      final a = m.state.conversations.firstWhere((c) => c.peerId == Int64(2));
      final b = m.state.conversations.firstWhere((c) => c.peerId == Int64(3));
      Future<void> open(ConversationState chat) =>
          m.select(chat, markAsRead: false);
      final size = mobile ? 30 : 50;
      final cap = mobile ? 90 : 250;
      await open(a);
      expect(m.active!.messages.length, size);
      expect(m.active!.messages.last.content.text.text, '2/600');
      for (int i = 1; i <= 7; i++) {
        await m.history(m.active!);
        expect(m.active!.messages.first.msgId, Int64(601 - (i + 1) * size));
        expect(m.active!.messages.length, lessThanOrEqualTo(cap));
      }
      expect(m.hasNewer, isTrue);
      final last = m.active!.messages.last.msgId;
      await m.newerMessages(m.active!);
      expect(m.active!.messages.last.msgId, last + Int64(size));
      await m.around(m.active!, Int64(52));
      expect(m.active!.messages.any((e) => e.msgId == Int64(52)), isTrue);
      m.rememberPosition(a, Int64(52));
      await open(b);
      expect(m.conversations.expand((c) => c.messages).length, size);
      await open(a);
      expect(m.active!.messages.any((e) => e.msgId == Int64(52)), isTrue);
      await m.latestMessages(m.active!);
      expect(m.active!.messages.last.msgId, Int64(600));
      expect(m.hasNewer, isFalse);
      await Future.wait([open(a), open(b)]);
      expect(m.active!.peerId, Int64(3));
      expect(m.active!.messages.last.content.text.text, '3/600');
      expect(m.unread(a), 600);
      final notice = await m.withNotice(
        a,
        Int64(500),
        (c) => c.messages.map((e) => e.msgId.toInt()).toList(),
      );
      expect(notice, [500, 600]);
      await m.setActive(false, suspend: true);
      expect(m.conversations.expand((c) => c.messages), isEmpty);
      m.releaseConversation('p:3');
      expect(m.active, isNull);
    });
  }
}
