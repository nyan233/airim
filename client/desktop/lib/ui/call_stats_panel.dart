import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/call_media.dart';
import '../core/call_stats.dart';
import '../l10n/strings.dart';

/// Sample only while expanded. A slow or failed getStats must not hold up
/// signaling or leave a timer running after the call.
class CallStatsPanel extends StatefulWidget {
  const CallStatsPanel({
    super.key,
    required this.media,
    required this.zeroPlayoutDelay,
  });
  final CallMedia media;
  final bool? zeroPlayoutDelay;

  @override
  State<CallStatsPanel> createState() => _CallStatsPanelState();
}

class _CallStatsPanelState extends State<CallStatsPanel> {
  final _sampler = CallStatsSampler();
  final _clock = Stopwatch();
  late final Timer _timer;
  CallStats? _stats;
  bool _reading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _clock.start();
    unawaited(_read());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _read());
  }

  @override
  void dispose() {
    _timer.cancel();
    _clock.stop();
    super.dispose();
  }

  Future<void> _read() async {
    if (_reading) return;
    _reading = true;
    try {
      final reports = await widget.media.getStats();
      if (!mounted) return;
      final stats = _sampler.sample(reports, _clock.elapsed);
      setState(() {
        _stats = stats;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _reading = false;
    }
  }

  String _value(double? n, String unit, [int digits = 1]) =>
      n == null ? '—' : '${n.toStringAsFixed(digits)}$unit';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, s = _stats, zero = widget.zeroPlayoutDelay;
    final rx = s?.incoming, tx = s?.outgoing;
    const accent = TextStyle(
      color: Color(0xff95f2cf),
      fontWeight: FontWeight.w600,
    );
    List<Widget> stream(String title, VideoStats? v, String stage) {
      final size = v?.width == null || v?.height == null
          ? '—'
          : '${v!.width}×${v.height}';
      final codec = [
        v?.codec ?? '—',
        if (v?.implementation != null) v!.implementation,
        if (v?.powerEfficient == true) l.callStatsEnergy,
      ].join(' · ');
      return [
        const SizedBox(height: 6),
        Text(
          '$title   $size · ${_value(v?.fps, ' fps', 0)} · ${_value(v?.kbps, ' kbps', 0)}',
          style: accent,
        ),
        Text('$stage ${_value(v?.processingMs, ' ms')} · $codec'),
      ];
    }

    return Container(
      constraints: const BoxConstraints(maxWidth: 328),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xe60b1718),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.45),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (zero != null)
                Text(
                  zero ? l.callPlaybackLow : l.callPlaybackNormal,
                  style: accent,
                ),
              if (_failed)
                Text(l.callStatsUnavailable)
              else if (s == null || (rx == null && tx == null))
                Text(l.callStatsPending)
              else ...[
                Text('${s.path ?? '—'} · RTT ${_value(s.rttMs, ' ms')}'),
                ...stream(l.callStatsReceive, rx, l.callStatsDecode),
                Text('${l.callStatsBuffer} ${_value(rx?.bufferMs, ' ms')}'),
                Text(
                  '${l.callStatsJitter} ${_value(rx?.jitterMs, ' ms')} · ${l.callStatsLoss} ${_value(rx?.lossPercent, '%')}',
                ),
                ...stream(l.callStatsSend, tx, l.callStatsEncode),
                const SizedBox(height: 6),
                Text(
                  l.callStatsNote,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
