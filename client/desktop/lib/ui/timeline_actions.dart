part of 'timeline.dart';

void _notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String text,
  String button,
) async =>
    await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(button),
          ),
        ],
      ),
    ) ??
    false;

Widget _empty(BuildContext context, String text, VoidCallback retry) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
  child: Column(
    children: [
      Icon(Icons.camera_outlined, color: context.air.muted, size: 38),
      const SizedBox(height: 16),
      Text(text, style: TextStyle(color: context.air.muted)),
      TextButton.icon(
        onPressed: retry,
        icon: const Icon(Icons.refresh, size: 18),
        label: Text(context.l10n.reload),
      ),
    ],
  ),
);

Map<pb.VisibilityWindow, String> _windows(BuildContext context) => {
  pb.VisibilityWindow.WINDOW_3_DAYS: context.l10n.lastThreeDays,
  pb.VisibilityWindow.WINDOW_7_DAYS: context.l10n.lastWeek,
  pb.VisibilityWindow.WINDOW_1_MONTH: context.l10n.lastMonth,
  pb.VisibilityWindow.WINDOW_6_MONTHS: context.l10n.lastSixMonths,
  pb.VisibilityWindow.WINDOW_ALL: context.l10n.all,
};

Future<void> _settings(BuildContext context, TimelineApi api, Int64? peer) =>
    showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _Settings(api, peer),
    );

class _Settings extends StatefulWidget {
  final TimelineApi api;
  final Int64? peer;
  const _Settings(this.api, this.peer);
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  pb.SettingsResponse? settings;
  pb.PermissionResponse? permission;
  String? error;
  bool busy = false;
  TimelineApi get api => widget.api;
  Int64? get peer => widget.peer;
  @override
  void initState() {
    super.initState();
    read();
  }

  Future<void> read() async {
    setState(() {
      error = null;
      settings = null;
      permission = null;
    });
    try {
      if (peer == null) {
        settings = await api.call(
          'GetSettings',
          pb.SettingsRequest(),
          pb.SettingsResponse.fromBuffer,
        );
        if (!mounted) return;
        if (!_windows(context).containsKey(settings!.visibilityWindow)) {
          throw ClientIssue.visibilityUnavailable;
        }
      } else {
        permission = await api.call(
          'GetPeerPermission',
          pb.PeerPermissionRequest(peerId: peer),
          pb.PermissionResponse.fromBuffer,
        );
      }
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> save({pb.VisibilityWindow? window, bool? allow}) async {
    if (busy || !api.active) return;
    if (window != null &&
        window.value > settings!.visibilityWindow.value &&
        !await _confirm(
          context,
          context.l10n.expandHistoryQuestion,
          context.l10n.expandHistoryHint,
          context.l10n.expandHistory,
        )) {
      return;
    }
    if (!mounted || !api.active) return;
    setState(() => busy = true);
    try {
      if (window != null) {
        await api.call(
          'SetSettings',
          pb.SetSettingsRequest(
            visibilityWindow: window,
            expectedVersion: settings!.version,
            requestId: newMessageId(),
          ),
          pb.SettingsResponse.fromBuffer,
        );
      } else {
        await api.call(
          'SetPeerPermission',
          pb.SetPeerPermissionRequest(
            peerId: peer,
            allowView: allow,
            expectedVersion: permission!.version,
            requestId: newMessageId(),
          ),
          pb.PermissionResponse.fromBuffer,
        );
      }
      if (mounted && api.current) {
        api.model.invalidateTimeline();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = context.l10n.errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    insetPadding: const EdgeInsets.all(18),
    title: Text(
      peer == null
          ? context.l10n.visibleHistory
          : context.l10n.momentsPermissions,
    ),
    content: SizedBox(
      width: 380,
      child: !api.current
          ? Text(context.l10n.sessionEnded)
          : error != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(error!),
                TextButton(onPressed: read, child: Text(context.l10n.reload)),
              ],
            )
          : busy || settings == null && permission == null
          ? ProgressRing(
              label: busy ? context.l10n.saving : context.l10n.loading,
            )
          : peer == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in _windows(context).entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(option.value),
                    selected: settings!.visibilityWindow == option.key,
                    trailing: settings!.visibilityWindow == option.key
                        ? Icon(Icons.check, color: context.air.brand)
                        : null,
                    onTap: () => settings!.visibilityWindow == option.key
                        ? Navigator.pop(context)
                        : save(window: option.key),
                  ),
                Text(
                  context.l10n.visibilityHint,
                  style: TextStyle(color: context.air.muted, fontSize: 13),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.allowFriend),
                  subtitle: Text(context.l10n.hideMomentsHint),
                  value: permission!.allowView,
                  onChanged: (v) => save(allow: v),
                ),
                if (api
                        .model
                        .preferences[conversationKey(peer!, '')]
                        ?.blocked ??
                    false)
                  Text(context.l10n.blockedMomentsHint),
              ],
            ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: Text(context.l10n.close),
      ),
    ],
  );
}

class _Inbox extends StatefulWidget {
  final TimelineApi api;
  const _Inbox(this.api);
  @override
  State<_Inbox> createState() => _InboxState();
}

class _InboxState extends State<_Inbox> {
  TimelineApi get api => widget.api;
  List<pb.Notification> items = [];
  Int64? next;
  Int64 read = Int64.ZERO;
  int generation = 0;
  bool loading = true;
  String? error;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    api.model.timelineRevision.addListener(changed);
    load();
  }

  @override
  void dispose() {
    timer?.cancel();
    api.model.timelineRevision.removeListener(changed);
    super.dispose();
  }

  void changed() {
    generation++;
    timer?.cancel();
    setState(() {
      items = [];
      next = null;
      loading = true;
    });
    if (api.active) {
      timer = Timer(const Duration(milliseconds: 160), () => load(mark: false));
    }
  }

  Future<void> load({bool more = false, bool mark = true}) async {
    final id = ++generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await api.inbox(more ? next! : Int64.MAX_VALUE);
      if (!mounted || id != generation || !api.active) return;
      items = [if (more) ...items, ...result.notifications];
      read = result.readThrough;
      next = result.hasMore ? result.nextSeq : null;
      if (mark && !more && result.unreadCount > Int64.ZERO) {
        // Only acknowledge the upper bound presented to the foreground user.
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted ||
              id != generation ||
              !api.active ||
              ModalRoute.isCurrentOf(context) != true) {
            return;
          }
          try {
            final updated = await api.call(
              'MarkNotificationsRead',
              pb.MarkNotificationsReadRequest(
                throughSeq: result.latestSeq,
                requestId: newMessageId(),
              ),
              pb.NotificationsResponse.fromBuffer,
            );
            if (mounted && id == generation) {
              setState(() => read = updated.readThrough);
            }
          } catch (e) {
            if (mounted && api.current) {
              _notice(context, context.l10n.readSyncFailed);
            }
          }
        });
      }
    } catch (e) {
      if (mounted && id == generation) {
        items = [];
        error = context.l10n.errorText(e);
      }
    } finally {
      if (mounted && id == generation) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.interactions),
      actions: [
        IconButton(
          tooltip: context.l10n.refresh,
          onPressed: () => load(),
          icon: loading
              ? ProgressRing(label: context.l10n.loading)
              : const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: !api.current
              ? const SizedBox.shrink()
              : ListView(
                  children: [
                    if (!loading && items.isEmpty)
                      _empty(
                        context,
                        error ?? context.l10n.noActivity,
                        () => load(),
                      ),
                    for (final n in items)
                      ListTile(
                        leading: Badge(
                          isLabelVisible: n.seq > read,
                          child: Avatar(
                            api.name(n.actorId, context.l10n),
                            userId: n.actorId,
                            url: api.avatar(n.actorId),
                          ),
                        ),
                        title: Text(
                          api.name(n.actorId, context.l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          n.eventType == 'timeline.liked'
                              ? context.l10n.likedPost
                              : context.l10n.commentedPost,
                        ),
                        trailing: Text(timeLabel(context, n.createdAtMs)),
                        onTap: () => _push<void>(
                          context,
                          TimelinePage(model: api.model, postId: n.postId),
                        ),
                      ),
                    if (next != null && !loading)
                      TextButton(
                        onPressed: () => load(more: true),
                        child: Text(context.l10n.earlierActivity),
                      ),
                  ],
                ),
        ),
      ),
    ),
  );
}
