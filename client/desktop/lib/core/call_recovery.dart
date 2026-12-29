part of 'calls.dart';

extension CallNetwork on CallController {
  /// MQTT reconnects and app resumes are hints, not proof that RTP stopped.
  void networkChanged() {
    if (mediaReady) _networkUntil = (_monitor?.tick ?? 0) + 10;
    sync();
  }
}

extension _CallRecovery on CallController {
  void _startMonitor(int epoch, CallMedia m) {
    m.onDisconnected = () {
      if (!_valid(epoch)) return;
      _disconnectedAt ??= _monitor?.tick ?? 0;
      _networkUntil = (_monitor?.tick ?? 0) + 10;
    };
    if (Platform.isAndroid) {
      _network = const EventChannel('airim/call_network')
          .receiveBroadcastStream()
          .listen((_) {
            if (_valid(epoch)) networkChanged();
          }, onError: (_) {});
    }
    _monitor = Timer.periodic(const Duration(seconds: 1), (timer) {
      final tick = timer.tick;
      if (!_valid(epoch)) return;
      if ((reconnecting || _outbox.isNotEmpty || _cancel.isNotEmpty) &&
          tick.isEven) {
        sync();
      }
      if (_disconnectedAt != null &&
          tick - _disconnectedAt! >= 3 &&
          current?.phase == Phase.CONNECTED) {
        _requestRecovery();
      }
      if (_sampling ||
          (!reconnecting &&
              _disconnectedAt == null &&
              tick > _networkUntil &&
              tick.isOdd)) {
        return;
      }
      unawaited(_sampleMedia(epoch, tick, m));
    });
  }

  Future<void> _sampleMedia(int epoch, int tick, CallMedia m) async {
    final health = _health;
    _sampling = true;
    try {
      final reports = await m.getStats();
      if (!_valid(epoch) || health != _health) return;
      final hadPath = health.relayed;
      final hadAudio = health.sendingAudio;
      health.sample(reports, tick);
      final c = current!;
      if (c.phase == Phase.CONNECTED &&
          ((hadPath != health.relayed && health.relayed != null) ||
              (hadAudio == null && health.sendingAudio != null))) {
        sync();
      }
      final peer = _peerTracks;
      if (health.transportProgress) _disconnectedAt = null;

      if (c.video && peer?.cameraOff != true && health.audioProgress) {
        if (health.noRender >= 4 && tick - _lastRebind >= 15) {
          _lastRebind = tick;
          m.rebindVideo();
        }
        if (health.noVideo >= 5 && !videoStalled) {
          videoStalled = true;
          sync();
          _refresh();
        }
      }
      if (videoStalled && (health.videoProgress || peer?.cameraOff == true)) {
        videoStalled = false;
        sync();
        _refresh();
      }
      if (!reconnecting && c.phase == Phase.CONNECTED) {
        if (health.noPackets >= 3 && health.noPackets <= 4) sync();
        if (health.lostPath(
          peer,
          video: c.video,
          changedNetwork: tick <= _networkUntil,
        )) {
          _requestRecovery();
        }
        return;
      }
      if (!reconnecting ||
          c.generation != _generation ||
          _received == 0 ||
          _sent == 0) {
        return;
      }
      final noExpectedAudio =
          peer?.muted == true ||
          (peer?.hasSendingAudio() == true && !peer!.sendingAudio);
      final idle = noExpectedAudio && (!c.video || peer?.cameraOff == true);
      final progress =
          health.audioProgress ||
          (noExpectedAudio && health.videoProgress) ||
          idle;
      _healthy = progress ? _healthy + 1 : 0;
      if (_healthy < 2 ||
          !await m.isConnected() ||
          !_valid(epoch) ||
          health != _health) {
        return;
      }
      if (c.phase == Phase.CONNECTED &&
          _request.isNotEmpty &&
          c.recoveryId == _request) {
        // Only the requester may withdraw its own transient failure.
        _cancel = _request;
        _request = '';
        _connected = true;
        sync();
      } else if (c.phase == Phase.CONNECTING && !_connected) {
        _connected = true;
        sync();
      }
    } catch (_) {
      // A missing native report cannot prove that the path has failed.
    } finally {
      if (_valid(epoch) && health == _health) _sampling = false;
    }
  }

  void _showRecovery() {
    if (reconnecting) return;
    reconnecting = true;
    _healthy = 0;
    _deadline ??= Timer(const Duration(seconds: 60), () {
      if (reconnecting) _abort(CallNotice.failed);
    });
    _refresh();
  }

  void _requestRecovery() {
    if (reconnecting || current?.phase != Phase.CONNECTED) return;
    _connected = false;
    _request = newMessageId();
    _showRecovery();
    sync();
  }

  void _switchGeneration(int generation) {
    _generation = generation;
    _fallback?.cancel();
    _fallback = null;
    _healthy = _sent = _received = 0;
    _disconnectedAt = null;
    _connected = _sampling = _needsRebuild = false;
    _outbox.clear();
    _request = _cancel = '';
    _health = CallHealth();
    _showRecovery();
  }

  Future<void> _coordinate(int epoch) async {
    final c = current;
    if (c == null || !mediaReady || c.generation != _generation) return;
    if (c.phase == Phase.CONNECTING &&
        c.connectedAtMs != Int64.ZERO &&
        origin &&
        c.recoverySupported &&
        !c.rebuilt &&
        _needsRebuild) {
      await _offerNext(epoch, true);
      return;
    }
    if (c.phase != Phase.CONNECTED) return;
    if (!c.recoverySupported) {
      if (reconnecting && origin && _request.isNotEmpty) {
        if (_generation >= 3) {
          _abort(CallNotice.failed);
          return;
        }
        await _offerNext(epoch, false);
      }
      return;
    }
    if (c.recoveryId.isEmpty) {
      if (_request.isEmpty && _connected) _recovered();
      return;
    }
    _showRecovery();
    if (c.recoveryReady && origin && _cancel.isEmpty) {
      await _offerNext(epoch, false);
    }
  }

  Future<void> _offerNext(int epoch, bool rebuild) async {
    final m = media!;
    _switchGeneration(_generation + 1);
    _rebuilding = rebuild;
    if (!rebuild) {
      try {
        await m.prepareIce(_servers);
        if (!_valid(epoch)) return;
        await m.offer(restart: true);
        return;
      } catch (_) {
        if (!_valid(epoch)) return;
        if (!current!.recoverySupported || _sent > 0) {
          _abort(CallNotice.failed);
          return;
        }
        _rebuilding = true;
      }
    }
    try {
      await m.rebuild(_servers);
      if (_valid(epoch)) await m.offer();
    } catch (_) {
      if (_valid(epoch)) _abort(CallNotice.failed);
    }
  }

  // Assign a sequence just once. After an uncertain write Sync reconciles
  // the generation, then retransmits the exact same envelope if necessary.
  Future<void> _drainSignals(int epoch) async {
    while (_valid(epoch) && _outbox.isNotEmpty && current != null) {
      final sig = _outbox.first;
      if (sig.generation != _generation) {
        _outbox.removeAt(0);
        continue;
      }
      CallResponse response;
      try {
        response = await _rpc(
          'Signal',
          SignalRequest(
            sessionToken: _token,
            callId: current!.callId,
            signal: sig,
          ),
        );
      } catch (e) {
        if (!_valid(epoch)) return;
        if (e is CoreException &&
            e.source == 'call' &&
            e.code > 0 &&
            e.code != ErrorCode.CALL_CONFLICT.value) {
          rethrow;
        }
        // Leave this and all later messages queued until a successful Sync.
        return;
      }
      if (!_valid(epoch)) return;
      _outbox.removeAt(0);
      final u = response.update;
      if (u.call.phase == Phase.ENDED) {
        _clear(_result(u.call.reason));
        return;
      }
      if (sig.kind == SignalKind.OFFER &&
          sig.generation > 1 &&
          u.call.generation == sig.generation) {
        await _apply(epoch, u);
      }
    }
  }

  void _recovered() {
    _fallback?.cancel();
    _fallback = null;
    _deadline?.cancel();
    _deadline = null;
    _rebuilding = _needsRebuild = false;
    _disconnectedAt = null;
    if (reconnecting) {
      reconnecting = false;
      _refresh();
    }
  }

  void _stopMonitor() {
    _monitor?.cancel();
    _monitor = null;
    _fallback?.cancel();
    _fallback = null;
    _deadline?.cancel();
    _deadline = null;
    unawaited(_network?.cancel());
    _network = null;
    _outbox.clear();
    _request = _cancel = '';
    reconnecting = videoStalled = _sampling = _rebuilding = _needsRebuild =
        false;
    _healthy = 0;
    _lastRebind = -30;
    _lastVideoRepair = -30;
    _networkUntil = -1;
    _disconnectedAt = null;
    _health = CallHealth();
    _peerTracks = null;
  }
}
