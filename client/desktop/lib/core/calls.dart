import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'desktop_core.dart';
import '../generated/client/desktop_ipc.pb.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:protobuf/protobuf.dart';

import '../generated/call/api.pb.dart';
import 'call_health.dart';
import 'call_media.dart';
import 'call_settings.dart';
import 'media_transfers.dart' show newMessageId;
import 'native_core.dart';

part 'call_recovery.dart';

enum CallNotice {
  unavailable,
  busy,
  elsewhere,
  media,
  ended,
  cancelled,
  incomingMissed,
  declined,
  missed,
  failed,
}

class CallController extends ChangeNotifier {
  CallController(
    this.core, {
    this.createMedia = WebRtcMedia.new,
    CallSettings? settings,
  }) : settings = settings ?? CallSettings();
  final CallSettings settings;
  final ClientCore core;
  final MediaFactory createMedia;
  Call? current;
  CallNotice? notice;
  CallMedia? media;
  bool muted = false, cameraOff = false, waiting = false;
  // The system notification owns the alert while the app is in the background.
  bool ringInApp = true;
  bool mediaReady = false, switchFailed = false;
  bool reconnecting = false, videoStalled = false;
  CallHealth _health = CallHealth();
  TrackState? _peerTracks;
  final _outbox = <Signal>[];
  Timer? _monitor, _fallback, _deadline;
  StreamSubscription<dynamic>? _network;
  int? _disconnectedAt;
  int _lastVideoRepair = -30;
  int _networkUntil = -1, _healthy = 0, _lastRebind = -30;
  bool _sampling = false, _rebuilding = false, _needsRebuild = false;
  String _request = '', _cancel = '';
  bool _alive = true, _connected = false, _syncQueued = false;
  String? _consent;
  int _epoch = 0, _sent = 0, _received = 0, _generation = 1;
  String _token = '';
  Int64 _me = Int64.ZERO;
  List<IceServer> _servers = [];
  Timer? _poll, _ring, _dismiss, _expiry;
  Future<void> _pending = Future.value();
  final _ended = <String>{};

  bool get incoming =>
      current?.phase == Phase.RINGING && current?.calleeId == _me;
  bool get origin => current?.callerId == _me;
  Int64 get peer =>
      (origin ? current?.calleeId : current?.callerId) ?? Int64.ZERO;

  bool get remote => core is DesktopCore && !(core as DesktopCore).isCall;
  Future<void> released = Future.value();
  StreamSubscription<DesktopCall>? _summary;
  String? _renderedIncoming;
  void releaseAlert() {
    if (!remote) return;
    _ring?.cancel();
    _renderedIncoming = null;
  }

  Future<void> presented(String id) async {
    if (!remote ||
        waiting ||
        !incoming ||
        current?.callId != id ||
        _renderedIncoming == id) {
      return;
    }
    _renderedIncoming = id;
    try {
      final result = await (core as DesktopCore).call(
        DesktopCall(action: DesktopCall_Action.STATUS, callId: id),
      );
      if (!_alive ||
          _renderedIncoming != id ||
          !incoming ||
          waiting ||
          result.state != 'ring') {
        return;
      }
      _ringOnce();
      _ring = Timer.periodic(const Duration(seconds: 3), (_) => _ringOnce());
    } catch (_) {
      if (_renderedIncoming == id) _renderedIncoming = null;
    }
  }

  Future<void> _respond(DesktopCall_Action action) async {
    if (waiting || !incoming) return;
    final id = current!.callId;
    releaseAlert();
    waiting = true;
    _refresh();
    try {
      await (core as DesktopCore).call(DesktopCall(action: action, callId: id));
    } catch (_) {
      if (_alive && current?.callId == id) {
        waiting = false;
        _refresh();
      }
    }
  }

  Future<void> returnToCall() async {
    await (core as DesktopCore).call(
      DesktopCall(action: DesktopCall_Action.RETURN),
    );
  }

  // Only the dedicated renderer receives an already authorized call.
  Future<void> grant(DesktopCall g) async {
    if (core is! DesktopCore ||
        !(core as DesktopCore).isCall ||
        g.callId.isEmpty) {
      throw StateError('Missing call grant');
    }
    final r = CallResponse.fromBuffer(g.snapshot);
    if (!r.hasUpdate() ||
        r.update.answeredElsewhere ||
        r.update.call.callId != g.callId) {
      throw StateError('Stale call grant');
    }
    if (g.settings.isNotEmpty) {
      try {
        final options = jsonDecode(utf8.decode(g.settings));
        if (options is Map) {
          await settings.save(
            zeroPlayoutDelay: options['zeroPlayoutDelay'] != false,
            preset:
                VideoPreset.values
                    .where((p) => p.name == options['preset'])
                    .firstOrNull ??
                VideoPreset.hd,
          );
        }
      } on FormatException {
        /* use device defaults */
      }
    }
    _me = g.owner;
    _token = 'call';
    _consent = g.callId;
    await _apply(_epoch, r.update, servers: r.iceServers, fromSync: true);
  }

  void bind(Int64 user, String token) {
    if (!_alive || (_me == user && _token == token)) return;
    _clear();
    _ended.clear();
    _me = user;
    _token = token;
    if (remote) {
      final host = core as DesktopCore;
      _summary ??= host.calls.listen((v) {
        if (!_alive || _token.isEmpty) return;
        final previous = current?.callId;
        current = v.snapshot.isEmpty ? null : Call.fromBuffer(v.snapshot);
        if (previous != current?.callId || !incoming) releaseAlert();
        waiting = false;
        _refresh();
      });
      if (token.isNotEmpty) {
        unawaited(
          host
              .call(DesktopCall(action: DesktopCall_Action.STATUS))
              .then<void>((_) {})
              .catchError((Object _) {}),
        );
      }
      return;
    }
    if (token.isNotEmpty) sync();
  }

  void _refresh() {
    if (_alive) notifyListeners();
  }

  bool _valid(int epoch) => _alive && epoch == _epoch;
  Future<void> _run(Future<void> Function(int) job) {
    if (!_alive || _token.isEmpty) return Future.value();
    final epoch = _epoch;
    return _pending = _pending.then((_) async {
      if (!_valid(epoch)) return;
      try {
        await job(epoch);
      } catch (e) {
        if (!_valid(epoch)) return;
        if (e is CoreException &&
            e.source == 'call' &&
            e.code == ErrorCode.CALL_CONFLICT.value) {
          sync();
          return;
        }
        final busy =
            e is CoreException &&
            e.source == 'call' &&
            e.code == ErrorCode.CALL_BUSY.value;
        _abort(busy ? CallNotice.busy : CallNotice.unavailable);
      }
    });
  }

  Future<CallResponse> _rpc(
    String method,
    GeneratedMessage req, {
    bool retry = false,
  }) async {
    final epoch = _epoch;
    for (var n = 0; ; n++) {
      try {
        return CallResponse.fromBuffer(await core.invoke('call/$method', req));
      } catch (e) {
        if (n > 0 ||
            !retry ||
            !_valid(epoch) ||
            (e is CoreException && e.source == 'call' && e.code > 0)) {
          rethrow;
        }
        await Future<void>.delayed(const Duration(milliseconds: 150));
        if (!_valid(epoch)) rethrow;
      }
    }
  }

  Future<void> dial(Int64 target, bool video) {
    if (waiting || current != null || target == _me || _token.isEmpty) {
      return Future.value();
    }
    if (remote) {
      return _run((_) async {
        await (core as DesktopCore).call(
          DesktopCall(
            action: DesktopCall_Action.DIAL,
            peer: target,
            video: video,
          ),
        );
      });
    }
    waiting = true;
    notice = null;
    _refresh();
    final req = InviteRequest(
      sessionToken: _token,
      peerId: target,
      video: video,
      requestId: newMessageId(),
      recoverySupported: true,
    );
    return _run((epoch) async {
      final res = await _rpc('Invite', req, retry: true);
      final c = res.update.call;
      if (!_valid(epoch)) {
        if (_alive &&
            req.sessionToken == _token &&
            c.callId.isNotEmpty &&
            c.phase != Phase.ENDED &&
            c.callerId == _me) {
          await _terminate(c.callId, req.sessionToken, false);
        }
        return;
      }
      waiting = false;
      if (!res.hasUpdate() ||
          c.callerId != _me ||
          c.calleeId != target ||
          c.video != video ||
          c.callId.isEmpty) {
        _clear(CallNotice.unavailable);
        return;
      }
      if (_ended.contains(c.callId)) {
        _clear(CallNotice.ended);
        return;
      }
      _consent = c.callId;
      await _apply(epoch, res.update, servers: res.iceServers);
    });
  }

  bool get canAnswer =>
      incoming &&
      !waiting &&
      current!.expiresAtMs.toInt() > DateTime.now().millisecondsSinceEpoch;

  Future<void> accept({bool Function()? notificationValid}) {
    if (!canAnswer) return Future.value();
    if (remote) return _respond(DesktopCall_Action.ANSWER);
    waiting = true;
    _refresh();
    final req = ActionRequest(
      sessionToken: _token,
      callId: current!.callId,
      recoverySupported: true,
    );
    return _run((epoch) async {
      // A notification may have waited for unlock. Check this exact call,
      // never whichever call happens to be active when the app resumes.
      if (notificationValid != null) {
        var confirmed = false;
        try {
          final reply = await _rpc(
            'Sync',
            SyncRequest(sessionToken: _token, callId: req.callId),
          );
          if (!_valid(epoch) || current?.callId != req.callId) return;
          final u = reply.update;
          if (u.call.callId == req.callId) {
            if (u.answeredElsewhere || u.call.phase != Phase.RINGING) {
              await _apply(epoch, u, fromSync: true);
              return;
            }
            confirmed =
                u.call.expiresAtMs.toInt() >
                DateTime.now().millisecondsSinceEpoch;
          }
        } on CoreException catch (e) {
          if (!_valid(epoch)) return;
          if (e.source == 'call' &&
              (e.code == ErrorCode.CALL_NOT_FOUND.value ||
                  e.code == ErrorCode.CALL_FORBIDDEN.value)) {
            _clear(CallNotice.ended);
            return;
          }
        } catch (_) {
          // Leave the visible call available for a manual retry.
        }
        if (!_valid(epoch)) return;
        if (!confirmed ||
            !notificationValid() ||
            !incoming ||
            current!.expiresAtMs.toInt() <=
                DateTime.now().millisecondsSinceEpoch) {
          waiting = false;
          _refresh();
          sync();
          return;
        }
      }
      _consent = req.callId;
      _ring?.cancel();
      final res = await _rpc('Accept', req, retry: true);
      if (!_valid(epoch)) {
        if (_alive &&
            req.sessionToken == _token &&
            res.hasUpdate() &&
            !res.update.answeredElsewhere &&
            res.update.call.phase != Phase.ENDED) {
          await _terminate(req.callId, req.sessionToken, false);
        }
        return;
      }
      waiting = false;
      await _apply(epoch, res.update, servers: res.iceServers);
    });
  }

  // Leaving this device should not decline a call on every other device.
  Future<void> leave() {
    if (remote) return Future.value();
    if (incoming && _consent == null) {
      _clear();
      return Future.value();
    }
    return end();
  }

  Future<void> end() {
    if (remote) return _respond(DesktopCall_Action.REJECT);
    final id = current?.callId;
    final reject = incoming && _consent != id;
    final token = _token;
    _clear();
    if (id == null) return Future.value();
    return _terminate(id, token, reject);
  }

  Future<void> _terminate(String id, String token, bool reject) async {
    try {
      await _rpc(
        reject ? 'Reject' : 'Hangup',
        ActionRequest(sessionToken: token, callId: id),
        retry: true,
      );
    } catch (_) {
      /* A local hangup releases devices even if the network is down. */
    }
  }

  void _abort(CallNotice reason) {
    final id = current?.callId;
    if (id != null && _consent == id) unawaited(_terminate(id, _token, false));
    _clear(reason);
  }

  void event(String type, List<int> payload) {
    if (!_alive || _token.isEmpty) return;
    if (type == 'call.resync') {
      networkChanged();
      return;
    }
    Update u;
    try {
      u = Update.fromBuffer(payload);
    } catch (_) {
      sync();
      return;
    }
    if (!u.hasCall() || u.call.callId.isEmpty) return;
    if (u.call.callerId != _me && u.call.calleeId != _me) return;
    if (_ended.contains(u.call.callId)) return;
    if (current?.callId == u.call.callId && u.call.version < current!.version) {
      return;
    }
    if (type == 'call.video_stalled' &&
        current?.callId == u.call.callId &&
        u.call.generation == _generation) {
      sync();
      return;
    }
    if (u.call.phase == Phase.ENDED || u.answeredElsewhere) {
      _remember(u.call.callId);
      if (current?.callId == u.call.callId) {
        _clear(
          u.answeredElsewhere ? CallNotice.elsewhere : _result(u.call.reason),
        );
      }
      return;
    }
    unawaited(_run((epoch) => _apply(epoch, u)));
  }

  void sync() {
    if (remote) return;
    if (_syncQueued || !_alive || _token.isEmpty) return;
    _syncQueued = true;
    unawaited(
      _run((epoch) async {
        _syncQueued = false;
        try {
          await _sync(epoch);
        } on CoreException catch (e) {
          if (!_valid(epoch) || current == null) return;
          if (e.source == 'call' &&
              (e.code == ErrorCode.CALL_NOT_FOUND.value ||
                  e.code == ErrorCode.CALL_FORBIDDEN.value)) {
            _clear(CallNotice.ended);
          }
        } catch (_) {
          // Reconnection, the active-call timer or expiry will reconcile it.
        }
      }),
    );
  }

  Future<void> _sync(int epoch) async {
    final c = current;
    final supported =
        c?.recoverySupported == true && c?.phase == Phase.CONNECTED;
    final r = await _rpc(
      'Sync',
      SyncRequest(
        sessionToken: _token,
        callId: current?.callId,
        generation: _generation,
        afterSeq: _received,
        ringing: incoming,
        connected: _connected && _received > 0 && _sent > 0,
        tracks: mediaReady
            ? (_health.tracks(muted, cameraOff)..videoStalled = videoStalled)
            : null,
        requestRecovery: supported ? _request : '',
        readyFor: supported && _cancel.isEmpty ? c?.recoveryId : null,
        cancelRecovery: supported ? _cancel : '',
      ),
    );
    if (!_valid(epoch) || !r.hasUpdate()) return;
    if (r.update.hasPeerTracks()) _peerTracks = r.update.peerTracks;
    if (_cancel.isNotEmpty && r.update.call.recoveryId != _cancel) _cancel = '';
    await _apply(epoch, r.update, servers: r.iceServers, fromSync: true);
    if (!_valid(epoch) || current == null) return;
    await _drainSignals(epoch);
    if (_valid(epoch)) await _coordinate(epoch);
    if (_valid(epoch) &&
        !reconnecting &&
        !cameraOff &&
        current?.video == true &&
        r.update.call.generation == _generation &&
        r.update.peerTracks.videoStalled &&
        current?.phase == Phase.CONNECTED &&
        _monitor != null &&
        _monitor!.tick - _lastVideoRepair >= 20) {
      _lastVideoRepair = _monitor!.tick;
      await media?.refreshVideoSender();
    }
  }

  Future<void> _apply(
    int epoch,
    Update u, {
    List<IceServer>? servers,
    bool fromSync = false,
  }) async {
    final c = u.call;
    if (!_valid(epoch) || c.callId.isEmpty || _ended.contains(c.callId)) return;
    if (c.callerId != _me && c.calleeId != _me) return;
    final previous = current;
    if (previous != null &&
        (previous.callId != c.callId || previous.version > c.version)) {
      return;
    }
    if (u.answeredElsewhere || c.phase == Phase.ENDED) {
      _remember(c.callId);
      if (previous != null || _consent == c.callId) {
        _clear(u.answeredElsewhere ? CallNotice.elsewhere : _result(c.reason));
      }
      return;
    }
    // Redelivery is not a fresh invitation. A later deadline must not
    // extend this call or bring back a locally dismissed notification.
    if (previous?.phase == Phase.RINGING &&
        c.phase == Phase.RINGING &&
        previous!.expiresAtMs <= c.expiresAtMs) {
      return;
    }
    // A restored app cannot silently reopen a microphone or camera.
    if (previous == null &&
        _consent != c.callId &&
        (c.phase != Phase.RINGING || c.calleeId != _me)) {
      return;
    }
    if (c.phase != Phase.RINGING && _consent != c.callId) {
      _clear(CallNotice.elsewhere);
      return;
    }
    if (c.generation < _generation) return;
    if (c.generation > _generation) {
      // MQTT has no refreshed TURN credentials. Sync replays the full new
      // generation before an answerer starts collecting candidates.
      if (!fromSync && mediaReady) {
        sync();
        return;
      }
      _switchGeneration(c.generation);
    }
    if (c.phase == Phase.RINGING &&
        c.expiresAtMs.toInt() <= DateTime.now().millisecondsSinceEpoch) {
      if (previous != null) _clear(CallNotice.missed);
      return;
    }
    if (servers != null) _servers = servers;
    current = c;
    if (c.recoveryId.isNotEmpty && !fromSync) sync();
    if (c.phase == Phase.CONNECTING && c.connectedAtMs != Int64.ZERO) {
      _showRecovery();
      if (origin && c.recoverySupported && !c.rebuilt && _fallback == null) {
        _fallback = Timer(const Duration(seconds: 8), () {
          if (!_valid(epoch) || current?.phase != Phase.CONNECTING) {
            return;
          }
          // One side may already be receiving. Only the server knows when
          // both legs completed this generation.
          _needsRebuild = true;
          sync();
        });
      }
    }
    if (c.phase == Phase.CONNECTED &&
        c.generation == _generation &&
        _connected &&
        c.recoveryId.isEmpty &&
        _request.isEmpty) {
      _recovered();
    }
    notice = null;
    // A queued ringing update can complete while the user is answering.
    if (c.phase != Phase.RINGING || previous == null) waiting = false;
    _dismiss?.cancel();
    if (previous?.phase != c.phase) {
      _poll?.cancel();
      _ring?.cancel();
      _poll = Timer.periodic(
        Duration(seconds: c.phase == Phase.CONNECTED ? 20 : 3),
        (_) => sync(),
      );
      if (incoming) {
        _ringOnce();
        _ring = Timer.periodic(const Duration(seconds: 3), (_) => _ringOnce());
        sync();
      }
    }
    if (fromSync || previous?.phase != c.phase) {
      _expiry?.cancel();
      final seconds = switch (c.phase) {
        Phase.RINGING => 30,
        Phase.CONNECTING => 22,
        _ => 62,
      };
      // The local deadline also stops capture if HTTP and MQTT are both lost.
      final timeout = c.phase == Phase.CONNECTED && !reconnecting
          ? seconds * 1000
          : (c.expiresAtMs.toInt() -
                    DateTime.now().millisecondsSinceEpoch +
                    1500)
                .clamp(1000, seconds * 1000);
      _expiry = Timer(Duration(milliseconds: timeout), () {
        if (_valid(epoch)) _abort(CallNotice.ended);
      });
    }
    _refresh();
    if (c.phase == Phase.RINGING) return;
    if (media == null) {
      // Only an authenticated HTTP reply includes TURN credentials.
      if (servers == null) {
        await _sync(epoch);
        return;
      }
      final m = createMedia(
        (s) {
          if (_valid(epoch)) _send(s);
        },
        (ok) {
          if (_valid(epoch)) _connection(ok);
        },
        () {
          if (_valid(epoch)) _refresh();
        },
      );
      media = m;
      try {
        await m.open(c.video, _servers, settings);
        if (!_valid(epoch)) return;
        mediaReady = true;
        _startMonitor(epoch, m);
        _refresh();
        if (origin) await m.offer();
      } catch (_) {
        if (_valid(epoch)) _abort(CallNotice.media);
        return;
      }
    }
    for (final sig in u.signals) {
      if (!_valid(epoch)) return;
      if (sig.generation != _generation || sig.seq <= _received) continue;
      if (sig.seq != _received + 1) {
        if (!fromSync) sync();
        return;
      }
      if (sig.kind == SignalKind.OFFER && sig.generation > 1) {
        if (sig.rebuild) {
          await media!.rebuild(_servers);
        } else {
          try {
            await media!.prepareIce(_servers);
          } on RestartUnavailable {
            // A fresh peer connection needs a matching rebuild offer.
          }
        }
        if (!_valid(epoch)) return;
      }
      await media!.receive(sig);
      if (!_valid(epoch)) return;
      _received = sig.seq;
    }
  }

  void _ringOnce() {
    if (!ringInApp || !canAnswer) return;
    unawaited(SystemSound.play(SystemSoundType.alert).catchError((_) {}));
    unawaited(HapticFeedback.mediumImpact().catchError((_) {}));
  }

  void _send(Signal sig) {
    if (current == null) return;
    sig.generation = _generation;
    sig.seq = ++_sent;
    if (sig.kind == SignalKind.OFFER && _rebuilding) sig.rebuild = true;
    _outbox.add(sig);
    if (_outbox.length == 1) unawaited(_run(_drainSignals));
  }

  void _connection(bool ok) {
    final c = current;
    if (c == null) return;
    if (ok) {
      _disconnectedAt = null;
      if (_generation > 1 && c.recoverySupported && reconnecting) return;
      _connected = true;
      sync();
      return;
    }
    _connected = false;
    if (c.phase == Phase.CONNECTED) {
      _requestRecovery();
    } else if (c.connectedAtMs == Int64.ZERO) {
      _abort(CallNotice.failed);
    }
  }

  void toggleMic() {
    if (!mediaReady) return;
    muted = !muted;
    media?.microphone(!muted);
    sync();
    _refresh();
  }

  void toggleVideo() {
    if (!mediaReady || current?.video != true) return;
    cameraOff = !cameraOff;
    media?.camera(!cameraOff);
    sync();
    _refresh();
  }

  Future<void> switchCamera() async {
    if (!mediaReady || switchFailed || cameraOff || current?.video != true) {
      return;
    }
    final epoch = _epoch;
    try {
      await media?.switchCamera();
    } catch (_) {
      if (!_valid(epoch)) return;
      switchFailed = true;
      _refresh();
    }
  }

  CallNotice _result(Reason r) => switch (r) {
    Reason.DECLINED => CallNotice.declined,
    Reason.CANCELLED => CallNotice.cancelled,
    Reason.MISSED => origin ? CallNotice.missed : CallNotice.incomingMissed,
    Reason.BUSY => CallNotice.busy,
    Reason.FAILED => CallNotice.failed,
    _ => CallNotice.ended,
  };
  void _remember(String id) {
    _ended.add(id);
    if (_ended.length > 32) _ended.remove(_ended.first);
  }

  void _clear([CallNotice? reason]) {
    _stopMonitor();
    if (current != null) _remember(current!.callId);
    _epoch++;
    _pending = Future.value();
    _syncQueued = false;
    _consent = null;
    _renderedIncoming = null;
    _ring?.cancel();
    _poll?.cancel();
    _dismiss?.cancel();
    _expiry?.cancel();
    final old = media;
    media = null;
    mediaReady = false;
    switchFailed = false;
    current = null;
    _servers = [];
    _sent = 0;
    _received = 0;
    _generation = 1;
    _connected = false;
    muted = false;
    cameraOff = false;
    waiting = false;
    notice = reason;
    if (old != null) released = old.close().catchError((_) {});
    if (reason != null) {
      _dismiss = Timer(const Duration(seconds: 3), () {
        notice = null;
        _refresh();
      });
    }
    _refresh();
  }

  @override
  void dispose() {
    if (!_alive) return;
    _alive = false;
    unawaited(_summary?.cancel());
    _clear();
    super.dispose();
  }
}
