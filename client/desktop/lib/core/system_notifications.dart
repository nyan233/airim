import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../generated/client/runtime.pb.dart';
import '../generated/call/api.pb.dart' as rtc;
import '../generated/contact/api.pb.dart' as contact;
import '../l10n/strings.dart';
import 'chat_model.dart';
import 'calls.dart';
import 'media_transfers.dart' show newMessageId;
import 'desktop_core.dart';
import '../generated/client/desktop_ipc.pb.dart';
import 'notification_content.dart';
import 'notification_platform.dart';
import 'push_endpoint.dart';

part 'call_notifications.dart';

typedef OpenNotice =
    void Function(NoticeKind kind, ConversationState? conversation);

/// Application-scoped bridge. Only durable, realtime candidates can create
/// notifications. Snapshots and ordinary recovery may only edit existing ones.
class SystemNotifications {
  SystemNotifications(
    Directory support, {
    required this.strings,
    required this.restore,
    this.requiresCallConfirmation,
    required this.banner,
    this.dismissBanner,
    required this.avatar,
    NotificationPlatform? platform,
  }) : platform = platform ?? NotificationPlatform(support) {
    endpoint = PushEndpoint(support, _remote);
    this.platform.onLockedVoiceAnswer = (target) =>
        _calls.activate(target, lockedVoice: true);
  }

  final NotificationPlatform platform;
  late final PushEndpoint endpoint;
  final AppLocalizations Function() strings;
  final Future<void> Function() restore;
  final bool Function()? requiresCallConfirmation;
  late final _calls = _CallNotifications(this);
  final void Function(Notice n, VoidCallback tap) banner;
  final VoidCallback? dismissBanner;
  final Future<Uint8List?> Function(Notice notice) avatar;
  bool trayReady = false;
  bool Function(String key)? visible;
  OpenNotice? _navigate;
  ChatModel? _model;
  String? _pending;
  bool _disposed = false;
  bool _permissionBusy = false;
  Object? _stoppingSession;
  final _seen = <String>{};
  final _shown = <String, Notice>{};
  Future<void> _delivery = Future.value();

  Future<void> initialize() async {
    await endpoint.load();
    try {
      await platform.initialize(strings(), _open);
    } catch (_) {
      // An unavailable host must not prevent login, persistence or MQTT.
      platform.ready = false;
    }
  }

  bool _current(ChatModel m) =>
      identical(m, _model) &&
      m.loggedIn &&
      !_disposed &&
      !m.disposed &&
      endpoint.owner == notificationOwner(m);

  void snapshot(ChatModel m, {bool directory = true}) {
    if (_disposed || m.disposed || m.timelineSession == _stoppingSession) {
      return;
    }
    if (!m.loggedIn) {
      if (_model != null || endpoint.owner.isNotEmpty) unawaited(signOut());
      return;
    }
    if (!_current(m)) {
      _model = m;
      endpoint.bind(m, platform.allowed, strings().localeName);
      _whenReady();
      if (directory) _enqueue(m, () => _reconcile(m, discover: true));
    } else if (directory) {
      _enqueue(m, () => _reconcile(m, discover: true));
    } else if (_shown.isNotEmpty) {
      _enqueue(m, () => _reconcile(m));
    }
    _calls.bind(m);
  }

  void contactFromHost() => _navigate?.call(NoticeKind.contact, null);
  void openFromHost(ConversationState chat) =>
      _navigate?.call(NoticeKind.chat, chat);
  void connect(OpenNotice open) {
    _navigate = open;
    _whenReady();
  }

  // The chat shell can mount before the first directory sync binds its owner.
  // Wait for both before opening a pending tap or requesting permission.
  void _whenReady() {
    final open = _navigate;
    final m = _model;
    if (open == null || m == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_navigate != open || !_current(m)) return;
      if (_pending != null) {
        _open(_pending);
      } else if (m.inForeground &&
          !endpoint.prompted &&
          platform.ready &&
          !platform.allowed &&
          (platform.isAndroid || !Platform.isWindows)) {
        unawaited(refresh(request: true));
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void disconnect(OpenNotice open) {
    if (_navigate == open) _navigate = null;
  }

  Future<void> refresh({bool request = false}) async {
    if (_permissionBusy || _disposed) return;
    _permissionBusy = true;
    try {
      // A language change on the sign-in screen precedes account binding.
      if (platform.ready) await platform.syncChannel(strings());
      if (_model == null || _disposed) return;
      if (request) endpoint.prompted = true;
      await platform.permissions(request: request);
      final m = _model;
      if (m == null || !_current(m)) return;
      endpoint.update(
        permission: platform.allowed,
        locale: strings().localeName,
      );
      _calls.update();
      _enqueue(m, () => _reconcile(m, discover: true));
    } catch (_) {
      endpoint.reportFailure();
    } finally {
      _permissionBusy = false;
    }
  }

  void pause(bool paused) {
    endpoint.update(pause: paused);
    _calls.update();
    if (paused) {
      if (_model?.core case final DesktopCore d) {
        unawaited(
          d.control
              .request(
                DesktopMethod.WINDOW,
                DesktopWindow(
                  action: DesktopWindow_Action.SETTINGS,
                  reference: 'pause',
                ),
              )
              .then<void>((_) {})
              .catchError((Object _) {}),
        );
      }
      dismissBanner?.call();
      _shown.clear();
      unawaited(platform.clearAll().catchError((Object _) {}));
    }
  }

  void stayResident(bool enabled) => endpoint.setResident(enabled);

  void hideCaller(bool enabled) {
    endpoint.setHideCaller(enabled);
    _calls.update();
  }

  void callVisibilityChanged(ChatModel m) {
    if (_current(m)) _calls.update();
  }

  Future<void> detachCalls(ChatModel m) => _calls.detach(m);

  @visibleForTesting
  Future<void> get callsDelivered => _calls.delivery;

  Future<void> previewAlert(ChatModel m) async {
    if (!_current(m) || endpoint.paused) return;
    if (m.core case final DesktopCore d) {
      await d.control.request(
        DesktopMethod.WINDOW,
        DesktopWindow(
          action: DesktopWindow_Action.SETTINGS,
          reference: 'preview',
        ),
      );
      return;
    }
    final l = strings();
    await _present(
      m,
      Notice(NoticeKind.test, 'test-local', l.notifyTest, l.notifyPreviewBody),
    );
  }

  void _enqueue(ChatModel m, Future<void> Function() work) {
    final session = m.timelineSession;
    _delivery = _delivery
        .then((_) async {
          if (_current(m) && session == m.timelineSession) await work();
        })
        .catchError((Object _) {
          // Best-effort notification errors are isolated from message sync.
        });
  }

  @visibleForTesting
  Future<void> get delivered => _delivery;

  bool _first(String id) {
    if (!_seen.add(id)) return false;
    if (_seen.length > 1024) _seen.remove(_seen.first);
    return true;
  }

  ConversationState? _find(ChatModel m, String key) => m.headerFor(key);

  void realtime(ChatModel m, RuntimeEvent event) {
    if (!_current(m) || endpoint.paused || !platform.allowed) return;
    if (event.kind == EventKind.REALTIME_NOTICE) {
      final key = conversationKey(event.peerId, event.groupId);
      if (!_first('$key:${event.messageId}')) return;
      _enqueue(m, () async {
        var chat = _find(m, key);
        if (chat == null) return;
        if (!m.preferences.containsKey(key)) await m.loadPreferences(chat);
        // A notification may reuse names and photos already available to
        // chat. Only its delivery preferences require a network lookup.
        chat = _find(m, key);
        if (!_current(m) || chat == null) return;
        final notice = await m.withNotice(chat, event.messageId, (c) {
          // Paged headers have no bodies. Check the hydrated candidate
          // before notifying again about an already presented call.
          final entry = c.messages
              .where((e) => e.msgId == event.messageId)
              .firstOrNull;
          if (entry != null &&
              entry.content.hasCall() &&
              _calls.handled(entry.content.call.callId)) {
            return null;
          }
          return chatNotice(m, c, strings(), newId: event.messageId);
        });
        if (_current(m) && notice != null) await _present(m, notice);
      });
    } else if (event.kind == EventKind.NOTIFICATION) {
      final hint = event.notification;
      if (hint.schemaVersion != 1) return;
      if (hint.eventType == 'contact.changed') {
        _enqueue(m, () async {
          final h = contact.NotificationHint.fromBuffer(hint.payload);
          if (!isCurrentApplication(m, h)) return;
          final ref = _applicationRef(h.peerId, h.applicationVersion);
          if (!_first(ref)) return;
          await _present(
            m,
            Notice(
              NoticeKind.contact,
              ref,
              'AirIM',
              strings().notifyNewContact,
            ),
          );
        });
      } else if (hint.eventType == 'syspush.test') {
        _enqueue(m, () async {
          if (hint.payload.length != 6) return;
          final code = ascii.decode(hint.payload);
          if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(code) ||
              !_first('test-$code')) {
            return;
          }
          await _present(
            m,
            Notice(
              NoticeKind.test,
              'test-$code',
              strings().notifyTest,
              strings().notifyTestBody(code),
            ),
          );
        });
      }
    }
  }

  String _applicationRef(Object peer, Object version) =>
      'contact-${notificationHash('${endpoint.owner}:$peer:$version')}';

  String _target(Notice n) => '${endpoint.owner}/${n.kind.name}/${n.ref}';

  Future<void> _present(ChatModel m, Notice n, {bool silent = false}) async {
    if (!_current(m) || endpoint.paused || !platform.canShow(n)) return;
    final target = _target(n);
    if (!silent && m.inForeground && n.kind != NoticeKind.test) {
      if (n.key != null && visible?.call(n.key!) == true) return;
      banner(n, () => _open(target));
      return;
    }
    Uint8List? image;
    if (!silent &&
        (n.avatarUserId != null || n.avatarUrl?.isNotEmpty == true)) {
      try {
        image = await avatar(n).timeout(const Duration(milliseconds: 250));
      } catch (_) {
        // No cached avatar. The app icon is always available.
      }
    }
    if (!_current(m) || endpoint.paused) return;
    await platform.show(n, target, silent: silent, avatar: image);
    if (!_current(m) || endpoint.paused) {
      await platform.clear(n);
      return;
    }
    if (n.kind != NoticeKind.test) _shown[n.ref] = n;
  }

  Future<void> _reconcile(ChatModel m, {bool discover = false}) async {
    if (endpoint.paused || !platform.allowed) return;
    final active = await platform.active();
    if (!_current(m)) return;
    if (active.isEmpty) {
      _shown.clear();
      return;
    }
    if (discover) {
      for (final c in m.state.conversations) {
        final key = conversationKey(c.peerId, c.groupId);
        final ref = notificationRef(m, key);
        if (_shown.containsKey(ref)) continue;
        final candidate = Notice(NoticeKind.chat, ref, '', '', key: key);
        final found = active
            .where((a) => platform.matches(a, candidate))
            .firstOrNull;
        if (found == null) continue;
        _shown[ref] = Notice(
          NoticeKind.chat,
          ref,
          found.title ?? '',
          found.body ?? '',
          key: key,
        );
      }
    }
    for (final n in _shown.values.toList()) {
      if (!_current(m)) return;
      if (!active.any((a) => platform.matches(a, n))) {
        _shown.remove(n.ref);
        continue;
      }
      Notice? next;
      if (n.kind == NoticeKind.chat) {
        final c = _find(m, n.key!);
        if (c != null && m.unread(c) != 0) {
          if (!m.preferences.containsKey(n.key)) await m.loadPreferences(c);
          if (!_current(m)) return;
          next = await m.withNotice(
            c,
            null,
            (chat) => chatNotice(m, chat, strings()),
          );
          if (!_current(m)) return;
        }
      } else if (m.state.applications.any(
        (a) =>
            m.activeApplication(a) &&
            _applicationRef(a.peerId, a.applicationVersion) == n.ref,
      )) {
        continue;
      }
      if (next == null) {
        await platform.clear(n);
        _shown.remove(n.ref);
      } else if (next.title != n.title || next.body != n.body) {
        await _present(m, next, silent: true);
      }
    }
  }

  void _remote(RemoteMessage message, bool clicked) {
    final m = _model;
    if (m == null ||
        !_current(m) ||
        !endpoint.accepts(message.data['recipient_ref'])) {
      return;
    }
    final kind = switch (message.data['kind']) {
      'chat.new' => NoticeKind.chat,
      'contact.requested' => NoticeKind.contact,
      'syspush.test' => NoticeKind.test,
      _ => null,
    };
    if (kind == null) return;
    final target = '${endpoint.owner}/${kind.name}/remote';
    if (clicked) {
      _open(target);
      return;
    }
    final id = message.data['notice_ref'];
    final alert = message.notification;
    if (id is! String ||
        id.isEmpty ||
        alert == null ||
        !_first(id) ||
        !m.inForeground ||
        endpoint.paused) {
      return;
    }
    _enqueue(m, () async {
      if (kind != NoticeKind.test) await m.sync();
      if (!_current(m) || !m.inForeground) return;
      if (kind == NoticeKind.chat) {
        final key = m.state.conversations
            .map((c) => conversationKey(c.peerId, c.groupId))
            .where(
              (key) =>
                  notificationRef(m, key) == message.data['conversation_ref'],
            )
            .firstOrNull;
        if (key == null || visible?.call(key) == true) return;
        final chat = _find(m, key);
        if (chat == null || m.unread(chat) == 0) return;
        if (!m.preferences.containsKey(key)) await m.loadPreferences(chat);
        if (!_current(m) ||
            !m.inForeground ||
            await m.withNotice(
                  chat,
                  null,
                  (c) => chatNotice(m, c, strings()),
                ) ==
                null ||
            !_current(m)) {
          return;
        }
      } else if (kind == NoticeKind.contact && m.pendingApplications == 0) {
        return;
      }
      final n = Notice(kind, id, alert.title ?? 'AirIM', alert.body ?? '');
      if (kind == NoticeKind.test) {
        await _present(m, n);
      } else if (platform.canShow(n)) {
        banner(n, () => _open(target));
      }
    });
  }

  void _open(String? target) {
    if (target == null || _disposed) return;
    if (target.startsWith('call/')) {
      _calls.activate(target);
      return;
    }
    final m = _model;
    if (m == null || _navigate == null) {
      _pending = target;
      return;
    }
    _pending = null;
    final parts = target.split('/');
    if (parts.length != 3 || parts.first != endpoint.owner || !_current(m)) {
      return;
    }
    final kind = NoticeKind.values.where((k) => k.name == parts[1]).firstOrNull;
    if (kind == null || kind == NoticeKind.call) return;
    _enqueue(m, () async {
      await restore();
      if (kind == NoticeKind.test || !_current(m)) return;
      if (parts.last == 'remote' || kind == NoticeKind.contact) await m.sync();
      if (!_current(m)) return;
      final chat = kind == NoticeKind.chat && parts.last != 'remote'
          ? m.state.conversations
                .where(
                  (c) =>
                      notificationRef(
                        m,
                        conversationKey(c.peerId, c.groupId),
                      ) ==
                      parts.last,
                )
                .firstOrNull
          : null;
      _navigate?.call(kind, chat);
    });
  }

  Future<void> signOut() async {
    dismissBanner?.call();
    _stoppingSession = _model?.timelineSession;
    final detach = _calls.detach(_model);
    _model = null;
    _pending = null;
    _seen.clear();
    _shown.clear();
    await Future.wait([
      detach,
      endpoint.unbind(),
      platform.clearAll().catchError((Object _) {}),
    ]);
  }

  void dispose() {
    _disposed = true;
    platform.onLockedVoiceAnswer = null;
    unawaited(_calls.detach(_model));
    endpoint.dispose();
  }
}
