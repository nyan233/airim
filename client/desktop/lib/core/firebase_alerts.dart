import 'dart:async';
import 'dart:io';

import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// No background Dart callback: FCM handles visible remote alerts, and only
/// the foreground engine may open the account database and MQTT connection.
class FirebaseAlerts {
  static const options = FirebaseOptions(
    projectId: String.fromEnvironment('AIRIM_FIREBASE_PROJECT_ID'),
    appId: String.fromEnvironment('AIRIM_FIREBASE_APP_ID'),
    apiKey: String.fromEnvironment('AIRIM_FIREBASE_API_KEY'),
    messagingSenderId: String.fromEnvironment('AIRIM_FIREBASE_SENDER_ID'),
  );

  bool get configured =>
      (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) &&
      options.projectId.isNotEmpty &&
      options.appId.isNotEmpty &&
      options.apiKey.isNotEmpty &&
      options.messagingSenderId.isNotEmpty;

  FirebaseMessaging? _sdk;
  Future<FirebaseMessaging>? _starting;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  String? _fid;
  bool _enabled = false;
  bool _disposed = false;
  final void Function(RemoteMessage message, bool clicked) onMessage;
  final void Function() onChange;

  FirebaseAlerts(this.onMessage, this.onChange);

  Future<FirebaseMessaging> _initialize() =>
      _starting ??= _start().whenComplete(() => _starting = null);

  Future<FirebaseMessaging> _start() async {
    if (_sdk != null) return _sdk!;
    await Firebase.initializeApp(options: options);
    if (_disposed) throw StateError('Closed');
    final sdk = FirebaseMessaging.instance;
    _sdk = sdk;
    _subscriptions.addAll([
      sdk.onRegistered.listen((fid) {
        if (!_enabled || _fid == fid) return;
        final refresh = _fid != null;
        _fid = fid;
        if (refresh) onChange();
      }),
      sdk.onUnregistered.listen((fid) {
        if (_enabled && _fid == fid) {
          _fid = null;
          onChange();
        }
      }),
      FirebaseMessaging.onMessage.listen((m) => onMessage(m, false)),
      FirebaseMessaging.onMessageOpenedApp.listen((m) => onMessage(m, true)),
    ]);
    final initial = await sdk.getInitialMessage();
    if (initial != null) onMessage(initial, true);
    return sdk;
  }

  Future<String> register() async {
    _enabled = true;
    final sdk = await _initialize();
    if (!_enabled || _disposed) return '';
    if (!await sdk.isSupported()) throw UnsupportedError('FCM');
    // Apple registration is deferred while auto-init is disabled. This is
    // reached only after both OS permission and the explicit user opt-in.
    await sdk.setAutoInitEnabled(true);
    if (Platform.isIOS || Platform.isMacOS) {
      for (var attempt = 0; attempt < 12 && _enabled; attempt++) {
        if (await sdk.getAPNSToken() != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (await sdk.getAPNSToken() == null) {
        throw StateError('APNs unavailable');
      }
    }
    if (!_enabled) return '';
    await sdk.register();
    // An already registered installation need not emit another event. Read
    // its FID only after successful registration. Never use a legacy token.
    _fid ??= await FirebaseInstallations.instance.getId();
    if (_fid!.isEmpty) throw StateError('Missing FID');
    return _fid!;
  }

  Future<void> unregister() async {
    _enabled = false;
    _fid = null;
    if (!configured) return;
    final sdk = await _initialize();
    await sdk.setAutoInitEnabled(false);
    await sdk.unregister();
  }

  void dispose() {
    _disposed = true;
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
  }
}
