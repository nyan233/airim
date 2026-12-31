part of 'group_voice.dart';

const _hangup = Color(0xffe84855);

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

  Widget _header(BuildContext context, bool short, bool list) {
    final v = widget.controller;
    final state = v.active!;
    final air = context.air;
    final l = context.l10n;
    return Row(
      children: [
        if (widget.canHide)
          IconButton(
            tooltip: l.gvHide,
            onPressed: () => v.collapse(true),
            icon: const Icon(LucideIcons.chevronDown, size: 22),
          )
        else
          const SizedBox(width: 48),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.audioLines, size: 17, color: air.secondary),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  short ? state.room.groupName : l.gvTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: air.secondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: list ? l.gvGrid : l.gvList,
          onPressed: () => v.setListMode(!list),
          icon: Icon(
            list ? LucideIcons.layoutGrid : LucideIcons.list,
            size: 20,
          ),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, BoxConstraints box) {
    final v = widget.controller;
    final state = v.active!;
    final list = v.listMode ?? state.room.members.length > 9;
    final air = context.air;
    final l = context.l10n;
    final tight = box.maxHeight < 530;
    final short = box.maxHeight < 410;
    return Column(
      children: [
        _header(context, short, list),
        if (!short)
          Padding(
            padding: EdgeInsets.fromLTRB(16, tight ? 0 : 10, 16, 6),
            child: Text(
              state.room.groupName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tight ? 19 : 23,
                fontWeight: FontWeight.bold,
                color: air.ink,
              ),
            ),
          ),
        _StatusLine(v),
        SizedBox(height: tight ? 6 : 16),
        Expanded(child: _Roster(v, list)),
        _Feedback(v, compact: tight),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Divider(color: air.line, height: 1),
        ),
        _Actions(v, compact: tight),
        if (state.canEnd && v.connected)
          TextButton(
            onPressed: v.leaving ? null : () => setState(() => confirm = true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l.gvEnd, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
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
        final count = state.room.members.length;
        final ending = state.canEnd && confirm && !v.picking;
        void dismiss() {
          if (v.picking) v.showPicker(false);
          if (confirm) setState(() => confirm = false);
        }

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (ending || v.picking) {
                dismiss();
              } else if (widget.canHide) {
                v.collapse(true);
              }
            },
          },
          child: Focus(
            autofocus: true,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeFocus(
                  excluding: ending || v.picking,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color.lerp(air.mint, air.surface, .48)!,
                          air.surface,
                        ],
                        stops: const [0, .45],
                      ),
                    ),
                    child: SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: LayoutBuilder(builder: _body),
                        ),
                      ),
                    ),
                  ),
                ),
                if (ending || v.picking) ...[
                  ModalBarrier(
                    color: const Color(0x66102725),
                    dismissible: true,
                    onDismiss: dismiss,
                    semanticsLabel: l.cancel,
                  ),
                  if (v.picking)
                    _Reminders(v)
                  else
                    AlertDialog(
                      scrollable: true,
                      insetPadding: const EdgeInsets.all(16),
                      title: Text(l.gvEndConfirm),
                      content: Text(l.gvEndDetail(count)),
                      actions: [
                        TextButton(onPressed: dismiss, child: Text(l.cancel)),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.error,
                          ),
                          onPressed: v.leaving
                              ? null
                              : () {
                                  dismiss();
                                  v.leave(end: true);
                                },
                          child: Text(l.gvConfirmEnd),
                        ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine(this.v);
  final GroupVoiceController v;
  @override
  Widget build(BuildContext context) {
    final room = v.active!.room;
    final l = context.l10n;
    final status = v.recovering
        ? l.callReconnecting
        : !v.connected
        ? l.callConnecting
        : room.connectedAtMs == Int64.ZERO
        ? l.gvWaiting
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: 14, color: context.air.secondary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: status == null
                  ? _VoiceClock(from: room.connectedAtMs)
                  : Text(status, style: TextStyle(color: context.air.brand)),
            ),
            const Text('   ·   '),
            Flexible(child: Text(l.gvCount(room.members.length))),
          ],
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback(this.v, {required this.compact});
  final GroupVoiceController v;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final air = context.air;
    final speaking = v.talking(context);
    final state = v.active!;
    final message = v.issue != null
        ? voiceText(context, v.issue!)
        : !state.canSpeak
        ? l.gvListen
        : state.room.members.length == 1
        ? l.gvAlone
        : null;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: compact ? 4 : 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (speaking != null && (!compact || message == null))
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 15,
                vertical: compact ? 4 : 8,
              ),
              decoration: BoxDecoration(
                color: air.mint,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.audioLines, color: air.brand, size: 17),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      speaking,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: air.brand,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (message != null)
            Text(
              message,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: v.issue != null
                    ? Theme.of(context).colorScheme.error
                    : air.secondary,
              ),
            )
          else if (speaking == null)
            SizedBox(height: compact ? 26 : 34),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.v, {required this.compact});
  final GroupVoiceController v;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final air = context.air;
    final l = context.l10n;
    Widget action(
      IconData icon,
      String label,
      VoidCallback? tap, {
      bool active = false,
      bool danger = false,
      String? tooltip,
    }) {
      final color = danger
          ? _hangup
          : active
          ? air.mint
          : air.soft;
      final foreground = danger
          ? Colors.white
          : active
          ? air.brand
          : air.ink;
      return Expanded(
        child: Tooltip(
          message: tooltip ?? label,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: tap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: compact ? 44 : 54,
                  height: compact ? 44 : 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tap == null ? air.soft : color,
                  ),
                  child: Transform.rotate(
                    angle: danger ? _hangupAngle : 0,
                    child: Icon(
                      icon,
                      size: compact ? 21 : 23,
                      color: tap == null ? air.muted : foreground,
                    ),
                  ),
                ),
                SizedBox(height: compact ? 3 : 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: danger ? _hangup : air.secondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        compact ? 6 : 16,
        14,
        v.active!.canEnd
            ? 0
            : compact
            ? 8
            : 16,
      ),
      child: Row(
        children: [
          action(
            v.mic ? LucideIcons.mic : LucideIcons.micOff,
            v.mic ? l.callMute : l.gvUnmute,
            v.micAction,
            active: !v.mic,
          ),
          if (v.mobile)
            action(
              v.speaker ? LucideIcons.volume2 : LucideIcons.ear,
              v.speaker ? l.gvSpeaker : l.gvEarpiece,
              v.connected ? v.toggleSpeaker : null,
              tooltip: v.speaker ? l.gvEarpiece : l.gvSpeaker,
              active: v.speaker,
            ),
          if (v.active!.canRemind)
            action(
              LucideIcons.userRoundPlus,
              l.gvReminder,
              v.connected ? () => v.showPicker(true) : null,
              tooltip: l.gvInvite,
            ),
          action(
            LucideIcons.phone,
            l.gvLeave,
            v.leaving ? null : v.leave,
            danger: true,
          ),
        ],
      ),
    );
  }
}
