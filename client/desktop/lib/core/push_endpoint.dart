import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../generated/user/api.pb.dart' as user;
import 'chat_model.dart';
import 'firebase_alerts.dart';
import 'notification_content.dart';

String notificationOwner(ChatModel model) => notificationHash(
  '${model.state.gatewayEndpoint}:${model.myId}:${model.state.session.deviceId}',
);

/// Preferences and opaque IDs only. Firebase credentials, FIDs, message text
/// and login tokens must not be written to the preferences file.
class PushEndpoint extends ChangeNotifier {
  PushEndpoint(Directory support, void Function(RemoteMessage, bool) onMessage)
    : _file = File(p.join(support.path, 'notifications.json')) {
    firebase = FirebaseAlerts(onMessage, refresh);
  }

  final File _file;
  late final FirebaseAlerts firebase;
  String installation = '';
  String owner = '';
  String _remoteOwner = '';
  String _binding = '';
  bool _registered = false;
  bool paused = false;
  bool hideCaller = false;
  bool? _closeToTray;
  bool prompted = false;
  bool failed = false;
  bool pending = false;
  bool ready = false;
  bool _disposed = false;
  bool _permission = false;
  String _locale = 'zh';
  ChatModel? _model;
  Timer? _retry;
  Future<void> _writing = Future.value();
  Future<void> _syncing = Future.value();
  int _generation = 0;

  bool get resident => _closeToTray ?? true;
  bool get remote => owner.isNotEmpty && _remoteOwner == owner;
  bool get _wanted => remote && !paused && _permission && firebase.configured;
  bool accepts(String? ref) =>
      _wanted && _binding.isNotEmpty && ref == notificationHash(_binding);

  Future<void> load() async {
    try {
      final data = jsonDecode(await _file.readAsString());
      if (data is Map) {
        if (data['installation'] is String) installation = data['installation'];
        if (data['owner'] is String) owner = data['owner'];
        if (data['binding'] is String) _binding = data['binding'];
        if (data['remote'] is String) _remoteOwner = data['remote'];
        _registered = data['registered'] == true;
        prompted = data['prompted'] == true;
        // Older versions wrote resident=false on every ordinary sync, even
        // when the user had never chosen to quit on close.
        if (data['closeToTray'] is bool) _closeToTray = data['closeToTray'];
        paused = data['paused'] == true;
        hideCaller = data['hideCaller'] == true;
      }
    } on FileSystemException {
      // New installation.
    } on FormatException {
      // Fall back to local-only without preventing login.
    }
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(installation)) {
      final random = Random.secure();
      installation = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    }
  }

  Future<void> save() {
    final body = jsonEncode({
      'installation': installation,
      'owner': owner,
      'binding': _binding,
      'registered': _registered,
      'remote': _remoteOwner,
      'prompted': prompted,
      if (_closeToTray != null) 'closeToTray': _closeToTray,
      'paused': paused,
      'hideCaller': hideCaller,
    });
    return _writing = _writing
        .then((_) async {
          final file = File('${_file.path}.$pid.tmp');
          await file.writeAsString(body, flush: true);
          await file.rename(_file.path);
        })
        .catchError((Object _) {
          failed = true;
          _notify();
        });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void reportFailure() {
    failed = true;
    _notify();
  }

  void setResident(bool enabled) {
    _closeToTray = enabled;
    unawaited(save());
    _notify();
  }

  void setHideCaller(bool enabled) {
    hideCaller = enabled;
    unawaited(save());
    _notify();
  }

  void bind(ChatModel model, bool permission, String locale) {
    _model = model;
    final current = notificationOwner(model);
    if (owner != current) {
      owner = current;
      _binding = '';
    }
    update(permission: permission, locale: locale);
  }

  void update({
    bool? permission,
    String? locale,
    bool? pause,
    bool? enableRemote,
  }) {
    _permission = permission ?? _permission;
    _locale = locale ?? _locale;
    paused = pause ?? paused;
    if (enableRemote != null) _remoteOwner = enableRemote ? owner : '';
    if (!_wanted) ready = false;
    unawaited(save());
    refresh();
  }

  void refresh() {
    _retry?.cancel();
    final m = _model;
    if (m == null || !m.loggedIn || _disposed) return;
    final generation = ++_generation;
    pending = true;
    failed = false;
    _notify();
    bool valid() =>
        !_disposed &&
        generation == _generation &&
        !m.disposed &&
        m.loggedIn &&
        owner == notificationOwner(m);
    _syncing = _syncing.then((_) async {
      if (!valid()) return;
      var error = false;
      var fid = '';
      if (_wanted) {
        try {
          // Even a timed-out registration may enable native auto-init.
          _registered = true;
          await save();
          if (!valid()) return;
          fid = await firebase.register().timeout(const Duration(seconds: 15));
          if (!valid()) return;
        } catch (_) {
          error = true;
        }
      } else if (_registered) {
        try {
          await firebase.unregister().timeout(const Duration(seconds: 5));
          _registered = false;
        } catch (_) {
          error = true;
        }
      }
      if (!valid()) return;
      // A transient registration failure must not discard a working binding.
      if (!error || !_wanted || _binding.isEmpty) {
        try {
          final result = await m.call(
            'user/RegisterPushEndpoint',
            user.RegisterPushEndpointRequest(
              sessionToken: m.state.session.sessionToken,
              platform: Platform.operatingSystem,
              appId: fid.isNotEmpty ? FirebaseAlerts.options.projectId : '',
              fid: fid,
              permission: _permission,
              locale: _locale,
              installationId: installation,
            ),
            user.PushEndpointResponse.fromBuffer,
          );
          if (!valid()) return;
          _binding = result.bindingRef;
          if (_binding.isEmpty) error = true;
        } catch (_) {
          error = true;
        }
      }
      if (!valid()) return;
      ready = fid.isNotEmpty && !error;
      failed = error;
      pending = false;
      if (failed) _retry = Timer(const Duration(minutes: 1), refresh);
      await save();
      _notify();
    });
  }

  Future<void> unbind() async {
    final model = _model;
    _model = null;
    _generation++;
    _retry?.cancel();
    final old = _binding;
    ready = pending = false;
    owner = _remoteOwner = _binding = '';
    _notify();
    await save();
    final cleanup = <Future<void>>[];
    if (_registered) {
      cleanup.add(firebase.unregister().then((_) => _registered = false));
    }
    if (model != null && model.loggedIn && old.isNotEmpty) {
      final request = user.PushBindingRequest(
        sessionToken: model.state.session.sessionToken,
        bindingRef: old,
      );
      cleanup.add(model.core.invoke('user/UnregisterPushEndpoint', request));
    }
    try {
      await Future.wait(cleanup).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Session invalidation or re-binding the same installation revokes
      // any old endpoint which could not be reached while switching offline.
    }
    await save();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    firebase.dispose();
    super.dispose();
  }
}
