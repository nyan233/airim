import 'dart:async';
import 'dart:io';
import 'package:livekit_client/livekit_client.dart' as lk;

import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../generated/call/api.pb.dart';
import 'call_settings.dart';

/// Tracks and textures never pass through the Go ABI.
abstract interface class CallMedia {
  set onDisconnected(void Function()? callback);
  Future<void> prepareIce(List<IceServer> servers);
  Future<void> rebuild(List<IceServer> servers);
  Future<bool> isConnected();
  void rebindVideo();
  Future<void> refreshVideoSender();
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

class RestartUnavailable implements Exception {}

// Unified Plan with BUNDLE may repeat one credential pair on several m-lines.
Set<String> _iceValues(String sdp, String key) => RegExp(
  '^a=ice-$key:([^\\s]+)',
  multiLine: true,
).allMatches(sdp).map((match) => match.group(1)!).toSet();

bool newIceCredentials(String before, String after) =>
    ['ufrag', 'pwd'].every((key) {
      final a = _iceValues(before, key), b = _iceValues(after, key);
      return a.isNotEmpty && b.isNotEmpty && a.intersection(b).isEmpty;
    });

Map<String, dynamic> peerConfiguration(List<IceServer> servers) {
  final rows = <Map<String, dynamic>>[];
  for (final s in servers) {
    for (final url in s.urls) {
      if (!url.startsWith('stun:') &&
          !(url.startsWith('turn:') &&
              (!url.contains('?') || url.endsWith('?transport=udp')))) {
        continue;
      }
      rows.add({
        'urls': [url],
        if (s.username.isNotEmpty) 'username': s.username,
        if (s.credential.isNotEmpty) 'credential': s.credential,
      });
    }
  }
  // The desktop plugin has eight server slots and uses one URL per slot.
  rows.sort(
    (a, b) =>
        (b.containsKey('credential') ? 1 : 0) -
        (a.containsKey('credential') ? 1 : 0),
  );
  return {
    'sdpSemantics': 'unified-plan',
    'tcpCandidatePolicy': 'disabled',
    'iceServers': rows.take(8).toList(),
  };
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
  void Function()? onDisconnected;
  @override
  RTCVideoRenderer? local;
  @override
  RTCVideoRenderer? remote;
  RTCPeerConnection? _pc;
  MediaStream? _stream;
  bool _closed = false;
  bool _audioSession = false;

  Future<void> _releaseAudio() async {
    if (!_audioSession) return;
    _audioSession = false;
    final audio = lk.AudioManager.instance;
    try {
      // LiveKit 2.16 controls the native WebRTC session even for P2P.
      // ignore: experimental_member_use
      await audio.deactivateAudioSession();
    } finally {
      // ignore: experimental_member_use
      await audio.setAudioSessionManagementMode(
        // ignore: experimental_member_use
        lk.AudioSessionManagementMode.automatic,
      );
    }
  }

  final _candidates = <Candidate>[];
  Timer? _batch;
  bool _first = true;
  bool _ready = false;
  bool _complete = false;
  bool _gathering = false;
  Set<String> _ufrags = {};
  List<IceServer> _configured = [];
  Future<List<StatsReport>>? _inFlight;
  final Stopwatch _age = Stopwatch();
  List<StatsReport>? _recent;

  @override
  Future<List<StatsReport>> getStats() async {
    final pc = _pc;
    if (_closed || pc == null) return [];
    if (_recent != null && _age.elapsedMilliseconds < 850) return _recent!;
    if (_inFlight != null) return _inFlight!;
    final pending = pc.getStats().timeout(const Duration(seconds: 3));
    _inFlight = pending;
    try {
      final reports = await pending;
      if (pc != _pc || _closed) return [];
      _age
        ..reset()
        ..start();
      return _recent = reports;
    } finally {
      if (_inFlight == pending) _inFlight = null;
    }
  }

  @override
  Future<void> open(
    bool video,
    List<IceServer> servers,
    CallSettings settings,
  ) async {
    await settings.initializeWebRtc();
    if (_closed) return;
    // LiveKit owns native session management after plugin registration.
    // Private P2P calls have no Room, so activate communication mode here.
    if (Platform.isAndroid || Platform.isIOS) {
      // ignore: experimental_member_use
      await lk.AudioManager.instance.setAudioSessionOptions(
        // ignore: experimental_member_use
        const lk.AudioSessionOptions.communication(),
      );
      _audioSession = true;
      if (_closed) {
        await _releaseAudio();
        return;
      }
    }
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
    await _create(servers);
  }

  @override
  Future<void> prepareIce(List<IceServer> servers) async {
    final pc = _pc;
    if (pc == null || _closed) return;
    if (servers.length == _configured.length &&
        servers.asMap().entries.every((e) => e.value == _configured[e.key])) {
      return;
    }
    if (Platform.isWindows || Platform.isLinux) throw RestartUnavailable();
    await pc.setConfiguration(peerConfiguration(servers));
    _configured = List.of(servers);
  }

  @override
  Future<void> rebuild(List<IceServer> servers) async {
    if (_closed) return;
    final old = _pc;
    _pc = null;
    _resetIce();
    _inFlight = null;
    remote?.srcObject = null;
    refresh();
    await old?.dispose();
    if (!_closed) await _create(servers);
  }

  @override
  Future<bool> isConnected() async {
    final pc = _pc;
    if (pc == null) return false;
    final state = await pc.getConnectionState();
    return pc == _pc &&
        !_closed &&
        state == RTCPeerConnectionState.RTCPeerConnectionStateConnected;
  }

  @override
  void rebindVideo() {
    final view = remote;
    final src = view?.srcObject;
    if (_closed || view == null || src == null) return;
    view.srcObject = null;
    view.srcObject = src;
    refresh();
  }

  @override
  Future<void> refreshVideoSender() async {
    final pc = _pc;
    final track = _stream?.getVideoTracks().firstOrNull;
    if (_closed || pc == null || track == null || !track.enabled) return;
    for (final sender in await pc.getSenders()) {
      if (sender.track?.kind != 'video' || pc != _pc || _closed) continue;
      // Reattach the existing source without touching the microphone or
      // acquiring another camera. Keep track.enabled under user control.
      await sender.replaceTrack(null);
      if (!_closed && pc == _pc) {
        try {
          await sender.replaceTrack(track);
        } catch (_) {
          if (!_closed && pc == _pc) {
            await sender.setTrack(track, takeOwnership: false);
          }
        }
      }
      return;
    }
  }

  Future<void> _create(List<IceServer> servers) async {
    final stream = _stream!;
    final pc = await createPeerConnection(peerConfiguration(servers));
    if (_closed) {
      await pc.dispose();
      return;
    }
    _pc = pc;
    _configured = List.of(servers);
    pc.onTrack = (event) {
      if (!_closed &&
          pc == _pc &&
          event.streams.isNotEmpty &&
          event.track.kind == 'video') {
        remote?.srcObject = event.streams.first;
        refresh();
      }
    };
    pc.onIceConnectionState = (state) {
      if (_closed || pc != _pc) return;
      if (state == RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
        onDisconnected?.call();
      }
      if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        connection(false);
      }
    };
    pc.onConnectionState = (state) {
      if (_closed || pc != _pc) return;
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        onDisconnected?.call();
      }
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        connection(true);
      }
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        connection(false);
      }
    };
    pc.onIceCandidate = (ice) {
      if (_closed ||
          pc != _pc ||
          ice.candidate == null ||
          ice.candidate!.isEmpty) {
        return;
      }
      final fragment = RegExp(
        r'\bufrag\s+(\S+)',
      ).firstMatch(ice.candidate!)?.group(1);
      if (fragment != null &&
          _ufrags.isNotEmpty &&
          !_ufrags.contains(fragment)) {
        return;
      }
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
      if (_closed || pc != _pc) return;
      if (state == RTCIceGatheringState.RTCIceGatheringStateGathering) {
        _gathering = true;
      }
      if (!_gathering ||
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
    _recent = null;
    _gathering = false;
    _ufrags = {};
    _ready = false;
    _complete = false;
  }

  Future<void> _describe(
    RTCSessionDescription description,
    SignalKind kind,
  ) async {
    if (_closed) return;
    _ufrags = _iceValues(description.sdp ?? '', 'ufrag');
    await _pc!.setLocalDescription(description);
    if (_closed) return;
    send(Signal(kind: kind, sdp: description.sdp));
    _ready = true;
    _flush();
  }

  @override
  Future<void> offer({bool restart = false}) async {
    _resetIce();
    final pc = _pc!;
    final before = restart ? (await pc.getLocalDescription())?.sdp : null;
    if (restart) await pc.restartIce();
    final o = await pc.createOffer({});
    if (restart && !newIceCredentials(before ?? '', o.sdp ?? '')) {
      throw RestartUnavailable();
    }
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
    _recent = null;
    onDisconnected = null;
    _batch?.cancel();
    local?.srcObject = null;
    remote?.srcObject = null;
    await Future.wait([
      if (_stream != null) _stop(_stream!),
      if (_pc != null) _pc!.dispose(),
      if (local != null) local!.dispose(),
      if (remote != null) remote!.dispose(),
    ]).whenComplete(_releaseAudio);
  }
}
