import 'dart:async';
import 'dart:convert';

import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/core/privacy.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/key/api.pb.dart' as k;
import 'package:airim_desktop/generated/message/api.pb.dart' as msg;
import 'package:airim_desktop/storage/device_database.dart';
import 'package:airim_desktop/storage/private_storage.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart';

import 'device_database_test.dart' show session;

class Secrets implements SecretStore {
  final values = <String, String>{};
  int writes = 0;
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    writes++;
    values[key] = value;
  }
}

class Fixture implements ClientCore, PrivateStorage {
  final db = DeviceDatabase.open('');
  final state = session();
  final chat = ConversationState(peerId: Int64(8));
  final secrets = Secrets();
  late PrivacyController privacy;
  final routes = <String>[];
  String text = 'private text';
  bool fail = false;
  Completer<void>? opening;
  Completer<void>? resume;
  k.ListResponse Function(k.ListRequest)? devices;
  Fixture() {
    state.session.deviceId = 'phone';
    state.conversations.add(chat);
    privacy = PrivacyController(this, secrets);
  }
  @override
  Future<T> privateQuery<T>(PrivateQuery<T> query) async => db.query(query);
  @override
  Stream<RuntimeEvent> get events => const Stream.empty();
  @override
  Future<void> close() async => db.close();
  @override
  Future<List<int>> invoke(String route, GeneratedMessage r) async {
    routes.add(route);
    if (route == 'runtime/Snapshot') return state.writeToBuffer();
    if (route == 'key/List' && (r as k.ListRequest).userId == chat.peerId) {
      return devices!(r).writeToBuffer();
    }
    if (route == 'local/SealText') {
      return SealedText(
        envelopes: [
          for (final b in (r as SealTextRequest).recipients)
            SealedEnvelope(
              recipientDeviceId: b.deviceId,
              ciphertext: [routes.length % 256],
            ),
        ],
      ).writeToBuffer();
    }
    if (route == 'local/OpenText') {
      opening?.complete();
      await resume?.future;
      if (fail) throw StateError('invalid signature');
      return OpenTextResponse(text: text).writeToBuffer();
    }
    return [];
  }

  msg.Entry receive({String? resource, bool link = false}) {
    final e = msg.Entry(
      msgId: Int64.ONE,
      kind: msg.Kind.KIND_ENCRYPTED,
      senderId: chat.peerId,
      content: msg.MessageContent(
        encrypted: msg.EncryptedContent(
          protocol: resource == null && !link
              ? 'airim-sealed-text-v1'
              : 'airim-sealed-media-v1',
          resourceIds: [?resource],
          envelopes: [
            msg.DeviceEnvelope(
              deviceId: 'phone',
              ciphertext: SealedEnvelope(
                sender: k.Bundle(deviceId: 'peer', userId: chat.peerId),
              ).writeToBuffer(),
            ),
          ],
        ),
      ),
    );
    chat.messages.add(e);
    db.save(StateChange(state: state));
    return e;
  }

  Future<void> open() => privacy.decrypt(state, chat, chat.messages);
  PrivateBody? get stored => db.query(
    ReadPrivateBodies(privateScope(state), 8, [
      privateEntry(chat.messages.single),
    ]),
  )[1];
  void restart() {
    privacy = PrivacyController(this, secrets);
    routes.clear();
  }
}

void main() {
  late Fixture f;
  setUp(() async {
    f = Fixture();
    await f.privacy.initialize(f.state);
  });
  tearDown(() async => f.close());

  test(
    'logout during OpenText drops the late plaintext and preserves the envelope',
    () async {
      f.receive();
      f.opening = Completer();
      f.resume = Completer();
      final opening = f.open();
      await f.opening!.future;
      f.privacy.clear();
      f.resume!.complete();
      await opening;
      expect(f.privacy.cleartext, isEmpty);
      expect(f.stored!.text, isNull);
      expect(f.stored!.envelope, isNotNull);
    },
  );

  test(
    'a mislabelled media descriptor never persists a raw file key',
    () async {
      f.receive();
      f.text = jsonEncode({
        'version': 1,
        'type': 'media',
        'resource': 'test',
        'key': 'fixture',
      });
      await f.open();
      expect(f.stored!.text, isNull);
      expect(f.privacy.cleartext, isEmpty);
      f.text = '{ordinary text';
      await f.open();
      expect(f.stored!.text, f.text);
      final revoked = msg.Entry(
        msgId: Int64.ONE,
        senderId: f.chat.peerId,
        revokedAtMs: Int64(80),
      );
      await f.privacy.decrypt(f.state, f.chat, [revoked], history: true);
      expect(f.stored!.text, isNull);
      expect(f.privacy.cleartext, isEmpty);
    },
  );

  test(
    'failure keeps an envelope, success replaces it, restart reads without keys or RPC',
    () async {
      final e = f.receive();
      f.fail = true;
      await f.open();
      expect(f.stored!.text, isNull);
      expect(f.stored!.envelope, isNotNull);
      expect(f.privacy.cleartext, isEmpty);
      f.fail = false;
      await f.open();
      expect(f.stored!.text, f.text);
      expect(f.stored!.envelope, isNull);
      f.restart();
      f.secrets.values.clear();
      await f.open();
      expect(f.privacy.cleartext[f.privacy.cacheKey(f.chat, e)], f.text);
      expect(f.routes, isEmpty);
      e.revokedAtMs = Int64(5);
      f.db.save(StateChange(state: f.state));
      await f.open();
      expect(f.privacy.cleartext, isEmpty);
      expect(f.stored!.text, isNull);
    },
  );

  test(
    'revocation during OpenText prevents a late write and display',
    () async {
      final e = f.receive();
      f.opening = Completer();
      f.resume = Completer();
      final opening = f.open();
      await f.opening!.future;
      e.revokedAtMs = Int64(10);
      f.db.save(StateChange(state: f.state));
      f.resume!.complete();
      await opening;
      expect(f.stored!.revoked, 10);
      expect(f.privacy.cleartext, isEmpty);
    },
  );

  test(
    'private links reopen locally; unselected devices never materialize text',
    () async {
      final e = f.receive(link: true);
      f.text = jsonEncode({
        'type': 'link',
        'version': 1,
        'link': base64Encode(
          msg.LinkContent(url: 'https://example.invalid/').writeToBuffer(),
        ),
      });
      await f.open();
      expect(jsonDecode(f.stored!.text!), jsonDecode(f.text));
      f.restart();
      await f.open();
      expect(f.routes, isEmpty);
      f.state.session.deviceId = 'second';
      e.clearContent();
      await f.open();
      expect(f.privacy.cleartext, isEmpty);
      expect(f.privacy.failures.values.single, DecryptionFailure.notRecipient);
    },
  );

  test('media key is separate and bound to the device and resource', () async {
    final key = MediaKey(
      key: List.filled(32, 42),
      noncePrefix: List.filled(8, 3),
      contextId: List.filled(16, 4),
    ).writeToBuffer();
    final resource = 'a_${'b' * 32}';
    final e = f.receive(resource: resource);
    f.text = jsonEncode({
      'type': 'media',
      'version': 1,
      'resource': resource,
      'name': 'offline.png',
      'mime': 'image/png',
      'size': 44,
      'kind': msg.Kind.KIND_IMAGE.value,
      'key': base64Encode(key),
    });
    await f.open();
    final row = f.stored!;
    expect(jsonDecode(row.text!)['name'], 'offline.png');
    expect(jsonDecode(row.text!).containsKey('key'), isFalse);
    expect(row.mediaKey, isNotNull);
    expect(row.mediaKey, isNot(equals(key)));
    expect(row.envelope, isNull);
    f.restart();
    await f.open();
    expect(
      jsonDecode(f.privacy.cleartext.values.single)['key'],
      base64Encode(key),
    );
    expect(f.routes, isEmpty);
    e.revokedAtMs = Int64(20);
    f.db.save(StateChange(state: f.state));
    expect(f.stored!.mediaKey, isNull);
  });
}
