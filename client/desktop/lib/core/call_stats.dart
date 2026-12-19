import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;

extension on StatsReport {
  String? text(String key) {
    final value = values[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  double? number(String key) {
    final value = values[key];
    final n = value is num ? value.toDouble() : double.tryParse('$value');
    return n != null && n.isFinite ? n : null;
  }

  bool flag(String key) => values[key] == true || values[key] == 'true';
}

class CallStats {
  const CallStats({this.path, this.rttMs, this.incoming, this.outgoing});
  final String? path;
  final double? rttMs;
  final VideoStats? incoming, outgoing;
}

class VideoStats {
  const VideoStats({
    this.codec,
    this.implementation,
    this.powerEfficient = false,
    this.width,
    this.height,
    this.fps,
    this.kbps,
    this.processingMs,
    this.jitterMs,
    this.bufferMs,
    this.lossPercent,
  });
  final String? codec, implementation;
  final bool powerEfficient;
  final int? width, height;
  final double? fps, kbps, processingMs, jitterMs, bufferMs, lossPercent;
}

/// One camera track in each direction. Retain only those two reports between
/// samples, never candidate addresses. Use a monotonic clock since the native
/// report timestamps can use different units across plugin versions.
class CallStatsSampler {
  StatsReport? _inbound, _outbound;
  Duration? _last;

  CallStats sample(List<StatsReport> reports, Duration elapsed) {
    final index = {for (final r in reports) r.id: r};
    final since = _last;
    final ms = since == null ? 0.0 : (elapsed - since).inMicroseconds / 1000;
    _last = elapsed;
    String? mime(StatsReport r) => index[r.text('codecId')]?.text('mimeType');

    StatsReport? video(String type) => reports.where((r) {
      if (r.type != type || r.values['active'] == false) return false;
      final format = mime(r)?.toLowerCase();
      final kind =
          r.text('kind') ?? r.text('mediaType') ?? format?.split('/').first;
      return kind == 'video' &&
          !const {
            'video/rtx',
            'video/red',
            'video/ulpfec',
            'video/flexfec-03',
          }.contains(format);
    }).firstOrNull;

    final incoming = video('inbound-rtp'), outgoing = video('outbound-rtp');
    final transport =
        index[incoming?.text('transportId')] ??
        index[outgoing?.text('transportId')] ??
        reports
            .where(
              (r) =>
                  r.type == 'transport' &&
                  r.text('selectedCandidatePairId') != null,
            )
            .firstOrNull;
    final pairs = reports.where((r) => r.type == 'candidate-pair');
    final nominated = pairs.where(
      (r) => r.flag('nominated') && r.text('state') == 'succeeded',
    );
    final pair =
        index[transport?.text('selectedCandidatePairId')] ??
        pairs.where((r) => r.flag('selected')).firstOrNull ??
        (nominated.length == 1 ? nominated.first : null);

    final rtt = pair?.number('currentRoundTripTime');
    final stats = CallStats(
      path: _path(
        index[pair?.text('localCandidateId')],
        index[pair?.text('remoteCandidateId')],
      ),
      rttMs: rtt == null ? null : rtt * 1000,
      incoming: incoming == null
          ? null
          : _stream(incoming, _inbound, ms, mime(incoming)),
      outgoing: outgoing == null
          ? null
          : _stream(outgoing, _outbound, ms, mime(outgoing)),
    );
    _inbound = incoming;
    _outbound = outgoing;
    return stats;
  }

  static String? _path(StatsReport? local, StatsReport? remote) {
    final a = local?.text('candidateType'), b = remote?.text('candidateType');
    final relay = a == 'relay' || b == 'relay';
    if (!relay && (a == null || b == null)) return null;
    final protocol = relay
        ? (a == 'relay' ? local : remote)?.text('relayProtocol')
        : local?.text('protocol');
    return [
      relay ? 'TURN' : 'P2P',
      if (protocol != null) protocol.toUpperCase(),
    ].join(' · ');
  }

  static VideoStats _stream(
    StatsReport r,
    StatsReport? prev,
    double ms,
    String? mime,
  ) {
    final sending = r.type == 'outbound-rtp';
    double? delta(String key) {
      if (prev == null ||
          r.id != prev.id ||
          ms <= 0 ||
          r.values['ssrc'] != prev.values['ssrc']) {
        return null;
      }
      final a = r.number(key), b = prev.number(key);
      return a == null || b == null || a < b ? null : a - b;
    }

    double? averageMs(String total, double? count) {
      final seconds = delta(total);
      if (seconds == null || count == null || count == 0) return null;
      return seconds * 1000 / count;
    }

    final bytes = delta(sending ? 'bytesSent' : 'bytesReceived');
    final frames = delta(sending ? 'framesEncoded' : 'framesDecoded');
    final lost = delta('packetsLost'), received = delta('packetsReceived');
    final jitter = r.number('jitter');
    return VideoStats(
      codec: mime?.split('/').last,
      implementation: r.text(
        sending ? 'encoderImplementation' : 'decoderImplementation',
      ),
      powerEfficient: r.flag(
        sending ? 'powerEfficientEncoder' : 'powerEfficientDecoder',
      ),
      width: r.number('frameWidth')?.toInt(),
      height: r.number('frameHeight')?.toInt(),
      fps: frames == null ? r.number('framesPerSecond') : frames * 1000 / ms,
      kbps: bytes == null ? null : bytes * 8 / ms,
      processingMs: averageMs(
        sending ? 'totalEncodeTime' : 'totalDecodeTime',
        frames,
      ),
      jitterMs: jitter == null ? null : jitter * 1000,
      bufferMs: averageMs(
        'jitterBufferDelay',
        delta('jitterBufferEmittedCount'),
      ),
      lossPercent: lost != null && received != null && lost + received > 0
          ? 100 * lost / (lost + received)
          : null,
    );
  }
}
