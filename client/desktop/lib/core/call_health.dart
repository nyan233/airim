import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;

import '../generated/call/api.pb.dart';
import 'call_stats.dart';

// Missing fields, SSRC changes and a suspended sampler are not packet loss.
class CallHealth {
  final _previous = <String, (String, num)>{};
  final _sampler = CallStatsSampler();
  int? _tick, _silent, _frozen, _unpainted;
  bool? sendingAudio, sendingVideo, relayed;
  bool audioProgress = false, videoProgress = false, transportProgress = false;
  int noPackets = 0, noVideo = 0, noRender = 0;

  TrackState tracks(bool muted, bool cameraOff) => TrackState(
    muted: muted,
    cameraOff: cameraOff,
    sendingAudio: sendingAudio,
    sendingVideo: sendingVideo,
    relayed: relayed,
  );

  void sample(List<StatsReport> reports, int tick) {
    final previous = _tick;
    _tick = tick;
    if (previous == null || tick - previous > 4) {
      _previous.clear();
      _silent = _frozen = _unpainted = null;
    }
    final path = _sampler.sample(reports, Duration(seconds: tick)).path;
    relayed = path?.startsWith('TURN');
    final index = {for (final r in reports) r.id: r};
    StatsReport? media(String direction, String kind) => reports.where((r) {
      if (r.type != direction || r.values['active'] == false) return false;
      final mime = '${index[r.values['codecId']]?.values['mimeType']}'
          .toLowerCase();
      if (const {
        'video/rtx',
        'video/red',
        'video/ulpfec',
        'video/flexfec-03',
      }.contains(mime)) {
        return false;
      }
      return (r.values['kind'] ??
              r.values['mediaType'] ??
              mime.split('/').first) ==
          kind;
    }).firstOrNull;
    bool? advancing(String name, StatsReport? r, String field) {
      final old = _previous.remove(name);
      if (r == null) return null;
      final count = num.tryParse('${r.values[field]}');
      if (count == null || !count.isFinite) return null;
      final key = '${r.id}/${r.values['ssrc']}';
      _previous[name] = (key, count);
      if (old == null || old.$1 != key || old.$2 > count) return null;
      return count > old.$2;
    }

    final a = media('inbound-rtp', 'audio'), v = media('inbound-rtp', 'video');
    final audio = advancing('audio', a, 'packetsReceived');
    final video = advancing('video', v, 'packetsReceived');
    final decoded = advancing('decode', v, 'framesDecoded');
    final rendered = advancing('render', v, 'framesRendered');
    sendingAudio = advancing(
      'sendAudio',
      media('outbound-rtp', 'audio'),
      'packetsSent',
    );
    sendingVideo = advancing(
      'sendVideo',
      media('outbound-rtp', 'video'),
      'packetsSent',
    );
    audioProgress = audio == true;
    videoProgress = (rendered ?? decoded ?? video) == true;
    transportProgress = audioProgress || video == true;
    final from = previous ?? tick;
    _silent = (!transportProgress && (audio == false || video == false))
        ? (_silent ?? from)
        : null;
    _frozen = (rendered ?? decoded ?? video) == false
        ? (_frozen ?? from)
        : null;
    _unpainted = (rendered == false && decoded == true)
        ? (_unpainted ?? from)
        : null;
    noPackets = tick - (_silent ?? tick);
    noVideo = tick - (_frozen ?? tick);
    noRender = tick - (_unpainted ?? tick);
  }

  bool lostPath(
    TrackState? peer, {
    required bool video,
    required bool changedNetwork,
  }) {
    if (noPackets < 5) return false;
    final expectAudio = peer?.muted != true;
    final expectVideo = video && peer?.cameraOff != true;
    return (expectAudio && (peer?.sendingAudio == true || changedNetwork)) ||
        (expectVideo &&
            (peer?.sendingVideo == true || changedNetwork || peer == null));
  }
}
