import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// Display metadata only. Credentials stay in the separate, private device database.
class AccountCatalog {
  final Directory directory;
  Map<String, dynamic> data = {};
  Future<void> _writes = Future.value();
  AccountCatalog(this.directory);
  Future<void> load() async {
    final file = File(p.join(directory.path, 'accounts.json'));
    if (await file.exists()) {
      data = Map<String, dynamic>.from(
        jsonDecode(await file.readAsString()) as Map,
      );
    }
  }

  Map<String, dynamic> server(String gateway) =>
      data.putIfAbsent(
            gateway,
            () => <String, dynamic>{
              'active': '',
              'accounts': <String, dynamic>{},
            },
          )
          as Map<String, dynamic>;
  String active(String gateway) => server(gateway)['active'] as String? ?? '';
  Map<String, dynamic> accounts(String gateway) =>
      server(gateway)['accounts'] as Map<String, dynamic>;
  String newSlot() => List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String statePath(String gateway, String slot, {String? override}) {
    final base =
        override ??
        p.join(
          directory.path,
          'device-${sha256.convert(utf8.encode(gateway)).toString().substring(0, 16)}.pb',
        );
    return slot.isEmpty ? base : '$base.account-$slot.pb';
  }

  Future<void> select(String gateway, String slot) {
    server(gateway)['active'] = slot;
    return save();
  }

  Future<void> remember(String gateway, String slot, String id, String name) {
    final existing = accounts(gateway)[slot] as Map?;
    if (existing?['id'] == id && existing?['name'] == name) {
      return Future.value();
    }
    accounts(gateway)[slot] = {'id': id, 'name': name};
    return save();
  }

  Future<void> save() {
    final content = jsonEncode(data);
    _writes = _writes
        .catchError((Object _) {})
        .then(
          (_) => File(
            p.join(directory.path, 'accounts.json'),
          ).writeAsString(content, flush: true).then((_) {}),
        );
    return _writes;
  }
}
