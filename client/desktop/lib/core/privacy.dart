import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';

import '../generated/client/protocol.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/key/api.pb.dart' as k;
import '../generated/message/api.pb.dart' as m;
import '../storage/private_storage.dart';
import 'private_vault.dart';
import 'recipient_cache.dart';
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
  Map<String, dynamic> _record = {};
  PrivateVault? _vault;
  VolatilePrivateStore? _memory;
  PrivateStorage get _db => core is PrivateStorage
      ? core as PrivateStorage
      : (_memory ??= VolatilePrivateStore());
  int _generation = 0;

  void _check(int generation) {
    if (_generation != generation) throw ClientIssue.accountSwitched;
  }

  final Map<String, String> cleartext = {};
  final Map<String, DecryptionFailure> failures = {};
  RecipientCache? _recipients;
  String fingerprint(k.Bundle b) =>
      b.fingerprint.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  String deviceKey(k.Bundle b) => '${b.userId}/${b.deviceId}';
  bool verified(k.Bundle b) =>
      _vault?.pin(deviceKey(b))?.verified == fingerprint(b);
  bool changed(k.Bundle b) {
    final seen = _vault?.pin(deviceKey(b))?.seen;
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
      if (page.nextDeviceId.isNotEmpty &&
          page.nextDeviceId.compareTo(after) <= 0) {
        throw ClientIssue.paginationFailed;
      }
      result.addAll(page.bundles);
      after = page.nextDeviceId;
    } while (after.isNotEmpty);
    return result;
  }

  Future<void>? _initializing;
  Future<void> initialize(RuntimeState state, {bool publish = true}) async {
    final generation = _generation;
    while (_initializing != null) {
      await _initializing;
      _check(generation);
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
    final key = privateScope(state);
    if (storageKey != null && storageKey != key) clear();
    final generation = _generation;
    storageKey = key;
    if (_vault == null) {
      final raw = await store.read(key);
      _check(generation);
      final data = raw == null
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final fresh = data['keys'] == null;
      if (fresh) {
        final created = await core.invoke(
          'local/GenerateDeviceKeys',
          GenerateDeviceKeysRequest(),
        );
        data['keys'] = base64Encode(created);
      }
      if (data['dataKey'] == null || fresh) {
        data['dataKey'] ??= await PrivateVault.newDataKey();
        _check(generation);
        // Persist the protection key before writing any authenticated rows.
        await store.write(key, jsonEncode(data));
      }
      _check(generation);
      final vault = PrivateVault(_db, key, data['dataKey'] as String);
      if (['seen', 'verified', 'sends', 'sendInputs'].any(data.containsKey)) {
        await vault.migrate(data, state);
        _check(generation);
        for (final field in ['seen', 'verified', 'sends', 'sendInputs']) {
          data.remove(field);
        }
        await store.write(key, jsonEncode(data));
      }
      _check(generation);
      _record = data;
      keys = DeviceKeys.fromBuffer(base64Decode(data['keys'] as String));
      if (data['bundle'] != null) {
        local = k.Bundle.fromBuffer(base64Decode(data['bundle'] as String));
      }
      _vault = vault;
    }
    if (!publish) {
      if (local == null) throw ClientIssue.missingPrivateKey;
      return;
    }
    if (ready) return;
    final own = await bundles(state, state.session.profile.id);
    _check(generation);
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
      _check(generation);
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
      _check(generation);
      final published = k.BundleResponse.fromBuffer(
        await core.invoke('key/Publish', publish),
      ).bundle;
      _check(generation);
      local = published;
    }
    _record['bundle'] = base64Encode(local!.writeToBuffer());
    await store.write(key, jsonEncode(_record));
    _check(generation);
    ready = true;
  }

  // Settings always ask for current presence. Sends can reuse the last
  // complete, verified device list for this friendship.
  Future<List<k.Bundle>> devices(
    RuntimeState state,
    Int64 peer, {
    bool refresh = true,
  }) async {
    await initialize(state);
    final generation = _generation;
    final vault = _vault!;
    final version =
        state.contacts
            .where((c) => c.peerId == peer)
            .firstOrNull
            ?.applicationVersion ??
        Int64.ZERO;
    final cache = _recipients ??= RecipientCache(vault);
    final list = await cache.get(
      peer,
      '$version',
      refresh: refresh,
      fetch: () async =>
          (await bundles(state, peer)).where((b) => !b.revoked).toList(),
      verify: (b) async {
        _check(generation);
        await core.invoke(
          'local/VerifyBundle',
          VerifyBundleRequest(bundle: b, userId: peer, deviceId: b.deviceId),
        );
        final name = deviceKey(b);
        if (await vault.loadPin(name) == null) {
          await vault.savePin(name, (seen: fingerprint(b), verified: null));
        }
      },
    );
    _check(generation);
    return list;
  }

  Future<void> forgetDevices(Int64 peer) async {
    await _recipients?.forget(peer);
  }

  // Prefetch may race contact sync, a new login or a transient network error.
  // A miss is retried on demand and must never undo accepting a contact.
  Future<void> warm(
    RuntimeState state,
    Int64 peer, {
    bool refresh = false,
  }) async {
    try {
      await devices(state, peer, refresh: refresh);
    } catch (_) {}
  }

  Future<void> trust(k.Bundle b, bool checked) async {
    final key = deviceKey(b);
    final vault = _vault!;
    final seen = vault.pin(key)?.seen;
    if (seen == null) throw ClientIssue.chooseValidDevices;
    await vault.savePin(key, (
      seen: checked ? fingerprint(b) : seen,
      verified: checked ? fingerprint(b) : null,
    ));
  }

  // An explicit selection is all-or-nothing, even after an attachment upload.
  Future<List<k.Bundle>> recipientsFor(
    RuntimeState state,
    Int64 peer,
    Set<String> selected,
  ) async {
    final choices = await devices(state, peer, refresh: false);
    final recipients = choices
        .where((b) => selected.isEmpty || selected.contains(b.deviceId))
        .toList();
    if (selected.isNotEmpty && recipients.length != selected.length) {
      throw ClientIssue.chooseValidDevices;
    }
    if (recipients.any(changed)) throw ClientIssue.verifyAgain;
    if (recipients.isEmpty) throw ClientIssue.noRecipients;
    if (recipients.length >= 32) throw ClientIssue.privateTooLarge;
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
    Map<String, Int64>? expectedVersions,
  }) async {
    await initialize(state);
    final generation = _generation;
    final scope = storageKey!;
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
    m.SendRequest original(PendingSeal saved) {
      if (saved.input != inputHash) throw ClientIssue.privateRetryChanged;
      final request = m.SendRequest.fromBuffer(saved.request);
      if (request.peerId != peer ||
          request.clientMsgId != id ||
          request.kind != m.Kind.KIND_ENCRYPTED ||
          !request.content.hasEncrypted() ||
          request.sessionToken.isNotEmpty) {
        throw ClientIssue.privateRetryChanged;
      }
      return request;
    }

    final cached = await _db.privateQuery(FindSeal(scope, peer.toInt(), id));
    _check(generation);
    if (cached != null) return original(cached);
    final recipients = await recipientsFor(state, peer, selected);
    _check(generation);
    if (expectedVersions != null &&
        recipients.any((b) => expectedVersions[b.deviceId] != b.version)) {
      throw ClientIssue.checkDevice;
    }
    final all = [local!, ...recipients];
    if (utf8.encode(text).length * all.length >= 12 * 1024) {
      throw ClientIssue.privateTooLarge;
    }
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
    _check(generation);
    if (request.content.writeToBuffer().length > 12 * 1024) {
      throw ClientIssue.privateTooLarge;
    }
    final stored = await _db.privateQuery(
      FindSeal(scope, peer.toInt(), id, (
        input: inputHash,
        request: request.writeToBuffer(),
      )),
    );
    _check(generation);
    return original(stored!);
  }

  Future<void> forgetSeal(Int64 peer, String id) async {
    final scope = storageKey;
    if (scope != null) {
      await _db.privateQuery(ForgetSeal(scope, peer.toInt(), id));
    }
  }

  String cacheKey(ConversationState c, m.Entry e) =>
      '${c.peerId}/${c.groupId}/${e.senderId}/${e.msgId == Int64.ZERO ? "local-${e.clientMsgId}" : e.msgId}';
  Future<String> _open(
    RuntimeState state,
    ConversationState chat,
    m.Entry e,
    m.EncryptedContent content,
  ) async {
    await initialize(state, publish: false);
    if (!{
      'airim-sealed-text-v1',
      'airim-sealed-media-v1',
    }.contains(content.protocol)) {
      throw ClientIssue.unsupportedProtocol;
    }
    final device = e.msgId == Int64.ZERO
        ? content.envelopes.firstWhere(
            (x) => x.deviceId == state.session.deviceId,
          )
        : content.envelopes.single;
    final envelope = SealedEnvelope.fromBuffer(device.ciphertext);
    final vault = _vault!;
    final pin = (await vault.loadPin(deviceKey(envelope.sender)))?.verified;
    if (vault != _vault) throw ClientIssue.accountSwitched;
    return OpenTextResponse.fromBuffer(
      await core.invoke(
        'local/OpenText',
        OpenTextRequest(
          keys: keys,
          local: local,
          envelope: envelope,
          senderId: e.senderId,
          peerId: chat.peerId,
          pinnedFingerprint: pin == null
              ? null
              : [
                  for (var i = 0; i < pin.length; i += 2)
                    int.parse(pin.substring(i, i + 2), radix: 16),
                ],
        ),
      ),
    ).text;
  }

  Future<void> decrypt(
    RuntimeState state,
    ConversationState c,
    List<m.Entry> messages, {
    bool history = false,
  }) async {
    if (c.groupId.isNotEmpty) return;
    final scope = privateScope(state);
    if (storageKey != null && storageKey != scope) clear();
    storageKey = scope;
    final generation = _generation;
    final peer = c.peerId.toInt();
    final todo = <m.Entry>[];
    for (final e in messages) {
      if (e.kind != m.Kind.KIND_ENCRYPTED && e.revokedAtMs == Int64.ZERO) {
        continue;
      }
      final key = cacheKey(c, e);
      if (e.revokedAtMs != Int64.ZERO) {
        cleartext.remove(key);
        failures.remove(key);
        // A history tombstone may have no Kind and lie outside the snapshot.
        if (history) todo.add(e);
      } else if (!cleartext.containsKey(key)) {
        todo.add(e);
      } else if (e.msgId > Int64.ZERO && e.content.hasEncrypted()) {
        e.content.encrypted.envelopes.clear();
      }
    }
    for (var offset = 0; offset < todo.length; offset += 100) {
      final batch = todo.sublist(offset, min(todo.length, offset + 100));
      final saved = await _db.privateQuery(
        ReadPrivateBodies(scope, peer, [
          for (final e in batch)
            if (e.msgId > Int64.ZERO) privateEntry(e),
        ]),
      );
      if (generation != _generation) return;
      for (final e in batch) {
        final key = cacheKey(c, e);
        final id = e.msgId.toInt();
        final row = saved[id];
        if (e.revokedAtMs != Int64.ZERO) continue;
        if (row != null && row.revoked > 0) {
          e.revokedAtMs = Int64(row.revoked);
          e.clearContent();
          cleartext.remove(key);
          failures.remove(key);
          continue;
        }
        if (id > 0 &&
            (!e.content.hasEncrypted() ||
                row == null ||
                row.sender != e.senderId.toInt())) {
          failures[key] = DecryptionFailure.notRecipient;
          continue;
        }
        try {
          String text;
          if (id == 0) {
            // Only the sender's copy is opened for pending and failed jobs.
            text = await _open(state, c, e, e.content.encrypted);
          } else if (row!.text != null) {
            text = row.text!;
            if (row.mediaKey != null) {
              await initialize(state, publish: false);
              text = await _vault!.restoreFile(peer, id, text, row.mediaKey!);
            }
          } else {
            final original = row.envelope!;
            final content = m.EncryptedContent.fromBuffer(original);
            text = await _open(state, c, e, content);
            _check(generation);
            final body = await _vault!.bodyForStorage(peer, id, content, text);
            _check(generation);
            final updated = await _db.privateQuery(
              OpenPrivateBody(
                scope,
                peer,
                id,
                row.sender,
                original,
                body.text,
                body.key,
              ),
            );
            if (!updated) continue;
          }
          if (generation != _generation) return;
          if (id > 0) e.content.encrypted.envelopes.clear();
          cleartext[key] = text;
          failures.remove(key);
        } catch (_) {
          if (generation != _generation) return;
          failures[key] = DecryptionFailure.failed;
        }
      }
    }
  }

  void clear() {
    _generation++;
    _vault = null;
    _memory?.close();
    _memory = null;
    ready = false;
    keys = null;
    local = null;
    storageKey = null;
    _record = {};
    cleartext.clear();
    failures.clear();
    _recipients = null;
  }
}
