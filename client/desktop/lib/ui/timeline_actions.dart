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
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(button),
          ),
        ],
      ),
    ) ??
    false;

Widget _empty(String text, VoidCallback retry) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
  child: Column(
    children: [
      const Icon(Icons.camera_outlined, color: muted, size: 38),
      const SizedBox(height: 16),
      Text(text, style: const TextStyle(color: muted)),
      TextButton.icon(
        onPressed: retry,
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text('重新加载'),
      ),
    ],
  ),
);

const _windows = {
  pb.VisibilityWindow.WINDOW_3_DAYS: '最近 3 天',
  pb.VisibilityWindow.WINDOW_7_DAYS: '最近 7 天',
  pb.VisibilityWindow.WINDOW_1_MONTH: '最近一个月',
  pb.VisibilityWindow.WINDOW_6_MONTHS: '最近半年',
  pb.VisibilityWindow.WINDOW_ALL: '全部',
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
        if (!_windows.containsKey(settings!.visibilityWindow)) {
          throw StateError('未能读取当前范围');
        }
      } else {
        permission = await api.call(
          'GetPeerPermission',
          pb.PeerPermissionRequest(peerId: peer),
          pb.PermissionResponse.fromBuffer,
        );
      }
    } catch (e) {
      error = timelineError(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> save({pb.VisibilityWindow? window, bool? allow}) async {
    if (busy || !api.active) return;
    if (window != null &&
        window.value > settings!.visibilityWindow.value &&
        !await _confirm(context, '扩大可见范围？', '好友将能重新看到符合条件的历史动态。', '确认扩大')) {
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
          error = timelineError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    insetPadding: const EdgeInsets.all(18),
    title: Text(peer == null ? '允许朋友查看的范围' : '朋友圈权限'),
    content: SizedBox(
      width: 380,
      child: !api.current
          ? const Text('会话已失效')
          : error != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(error!),
                TextButton(onPressed: read, child: const Text('重新加载')),
              ],
            )
          : busy || settings == null && permission == null
          ? const LinearProgressIndicator()
          : peer == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in _windows.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(option.value),
                    selected: settings!.visibilityWindow == option.key,
                    trailing: settings!.visibilityWindow == option.key
                        ? const Icon(Icons.check, color: green)
                        : null,
                    onTap: () => settings!.visibilityWindow == option.key
                        ? Navigator.pop(context)
                        : save(window: option.key),
                  ),
                const Text(
                  '仅影响好友可见的动态，自己的历史动态仍会保留。',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('允许对方查看我的朋友圈'),
                  subtitle: const Text('关闭后，对方看不到你已发布和以后发布的动态。'),
                  value: permission!.allowView,
                  onChanged: (v) => save(allow: v),
                ),
                if (api
                        .model
                        .preferences[conversationKey(peer!, '')]
                        ?.blocked ??
                    false)
                  const Text('黑名单生效期间，双方都无法查看对方的朋友圈。'),
              ],
            ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('关闭'),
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
            if (mounted && api.current) _notice(context, '未能同步已读状态，请刷新重试');
          }
        });
      }
    } catch (e) {
      if (mounted && id == generation) {
        items = [];
        error = timelineError(e);
      }
    } finally {
      if (mounted && id == generation) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('互动消息'),
      actions: [
        IconButton(
          tooltip: '刷新',
          onPressed: () => load(),
          icon: const Icon(Icons.refresh),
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
                    if (loading) const LinearProgressIndicator(),
                    if (!loading && items.isEmpty)
                      _empty(error ?? '暂无互动消息', () => load()),
                    for (final n in items)
                      ListTile(
                        leading: Badge(
                          isLabelVisible: n.seq > read,
                          child: Avatar(
                            api.name(n.actorId, context.l10n),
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
                              ? '赞了你的动态'
                              : '评论了你的动态',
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
                        child: const Text('更早的消息'),
                      ),
                  ],
                ),
        ),
      ),
    ),
  );
}
