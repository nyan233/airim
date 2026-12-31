import 'dart:async';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import '../core/chat_model.dart';
import '../core/group_voice.dart';
import '../generated/call/api.pb.dart';
import '../l10n/strings.dart';
import 'theme.dart';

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
    unawaited(refresh());
    timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (widget.model.inForeground &&
          ModalRoute.of(context)?.isCurrent != false) {
        unawaited(refresh());
      }
    });
  }

  @override
  void dispose() {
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
    final join = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.gvTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.gvIntro),
              if (warn)
                Text(
                  l.gvBlocked,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              if (r.hasRoom()) ...[
                const SizedBox(height: 12),
                Text(
                  '${r.room.members.length}/50 · ${r.room.members.map((m) => m.name).join("、")}',
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(id.isEmpty ? l.gvStart : l.gvJoin),
          ),
        ],
      ),
    );
    if (!mounted || join != true) return;
    await voice.join(widget.groupId, id);
    if (mounted) unawaited(refresh());
  }

  Future<void> invite() async {
    final model = widget.model;
    final id = voice.callId;
    final l = context.l10n;
    try {
      final allowed = await model.groupMemberIds(widget.groupId);
      final members = await model.lookupMembers(widget.groupId, allowed);
      if (!mounted || id != voice.callId) return;
      final here = preview?.room.members.map((m) => m.userId).toSet() ?? {};
      final targets = members
          .where((m) => !here.contains(m.userId) && !m.isBot)
          .toList();
      final chosen = await showDialog<Int64>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(l.gvInvite),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(targets.isEmpty ? l.gvNobody : l.gvInviteInfo),
            ),
            for (final m in targets)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, m.userId),
                child: Text(m.card.isEmpty ? m.name : m.card),
              ),
          ],
        ),
      );
      if (chosen == null || !mounted || id != voice.callId) return;
      await voice.remind(chosen);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.gvSent)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.callUnavailable)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: voice,
    builder: (context, _) {
      final l = context.l10n;
      final here = voice.groupId == widget.groupId;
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
      return Material(
        color: live || here ? context.air.mint : context.air.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(Icons.graphic_eq, color: context.air.brand, size: 20),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  live
                      ? '${l.gvTitle} · $members/50'
                      : last == null
                      ? l.gvTitle
                      : '${l.gvLast} · ${_duration(last.connectedAtMs, last.endedAtMs)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.air.secondary, fontSize: 13),
                ),
              ),
              if (here && r?.canRemind == true)
                IconButton(
                  tooltip: l.gvInvite,
                  onPressed: invite,
                  icon: const Icon(Icons.person_add_alt_1, size: 19),
                ),
              TextButton(
                onPressed: !enabled
                    ? null
                    : here
                    ? voice.restore
                    : enter,
                child: Text(voice.pending ? l.callConnecting : label),
              ),
            ],
          ),
        ),
      );
    },
  );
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
        final l = context.l10n;
        final invite = v.invitation;
        final inviter = invite?.room.members
            .where((m) => m.userId == invite.room.initiatorId)
            .firstOrNull
            ?.name;
        final visible = v.busy || invite != null || v.issue != null;
        final full = v.active != null && !v.mini;
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeFocus(excluding: full, child: child!),
            if (full)
              const ModalBarrier(dismissible: false, color: Color(0x990a201d)),
            if (visible)
              Overlay.wrap(
                child: SafeArea(
                  child: Align(
                    alignment: full ? Alignment.center : Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 450,
                          maxHeight: 610,
                        ),
                        child: Material(
                          clipBehavior: Clip.antiAlias,
                          elevation: 6,
                          color: context.air.surface,
                          borderRadius: BorderRadius.circular(20),
                          child: full
                              ? GroupVoicePanel(controller: v, canHide: true)
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.graphic_eq,
                                        color: context.air.brand,
                                      ),
                                      const SizedBox(width: 6),
                                      if (invite != null) ...[
                                        Flexible(
                                          child: Text(
                                            '${invite.room.groupName} · ${inviter == null ? '' : '$inviter '}${l.gvInvited}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: v.dismiss,
                                          child: Text(l.ignore),
                                        ),
                                        TextButton(
                                          onPressed: () => v.join(
                                            invite.room.groupId,
                                            invite.room.callId,
                                          ),
                                          child: Text(l.gvJoin),
                                        ),
                                      ] else if (v.groupId.isNotEmpty) ...[
                                        Flexible(
                                          child: TextButton(
                                            onPressed: v.restore,
                                            child: Text(
                                              l.callReturn,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        if (!v.remote) ...[
                                          IconButton(
                                            onPressed: v.connected && !v.busyMic
                                                ? v.toggleMic
                                                : null,
                                            icon: Icon(
                                              v.mic ? Icons.mic : Icons.mic_off,
                                            ),
                                            tooltip: v.mic
                                                ? l.callMute
                                                : l.callUnmute,
                                          ),
                                          IconButton(
                                            onPressed: v.leave,
                                            icon: const Icon(
                                              Icons.call_end,
                                              color: Colors.red,
                                            ),
                                            tooltip: l.gvLeave,
                                          ),
                                        ],
                                      ] else if (v.issue != null) ...[
                                        Flexible(
                                          child: Text(
                                            voiceText(context, v.issue!),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: v.clearIssue,
                                          tooltip: l.close,
                                          icon: const Icon(Icons.close),
                                        ),
                                      ] else
                                        Padding(
                                          padding: const EdgeInsets.all(10),
                                          child: Text(l.callConnecting),
                                        ),
                                    ],
                                  ),
                                ),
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

class GroupVoicePanel extends StatefulWidget {
  const GroupVoicePanel({
    super.key,
    required this.controller,
    this.canHide = false,
  });
  final GroupVoiceController controller;
  final bool canHide;
  @override
  State<GroupVoicePanel> createState() => _GroupVoicePanelState();
}

class _GroupVoicePanelState extends State<GroupVoicePanel> {
  bool confirm = false;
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
    final v = widget.controller;
    final l = context.l10n;
    final air = context.air;
    return ListenableBuilder(
      listenable: v,
      builder: (context, _) {
        final state = v.active;
        if (state == null) return Center(child: Text(l.callConnecting));
        final room = state.room;
        final members = room.members.toList();
        final elapsed = room.connectedAtMs == Int64.ZERO
            ? l.gvWaiting
            : _duration(room.connectedAtMs);
        final status = v.recovering
            ? l.callReconnecting
            : !v.connected
            ? l.callConnecting
            : elapsed;
        return Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: air.mint,
                    foregroundColor: air.brand,
                    child: const Icon(Icons.graphic_eq),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.groupName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          '${members.length}/50 · $status',
                          style: TextStyle(color: air.secondary, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (widget.canHide)
                    IconButton(
                      tooltip: l.gvHide,
                      onPressed: () => v.collapse(true),
                      icon: const Icon(Icons.keyboard_arrow_down),
                    ),
                ],
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: members.length,
                  itemBuilder: (context, i) {
                    final m = members[i];
                    final talking = v.speaking.contains(m.identity);
                    final mine = m.userId == v.me;
                    final enabled = mine ? v.mic : m.mic;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: talking ? air.brand : air.soft,
                        foregroundColor: talking ? Colors.white : air.ink,
                        child: Text(
                          m.name.isEmpty ? '?' : m.name.characters.first,
                        ),
                      ),
                      title: Text(
                        mine ? '${m.name} · ${l.gvYou}' : m.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        talking
                            ? l.gvSpeaking
                            : !m.connected
                            ? l.callConnecting
                            : enabled
                            ? l.gvOpen
                            : l.gvMuted,
                        style: TextStyle(
                          color: talking ? air.brand : air.secondary,
                        ),
                      ),
                      trailing: Icon(
                        talking
                            ? Icons.graphic_eq
                            : enabled
                            ? Icons.mic
                            : Icons.mic_off,
                        color: talking ? air.brand : air.muted,
                        size: 19,
                      ),
                    );
                  },
                ),
              ),
              if (v.issue != null)
                Text(
                  voiceText(context, v.issue!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                )
              else if (!state.canSpeak)
                Text(l.gvListen)
              else if (members.length == 1)
                Text(
                  l.gvAlone,
                  style: TextStyle(color: air.secondary, fontSize: 12),
                ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.tonalIcon(
                    onPressed:
                        v.connected &&
                            !v.busyMic &&
                            state.canSpeak &&
                            !v.recovering
                        ? v.toggleMic
                        : null,
                    icon: Icon(v.mic ? Icons.mic : Icons.mic_off),
                    label: Text(v.mic ? l.callMute : l.callUnmute),
                  ),
                  if (v.mobile)
                    IconButton.filledTonal(
                      tooltip: v.speaker ? l.gvEarpiece : l.gvSpeaker,
                      onPressed: v.connected ? v.toggleSpeaker : null,
                      icon: Icon(v.speaker ? Icons.volume_up : Icons.hearing),
                    ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: v.leaving ? null : v.leave,
                    icon: const Icon(Icons.call_end),
                    label: Text(l.gvLeave),
                  ),
                ],
              ),
              if (state.canEnd) ...[
                if (confirm) Text(l.gvEndConfirm),
                Wrap(
                  children: [
                    if (confirm)
                      TextButton(
                        onPressed: () => setState(() => confirm = false),
                        child: Text(l.cancel),
                      ),
                    TextButton(
                      onPressed: () => confirm
                          ? v.leave(end: true)
                          : setState(() => confirm = true),
                      child: Text(
                        l.gvEnd,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
