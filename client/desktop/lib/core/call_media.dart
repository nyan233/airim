import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../generated/call/api.pb.dart';
import 'call_settings.dart';

/// Tracks and textures never pass through the Go ABI.
abstract interface class CallMedia {
  RTCVideoRenderer? get local;
  RTCVideoRenderer? get remote;
  Future<void> open(bool video, List<IceServer> servers, CallSettings settings);
  Future<List<StatsReport>> getStats();
  Future<void> offer({bool restart = false});
  Future<void> receive(Signal signal);
  void microphone(bool enabled);
  void camera(bool enabled);
  Future<void> switchCamera();
  Future<void> close();
}

typedef MediaFactory =
    CallMedia Function(
      void Function(Signal) send,
      void Function(bool) connection,
      void Function() refresh,
    );

class WebRtcMedia implements CallMedia {
  WebRtcMedia(this.send, this.connection, this.refresh);
  final void Function(Signal) send;
  final void Function(bool) connection;
  final void Function() refresh;
  @override
  RTCVideoRenderer? local;
  @override
  RTCVideoRenderer? remote;
  RTCPeerConnection? _pc;
  MediaStream? _stream;
  bool _closed = false;
  final _candidates = <Candidate>[];
  Timer? _batch;
  bool _first = true;
  bool _ready = false;
  bool _complete = false;

  @override
  Future<List<StatsReport>> getStats() async {
    final pc = _pc;
    if (_closed || pc == null) return [];
    return pc.getStats();
  }

  @override
  Future<void> open(
    bool video,
    List<IceServer> servers,
    CallSettings settings,
  ) async {
    await settings.initializeWebRtc();
    if (_closed) return;
    final stream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video ? settings.preset.constraints : false,
    });
    if (_closed) {
      await _stop(stream);
      return;
    }
    _stream = stream;
    if (stream.getAudioTracks().isEmpty ||
        (video && stream.getVideoTracks().isEmpty)) {
      throw StateError('Missing media track');
    }
    if (video) {
      final preview = RTCVideoRenderer(), incoming = RTCVideoRenderer();
      try {
        await preview.initialize();
        await incoming.initialize();
      } catch (_) {
        await preview.dispose();
        await incoming.dispose();
        rethrow;
      }
      if (_closed) {
        await preview.dispose();
        await incoming.dispose();
        return;
      }
      local = preview..srcObject = stream;
      remote = incoming;
      refresh();
    }
    final pc = await createPeerConnection({
      'sdpSemantics': 'unified-plan',
      'iceServers': [
        for (final s in servers)
          {
            'urls': s.urls.toList(),
            if (s.username.isNotEmpty) 'username': s.username,
            if (s.credential.isNotEmpty) 'credential': s.credential,
          },
      ],
    });
    if (_closed) {
      await pc.dispose();
      return;
    }
    _pc = pc;
    pc.onTrack = (event) {
      if (!_closed && event.streams.isNotEmpty && event.track.kind == 'video') {
        remote?.srcObject = event.streams.first;
        refresh();
      }
    };
    pc.onConnectionState = (state) {
      if (_closed) return;
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        connection(true);
      }
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        connection(false);
      }
    };
    pc.onIceCandidate = (ice) {
      if (_closed || ice.candidate == null || ice.candidate!.isEmpty) return;
      _candidates.add(
        Candidate(
          candidate: ice.candidate,
          mid: ice.sdpMid,
          index: ice.sdpMLineIndex,
        ),
      );
      if (!_ready) return;
      if (_first || _candidates.length >= 16) {
        _flush();
      } else {
        _batch ??= Timer(const Duration(milliseconds: 30), _flush);
      }
    };
    pc.onIceGatheringState = (state) {
      if (_closed ||
          state != RTCIceGatheringState.RTCIceGatheringStateComplete) {
        return;
      }
      _complete = true;
      if (_ready) _flush();
    };
    for (final track in stream.getTracks()) {
      if (_closed) return;
      await pc.addTrack(track, stream);
    }
  }

  void _flush() {
    _batch?.cancel();
    _batch = null;
    if (_closed || !_ready) return;
    while (_candidates.isNotEmpty || _complete) {
      final batch = _candidates.take(16).toList();
      _candidates.removeRange(0, batch.length);
      final end = _complete && _candidates.isEmpty;
      send(Signal(kind: SignalKind.ICE, candidates: batch, complete: end));
      _first = false;
      if (end) {
        _complete = false;
        _ready = false;
      }
    }
  }

  void _resetIce() {
    _batch?.cancel();
    _batch = null;
    _candidates.clear();
    _first = true;
    _ready = false;
    _complete = false;
  }

  Future<void> _describe(
    RTCSessionDescription description,
    SignalKind kind,
  ) async {
    if (_closed) return;
    await _pc!.setLocalDescription(description);
    if (_closed) return;
    send(Signal(kind: kind, sdp: description.sdp));
    _ready = true;
    _flush();
  }

  @override
  Future<void> offer({bool restart = false}) async {
    _resetIce();
    final o = await _pc!.createOffer({if (restart) 'iceRestart': true});
    await _describe(o, SignalKind.OFFER);
  }

  @override
  Future<void> receive(Signal signal) async {
    if (_closed) return;
    final pc = _pc!;
    if (signal.kind == SignalKind.ICE) {
      for (final c in signal.candidates) {
        await pc.addCandidate(RTCIceCandidate(c.candidate, c.mid, c.index));
      }
      return;
    }
    final request = signal.kind == SignalKind.OFFER;
    if (request) _resetIce();
    await pc.setRemoteDescription(
      RTCSessionDescription(signal.sdp, request ? 'offer' : 'answer'),
    );
    if (request && !_closed) {
      await _describe(await pc.createAnswer(), SignalKind.ANSWER);
    }
  }

  @override
  void microphone(bool enabled) {
    for (final track in _stream?.getAudioTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = enabled;
    }
  }

  @override
  void camera(bool enabled) {
    for (final track in _stream?.getVideoTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = enabled;
    }
  }

  @override
  Future<void> switchCamera() async {
    final tracks = _stream?.getVideoTracks();
    if (tracks != null && tracks.isNotEmpty) {
      await Helper.switchCamera(tracks.first);
    }
  }

  static Future<void> _stop(MediaStream stream) async {
    for (final track in stream.getTracks()) {
      try {
        await track.stop();
      } catch (_) {}
    }
    await stream.dispose();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _batch?.cancel();
    local?.srcObject = null;
    remote?.srcObject = null;
    await Future.wait([
      if (_stream != null) _stop(_stream!),
      if (_pc != null) _pc!.dispose(),
      if (local != null) local!.dispose(),
      if (remote != null) remote!.dispose(),
    ]);
  }
}
