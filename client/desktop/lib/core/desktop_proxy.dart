import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../generated/client/bindings.pb.dart';
import 'client_issue.dart';
import 'native_core.dart';

@immutable
class ProxySettings {
  final bool enabled;
  final String host;
  final int port;

  const ProxySettings._(this.enabled, this.host, this.port);
  const ProxySettings.off() : this._(false, '127.0.0.1', 1080);

  String get address => !enabled
      ? ''
      : host.contains(':')
      ? '[$host]:$port'
      : '$host:$port';

  ProxySettings disabled() => ProxySettings._(false, host, port);

  static String? parseHost(String value) {
    var host = value.trim();
    if (host.startsWith('[') && host.endsWith(']') && host.contains(':')) {
      host = host.substring(1, host.length - 1);
    }
    if (host.isEmpty || host.length > 253 || host.contains('%')) return null;
    final ip = InternetAddress.tryParse(host);
    if (ip != null) {
      if (ip.rawAddress.every((byte) => byte == 0)) return null;
      return ip.address;
    }
    if (RegExp(r'^[0-9.]+$').hasMatch(host)) return null;
    final domainLabel = RegExp(
      r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
    );
    if (!host.split('.').every(domainLabel.hasMatch)) return null;
    return host.toLowerCase();
  }

  static int? parsePort(String value) {
    if (!RegExp(r'^[0-9]{1,5}$').hasMatch(value.trim())) return null;
    final port = int.parse(value.trim());
    return port > 0 && port <= 65535 ? port : null;
  }

  factory ProxySettings.manual(String rawHost, String rawPort) {
    final host = parseHost(rawHost);
    final port = parsePort(rawPort);
    if (host == null || port == null) throw const FormatException();
    return ProxySettings._(true, host, port);
  }
}

/// Device preference shared by all account slots. Never stored alongside a
/// session token or used as the account or gateway identity.
class DesktopProxy extends ChangeNotifier {
  final File _file;
  ProxySettings _value = const ProxySettings.off();
  ProxySettings get value => _value;

  DesktopProxy(Directory directory)
    : _file = File(p.join(directory.path, 'proxy.json'));

  Future<void> load() async {
    try {
      final data = jsonDecode(await _file.readAsString());
      if (data case {
        'enabled': bool enabled,
        'host': String host,
        'port': int port,
      }) {
        final saved = ProxySettings.manual(host, '$port');
        _value = enabled ? saved : saved.disabled();
        return;
      }
    } on PathNotFoundException {
      return;
    } on FormatException {
      // A damaged setting must not quietly start a connection without SOCKS5.
    } on FileSystemException {
      throw ClientIssue.proxyReadFailed;
    }
    throw ClientIssue.proxyReadFailed;
  }

  Future<void> save(ProxySettings next, ClientCore? core) async {
    final tmp = File('${_file.path}.$pid.tmp');
    final changed = core != null && next.address != _value.address;
    try {
      await tmp.writeAsString(
        jsonEncode({
          'enabled': next.enabled,
          'host': next.host,
          'port': next.port,
        }),
        flush: true,
      );
      if (changed) {
        await core.invoke(
          'runtime/SetProxy',
          RuntimeProxy(address: next.address),
        );
      }
      try {
        await tmp.rename(_file.path);
      } on FileSystemException {
        if (changed) {
          await core.invoke(
            'runtime/SetProxy',
            RuntimeProxy(address: _value.address),
          );
        }
        rethrow;
      }
      _value = next;
      notifyListeners();
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
  }
}
