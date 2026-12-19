import 'dart:async';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:protobuf/protobuf.dart';

import '../generated/call/api.pb.dart';
import 'call_media.dart';
import 'call_settings.dart';
import 'media_transfers.dart' show newMessageId;
import 'native_core.dart';

enum CallNotice {
  unavailable,
  busy,
  elsewhere,
  media,
  ended,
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
  bool mediaReady = false, switchFailed = false;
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

  void bind(Int64 user, String token) {
    if (!_alive || (_me == user && _token == token)) return;
    _clear();
    _ended.clear();
    _me = user;
    _token = token;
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
    waiting = true;
    notice = null;
    _refresh();
    final req = InviteRequest(
      sessionToken: _token,
      peerId: target,
      video: video,
      requestId: newMessageId(),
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

  Future<void> accept() {
    if (!incoming || waiting) return Future.value();
    waiting = true;
    _consent = current!.callId;
    _ring?.cancel();
    _refresh();
    final req = ActionRequest(sessionToken: _token, callId: current!.callId);
    return _run((epoch) async {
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
    if (incoming && _consent == null) {
      _clear();
      return Future.value();
    }
    return end();
  }

  Future<void> end() {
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
      sync();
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
    final r = await _rpc(
      'Sync',
      SyncRequest(
        sessionToken: _token,
        callId: current?.callId,
        generation: _generation,
        afterSeq: _received,
        ringing: incoming,
        connected: _connected,
      ),
    );
    if (!_valid(epoch) || !r.hasUpdate()) return;
    await _apply(epoch, r.update, servers: r.iceServers, fromSync: true);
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
      if (previous != null || _consent == c.callId) {
        _clear(u.answeredElsewhere ? CallNotice.elsewhere : _result(c.reason));
      }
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
      _generation = c.generation;
      _sent = 0;
      _received = 0;
      _connected = false;
    }
    if (c.phase == Phase.RINGING &&
        c.expiresAtMs.toInt() <= DateTime.now().millisecondsSinceEpoch) {
      if (previous != null) _clear(CallNotice.missed);
      return;
    }
    if (servers != null) _servers = servers;
    current = c;
    notice = null;
    waiting = false;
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
      final timeout = c.phase == Phase.CONNECTED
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
      await media!.receive(sig);
      if (!_valid(epoch)) return;
      _received = sig.seq;
    }
  }

  void _ringOnce() {
    if (!incoming) return;
    unawaited(SystemSound.play(SystemSoundType.alert).catchError((_) {}));
    unawaited(HapticFeedback.mediumImpact().catchError((_) {}));
  }

  void _send(Signal sig) {
    final gen = _generation;
    unawaited(
      _run((epoch) async {
        if (gen != _generation || current == null) return;
        sig.generation = gen;
        sig.seq = ++_sent;
        final r = await _rpc(
          'Signal',
          SignalRequest(
            sessionToken: _token,
            callId: current!.callId,
            signal: sig,
          ),
          retry: true,
        );
        if (_valid(epoch) && r.update.call.phase == Phase.ENDED) {
          _clear(_result(r.update.call.reason));
        }
      }),
    );
  }

  void _connection(bool ok) {
    _connected = ok;
    if (ok) {
      sync();
      return;
    }
    if (origin && current?.phase == Phase.CONNECTED && _generation < 3) {
      unawaited(
        _run((epoch) async {
          _generation++;
          _sent = 0;
          _received = 0;
          await media!.offer(restart: true);
        }),
      );
    } else if (!origin && current?.phase == Phase.CONNECTED) {
      sync();
    } else {
      _abort(CallNotice.failed);
    }
  }

  void toggleMic() {
    if (!mediaReady) return;
    muted = !muted;
    media?.microphone(!muted);
    _refresh();
  }

  void toggleVideo() {
    if (!mediaReady || current?.video != true) return;
    cameraOff = !cameraOff;
    media?.camera(!cameraOff);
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
    Reason.MISSED => CallNotice.missed,
    Reason.BUSY => CallNotice.busy,
    Reason.FAILED => CallNotice.failed,
    _ => CallNotice.ended,
  };
  void _remember(String id) {
    _ended.add(id);
    if (_ended.length > 32) _ended.remove(_ended.first);
  }

  void _clear([CallNotice? reason]) {
    if (current != null) _remember(current!.callId);
    _epoch++;
    _pending = Future.value();
    _syncQueued = false;
    _consent = null;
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
    if (old != null) unawaited(old.close().catchError((_) {}));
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
    _clear();
    super.dispose();
  }
}
