import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:sqlite3/sqlite3.dart';

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as m;
import '../storage/private_storage.dart';
import 'client_issue.dart';

// Hosts without a persistence callback (e.g. widget fixtures) still exercise
// the same cache and compare-and-set operations as the native host.
final class VolatilePrivateStore implements PrivateStorage {
  final Database _db = sqlite3.openInMemory();
  VolatilePrivateStore() {
    createPrivateTables(_db);
  }
  @override
  Future<T> privateQuery<T>(PrivateQuery<T> query) async => query.run(_db);
  void close() => _db.close();
}

typedef DevicePin = ({String seen, String? verified});

// A per-device storage key, independent of the E2EE wire keys. The record
// name is authenticated, so a row copied to another device or message fails.
class PrivateVault {
  final PrivateStorage storage;
  final String scope;
  final SecretKey _key;
  final _pins = <String, DevicePin>{};
  static final _cipher = AesGcm.with256bits();

  PrivateVault(this.storage, this.scope, String dataKey)
    : _key = SecretKey(base64Decode(dataKey));

  static Future<String> newDataKey() async =>
      base64Encode(await (await _cipher.newSecretKey()).extractBytes());

  List<int> _context(String name) =>
      utf8.encode(jsonEncode(['airim-local-v1', scope, name]));
  Future<Uint8List> protect(String name, List<int> bytes) async {
    final box = await _cipher.encrypt(
      bytes,
      secretKey: _key,
      aad: _context(name),
    );
    return Uint8List.fromList(box.concatenation());
  }

  Future<List<int>> reveal(String name, Uint8List value) => _cipher.decrypt(
    SecretBox.fromConcatenation(
      value,
      nonceLength: _cipher.nonceLength,
      macLength: _cipher.macAlgorithm.macLength,
    ),
    secretKey: _key,
    aad: _context(name),
  );

  Future<Map<String, dynamic>?> read(String name) async {
    final box = await storage.privateQuery(ReadPrivateRecord(scope, name));
    if (box == null) return null;
    return jsonDecode(utf8.decode(await reveal(name, box)))
        as Map<String, dynamic>;
  }

  Future<void> write(String name, Map<String, dynamic>? data) async {
    final value = data == null
        ? null
        : await protect(name, utf8.encode(jsonEncode(data)));
    await storage.privateQuery(WritePrivateRecord(scope, name, value));
  }

  DevicePin? pin(String device) => _pins[device];
  Future<DevicePin?> loadPin(String device) async {
    if (_pins.containsKey(device)) return _pins[device];
    final saved = await read('pin/$device');
    if (saved == null) return _pins[device];
    return _pins.putIfAbsent(
      device,
      () => (
        seen: saved['seen'] as String,
        verified: saved['verified'] as String?,
      ),
    );
  }

  Future<void> savePin(String device, DevicePin pin) async {
    await write('pin/$device', {'seen': pin.seen, 'verified': pin.verified});
    _pins[device] = pin;
  }

  // Called before removing v1 fields from OS storage. Each step can safely
  // repeat after a crash. Never enqueue a legacy seal just because it exists.
  Future<void> migrate(Map<String, dynamic> record, RuntimeState state) async {
    final seen = record['seen'] as Map? ?? {};
    final verified = record['verified'] as Map? ?? {};
    for (final id in {...seen.keys, ...verified.keys}.cast<String>()) {
      if (await loadPin(id) != null) continue;
      await savePin(id, (
        seen: (seen[id] ?? verified[id]) as String,
        verified: verified[id] as String?,
      ));
    }
    final sends = record['sends'] as Map? ?? {};
    final inputs = record['sendInputs'] as Map? ?? {};
    for (final id in sends.keys.cast<String>()) {
      final bytes = base64Decode(sends[id] as String);
      final request = m.SendRequest.fromBuffer(bytes);
      if (request.kind != m.Kind.KIND_ENCRYPTED ||
          request.clientMsgId != id ||
          request.sessionToken.isNotEmpty ||
          inputs[id] is! String) {
        continue;
      }
      final confirmed = state.conversations.any(
        (c) =>
            c.peerId == request.peerId &&
            c.messages.any(
              (e) => e.senderId == state.ownerId && e.clientMsgId == id,
            ),
      );
      if (!confirmed) {
        await storage.privateQuery(
          FindSeal(scope, request.peerId.toInt(), id, (
            input: inputs[id] as String,
            request: bytes,
          )),
        );
      }
    }
  }

  String _file(int peer, int id, String resource) => 'file/$peer/$id/$resource';

  // Never save the original private-media JSON as display text: it contains
  // the raw file key. Store only the supported descriptor fields.
  Future<({String text, Uint8List? key})> bodyForStorage(
    int peer,
    int id,
    m.EncryptedContent sealed,
    String text,
  ) async {
    if (sealed.protocol == 'airim-sealed-text-v1') {
      if (sealed.resourceIds.isNotEmpty) throw ClientIssue.invalidMetadata;
      // The outer v1 protocol and resource list are not signed. An attachment
      // relabelled as text must never expose its file key in SQLite or the UI.
      if (text.trimLeft().startsWith('{')) {
        try {
          final value = jsonDecode(text);
          if (value is Map &&
              value['type'] == 'media' &&
              value['version'] == 1 &&
              value.containsKey('key') &&
              value.containsKey('resource')) {
            throw ClientIssue.badPrivateAttachment;
          }
        } on FormatException {
          // Ordinary text beginning with a brace.
        }
      }
      return (text: text, key: null);
    }
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['version'] != 1) throw ClientIssue.unsupportedProtocol;
    if (data['type'] == 'link' && sealed.resourceIds.isEmpty) {
      final link = data['link'] as String;
      m.LinkContent.fromBuffer(base64Decode(link));
      return (
        text: jsonEncode({'type': 'link', 'version': 1, 'link': link}),
        key: null,
      );
    }
    final resource = data['resource'] as String;
    final kind = data['kind'] as int;
    final size = data['size'] as int;
    if (data['type'] != 'media' ||
        sealed.resourceIds.length != 1 ||
        resource != sealed.resourceIds.single ||
        !RegExp(r'^a_[a-f0-9]{32}$').hasMatch(resource) ||
        size <= 0 ||
        size > 100 * 1024 * 1024 ||
        !{
          m.Kind.KIND_IMAGE,
          m.Kind.KIND_AUDIO,
          m.Kind.KIND_VIDEO,
          m.Kind.KIND_FILE,
        }.contains(m.Kind.valueOf(kind))) {
      throw ClientIssue.badPrivateAttachment;
    }
    final key = base64Decode(data['key'] as String);
    final file = MediaKey.fromBuffer(key);
    if (file.key.length != 32 ||
        file.noncePrefix.length != 8 ||
        file.contextId.length != 16) {
      throw ClientIssue.badPrivateAttachment;
    }
    final display = jsonEncode({
      'version': 1,
      'type': 'media',
      'resource': resource,
      'kind': kind,
      'size': size,
      'name': data['name'] as String,
      'mime': data['mime'] as String,
    });
    return (text: display, key: await protect(_file(peer, id, resource), key));
  }

  Future<String> restoreFile(
    int peer,
    int id,
    String display,
    Uint8List key,
  ) async {
    final data = jsonDecode(display) as Map<String, dynamic>;
    final raw = await reveal(_file(peer, id, data['resource'] as String), key);
    data['key'] = base64Encode(raw);
    return jsonEncode(data);
  }
}
