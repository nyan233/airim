import 'package:airim_desktop/core/call_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;

StatsReport _r(String id, String type, Map<String, dynamic> values) =>
    StatsReport(id, type, 0, values);

List<StatsReport> _reports(int tick, {int ssrc = 1}) => [
  _r('transport', 'transport', {'selectedCandidatePairId': 'pair'}),
  _r('old', 'candidate-pair', {
    'nominated': true,
    'state': 'succeeded',
    'currentRoundTripTime': 0.200,
  }),
  _r('pair', 'candidate-pair', {
    'localCandidateId': 'local',
    'remoteCandidateId': 'remote',
    'currentRoundTripTime': '0.008',
  }),
  _r('local', 'local-candidate', {'candidateType': 'host', 'protocol': 'udp'}),
  _r('remote', 'remote-candidate', {'candidateType': 'srflx'}),
  _r('codec', 'codec', {'mimeType': 'video/H264'}),
  _r('rtx', 'codec', {'mimeType': 'video/rtx'}),
  _r('audio', 'inbound-rtp', {'kind': 'audio'}),
  _r('retry', 'inbound-rtp', {'kind': 'video', 'codecId': 'rtx'}),
  _r('in', 'inbound-rtp', {
    'ssrc': ssrc,
    'transportId': 'transport',
    'codecId': 'codec',
    'mediaType': 'video',
    'decoderImplementation': 'example decoder',
    'frameWidth': 1280,
    'frameHeight': 720,
    'framesDecoded': tick * 60,
    'bytesReceived': tick * 250000,
    'totalDecodeTime': tick * .3,
    'packetsReceived': tick * 99,
    'packetsLost': tick,
    'jitter': .002,
    'jitterBufferDelay': 4.0 + tick * 1.2,
    'jitterBufferEmittedCount': tick * 60,
  }),
  _r('out', 'outbound-rtp', {
    'kind': 'video',
    'encoderImplementation': 'example encoder',
    'powerEfficientEncoder': true,
    'codecId': 'codec',
    'framesEncoded': tick * 48,
    'bytesSent': tick * 125000,
    'totalEncodeTime': tick * .48,
  }),
];

void main() {
  test(
    'selected path, codec and per-frame intervals use the video track and elapsed time',
    () {
      final sampler = CallStatsSampler();
      final first = sampler.sample(_reports(1), Duration.zero);
      expect(first.incoming!.kbps, isNull);
      expect(first.incoming!.bufferMs, isNull);
      expect(first.outgoing!.processingMs, isNull);
      final stats = sampler.sample(_reports(2), const Duration(seconds: 2));
      expect(stats.path, 'P2P · UDP');
      expect(stats.rttMs, 8);
      final rx = stats.incoming!, tx = stats.outgoing!;
      expect([rx.width, rx.height, rx.fps, rx.kbps], [1280, 720, 30, 1000]);
      expect(rx.codec, 'H264');
      expect(rx.implementation, 'example decoder');
      expect(rx.bufferMs, closeTo(20, 1e-6));
      expect(rx.jitterMs, 2);
      expect(rx.lossPercent, 1);
      expect(rx.processingMs, closeTo(5, 1e-6));
      expect([tx.fps, tx.kbps], [24, 500]);
      expect(tx.processingMs, closeTo(10, 1e-6));
      expect(tx.implementation, 'example encoder');
      expect(tx.powerEfficient, isTrue);
    },
  );

  test(
    'counter reset, no frames and SSRC change never produce bogus delays',
    () {
      final sampler = CallStatsSampler();
      VideoStats rx(int time, int tick, [int ssrc = 1]) => sampler
          .sample(_reports(tick, ssrc: ssrc), Duration(seconds: time))
          .incoming!;
      rx(0, 3);
      final reset = rx(1, 1);
      expect(reset.bufferMs, isNull);
      expect(reset.kbps, isNull);
      expect(reset.lossPercent, isNull);
      final idle = rx(2, 1);
      expect(idle.processingMs, isNull);
      expect(idle.fps, 0);
      expect(idle.lossPercent, isNull);
      expect(rx(3, 2, 42).kbps, isNull);
      expect(rx(3, 3, 42).kbps, isNull);
      expect(sampler.sample([], const Duration(seconds: 4)).incoming, isNull);
      expect(rx(5, 4).bufferMs, isNull);
    },
  );

  test('only identify a route with evidence, including remote TURN', () {
    final sampler = CallStatsSampler();
    final pair = _r('p', 'candidate-pair', {
      'remoteCandidateId': 'b',
      'state': 'succeeded',
      'nominated': 'true',
    });
    expect(sampler.sample([pair], Duration.zero).path, isNull);
    final relay = _r('b', 'remote-candidate', {
      'candidateType': 'relay',
      'protocol': 'udp',
      'relayProtocol': 'tcp',
    });
    expect(sampler.sample([pair, relay], Duration.zero).path, 'TURN · TCP');
    final other = _r('p2', 'candidate-pair', {
      'state': 'succeeded',
      'nominated': true,
    });
    expect(sampler.sample([pair, other, relay], Duration.zero).path, isNull);
  });
}
