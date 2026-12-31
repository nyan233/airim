import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart'
    show RTCVideoView, RTCVideoViewObjectFit;
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/calls.dart';
import '../generated/call/api.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../l10n/strings.dart';
import 'call_stats_panel.dart';
import 'proxy_scope.dart';
import 'theme.dart';

/// Lives above the navigator so incoming calls work on mobile conversation
/// routes and leave drafts and scroll positions in place.
class CallOverlay extends StatelessWidget {
  const CallOverlay({
    super.key,
    required ChatModel this.model,
    required this.child,
  }) : controller = null,
       peerName = null;
  const CallOverlay.standalone({
    super.key,
    required this.controller,
    required this.peerName,
    required this.child,
  }) : model = null;
  final ChatModel? model;
  final CallController? controller;
  final String? peerName;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final calls = controller ?? model!.calls;
    return ListenableBuilder(
      listenable: calls,
      child: child,
      builder: (context, child) {
        final c = calls.current;
        final notice = calls.notice;
        final l = context.l10n;
        if (calls.remote &&
            calls.incoming &&
            c != null &&
            model?.inForeground == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (model?.inForeground == true) {
              unawaited(calls.presented(c.callId));
            }
          });
        }
        if (calls.remote && c != null && !calls.incoming) {
          return Stack(
            fit: StackFit.expand,
            children: [
              child!,
              Positioned(
                top: 8,
                right: 12,
                child: FilledButton.icon(
                  onPressed: calls.returnToCall,
                  icon: const Icon(Icons.call),
                  label: Text(c.video ? l.callVideo : l.callAudio),
                ),
              ),
            ],
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeFocus(excluding: c != null, child: child!),
            if (c != null) ...[
              const ModalBarrier(dismissible: false, color: Color(0x990a201d)),
              // The calling UI is a sibling of Navigator, so tooltips need
              // their own Overlay on both desktop and mobile.
              Overlay.wrap(
                child: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: c.video ? 760 : 416,
                        maxHeight: c.video ? 680 : 490,
                      ),
                      child: Material(
                        clipBehavior: Clip.antiAlias,
                        borderRadius: BorderRadius.circular(22),
                        color: const Color(0xff132c29),
                        child: _CallView(
                          key: ValueKey(c.callId),
                          model: model,
                          controller: calls,
                          peerName: peerName,
                          call: c,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ] else if (notice != null || calls.waiting)
              IgnorePointer(
                child: SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Material(
                        elevation: 4,
                        color: const Color(0xff1a2426),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          child: Text(switch (notice) {
                            CallNotice.busy => l.callBusy,
                            CallNotice.declined => l.callDeclined,
                            CallNotice.elsewhere => l.callElsewhere,
                            CallNotice.ended => l.callEnded,
                            CallNotice.failed => l.callConnectionFailed,
                            CallNotice.media => l.callAccessFailed,
                            CallNotice.missed => l.callMissed,
                            CallNotice.unavailable => l.callUnavailable,
                            null => l.callDialing,
                          }, style: const TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CallView extends StatefulWidget {
  const _CallView({
    super.key,
    required this.model,
    required this.call,
    required this.controller,
    this.peerName,
  });
  final ChatModel? model;
  final CallController controller;
  final String? peerName;
  final Call call;
  @override
  State<_CallView> createState() => _CallViewState();
}

class _CallViewState extends State<_CallView> {
  late final Timer timer;
  bool showStats = false;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.call.connectedAtMs.toInt() > 0) setState(() {});
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model, c = widget.call;
    final ctl = widget.controller, l = context.l10n;
    final peer = ctl.peer;
    final name =
        widget.peerName ?? model!.title(ConversationState(peerId: peer), l);
    final local = ctl.media?.local, remote = ctl.media?.remote;
    final showRemote =
        remote?.srcObject != null && !ctl.videoStalled && !ctl.reconnecting;
    final statsMedia = c.video && ctl.mediaReady ? ctl.media : null;
    final ringing = c.phase == Phase.RINGING;
    final mobile =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    final elapsed = callDuration(
      DateTime.now().millisecondsSinceEpoch - c.connectedAtMs.toInt(),
    );
    final status = ringing
        ? (ctl.incoming ? l.callIncoming : l.callWaiting)
        : ctl.reconnecting
        ? '${l.callReconnecting} · $elapsed'
        : ctl.videoStalled
        ? '${l.callVideoRecovering} · $elapsed'
        : c.phase == Phase.CONNECTED
        ? elapsed
        : l.callConnecting;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 360;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (remote?.srcObject != null)
              RTCVideoView(
                remote!,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
              ),
            if (!showRemote)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xff20564a), Color(0xff0c201f)],
                  ),
                ),
              ),
            if (showRemote)
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black54,
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black54,
                      ],
                    ),
                  ),
                ),
              ),
            if (local != null && !ctl.cameraOff)
              Positioned(
                right: 16,
                top: 16,
                width: box.maxWidth < 420 ? 76 : 118,
                height: compact ? 75 : 140,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: RTCVideoView(
                    local,
                    mirror: true,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: compact ? 12 : 26,
              ),
              child: Column(
                children: [
                  if (showStats && statsMedia != null)
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: CallStatsPanel(
                          key: ObjectKey(statsMedia),
                          media: statsMedia,
                          zeroPlayoutDelay: ctl.settings.activeZeroPlayoutDelay,
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: Align(
                        alignment: showRemote
                            ? Alignment.topLeft
                            : Alignment.center,
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: local != null
                                  ? (box.maxWidth < 420 ? 90 : 134)
                                  : 0,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: showRemote
                                  ? CrossAxisAlignment.start
                                  : CrossAxisAlignment.center,
                              children: [
                                if (!showRemote && !compact) ...[
                                  Avatar(
                                    name,
                                    userId: model == null ? null : peer,
                                    url: model?.profiles['$peer']?.avatarUrl,
                                    size: 84,
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${c.video ? l.callVideo : l.callAudio} · $status',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Color(0xffe2f5ee),
                                  ),
                                ),
                                if (ctl.incoming &&
                                    ProxyScope.of(
                                          context,
                                        )?.notifier?.value.enabled ==
                                        true)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      0,
                                    ),
                                    child: Text(
                                      l.callProxyNotice,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xffffdfaa),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: box.maxWidth < 360 ? 8 : 12,
                    runSpacing: 8,
                    children: [
                      if (!ringing && ctl.mediaReady) ...[
                        _button(
                          ctl.muted ? l.callUnmute : l.callMute,
                          ctl.muted ? Icons.mic_off : Icons.mic,
                          ctl.toggleMic,
                          selected: ctl.muted,
                        ),
                        if (c.video)
                          _button(
                            ctl.cameraOff ? l.callVideoOn : l.callVideoOff,
                            ctl.cameraOff ? Icons.videocam_off : Icons.videocam,
                            ctl.toggleVideo,
                            selected: ctl.cameraOff,
                          ),
                        if (statsMedia != null)
                          _button(
                            l.callStats,
                            Icons.query_stats,
                            () => setState(() => showStats = !showStats),
                            selected: showStats,
                          ),
                        if (c.video &&
                            mobile &&
                            !ctl.switchFailed &&
                            !ctl.cameraOff)
                          _button(
                            l.callSwitchCamera,
                            Icons.cameraswitch_outlined,
                            ctl.switchCamera,
                          ),
                      ],
                      _button(
                        ctl.incoming && !ctl.waiting
                            ? l.callReject
                            : l.callHangup,
                        Icons.call_end,
                        ctl.remote && ctl.waiting ? null : ctl.end,
                        color: const Color(0xffd63e4c),
                      ),
                      if (ctl.incoming)
                        _button(
                          l.callPickUp,
                          Icons.call,
                          ctl.waiting ? null : ctl.accept,
                          color: AirColors.primary,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _button(
    String label,
    IconData icon,
    VoidCallback? action, {
    Color? color,
    bool selected = false,
  }) {
    return IconButton.filled(
      tooltip: label,
      onPressed: action,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(52),
        backgroundColor: color ?? (selected ? Colors.white : Colors.white24),
        foregroundColor: selected ? const Color(0xff1a2426) : Colors.white,
      ),
    );
  }
}
