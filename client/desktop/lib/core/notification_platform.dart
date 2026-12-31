import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier, mapEquals;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import 'notification_content.dart';

class NotificationPlatform {
  static const _channel = MethodChannel('airim/notifications');
  final _plugin = FlutterLocalNotificationsPlugin();
  final Directory support;
  NotificationPlatform(this.support);
  bool get isAndroid => Platform.isAndroid;
  bool get hosted =>
      !isAndroid &&
      !Platform.isIOS &&
      Platform.environment['AIRIM_CHILD'] == '1';
  bool get isWindows => !isAndroid && Platform.isWindows;
  bool get supportsCalls => !hosted && (isAndroid || Platform.isWindows);
  int? _popupId, _toastId;
  final inCallPicture = ValueNotifier(false);
  Map<String, int>? _callColors;
  bool ready = false;
  bool allowed = false;
  void Function(String target)? onLockedVoiceAnswer;
  bool? fullScreenAllowed;
  bool xiaomiCallSettings = false, quietMode = false;
  bool? batteryExempt;
  String? _channelLocale;
  final disabledChannels = <String>{};

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
  MacOSFlutterLocalNotificationsPlugin? get _mac => _plugin
      .resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin
      >();

  Future<void> initialize(
    AppLocalizations l,
    void Function(String? payload) open,
  ) async {
    if (hosted) {
      ready = true;
      await permissions();
      return;
    }
    listenForActions(open);
    const apple = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    final windows = WindowsInitializationSettings(
      appName: 'AirIM',
      appUserModelId: 'io.github.nyan233.airim',
      guid: '9db33c52-eeed-4668-bbc9-8713c9297e27',
      groupName: 'AirIM',
      iconPath: p.join(
        p.dirname(Platform.resolvedExecutable),
        'data',
        'flutter_assets',
        'windows',
        'runner',
        'resources',
        'app_icon.ico',
      ),
    );
    final initialized = await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_notification'),
        iOS: apple,
        macOS: apple,
        windows: windows,
      ),
      onDidReceiveNotificationResponse: (response) => open(
        response.actionId?.startsWith('call/') == true
            ? response.actionId
            : response.payload,
      ),
    );
    if (initialized != true) return;
    if (isAndroid) {
      open(await _channel.invokeMethod<String>('initial'));
      await syncChannel(l);
    } else {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        open(launch?.notificationResponse?.payload);
      }
    }
    ready = true;
    await permissions();
  }

  // PiP and the Windows popup belong to the existing app engine and do
  // not need a second registration with the system notification plugin.
  void listenForActions(void Function(String?) open) {
    if (!isAndroid && !isWindows) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') open(call.arguments as String?);
      if (call.method == 'lockedVoiceAnswer' && call.arguments is String) {
        onLockedVoiceAnswer?.call(call.arguments as String);
      }
      if (call.method == 'pictureChanged') {
        inCallPicture.value = call.arguments == true;
      }
    });
  }

  Future<void> syncChannel(AppLocalizations l) async {
    if (!isAndroid || _channelLocale == l.localeName) return;
    // Re-registering the same ID updates labels without resetting user options.
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        Notice.androidChannel,
        l.notifySharedChannel,
        description: l.notifySharedHint,
        importance: Importance.high,
      ),
    );
    _channelLocale = l.localeName;
  }

  Future<void> permissions({bool request = false}) async {
    if (!ready) return;
    if (hosted && Platform.isMacOS) {
      allowed =
          await _channel.invokeMethod<bool>('permission', request) == true;
      return;
    }
    if (hosted && Platform.isLinux) {
      allowed = true;
      return;
    }
    if (isAndroid) {
      if (request) await _android?.requestNotificationsPermission();
      allowed = await _android?.areNotificationsEnabled() == true;
      final channels = await _android?.getNotificationChannels();
      disabledChannels.clear();
      for (final item in channels ?? const <AndroidNotificationChannel>[]) {
        if (item.id.startsWith('airim_') &&
            item.importance == Importance.none) {
          disabledChannels.add(item.id);
        }
      }
      try {
        final settings = await _channel.invokeMapMethod<String, bool?>(
          'lockCallSettings',
        );
        fullScreenAllowed = settings?['fullScreen'];
        xiaomiCallSettings = settings?['xiaomi'] == true;
        quietMode = settings?['quiet'] == true;
      } on Exception {
        fullScreenAllowed = null;
        xiaomiCallSettings = quietMode = false;
      }
      // Battery diagnostics must not disable notifications on unsupported ROMs.
      try {
        batteryExempt = await _channel.invokeMethod<bool>('batteryExempt');
      } on Exception {
        batteryExempt = null;
      }
    } else if (Platform.isIOS) {
      if (request) {
        await _ios?.requestPermissions(alert: true, sound: true, badge: true);
      }
      allowed = (await _ios?.checkPermissions())?.isEnabled == true;
    } else if (Platform.isMacOS) {
      if (request) {
        await _mac?.requestPermissions(alert: true, sound: true, badge: true);
      }
      allowed = (await _mac?.checkPermissions())?.isEnabled == true;
    } else if (Platform.isWindows) {
      allowed = await _channel.invokeMethod<bool>('permission') == true;
    }
  }

  Future<bool> hasTrayIcon() async {
    if (!Platform.isWindows) return true;
    try {
      return await _channel.invokeMethod<bool>('hasTrayIcon') == true;
    } on Exception {
      return false;
    }
  }

  Future<void> openSettings() async {
    if (Platform.isWindows) {
      await launchUrl(Uri.parse('ms-settings:notifications'));
    } else if (Platform.isAndroid) {
      await _android?.openAppNotificationSettings();
    } else if (Platform.isIOS) {
      await _ios?.openAppNotificationSettings();
    } else if (Platform.isMacOS) {
      await _mac?.openAppNotificationSettings();
    }
  }

  Future<void> callColors(Map<String, int> colors) async {
    if (!supportsCalls || mapEquals(_callColors, colors)) return;
    _callColors = colors;
    if (isAndroid) return;
    try {
      await _channel.invokeMethod<void>('callColors', colors);
    } on Exception {
      // Other hosts can still handle system notifications.
      _callColors = null;
    }
  }

  Future<void> callPicture(String? target, String? label) async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod<void>('callPicture', {
        'target': target,
        'label': label,
      });
    } on Exception {
      // The call and its notification remain usable when PiP is unavailable.
    }
  }

  Future<void> openAlertSettings() => _channel.invokeMethod<void>(
    'alertSettings',
    {'channel': Notice.androidChannel},
  );

  Future<void> openFullScreenSettings() =>
      _channel.invokeMethod<void>('fullScreenSettings');

  Future<void> openXiaomiCallSettings() =>
      _channel.invokeMethod<void>('xiaomiCallSettings');

  Future<void> openBatterySettings({required bool request}) =>
      _channel.invokeMethod<void>('batterySettings', {'request': request});

  bool get alertsEnabled =>
      allowed && !disabledChannels.contains(Notice.androidChannel);

  // Never route around a category the user disabled in an older version.
  bool canShowKind(NoticeKind kind) =>
      alertsEnabled && !disabledChannels.contains('airim_${kind.name}');

  bool canShow(Notice n) => canShowKind(n.kind);

  Future<List<ActiveNotification>> active() async =>
      ready && !hosted ? _plugin.getActiveNotifications() : const [];

  bool matches(ActiveNotification a, Notice n) => n is CallAlert
      ? a.id == n.id
      : isAndroid
      ? a.tag == n.ref
      : a.id == n.id || a.groupKey == n.ref;

  Future<void> _clearRemote(Notice n) async {
    if ((Platform.isMacOS || Platform.isIOS) && n.kind == NoticeKind.chat) {
      await _channel.invokeMethod<void>('clearRemote', n.ref);
    }
  }

  Future<void> clear(Notice n) async {
    if (!ready) return;
    if (hosted) return;
    if (isWindows && n is CallAlert && n.id != _popupId && n.id != _toastId) {
      return;
    }
    if (n is CallAlert && (isAndroid || _popupId == n.id)) {
      _popupId = null;
      await _channel.invokeMethod<void>('clearCall', n.id);
      return;
    }
    if (n is CallAlert) _toastId = null;
    await _plugin.cancel(id: Platform.isAndroid ? 0 : n.id, tag: n.ref);
    await _clearRemote(n);
    if (!Platform.isAndroid) {
      final file = _icon(n);
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> clearAll() async {
    if (hosted) return;
    if (_popupId != null) {
      final id = _popupId;
      _popupId = null;
      await _channel.invokeMethod<void>('clearCall', id);
    }
    _toastId = null;
    if (ready) await _plugin.cancelAll();
    if (!Platform.isAndroid && await _icons.exists()) {
      await for (final file in _icons.list(followLinks: false)) {
        if (file is File &&
            RegExp(r'^\d+\.png$').hasMatch(p.basename(file.path))) {
          await file.delete();
        }
      }
    }
  }

  Directory get _icons => Directory(p.join(support.path, 'notification-icons'));
  File _icon(Notice n) => File(p.join(_icons.path, '${n.id}.png'));

  Future<void> show(
    Notice n,
    String target, {
    bool silent = false,
    Uint8List? avatar,
  }) async {
    if (hosted) return;
    if (!canShow(n) && !(isAndroid && n is CallAlert && n.mediaReady)) return;
    if (n is CallAlert && (isAndroid || isWindows && _toastId != n.id)) {
      final fields = <String, Object?>{
        'id': n.id,
        'channel': Notice.androidChannel,
        'stage': n.stage.name,
        'title': n.title,
        'body': n.body,
        'video': n.video,
        'target': target,
        'avatar': avatar,
        'silent': silent,
        'connectedAt': n.connectedAt,
        'expiresAt': n.expiresAt,
        'mediaReady': n.mediaReady,
        'hideCaller': n.hideCaller,
        'anonymousTitle': n.anonymousTitle,
        if (isAndroid && n.stage == CallStage.incoming) ...{
          'unlockHint': n.unlockHint,
          'colors': _callColors,
        },
        'actions': {
          for (final item in n.actions.entries)
            item.key.name: [item.value, n.target(item.key)],
        },
      };
      if (isAndroid) {
        await _channel.invokeMethod<void>('showCall', fields);
        return;
      }
      // Keep a single presentation for the whole call. Use the OS template
      // if focus assist, a screen reader or high contrast needs it.
      try {
        if (await _channel.invokeMethod<bool>('showCall', fields) == true) {
          _popupId = n.id;
          return;
        }
      } on PlatformException {
        if (_popupId == n.id) rethrow;
      }
      _toastId = n.id;
    }
    if (isAndroid) {
      await _channel.invokeMethod<void>('show', {
        'target': target,
        'tag': n.ref,
        'channel': Notice.androidChannel,
        'title': n.title,
        'body': n.body,
        'silent': silent,
        'avatar': avatar,
      });
      return;
    }
    await _clearRemote(n);
    final bindings = {'heading': n.title, 'preview': n.body};
    if (silent && Platform.isWindows && n is! CallAlert) {
      // Updating bound text does not resurrect dismissed toasts.
      await _plugin
          .resolvePlatformSpecificImplementation<
            FlutterLocalNotificationsWindows
          >()
          ?.updateBindings(id: n.id, bindings: bindings);
      return;
    }
    final images = <WindowsImage>[];
    final attachments = <DarwinNotificationAttachment>[];
    if (avatar != null) {
      try {
        await _icons.create(recursive: true);
        final file = await _icon(n).writeAsBytes(avatar);
        if (Platform.isWindows) {
          images.add(
            WindowsImage(
              file.uri,
              altText: 'AirIM',
              placement: WindowsImagePlacement.appLogoOverride,
              crop: WindowsImageCrop.circle,
            ),
          );
        } else {
          attachments.add(DarwinNotificationAttachment(file.path));
        }
      } on FileSystemException {
        // The app icon is also a valid fallback.
      }
    }
    final apple = DarwinNotificationDetails(
      threadIdentifier: n.ref,
      attachments: attachments,
      presentAlert: !silent,
      presentSound: !silent,
      presentBanner: !silent,
      presentList: true,
      interruptionLevel: silent
          ? InterruptionLevel.passive
          : InterruptionLevel.active,
    );
    await _plugin.show(
      id: n.id,
      title: Platform.isWindows ? '{heading}' : n.title,
      body: Platform.isWindows ? '{preview}' : n.body,
      payload: target,
      notificationDetails: NotificationDetails(
        iOS: apple,
        macOS: apple,
        windows: n is CallAlert
            ? windowsCallDetails(n, bindings, images, silent: silent)
            : WindowsNotificationDetails(bindings: bindings, images: images),
      ),
    );
  }

  Future<bool> callVisible(CallAlert n) async {
    if (_popupId == n.id) {
      return await _channel.invokeMethod<bool>('callVisible', n.id) == true;
    }
    if (isWindows && _toastId != n.id) return false;
    return (await active()).any((item) => matches(item, n));
  }

  Future<void> updateCallDuration(CallAlert n) async {
    if (_popupId == n.id) {
      return _channel.invokeMethod<void>('updateCall', {
        'id': n.id,
        'body': n.body,
      });
    }
    await _plugin
        .resolvePlatformSpecificImplementation<
          FlutterLocalNotificationsWindows
        >()
        ?.updateBindings(
          id: n.id,
          bindings: {'heading': n.title, 'preview': n.body},
        );
  }
}

WindowsNotificationDetails windowsCallDetails(
  CallAlert call,
  Map<String, String> bindings,
  List<WindowsImage> images, {
  required bool silent,
}) => WindowsNotificationDetails(
  bindings: bindings,
  images: images,
  scenario: !silent && call.stage == CallStage.incoming
      ? WindowsNotificationScenario.incomingCall
      : null,
  audio: silent ? WindowsNotificationAudio.silent() : null,
  actions: [
    for (final entry in call.actions.entries)
      WindowsAction(
        content: entry.value,
        arguments: call.target(entry.key),
        buttonStyle: switch (entry.key) {
          CallAction.answer => WindowsButtonStyle.success,
          CallAction.open => null,
          _ => WindowsButtonStyle.critical,
        },
      ),
  ],
);
