import 'dart:async';
import 'dart:collection';
import 'dart:math' show pi;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../generated/client/bindings.pb.dart';
import '../generated/group/api.pb.dart' as group;
import 'proxy_scope.dart';
import '../core/chat_model.dart';
import '../core/group_voice.dart';
import '../generated/call/api.pb.dart';
import '../l10n/strings.dart';
import 'theme.dart';

part 'voice_people.dart';
part 'voice_panel.dart';

const _hangupAngle = 3 * pi / 4;

String voiceText(BuildContext context, VoiceIssue issue) {
  final l = context.l10n;
  return switch (issue) {
    VoiceIssue.full => l.gvFull,
    VoiceIssue.busy => l.callBusy,
    VoiceIssue.ended => l.callEnded,
    VoiceIssue.mic => l.gvMicError,
    VoiceIssue.denied => l.gvDenied,
    VoiceIssue.disabled => l.gvDisabled,
    VoiceIssue.reconnecting => l.callReconnecting,
    VoiceIssue.unavailable => l.callUnavailable,
  };
}

String _duration(Int64 from, [Int64? to]) {
  final seconds =
      ((to?.toInt() ?? DateTime.now().millisecondsSinceEpoch) - from.toInt()) ~/
      1000;
  final s = seconds < 0 ? 0 : seconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

class GroupVoiceBar extends StatefulWidget {
  const GroupVoiceBar({super.key, required this.model, required this.groupId});
  final ChatModel model;
  final String groupId;
  @override
  State<GroupVoiceBar> createState() => _GroupVoiceBarState();
}

class _GroupVoiceBarState extends State<GroupVoiceBar> {
  GroupVoiceResponse? preview;
  VoiceIssue? error;
  Timer? timer;
  bool loading = false;
  GroupVoiceController get voice => widget.model.voice;
  @override
  void initState() {
    super.initState();
    if (voice.groupId == widget.groupId) _lastRoom = voice.callId;
    voice.addListener(_roomChanged);
    unawaited(refresh());
    timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (widget.model.inForeground &&
          ModalRoute.of(context)?.isCurrent != false) {
        unawaited(refresh());
      }
    });
  }

  String _lastRoom = '';
  bool _refreshPending = false;
  void _roomChanged() {
    final next = voice.groupId == widget.groupId ? voice.callId : '';
    if (next == _lastRoom) return;
    _lastRoom = next;
    // The desktop window acquires its seat asynchronously after READY.
    // Refresh the chat header immediately on admission and after departure.
    if (next.isNotEmpty && !voice.remote) return;
    if (loading) {
      _refreshPending = true;
    } else {
      unawaited(refresh());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        ModalRoute.isCurrentOf(context) != false &&
        TickerMode.valuesOf(context).enabled;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) voice.showBar(this, visible ? widget.groupId : null);
    });
  }

  @override
  void dispose() {
    final controller = voice;
    controller.removeListener(_roomChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => controller.showBar(this, null),
    );
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (loading || !widget.model.loggedIn) return;
    loading = true;
    try {
      final r = await voice.preview(widget.groupId);
      if (mounted) {
        setState(() {
          preview = r;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = voiceIssue(e));
    } finally {
      loading = false;
      if (mounted && _refreshPending) {
        _refreshPending = false;
        unawaited(refresh());
      }
    }
  }

  Future<void> enter() async {
    if (error != null || preview == null) {
      await refresh();
      return;
    }
    final r = preview!;
    final l = context.l10n;
    final id = r.room.callId;
    var warn = false;
    if (r.hasRoom()) {
      try {
        final blocked = (await widget.model.blockedUserIds()).toSet();
        warn = r.room.members.any((m) => blocked.contains(m.userId));
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.callUnavailable)));
        }
        return;
      }
      if (!mounted) return;
    }
    final name = widget.model.groups
        .where((g) => g.groupId == widget.groupId)
        .firstOrNull
        ?.name;
    final join = await showDialog<bool>(
      context: context,
      builder: (_) => _Admission(voice, r, name, warn),
    );
    if (!mounted ||
        join != true ||
        voice.busy ||
        widget.model.calls.current != null) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await voice.join(widget.groupId, id);
    if (mounted && !voice.busy) unawaited(refresh());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice,
    builder: (context, _) {
      final l = context.l10n;
      final here = voice.groupId == widget.groupId;
      if (here && voice.active != null && voice.mini) {
        return _CompactVoice(voice);
      }
      final r = here ? voice.active ?? preview : preview;
      if (!here &&
          (error == VoiceIssue.disabled || r == null && error == null)) {
        return const SizedBox.shrink();
      }
      final live = r?.hasRoom() == true;
      final members = r?.room.members.length ?? 0;
      final label = here
          ? l.callReturn
          : error != null
          ? l.gvRetry
          : r!.joinedElsewhere
          ? l.gvElsewhere
          : members >= 50
          ? l.gvFull
          : live
          ? l.gvJoin
          : l.gvStart;
      final enabled =
          here ||
          !voice.busy &&
              widget.model.calls.current == null &&
              (error != null ||
                  r != null &&
                      !r.joinedElsewhere &&
                      members < 50 &&
                      (live || r.canSpeak));
      if (!live && !here && r != null && !r.canSpeak && !r.hasLastCall()) {
        return const SizedBox.shrink();
      }
      final last = r?.hasLastCall() == true ? r!.lastCall : null;
      final title = live
          ? '${l.gvTitle} · $members/50'
          : last == null
          ? l.gvTitle
          : '${l.gvLast} · ${_duration(last.connectedAtMs, last.endedAtMs)}';
      final air = context.air;
      final pending = voice.pending && !here;
      final action = !enabled
          ? null
          : here
          ? () => voice.restore()
          : enter;
      final text = Text(
        pending ? l.callConnecting : label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
      return Material(
        color: live || here ? air.mint : air.surface,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(LucideIcons.audioLines, color: air.brand, size: 22),
              const SizedBox(width: 7),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: live ? air.brand : air.secondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (live &&
                          !here &&
                          !r!.joinedElsewhere &&
                          box.maxWidth > 163 &&
                          MediaQuery.textScalerOf(context).scale(13) < 16)
                        Padding(
                          padding: const EdgeInsets.only(left: 7),
                          child: _PreviewFaces(voice, r.room),
                        ),
                    ],
                  ),
                ),
              ),
              if (here && r?.canRemind == true)
                IconButton(
                  tooltip: l.gvInvite,
                  color: air.brand,
                  onPressed: () => voice.restore(invite: true),
                  icon: const Icon(LucideIcons.userRoundPlus, size: 19),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .45,
                ),
                child: live && !here && error == null
                    ? FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xff07865f),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          minimumSize: const Size(0, 34),
                        ),
                        onPressed: action,
                        child: text,
                      )
                    : TextButton(onPressed: action, child: text),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Admission extends StatefulWidget {
  const _Admission(this.voice, this.state, this.name, this.warn);
  final GroupVoiceController voice;
  final GroupVoiceResponse state;
  final String? name;
  final bool warn;
  @override
  State<_Admission> createState() => _AdmissionState();
}

class _AdmissionState extends State<_Admission> {
  bool all = false;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = widget.state;
    final members = r.room.members;
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      icon: Icon(LucideIcons.audioLines, color: context.air.brand, size: 30),
      title: Text(
        r.hasRoom() ? r.room.groupName : widget.name ?? l.gvTitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.hasRoom()) ...[
              Text(
                '${l.gvTitle} · ${l.gvCount(members.length)}',
                style: TextStyle(color: context.air.brand),
              ),
              const SizedBox(height: 16),
              _Photos(
                voice: widget.voice,
                room: r.room,
                builder: (context, photos) => Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 10,
                  children: [
                    for (final m in members.take(all ? members.length : 5))
                      SizedBox(
                        width: 46,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Face(
                              widget.voice,
                              m.userId,
                              m.name,
                              photos[m.userId],
                              38,
                            ),
                            const SizedBox(height: 4),
                            Tooltip(
                              message: m.name,
                              child: Text(
                                m.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (!all && members.length > 5)
                TextButton(
                  onPressed: () => setState(() => all = true),
                  child: Text(l.gvShowAll(members.length)),
                ),
              const SizedBox(height: 12),
            ],
            Text(
              l.gvIntro,
              style: TextStyle(fontSize: 14, color: context.air.secondary),
            ),
            if (widget.warn)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  l.gvBlocked,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(r.hasRoom() ? l.gvJoin : l.gvStart),
        ),
      ],
    );
  }
}

class GroupVoiceOverlay extends StatelessWidget {
  const GroupVoiceOverlay({
    super.key,
    required this.model,
    required this.child,
  });
  final ChatModel model;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final v = model.voice;
    return ListenableBuilder(
      listenable: v,
      child: child,
      builder: (context, child) {
        final full = v.coveringChat;
        final inline = v.groupId.isNotEmpty && v.inlineGroup == v.groupId;
        final floating =
            !full &&
            !inline &&
            (v.busy || v.invitation != null || v.issue != null);
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              excluding: full,
              child: ExcludeFocus(excluding: full, child: child!),
            ),
            if (full)
              Overlay.wrap(
                child: Material(
                  child: GroupVoicePanel(controller: v, canHide: true),
                ),
              )
            else if (floating)
              Overlay.wrap(
                child: SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Material(
                          clipBehavior: Clip.antiAlias,
                          elevation: 5,
                          color: context.air.surface,
                          borderRadius: BorderRadius.circular(20),
                          child: _FloatingVoice(v),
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

class _FloatingVoice extends StatelessWidget {
  const _FloatingVoice(this.v);
  final GroupVoiceController v;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (v.active != null) return _CompactVoice(v);
    final invite = v.invitation;
    if (invite != null) {
      final room = invite.room;
      final by = room.members
          .where((m) => m.userId == room.initiatorId)
          .firstOrNull;
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (by != null)
                  _Photos(
                    voice: v,
                    room: room,
                    only: [by],
                    builder: (_, photos) =>
                        _Face(v, by.userId, by.name, photos[by.userId], 44),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${by?.name ?? ''} ${l.gvInvited}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.air.secondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                _VoiceClock(until: invite.reminderUntilMs),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: v.dismiss, child: Text(l.ignore)),
                const SizedBox(width: 8),
                Flexible(
                  child: FilledButton(
                    onPressed:
                        room.members.length >= 50 || invite.joinedElsewhere
                        ? null
                        : () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            v.join(room.groupId, room.callId);
                          },
                    child: Text(
                      room.members.length >= 50
                          ? l.gvFull
                          : invite.joinedElsewhere
                          ? l.gvElsewhere
                          : l.gvJoin,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.audioLines, color: context.air.brand),
          const SizedBox(width: 8),
          if (v.remote && v.groupId.isNotEmpty)
            Flexible(
              child: TextButton(
                onPressed: () => v.restore(),
                child: Text(l.callReturn),
              ),
            )
          else if (v.issue != null) ...[
            Flexible(child: Text(voiceText(context, v.issue!))),
            IconButton(
              onPressed: v.clearIssue,
              tooltip: l.close,
              icon: const Icon(Icons.close),
            ),
          ] else
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(l.callConnecting),
              ),
            ),
        ],
      ),
    );
  }
}

extension _VoiceStatus on GroupVoiceController {
  String? talking(BuildContext context) {
    if (recovering || !connected) return null;
    final speaker = active?.room.members
        .where((m) => speaking.contains(m.identity))
        .firstOrNull;
    return speaker == null
        ? null
        : context.l10n.gvTalking(
            speaker.userId == me ? context.l10n.gvYou : speaker.name,
          );
  }

  VoidCallback? get micAction =>
      connected &&
          !busyMic &&
          !leaving &&
          (mic || (active?.canSpeak == true && !recovering))
      ? toggleMic
      : null;
}

class _CompactVoice extends StatelessWidget {
  const _CompactVoice(this.v);
  final GroupVoiceController v;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final air = context.air;
    final status = v.issue != null
        ? voiceText(context, v.issue!)
        : v.recovering
        ? l.callReconnecting
        : v.talking(context) ?? l.callReturn;
    return Material(
      color: air.mint,
      child: IconTheme.merge(
        data: IconThemeData(color: air.brand, size: 20),
        child: Row(
          children: [
            Expanded(
              child: Tooltip(
                message: l.callReturn,
                child: InkWell(
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    v.restore();
                  },
                  child: Container(
                    padding: const EdgeInsets.only(left: 12),
                    constraints: const BoxConstraints(minHeight: 50),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.audioLines, size: 23),
                        const SizedBox(width: 6),
                        if (v.active!.room.connectedAtMs != Int64.ZERO) ...[
                          Flexible(
                            child: _VoiceClock(
                              from: v.active!.room.connectedAtMs,
                            ),
                          ),
                          SizedBox(
                            height: 18,
                            child: VerticalDivider(
                              width: 16,
                              color: air.brand.withValues(alpha: .3),
                            ),
                          ),
                        ],
                        Flexible(
                          flex: 2,
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: air.brand),
                          ),
                        ),
                        const Icon(LucideIcons.chevronUp, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: v.mic ? l.callMute : l.gvUnmute,
              onPressed: v.micAction,
              color: air.brand,
              icon: Icon(
                v.mic ? LucideIcons.mic : LucideIcons.micOff,
                size: 20,
              ),
            ),
            IconButton(
              tooltip: l.gvLeave,
              onPressed: v.leaving ? null : v.leave,
              color: _hangup,
              icon: Transform.rotate(
                angle: _hangupAngle,
                child: const Icon(LucideIcons.phone, size: 21),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceClock extends StatefulWidget {
  const _VoiceClock({this.from, this.until});
  final Int64? from, until;
  @override
  State<_VoiceClock> createState() => _VoiceClockState();
}

class _VoiceClockState extends State<_VoiceClock> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.until == null
        ? _duration(widget.from!)
        : context.l10n.gvSeconds(
            ((widget.until!.toInt() -
                        DateTime.now().millisecondsSinceEpoch +
                        999) ~/
                    1000)
                .clamp(0, 30),
          );
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: context.air.brand,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
