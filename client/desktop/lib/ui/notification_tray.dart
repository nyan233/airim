import 'dart:async';
import 'dart:io';

import 'package:tray_manager/tray_manager.dart';

import '../core/chat_model.dart';
import '../core/system_notifications.dart';

class NotificationTray with TrayListener {
  NotificationTray(this.notifications, this.quit, this.settings);
  final SystemNotifications notifications;
  final Future<void> Function() quit;
  final Future<void> Function() settings;
  ChatModel? _model;
  Object? _last;

  void bind(ChatModel? model) {
    _model?.removeListener(_refresh);
    _model = model;
    _model?.addListener(_refresh);
    _refresh();
  }

  Future<void> initialize() async {
    try {
      await trayManager.setIcon(
        Platform.isWindows
            ? 'windows/runner/resources/app_icon.ico'
            : 'assets/airim.png',
      );
      trayManager.addListener(this);
      notifications.endpoint.addListener(_refresh);
      await _menu();
      notifications.trayReady = true;
    } catch (_) {
      await close();
    }
  }

  void _refresh() {
    if (!notifications.trayReady) return;
    unawaited(
      _menu().catchError((Object _) {
        notifications.trayReady = false;
        unawaited(notifications.restore());
      }),
    );
  }

  Future<void> _menu() async {
    final l = notifications.strings();
    final settings = notifications.endpoint;
    final model = _model;
    final signedIn = model != null && model.loggedIn;
    final unread = signedIn ? model.totalUnread : 0;
    final online = signedIn && model.online;
    final state = (
      l.localeName,
      settings.paused,
      settings.resident,
      signedIn,
      online,
      unread,
    );
    if (_last == state) return;
    _last = state;
    final title = unread > 0 ? l.notifyUnread(unread, 'AirIM') : 'AirIM';
    final status = online ? l.online : l.offline;
    await trayManager.setToolTip(title);
    if (Platform.isMacOS) {
      await trayManager.setTitle(unread > 0 ? '$unread' : '');
    }
    await trayManager.setContextMenu(
      Menu(
        items: [
          if (signedIn)
            MenuItem(label: '$title · MQTT $status', disabled: true),
          MenuItem(key: 'open', label: l.notifyShow),
          MenuItem.separator(),
          MenuItem(
            key: 'pause',
            label: settings.paused ? l.notifyResume : l.notifyPause,
            disabled: !signedIn,
          ),
          MenuItem.checkbox(
            key: 'stay',
            label: l.notifyBackground,
            checked: settings.resident,
          ),
          MenuItem(
            key: 'settings',
            label: l.notifySettings,
            disabled: !signedIn,
          ),
          MenuItem.separator(),
          MenuItem(key: 'quit', label: l.notifyQuit),
        ],
      ),
    );
  }

  @override
  void onTrayIconMouseDown() {
    if (Platform.isWindows) {
      unawaited(notifications.restore());
    } else {
      unawaited(trayManager.popUpContextMenu());
    }
  }

  @override
  void onTrayIconRightMouseDown() => unawaited(trayManager.popUpContextMenu());

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    final settings = notifications.endpoint;
    switch (menuItem.key) {
      case 'open':
        unawaited(notifications.restore());
      case 'pause':
        notifications.pause(!settings.paused);
      case 'stay':
        notifications.stayResident(!settings.resident);
        if (!settings.resident) unawaited(notifications.restore());
      case 'settings':
        unawaited(this.settings());
      case 'quit':
        unawaited(quit());
    }
  }

  Future<void> close() async {
    notifications.trayReady = false;
    bind(null);
    notifications.endpoint.removeListener(_refresh);
    trayManager.removeListener(this);
    try {
      await trayManager.destroy();
    } catch (_) {
      // Closing must work even with an unavailable system tray.
    }
  }
}
