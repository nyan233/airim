import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/key/api.pb.dart' as k;
import '../generated/message/api.pb.dart' as m;
import 'client_issue.dart';
import 'native_core.dart';
import 'secret_store.dart';

export 'secret_store.dart';

enum DecryptionFailure { notRecipient, failed }

class PrivacyController {
  final ClientCore core;
  final SecretStore store;
  PrivacyController(this.core, this.store);
  DeviceKeys? keys;
  k.Bundle? local;
  String? storageKey;
  bool ready = false;
  Map<String, dynamic> record = {};
  final Map<String, String> cleartext = {};
  final Map<String, DecryptionFailure> failures = {};
  final Map<String, List<k.Bundle>> peers = {};
  String fingerprint(k.Bundle b) =>
      b.fingerprint.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  String deviceKey(k.Bundle b) => '${b.userId}/${b.deviceId}';
  bool verified(k.Bundle b) =>
      (record['verified'] as Map?)?[deviceKey(b)] == fingerprint(b);
  bool changed(k.Bundle b) {
    final seen = (record['seen'] as Map?)?[deviceKey(b)];
    return seen != null && seen != fingerprint(b);
  }

  String securityCode(k.Bundle b) {
    final pair = [fingerprint(local!), fingerprint(b)]..sort();
    final hex = sha256
        .convert(utf8.encode('airim-identity-code-v1:${pair.join(':')}'))
        .toString();
    return [
      for (var i = 0; i < hex.length; i += 4) hex.substring(i, i + 4),
    ].join(' ');
  }

  // Several sends can seal and confirm concurrently. Commit snapshots in the
  // order they were taken, including when a previous secure-store write failed.
  Future<void> _writes = Future.value();
  Future<void> save() {
    final key = storageKey!, snapshot = jsonEncode(record);
    final write = _writes.then((_) => store.write(key, snapshot));
    _writes = write.catchError((Object _) {});
    return write;
  }

  Future<List<k.Bundle>> bundles(RuntimeState state, Int64 user) async {
    final result = <k.Bundle>[];
    var after = '';
    do {
      final page = k.ListResponse.fromBuffer(
        await core.invoke(
          'key/List',
          k.ListRequest(userId: user, afterDeviceId: after, limit: 100),
        ),
      );
      result.addAll(page.bundles);
      after = page.nextDeviceId;
    } while (after.isNotEmpty);
    return result;
  }

  Future<void>? _initializing;
  Future<void> initialize(RuntimeState state, {bool publish = true}) async {
    while (_initializing != null) {
      await _initializing;
    }
    final operation = _initialize(state, publish: publish);
    _initializing = operation;
    try {
      await operation;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initialize(RuntimeState state, {bool publish = true}) async {
    final key =
        'airim-private-v1-${sha256.convert(utf8.encode('${state.gatewayEndpoint}/${state.session.profile.id}/${state.session.deviceId}'))}';
    if (storageKey == key && local != null && (!publish || ready)) return;
    clear();
    storageKey = key;
    final raw = await store.read(key);
    record = raw == null
        ? {}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (record['keys'] == null) {
      keys = DeviceKeys.fromBuffer(
        await core.invoke(
          'local/GenerateDeviceKeys',
          GenerateDeviceKeysRequest(),
        ),
      );
      record['keys'] = base64Encode(keys!.writeToBuffer());
      // Persist before publication. A failed write must never publish a lost identity.
      await save();
    } else {
      keys = DeviceKeys.fromBuffer(base64Decode(record['keys'] as String));
    }
    if (record['bundle'] != null) {
      local = k.Bundle.fromBuffer(base64Decode(record['bundle'] as String));
    }
    if (!publish) {
      if (local == null) throw ClientIssue.missingPrivateKey;
      return;
    }
    final own = await bundles(state, state.session.profile.id);
    k.Bundle? existing;
    for (final b in own) {
      if (b.deviceId == state.session.deviceId) existing = b;
    }
    if (existing != null) {
      if (existing.revoked) throw ClientIssue.deviceRevoked;
      final proposed = k.PublishRequest.fromBuffer(
        await core.invoke(
          'local/BuildPublishRequest',
          BuildPublishRequest(
            keys: keys,
            userId: state.session.profile.id,
            deviceId: state.session.deviceId,
            expectedVersion: existing.version - Int64.ONE,
            sessionToken: state.session.sessionToken,
          ),
        ),
      );
      if (base64Encode(proposed.identityPublicKey) !=
              base64Encode(existing.identityPublicKey) ||
          base64Encode(proposed.agreementPublicKey) !=
              base64Encode(existing.agreementPublicKey)) {
        throw ClientIssue.identityMismatch;
      }
      local = existing;
    } else {
      final publish = k.PublishRequest.fromBuffer(
        await core.invoke(
          'local/BuildPublishRequest',
          BuildPublishRequest(
            keys: keys,
            userId: state.session.profile.id,
            deviceId: state.session.deviceId,
            sessionToken: state.session.sessionToken,
          ),
        ),
      );
      local = k.BundleResponse.fromBuffer(
        await core.invoke('key/Publish', publish),
      ).bundle;
    }
    record['bundle'] = base64Encode(local!.writeToBuffer());
    await save();
    ready = true;
  }

  Future<List<k.Bundle>> devices(RuntimeState state, Int64 peer) async {
    await initialize(state);
    final list = (await bundles(state, peer)).where((b) => !b.revoked).toList();
    record['seen'] ??= <String, dynamic>{};
    for (final b in list) {
      await core.invoke(
        'local/VerifyBundle',
        VerifyBundleRequest(bundle: b, userId: peer, deviceId: b.deviceId),
      );
      (record['seen'] as Map).putIfAbsent(deviceKey(b), () => fingerprint(b));
    }
    await save();
    peers['$peer'] = list;
    return list;
  }

  Future<void> trust(k.Bundle b, bool checked) async {
    record['verified'] ??= <String, dynamic>{};
    if (checked) {
      (record['verified'] as Map)[deviceKey(b)] = fingerprint(b);
      record['seen'] ??= <String, dynamic>{};
      (record['seen'] as Map)[deviceKey(b)] = fingerprint(b);
    } else {
      (record['verified'] as Map).remove(deviceKey(b));
    }
    await save();
  }

  // An empty selection in private mode means automatic delivery to online
  // devices. Never widen an explicit selection if a device goes offline.
  Future<List<k.Bundle>> recipientsFor(
    RuntimeState state,
    Int64 peer,
    Set<String> selected,
  ) async {
    final choices = await devices(state, peer);
    final recipients = choices
        .where(
          (b) => selected.isEmpty ? b.online : selected.contains(b.deviceId),
        )
        .toList();
    if (selected.isNotEmpty && recipients.length != selected.length) {
      throw ClientIssue.chooseValidDevices;
    }
    if (recipients.any(changed)) throw ClientIssue.verifyAgain;
    if (recipients.isEmpty || recipients.any((b) => !b.online)) {
      throw ClientIssue.privateOffline;
    }
    return recipients;
  }

  Future<m.SendRequest> seal(
    RuntimeState state,
    Int64 peer,
    String id,
    String text,
    Set<String> selected, {
    List<String> resourceIds = const [],
    bool mediaPayload = false,
  }) async {
    await initialize(state);
    final inputHash = sha256
        .convert(
          utf8.encode(
            jsonEncode([
              peer.toString(),
              text,
              (selected.toList()..sort()),
              resourceIds,
              mediaPayload,
            ]),
          ),
        )
        .toString();
    final cached = (record['sends'] as Map?)?[id];
    if (cached != null) {
      if ((record['sendInputs'] as Map?)?[id] != inputHash) {
        throw ClientIssue.privateRetryChanged;
      }
      return m.SendRequest.fromBuffer(base64Decode(cached as String));
    }
    final recipients = await recipientsFor(state, peer, selected);
    final all = [local!, ...recipients];
    final sealed = SealedText.fromBuffer(
      await core.invoke(
        'local/SealText',
        SealTextRequest(
          keys: keys,
          sender: local,
          recipients: all,
          peerId: peer,
          clientMsgId: id,
          text: text,
        ),
      ),
    );
    final request = m.SendRequest(
      peerId: peer,
      clientMsgId: id,
      kind: m.Kind.KIND_ENCRYPTED,
      content: m.MessageContent(
        encrypted: m.EncryptedContent(
          protocol: mediaPayload
              ? 'airim-sealed-media-v1'
              : 'airim-sealed-text-v1',
          resourceIds: resourceIds,
          envelopes: [
            for (var i = 0; i < sealed.envelopes.length; i++)
              m.DeviceEnvelope(
                deviceId: all[i].deviceId,
                bundleVersion: all[i].version,
                ciphertext: sealed.envelopes[i].writeToBuffer(),
              ),
          ],
        ),
      ),
    );
    record['sendInputs'] ??= <String, dynamic>{};
    (record['sendInputs'] as Map)[id] = inputHash;
    record['sends'] ??= <String, dynamic>{};
    (record['sends'] as Map)[id] = base64Encode(request.writeToBuffer());
    await save();
    return request;
  }

  Future<void> acknowledged(String id) async {
    (record['sends'] as Map?)?.remove(id);
    (record['sendInputs'] as Map?)?.remove(id);
    await save();
  }

  String cacheKey(ConversationState c, m.Entry e) =>
      '${c.peerId}/${c.groupId}/${e.senderId}/${e.msgId == Int64.ZERO ? "local-${e.clientMsgId}" : e.msgId}';
  Future<void> decrypt(
    RuntimeState state,
    ConversationState c,
    List<m.Entry> messages,
  ) async {
    for (final e in messages.where(
      (e) => e.kind == m.Kind.KIND_ENCRYPTED && e.revokedAtMs == Int64.ZERO,
    )) {
      final key = cacheKey(c, e);
      if (cleartext.containsKey(key)) continue;
      if (!e.content.hasEncrypted() || e.content.encrypted.envelopes.isEmpty) {
        failures[key] = DecryptionFailure.notRecipient;
        continue;
      }
      try {
        await initialize(state, publish: false);
        if (!{
          'airim-sealed-text-v1',
          'airim-sealed-media-v1',
        }.contains(e.content.encrypted.protocol)) {
          throw ClientIssue.unsupportedProtocol;
        }
        // Rejected sends retain the entire sealed request. Open only the
        // local sender copy, leaving all recipient envelopes intact for retry.
        final envelopes = e.content.encrypted.envelopes;
        final device = e.msgId == Int64.ZERO
            ? envelopes.firstWhere(
                (item) => item.deviceId == state.session.deviceId,
              )
            : envelopes.single;
        if (device.deviceId != state.session.deviceId) {
          failures[key] = DecryptionFailure.notRecipient;
          continue;
        }
        final envelope = SealedEnvelope.fromBuffer(device.ciphertext);
        final pin =
            (record['verified'] as Map?)?[deviceKey(envelope.sender)]
                as String?;
        final opened = OpenTextResponse.fromBuffer(
          await core.invoke(
            'local/OpenText',
            OpenTextRequest(
              keys: keys,
              local: local,
              envelope: envelope,
              senderId: e.senderId,
              peerId: c.peerId,
              pinnedFingerprint: pin == null
                  ? null
                  : [
                      for (var i = 0; i < pin.length; i += 2)
                        int.parse(pin.substring(i, i + 2), radix: 16),
                    ],
            ),
          ),
        );
        cleartext[key] = opened.text;
        failures.remove(key);
      } catch (_) {
        failures[key] = DecryptionFailure.failed;
      }
    }
  }

  void clear() {
    ready = false;
    keys = null;
    local = null;
    storageKey = null;
    record = {};
    cleartext.clear();
    failures.clear();
    peers.clear();
  }
}
