import 'dart:convert';
import 'package:fixnum/fixnum.dart';
import '../generated/key/api.pb.dart' as k;
import 'client_issue.dart';
import 'private_vault.dart';

typedef _Page = ({int when, String relationship, List<k.Bundle> devices});

// One cache per local device. The server still checks registration, login
// and bundle versions for every new Send, including cache hits.
class RecipientCache {
  RecipientCache(this.vault);
  final PrivateVault vault;
  static const lifetime = Duration(minutes: 5);
  final _recent = <Int64, _Page>{};
  final _fetching = <(Int64, String), Future<List<k.Bundle>>>{};
  final _revision = <Int64, int>{};

  Future<void> forget(Int64 peer) async {
    _revision[peer] = (_revision[peer] ?? 0) + 1;
    _recent.remove(peer);
    _fetching.removeWhere((key, _) => key.$1 == peer);
    await vault.write('devices/$peer', null);
  }

  bool _fresh(int time) {
    final age = DateTime.now().millisecondsSinceEpoch - time;
    return age >= 0 && age < lifetime.inMilliseconds;
  }

  Future<List<k.Bundle>> get(
    Int64 peer,
    String relationship, {
    required bool refresh,
    required Future<List<k.Bundle>> Function() fetch,
    required Future<void> Function(k.Bundle) verify,
  }) {
    final key = (peer, relationship);
    final revision = _revision[peer] ?? 0;
    final inFlight = _fetching[key];
    if (inFlight != null) return inFlight;
    if (!refresh) {
      final entry = _recent.remove(peer);
      if (entry != null &&
          entry.relationship == relationship &&
          _fresh(entry.when)) {
        _recent[peer] = entry;
        return Future.value(entry.devices);
      }
    }
    final operation =
        _load(
          peer,
          relationship,
          revision,
          refresh,
          fetch,
          verify,
        ).whenComplete(() {
          if ((_revision[peer] ?? 0) == revision) _fetching.remove(key);
        });
    _fetching[key] = operation;
    return operation;
  }

  Future<List<k.Bundle>> _load(
    Int64 peer,
    String relationship,
    int revision,
    bool refresh,
    Future<List<k.Bundle>> Function() fetch,
    Future<void> Function(k.Bundle) verify,
  ) async {
    final name = 'devices/$peer';
    final saved = refresh ? null : await vault.read(name);
    final hit =
        saved != null &&
        saved['relationship'] == relationship &&
        _fresh(saved['when'] as int);
    final devices = hit
        ? k.ListResponse.fromBuffer(
            base64Decode(saved['page'] as String),
          ).bundles.toList()
        : await fetch();
    final seen = <String>{};
    for (final bundle in devices) {
      if (!seen.add(bundle.deviceId)) throw ClientIssue.invalidMetadata;
      await verify(bundle);
    }
    if ((_revision[peer] ?? 0) != revision) {
      throw ClientIssue.chooseValidDevices;
    }
    final when = hit
        ? saved['when'] as int
        : DateTime.now().millisecondsSinceEpoch;
    if (!hit) {
      await vault.write(
        name,
        devices.isEmpty
            ? null
            : {
                'relationship': relationship,
                'when': when,
                'page': base64Encode(
                  k.ListResponse(bundles: devices).writeToBuffer(),
                ),
              },
      );
    }
    if ((_revision[peer] ?? 0) != revision) {
      throw ClientIssue.chooseValidDevices;
    }
    _recent.remove(peer);
    if (devices.isNotEmpty) {
      if (_recent.length >= 64) _recent.remove(_recent.keys.first);
      _recent[peer] = (
        when: when,
        relationship: relationship,
        devices: devices,
      );
    }
    return devices;
  }
}
