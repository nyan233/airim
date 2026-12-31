import 'dart:convert';
import 'dart:io';

import 'package:flutter_webrtc/flutter_webrtc.dart' show WebRTC;
import 'package:path/path.dart' as p;
import 'native_plugins.dart';

enum VideoPreset {
  hd(1280, 720, 30),
  smooth(960, 540, 30),
  previous(1280, 720, 24);

  const VideoPreset(this.width, this.height, this.fps);
  final int width, height, fps;

  String get label => '${height}p · $fps fps';

  Map<String, dynamic> get constraints => {
    'facingMode': 'user',
    'width': {'ideal': width},
    'height': {'ideal': height},
    'frameRate': {'ideal': fps},
  };
}

/// The native factory is shared across accounts and survives hanging up.
class CallSettings {
  CallSettings([Directory? support])
    : _file = support == null
          ? null
          : File(p.join(support.path, 'video_call.json'));

  final File? _file;
  bool _zero = true;
  VideoPreset _preset = VideoPreset.hd;
  bool? _activeZero;
  Future<void>? _initializing;

  bool get zeroPlayoutDelay => _zero;
  VideoPreset get preset => _preset;
  bool? get activeZeroPlayoutDelay => _activeZero;

  Future<void> load() async {
    final file = _file;
    if (file == null) return;
    try {
      final data = jsonDecode(await file.readAsString());
      if (data is! Map) return;
      if (data['zeroPlayoutDelay'] is bool) _zero = data['zeroPlayoutDelay'];
      _preset =
          VideoPreset.values
              .where((v) => v.name == data['preset'])
              .firstOrNull ??
          VideoPreset.hd;
    } on FileSystemException {
      // A first launch or missing preferences should not block calls.
    } on FormatException {
      // Use the defaults until the user saves again.
    }
  }

  Future<void> save({
    required bool zeroPlayoutDelay,
    required VideoPreset preset,
  }) async {
    await _file?.writeAsString(
      jsonEncode({'zeroPlayoutDelay': zeroPlayoutDelay, 'preset': preset.name}),
      flush: true,
    );
    _zero = zeroPlayoutDelay;
    _preset = preset;
  }

  // Must precede even audio-only getUserMedia. Subsequent initialize calls
  // are ignored by the plugin until the process exits.
  Future<void> initializeWebRtc() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    final zero = _zero;
    try {
      await ensureWindowsPlugin('rtc');
      await WebRTC.initialize(options: {'zeroPlayoutDelay': zero});
      _activeZero = zero;
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }
}
