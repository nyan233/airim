part of 'system_notifications.dart';

/// Projects the existing call controller onto one system notification. Call
/// actions never wait behind profile lookups or the chat reconciliation queue.
class _CallNotifications {
  _CallNotifications(this.bridge);

  final SystemNotifications bridge;
  NotificationPlatform get host => bridge.platform;
  ChatModel? _model;
  Object? _session;
  rtc.Call? _call;
  bool _caller = false, _answerOnResume = false;
  String _ref = '';
  String? _pictureTarget;
  String _name = '';
  String? _photo;
  final _seen = <String>{};
  Timer? _deadline, _clock;
  CallAlert? _desired, _posted;
  Future<void> delivery = Future.value();

  bool handled(String id) => _seen.contains(id);

  void bind(ChatModel m) {
    if (!host.supportsCalls || (_model == m && _session == m.timelineSession)) {
      return;
    }
    unawaited(detach(_model));
    _model = m;
    _session = m.timelineSession;
    m.calls.addListener(update);
    update();
  }

  Future<void> detach(ChatModel? m) {
    if (m == null || m != _model) return delivery;
    m.calls.removeListener(update);
    _model = null;
    _session = null;
    _seen.clear();
    _forget();
    _display(null);
    return delivery;
  }

  void _forget() {
    _picture(null, null);
    _deadline?.cancel();
    _clock?.cancel();
    _clock = null;
    _answerOnResume = false;
    _call = null;
    _ref = _name = '';
    _photo = null;
  }

  // Configure auto-entry while the activity is still visible. Home gestures
  // on Android 12+ arrive too late to opt in from a background callback.
  void _picture(String? target, String? label) {
    if (!host.isAndroid || _pictureTarget == target) return;
    _pictureTarget = target;
    unawaited(host.callPicture(target, label));
  }

  bool _current(ChatModel m) =>
      m == _model && _session == m.timelineSession && bridge._current(m);

  bool get _enabled =>
      host.ready &&
      host.canShowKind(NoticeKind.call) &&
      !bridge.endpoint.paused;

  void activate(String target, {bool lockedVoice = false}) {
    final m = _model;
    final c = _call;
    if (m == null || c == null || !_current(m) || _ref.isEmpty) return;
    final parts = target.split('/');
    if (parts.length != 3 || parts[1] != _ref) return;
    final action = CallAction.values
        .where((v) => v.name == parts.last)
        .firstOrNull;
    final ctl = m.calls;
    if (ctl.current?.callId != c.callId || action == null) return;
    // Only an explicit tap in the private Android call activity can grant
    // voice consent without resuming the chat. Video always needs unlock.
    if (lockedVoice &&
        (!host.isAndroid || c.video || action != CallAction.answer)) {
      return;
    }
    final ringing = c.phase == rtc.Phase.RINGING;
    if (ringing &&
        ((!_enabled && target != _pictureTarget) ||
            ctl.waiting ||
            c.expiresAtMs.toInt() <= DateTime.now().millisecondsSinceEpoch)) {
      return;
    }

    switch (action) {
      case CallAction.open:
        unawaited(bridge.restore().catchError((Object _) {}));
      case CallAction.answer:
        if (!ctl.canAnswer) return;
        if (host.isAndroid && !m.inForeground && !lockedVoice) {
          // The activity intent can precede Flutter's resumed event.
          _answerOnResume = true;
          return;
        }
        if (bridge.requiresCallConfirmation?.call() == true) {
          // Show the existing direct-media warning before collecting consent.
          unawaited(bridge.restore().catchError((Object _) {}));
          return;
        }
        final ref = _ref;
        unawaited(
          ctl.accept(
            notificationValid: () =>
                _current(m) &&
                ref == _ref &&
                _enabled &&
                (!host.isAndroid ||
                    m.inForeground ||
                    lockedVoice && ctl.current?.video == false) &&
                bridge.requiresCallConfirmation?.call() != true,
          ),
        );
      case CallAction.reject:
        if (ctl.canAnswer) unawaited(ctl.end());
      case CallAction.cancel:
        if (ringing && ctl.origin) unawaited(ctl.end());
      case CallAction.hangup:
        if (c.phase == rtc.Phase.CONNECTING || c.phase == rtc.Phase.CONNECTED) {
          unawaited(ctl.end());
        }
    }
  }

  void update() {
    final m = _model;
    if (m == null || !_current(m)) return;
    final ctl = m.calls;
    ctl.ringInApp = m.inForeground && !bridge.endpoint.paused;
    final c = ctl.current;
    if (c == null) {
      if (_call != null) _finish(ctl.notice);
      return;
    }
    final l = bridge.strings();
    if (_call?.callId != c.callId) {
      _forget();
      _ref = 'call-${newMessageId()}';
      _caller = ctl.origin;
      _name = notificationLine(notificationDisplayName(m, ctl.peer), 60);
      _photo = m.profiles['${ctl.peer}']?.avatarUrl;
      _seen.add(c.callId);
      if (_seen.length > 32) _seen.remove(_seen.first);
    }
    _call = c;
    final ringing = c.phase == rtc.Phase.RINGING;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (host.isAndroid && (!ringing || _caller)) {
      final end = ringing ? CallAction.cancel : CallAction.hangup;
      _picture('call/$_ref/${end.name}', ringing ? l.callCancel : l.callHangup);
    }
    if (_answerOnResume && m.inForeground) {
      _answerOnResume = false;
      activate('call/$_ref/answer');
      if (_call != c) return;
    }
    final media = host.isAndroid && ctl.mediaReady;
    // Android's microphone/camera foreground service needs its notification
    // even when the user has paused optional alerts.
    if ((!media && (!_enabled || m.inForeground)) ||
        ringing && c.expiresAtMs.toInt() <= now) {
      _clock?.cancel();
      _clock = null;
      _display(null);
      return;
    }
    final stage = ringing
        ? _caller
              ? CallStage.outgoing
              : ctl.waiting
              ? CallStage.answering
              : CallStage.incoming
        : c.connectedAtMs.toInt() > 0
        ? CallStage.ongoing
        : CallStage.connecting;
    final kind = c.video ? l.callVideo : l.callAudio;
    final ongoing = ctl.reconnecting
        ? l.callReconnecting
        : c.video
        ? l.callVideoOngoing
        : l.callVoiceOngoing;
    final body = switch (stage) {
      CallStage.incoming =>
        host.isWindows
            ? (c.video
                  ? l.callDesktopVideoInvitation
                  : l.callDesktopVoiceInvitation)
            : (c.video ? l.callVideoInvitation : l.callVoiceInvitation),
      CallStage.outgoing => '$kind · ${l.callWaiting}',
      CallStage.answering => l.callAnswering,
      CallStage.connecting => '$kind · ${l.callConnecting}',
      CallStage.ongoing =>
        host.isAndroid
            ? ongoing
            : '$ongoing · ${callDuration(now - c.connectedAtMs.toInt())}',
      CallStage.finished => throw StateError('active call'),
    };
    final actions = switch (stage) {
      CallStage.incoming => {
        CallAction.reject: l.callReject,
        CallAction.answer: l.callPickUp,
      },
      CallStage.outgoing => {CallAction.cancel: l.callCancel},
      CallStage.answering || CallStage.finished => <CallAction, String>{},
      _ => {
        if (!host.isAndroid) CallAction.open: l.callReturn,
        CallAction.hangup: l.callHangup,
      },
    };
    if (ringing) {
      _deadline?.cancel();
      _deadline = Timer(
        Duration(milliseconds: c.expiresAtMs.toInt() - now),
        update,
      );
    }
    if (!host.isAndroid && stage == CallStage.ongoing) {
      _clock ??= Timer.periodic(const Duration(seconds: 1), (_) => update());
    }
    _display(
      CallAlert(
        ref: _ref,
        title: _name.isEmpty ? l.notifyCallTitle : _name,
        body: body,
        stage: stage,
        actions: actions,
        video: c.video,
        avatarUrl: _photo,
        anonymousTitle: l.notifyCallTitle,
        unlockHint: c.video ? l.callUnlockVideo : l.callUnlockMic,
        hideCaller: bridge.endpoint.hideCaller,
        mediaReady: media,
        connectedAt: c.connectedAtMs.toInt(),
        expiresAt: ringing ? c.expiresAtMs.toInt() : 0,
      ),
    );
  }

  void _finish(CallNotice? reason) {
    final previous = _desired;
    final c = _call!;
    final caller = _caller;
    _forget();
    if (previous == null ||
        previous.ref != _posted?.ref ||
        !_enabled ||
        _model!.inForeground) {
      _display(null);
      return;
    }
    final l = bridge.strings();
    final now = DateTime.now().millisecondsSinceEpoch;
    final body = switch (reason) {
      CallNotice.cancelled => caller ? l.callCancelled : l.callPeerCancelled,
      CallNotice.elsewhere => l.callElsewhere,
      CallNotice.declined => caller ? l.callPeerDeclined : l.callDeclined,
      CallNotice.missed => l.callMissed,
      CallNotice.incomingMissed => l.callIncomingMissed,
      CallNotice.media => l.callAccessFailed,
      CallNotice.failed => l.callConnectionFailed,
      CallNotice.unavailable => l.callUnavailable,
      CallNotice.busy => l.callBusy,
      null when c.phase == rtc.Phase.RINGING =>
        caller ? l.callCancelled : l.callDeclined,
      _ =>
        c.connectedAtMs.toInt() > 0
            ? '${l.callEnded} · ${callDuration(now - c.connectedAtMs.toInt())}'
            : l.callEnded,
    };
    _display(
      CallAlert(
        ref: previous.ref,
        title: previous.title,
        body: body,
        actions: const {},
        stage: CallStage.finished,
        video: c.video,
        avatarUrl: previous.avatarUrl,
        anonymousTitle: l.notifyCallTitle,
        hideCaller: bridge.endpoint.hideCaller,
        expiresAt: now + 3000,
      ),
    );
    _deadline = Timer(const Duration(seconds: 3), () => _display(null));
  }

  // Re-evaluate after every asynchronous boundary. A delayed avatar must
  // never make an expired call reappear, nor clear a newer notification.
  void _display(CallAlert? next) {
    final old = _desired;
    if (old?.ref == next?.ref &&
        old?.stage == next?.stage &&
        old?.body == next?.body &&
        old?.hideCaller == next?.hideCaller &&
        old?.mediaReady == next?.mediaReady &&
        old?.expiresAt == next?.expiresAt) {
      return;
    }
    _desired = next;
    delivery = delivery
        .then((_) async {
          if (next != _desired) return;
          final previous = _posted;
          if (previous != null && previous.ref != next?.ref) {
            _posted = null;
            await host.clear(previous);
          }
          if (next == null || next != _desired) return;
          final same = previous?.ref == next.ref;
          if (same && next.stage == CallStage.finished) {
            if (!await host.callVisible(next)) {
              _posted = null;
              await host.clear(next);
              return;
            }
          }
          if (same &&
              previous!.stage == CallStage.ongoing &&
              next.stage == CallStage.ongoing &&
              !host.isAndroid) {
            await host.updateCallDuration(next);
            return;
          }
          Uint8List? image;
          if (next.avatarUrl?.isNotEmpty == true) {
            try {
              image = await bridge
                  .avatar(next.avatarUrl!)
                  .timeout(const Duration(milliseconds: 200));
            } catch (_) {
              // Uncached and corrupt photos use the system's app icon.
            }
          }
          if (next != _desired) return;
          _posted = next;
          await host.show(
            next,
            next.target(CallAction.open),
            avatar: image,
            silent: next.stage != CallStage.incoming || same,
          );
        })
        .catchError((Object _) async {
          // A failed replacement must not leave working buttons for an old phase.
          final stale = _posted;
          _posted = null;
          if (stale != null) await host.clear(stale).catchError((Object _) {});
        });
  }
}
