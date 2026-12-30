// Opt-in. Run only against a disposable test stack with two fresh invitations.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:airim_desktop/core/media_transfers.dart';
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/privacy.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/contact/api.pb.dart' as contact;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/storage/private_storage.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';
import 'package:sqlite3/sqlite3.dart';

import '../tool/native_smoke.dart'
    show MemorySecrets, call, testInvitationCodes;

class CountingCore implements ClientCore, PrivateStorage {
  CountingCore(this.native);
  final NativeCore native;
  final calls = <String>[];
  @override
  Stream<RuntimeEvent> get events => native.events;
  @override
  Future<T> privateQuery<T>(PrivateQuery<T> op) => native.privateQuery(op);
  @override
  Future<List<int>> invoke(String route, GeneratedMessage request) {
    calls.add(route);
    return native.invoke(route, request);
  }

  @override
  Future<void> close() => native.close();
}

void main() {
  final library = Platform.environment['AIRIM_TEST_NATIVE_LIBRARY'];
  final url = Platform.environment['AIRIM_TEST_GATEWAY_URL'];
  test(
    'never concurrent devices exchange offline text, link and file; reopening uses SQLite',
    () async {
      final codes = testInvitationCodes(2);
      final dir = await Directory.systemTemp.createTemp('airim-offline-test-');
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final secrets = [MemorySecrets(), MemorySecrets()];
      String path(int i) => '${dir.path}/$i.pb';
      CountingCore? current;
      addTearDown(() async {
        await current?.close();
        await dir.delete(recursive: true);
      });

      // Always close the previous runtime first, including during registration.
      Future<CountingCore> open(int i, {bool register = false}) async {
        await current?.close();
        final c = CountingCore(await NativeCore.open(library!, url!, path(i)));
        current = c;
        if (register) {
          await c.invoke(
            'runtime/Register',
            RuntimeCredentials(
              account: 'offline_${i}_$stamp',
              password: newMessageId(),
              name: '离线设备 $i',
              invitationCode: codes[i],
            ),
          );
        }
        return c;
      }

      Future<RuntimeState> stateOf(CountingCore c) =>
          call(c, 'runtime/Snapshot', Empty(), RuntimeState.fromBuffer);
      final first = await open(0, register: true);
      final receiver = await stateOf(first);
      final target = receiver.ownerId;
      await PrivacyController(first, secrets[0]).initialize(receiver);
      final second = await open(1, register: true);
      final sender = await stateOf(second);
      final application = await call(
        second,
        'contact/Apply',
        contact.ApplyRequest(contactId: target, requestId: 'friend-$stamp'),
        contact.ContactResponse.fromBuffer,
      );
      final accept = await open(0);
      await accept.invoke(
        'contact/Respond',
        contact.RespondRequest(
          peerId: sender.ownerId,
          accept: true,
          applicationVersion: application.contact.applicationVersion,
        ),
      );

      final a = await open(1);
      await a.invoke('runtime/RefreshContacts', Empty());
      final state = await stateOf(a);
      final pa = PrivacyController(a, secrets[1]);
      final devices = await pa.devices(state, target);
      expect(devices.single.deviceId, receiver.session.deviceId);
      expect(devices.single.online, isFalse);
      a.calls.clear();
      for (var i = 0; i < 10; i++) {
        final request = await pa.seal(
          state,
          target,
          'text-$i',
          'offline $i',
          {},
        );
        await a.invoke('runtime/Send', request);
      }
      expect(a.calls.where((s) => s == 'runtime/Send'), hasLength(10));
      expect(a.calls, isNot(contains('key/List')));
      expect(a.calls, isNot(contains('local/Exchange')));
      final link = msg.LinkContent(
        url: 'https://example.invalid',
        title: '本机链接',
      );
      final descriptor = jsonEncode({
        'type': 'link',
        'version': 1,
        'link': base64Encode(link.writeToBuffer()),
      });
      await a.invoke(
        'runtime/Send',
        await pa.seal(
          state,
          target,
          'link',
          descriptor,
          {},
          mediaPayload: true,
        ),
      );

      final bytes = Uint8List.fromList(List.generate(220001, (i) => i % 251));
      final source = await File('${dir.path}/receipt.bin').writeAsBytes(bytes);
      final ma = MediaTransfers(a, () => state, () async => dir);
      final upload = await ma.prepare(source.path, encrypted: true);
      final file = await ma.upload(upload, (_) {});
      final sealed = await pa.seal(
        state,
        target,
        'file',
        jsonEncode(file.toJson()),
        {},
        mediaPayload: true,
        resourceIds: [file.resourceId],
      );
      await a.invoke('runtime/Send', sealed);
      final receipt = await call(
        a,
        'runtime/Send',
        await pa.seal(state, target, 'recall', '撤回前', {}),
        msg.MessageResponse.fromBuffer,
      );
      await a.invoke(
        'message/Revoke',
        msg.MessageRequest(peerId: target, msgId: receipt.message.msgId),
      );

      Future<Attachment> checkHistory(
        CountingCore client,
        int who, {
        bool offline = false,
      }) async {
        final state = await stateOf(client);
        final p = PrivacyController(client, secrets[who]);
        final chat = state.conversations.single;
        expect(chat.messages, hasLength(13));
        expect(chat.messages.last.revokedAtMs, isNot(Int64.ZERO));
        await p.decrypt(state, chat, chat.messages);
        expect(p.failures, isEmpty);
        expect(p.cleartext, hasLength(12));
        expect(
          p.cleartext.values,
          containsAll(['offline 0', 'offline 9', descriptor]),
        );
        expect(p.cleartext.values, isNot(contains('撤回前')));
        if (offline) {
          expect(client.calls.where((r) => r != 'runtime/Snapshot'), isEmpty);
        }
        final entry = chat.messages[11];
        return Attachment.parse(
          jsonDecode(p.cleartext[p.cacheKey(chat, entry)]!),
          entry.content.encrypted.resourceIds,
        );
      }

      await checkHistory(a, 1);
      final b = await open(0);
      await b.invoke('runtime/Sync', Empty());
      await checkHistory(b, 0);
      final reopened = await open(0);
      final attachment = await checkHistory(reopened, 0, offline: true);
      final sb = await stateOf(reopened);
      final chat = sb.conversations.single;
      final downloaded = await MediaTransfers(
        reopened,
        () => sb,
        () async => dir,
      ).download(chat, chat.messages[11], attachment);
      try {
        expect(await downloaded.readAsBytes(), orderedEquals(bytes));
      } finally {
        await downloaded.delete();
        await downloaded.parent.delete();
      }
      // Reverse the direction without overlapping sessions. Sending and
      // receiving devices must both convert their copies and retire retries.
      final reply = PrivacyController(reopened, secrets[0]);
      final reverse = await reply.devices(sb, sender.ownerId);
      expect(reverse.single.online, isFalse);
      final targetDevice = {reverse.single.deviceId};
      await reopened.invoke(
        'runtime/Send',
        await reply.seal(
          sb,
          sender.ownerId,
          'reply',
          'offline reply',
          targetDevice,
        ),
      );
      await reopened.invoke(
        'runtime/Send',
        await reply.seal(
          sb,
          sender.ownerId,
          'reply-link',
          descriptor,
          targetDevice,
          mediaPayload: true,
        ),
      );
      for (final who in [0, 1]) {
        final device = who == 0 ? reopened : await open(1);
        await device.invoke('runtime/Sync', Empty());
        final state = await stateOf(device);
        final chat = state.conversations.single;
        final controller = PrivacyController(device, secrets[who]);
        await controller.decrypt(state, chat, chat.messages);
        expect(chat.messages, hasLength(15));
        expect(
          controller.cleartext[controller.cacheKey(chat, chat.messages[13])],
          'offline reply',
        );
        expect(
          controller.cleartext[controller.cacheKey(chat, chat.messages[14])],
          descriptor,
        );
      }
      await current!.close();
      for (final who in [0, 1]) {
        final db = sqlite3.open('${path(who)}.sqlite', mode: OpenMode.readOnly);
        try {
          final rows = db.select(
            'SELECT * FROM private_messages WHERE revoked=0 ORDER BY id',
          );
          expect(rows, hasLength(14));
          expect(rows.every((r) => r['envelope'] == null), isTrue);
          expect(rows.first['plaintext'], 'offline 0');
          expect(
            jsonDecode(rows[11]['plaintext'] as String).containsKey('key'),
            isFalse,
          );
          expect(rows[11]['media_key'], isNotNull);
          expect(
            db.select(
              'SELECT * FROM private_messages WHERE revoked>0 AND (plaintext IS NOT NULL OR media_key IS NOT NULL OR envelope IS NOT NULL)',
            ),
            isEmpty,
          );
          final snapshot = RuntimeState.fromBuffer(
            db.select('SELECT snapshot FROM device_state').single['snapshot'],
          );
          expect(snapshot.pendingSends, isEmpty);
          expect(
            snapshot.conversations.single.messages.every(
              (e) => e.content.encrypted.envelopes.isEmpty,
            ),
            isTrue,
          );
          expect(db.select('SELECT * FROM private_seals'), isEmpty);
          expect(db.select('SELECT * FROM failed_messages'), isEmpty);
          expect(secrets[who].values.values.single, isNot(contains('"sends"')));
        } finally {
          db.close();
        }
      }
    },
    skip: library == null || url == null
        ? 'Requires AIRIM_TEST_NATIVE_LIBRARY and isolated gateway'
        : false,
  );
}
