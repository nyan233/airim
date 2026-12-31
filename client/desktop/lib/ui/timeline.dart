import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart';
import '../core/timeline_api.dart';
import '../generated/timeline/api.pb.dart' as pb;
import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'progress_ring.dart';
import 'theme.dart';
import 'timeline_compose.dart';
import 'timeline_media.dart';

part 'timeline_actions.dart';

Future<T?> _push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

/// Desktop keeps navigation inside the content pane. Android uses the
/// mobile shell's account-scoped Navigator and its system back handler.
class TimelineHost extends StatelessWidget {
  final ChatModel model;
  const TimelineHost({super.key, required this.model});
  @override
  Widget build(BuildContext context) => Navigator(
    onGenerateRoute: (_) =>
        MaterialPageRoute<void>(builder: (_) => TimelinePage(model: model)),
  );
}

void openFriendTimeline(BuildContext context, ChatModel model, Int64 peer) {
  _push<void>(context, TimelinePage(model: model, author: peer));
}

class TimelinePage extends StatefulWidget {
  final ChatModel model;
  final Int64? author;
  final String? postId;
  final bool comment;
  const TimelinePage({
    super.key,
    required this.model,
    this.author,
    this.postId,
    this.comment = false,
  });
  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  late final api = TimelineApi(widget.model);
  final scroll = ScrollController();
  final input = TextEditingController();
  final focus = FocusNode();
  final pending = <String, String>{};
  final busy = <String>{};
  List<pb.Post> posts = [];
  List<pb.Interaction> likes = [], comments = [];
  String cursor = '', likeCursor = '', commentCursor = '';
  String? error;
  bool loading = true, more = false, newer = false;
  bool pulling = false;
  Timer? timer, debounce;
  int fetch = 0;
  bool get detail => widget.postId != null;
  bool get home => !detail && widget.author == null;
  bool get mine => widget.author == api.owner;
  late bool wantFocus = widget.comment;
  bool hidden = false;

  @override
  void initState() {
    super.initState();
    widget.model.timelineRevision.addListener(changed);
    load();
  }

  @override
  void dispose() {
    widget.model.timelineRevision.removeListener(changed);
    timer?.cancel();
    debounce?.cancel();
    scroll.dispose();
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  void changed() {
    timer?.cancel();
    debounce?.cancel();
    fetch++;
    setState(() {
      hidden = true;
      loading = true;
      more = false;
      error = null;
    });
    if (!api.current) {
      input.clear();
      posts = [];
      likes = [];
      comments = [];
      pending.clear();
    }
    if (api.active) {
      debounce = Timer(
        const Duration(milliseconds: 120),
        () => load(automatic: true),
      );
    }
  }

  void schedule(Iterable<pb.Post> items, Int64 now, Stopwatch elapsed) {
    final deadlines =
        items
            .where((p) => p.visibleUntilMs > Int64.ZERO)
            .map((p) => (p.visibleUntilMs - now).toInt())
            .toList()
          ..sort();
    timer?.cancel();
    if (deadlines.isEmpty) return;
    final delay = Duration(milliseconds: deadlines.first) - elapsed.elapsed;
    timer = Timer(delay, widget.model.invalidateTimeline);
  }

  Future<void> load({bool automatic = false, bool next = false}) async {
    if (!api.active) return;
    final id = ++fetch;
    debounce?.cancel();
    // The current deadline remains active until the replacement is verified.
    setState(() {
      loading = !next;
      more = next;
      error = null;
    });
    final elapsed = Stopwatch()..start();
    try {
      if (detail) {
        final response = await api.post(widget.postId!);
        if (!mounted || id != fetch) return;
        final pages = await Future.wait([
          api.interactions(widget.postId!, true, ''),
          api.interactions(widget.postId!, false, ''),
        ]);
        if (!mounted || id != fetch) return;
        posts = [response.post];
        likes = pages[0].items.toList();
        comments = pages[1].items.toList();
        likeCursor = pages[0].nextCursor;
        commentCursor = pages[1].nextCursor;
        schedule(posts, response.serverNowMs, elapsed);
        if (wantFocus) {
          wantFocus = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && api.active) focus.requestFocus();
          });
        }
      } else {
        final keep =
            automatic &&
            scroll.hasClients &&
            scroll.offset > 60 &&
            posts.isNotEmpty;
        // Drop only rows newer than the current reading anchor. A refreshed
        // page can also contain older rows that its cursor has already passed.
        bool aboveAnchor(pb.Post p) {
          final anchor = posts.first;
          final byTime = p.publishedAtMs.compareTo(anchor.publishedAtMs);
          return byTime > 0 ||
              (byTime == 0 && p.postId.compareTo(anchor.postId) > 0);
        }

        var after = next ? cursor : '';
        final found = <pb.Post>[];
        var serverNow = Int64.ZERO;
        var hasNew = false;
        // Rebuild the loaded range against current permissions. Never merge
        // unverified rows from an earlier session or permission generation.
        final target = keep ? posts.length : 1;
        if (next) found.addAll(posts);
        do {
          final result = await api.page(widget.author, after);
          if (!mounted || id != fetch) return;
          serverNow = result.serverNowMs;
          if (keep && after.isEmpty && result.posts.isNotEmpty) {
            hasNew = aboveAnchor(result.posts.first);
          }
          found.addAll(result.posts.where((p) => !keep || !aboveAnchor(p)));
          if (result.nextCursor.isNotEmpty && result.nextCursor == after) {
            throw ClientIssue.paginationFailed;
          }
          after = result.nextCursor;
          if (next ||
              !keep ||
              result.posts.isEmpty ||
              found.length >= target ||
              (found.isNotEmpty &&
                  result.posts.last.publishedAtMs <=
                      posts.last.publishedAtMs)) {
            break;
          }
        } while (after.isNotEmpty);
        // A fresh first page also removes posts that have become unavailable.
        if (keep && found.isEmpty && hasNew) {
          await load();
          return;
        }
        posts = found;
        cursor = after;
        newer = keep && hasNew;
        schedule(posts, serverNow, elapsed);
      }
    } catch (e) {
      if (!mounted || id != fetch) return;
      posts = [];
      likes = [];
      comments = [];
      cursor = '';
      error = context.l10n.errorText(e);
      if (unavailable(e)) input.clear();
    } finally {
      if (mounted && id == fetch) {
        setState(() {
          hidden = false;
          loading = more = false;
        });
      }
    }
  }

  Future<void> action(String key, Future<void> Function(String) send) async {
    if (!api.active || !busy.add(key)) return;
    setState(() {});
    try {
      await send(pending.putIfAbsent(key, newMessageId));
      pending.remove(key);
      if (mounted && api.current) widget.model.invalidateTimeline();
    } catch (e) {
      if (rejected(e)) pending.remove(key);
      if (!mounted || !api.current) return;
      if (unavailable(e)) changed();
      _notice(context, context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => busy.remove(key));
    }
  }

  Future<void> react(pb.Post p) =>
      action('like/${p.postId}/${!p.liked}', (id) async {
        await api.call(
          'SetLike',
          pb.SetLikeRequest(postId: p.postId, liked: !p.liked, requestId: id),
          pb.InteractionResponse.fromBuffer,
        );
      });
  Future<void> comment() async {
    final text = input.text.trim();
    if (text.isEmpty || posts.isEmpty) return;
    await action('comment/$text', (id) async {
      await api.call(
        'AddComment',
        pb.AddCommentRequest(postId: widget.postId, text: text, requestId: id),
        pb.InteractionResponse.fromBuffer,
      );
      if (mounted) {
        input.clear();
        focus.unfocus();
      }
    });
  }

  Future<void> revoke(pb.Post p) async {
    if (!await _confirm(
          context,
          context.l10n.recallPostQuestion,
          context.l10n.recallPostHint,
          context.l10n.recall,
        ) ||
        !mounted) {
      return;
    }
    await action('revoke/${p.postId}', (id) async {
      await api.call(
        'RevokePost',
        pb.RevokePostRequest(postId: p.postId, requestId: id),
        pb.PostResponse.fromBuffer,
      );
      if (mounted && detail) Navigator.pop(context);
    });
  }

  Future<void> interactions(bool isLike) async {
    final id = fetch;
    setState(() => more = true);
    try {
      final page = await api.interactions(
        widget.postId!,
        isLike,
        isLike ? likeCursor : commentCursor,
      );
      if (!mounted || id != fetch) return;
      if (isLike) {
        likes.addAll(page.items);
        likeCursor = page.nextCursor;
      } else {
        comments.addAll(page.items);
        commentCursor = page.nextCursor;
      }
    } catch (e) {
      if (mounted && id == fetch) {
        changed();
        _notice(context, context.l10n.errorText(e));
      }
    } finally {
      if (mounted && id == fetch) setState(() => more = false);
    }
  }

  Future<void> compose([PostKind? kind]) async {
    kind ??= await showModalBottomSheet<PostKind>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final k in PostKind.values)
              ListTile(
                leading: Icon(k.icon, color: context.air.brand),
                title: Text(k.label(context)),
                onTap: () => Navigator.pop(ctx, k),
              ),
          ],
        ),
      ),
    );
    if (!mounted || kind == null || !api.current) return;
    final done = await _push<bool>(
      context,
      TimelineComposer(api: api, kind: kind),
    );
    if (mounted && api.current && done == true) refresh();
  }

  Future<void> refresh() async {
    if (scroll.hasClients) scroll.jumpTo(0);
    await load();
  }

  void showPost(pb.Post p, {bool comment = false}) {
    if (detail) {
      focus.requestFocus();
      return;
    }
    _push<void>(
      context,
      TimelinePage(model: widget.model, postId: p.postId, comment: comment),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!api.current) return const SizedBox.shrink();
    final title = home
        ? context.l10n.moments
        : detail
        ? context.l10n.postDetails
        : mine
        ? context.l10n.myMoments
        : context.l10n.authorMoments(api.name(widget.author!, context.l10n));
    return Scaffold(
      backgroundColor: context.air.surface,
      appBar: AppBar(
        backgroundColor: context.air.surface,
        scrolledUnderElevation: 0,
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (home)
            ListenableBuilder(
              listenable: widget.model,
              builder: (_, _) => IconButton(
                tooltip: context.l10n.interactions,
                onPressed: () => _push<void>(context, _Inbox(api)),
                icon: Badge.count(
                  count: widget.model.timelineUnread,
                  maxCount: 99,
                  isLabelVisible: widget.model.timelineUnread > 0,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            ),
          if (!detail && !home && !mine)
            IconButton(
              tooltip: context.l10n.momentsPermissions,
              icon: const Icon(Icons.lock_outline),
              onPressed: () => _settings(context, api, widget.author),
            ),
          if (home || mine)
            Padding(
              padding: EdgeInsets.only(left: usesMobileLayout(context) ? 0 : 8),
              child: publishButton(),
            ),
          if (home || mine)
            PopupMenuButton<String>(
              tooltip: context.l10n.momentsSettings,
              onSelected: (v) {
                if (v == 'mine') {
                  _push<void>(
                    context,
                    TimelinePage(model: widget.model, author: api.owner),
                  );
                }
                if (v == 'range') _settings(context, api, null);
                if (v == 'refresh') refresh();
              },
              itemBuilder: (_) => [
                if (home)
                  PopupMenuItem(
                    value: 'mine',
                    child: Text(context.l10n.myMoments),
                  ),
                PopupMenuItem(
                  value: 'range',
                  child: Text(context.l10n.visibleHistory),
                ),
                PopupMenuItem(
                  value: 'refresh',
                  child: Text(context.l10n.refresh),
                ),
              ],
            )
          else
            IconButton(
              tooltip: context.l10n.refresh,
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                if (newer && !hidden)
                  TextButton.icon(
                    onPressed: refresh,
                    icon: const Icon(Icons.arrow_upward, size: 17),
                    label: Text(context.l10n.newPosts),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Offstage(
                          offstage: hidden,
                          child: RefreshIndicator(
                            onRefresh: () async {
                              pulling = true;
                              try {
                                await refresh();
                              } finally {
                                pulling = false;
                              }
                            },
                            child: ListView.builder(
                              controller: scroll,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: posts.length + 1,
                              itemBuilder: (context, i) {
                                if (i < posts.length) return tile(posts[i]);
                                if (error != null) {
                                  return _empty(context, error!, refresh);
                                }
                                if (loading) return const SizedBox.shrink();
                                if (posts.isEmpty && cursor.isEmpty) {
                                  return _empty(
                                    context,
                                    home || mine
                                        ? context.l10n.noPosts
                                        : context.l10n.noVisiblePosts,
                                    refresh,
                                  );
                                }
                                if (detail) return discussion();
                                if (cursor.isNotEmpty) {
                                  return TextButton(
                                    onPressed: more
                                        ? null
                                        : () => load(next: true),
                                    child: Text(
                                      more
                                          ? context.l10n.loading
                                          : context.l10n.loadMore,
                                    ),
                                  );
                                }
                                return Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: Text(
                                      context.l10n.endOfFeed,
                                      style: TextStyle(
                                        color: context.air.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (loading && !pulling)
                        Center(
                          child: ProgressRing(label: context.l10n.loading),
                        ),
                    ],
                  ),
                ),
                if (detail && posts.isNotEmpty && !hidden)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: input,
                            focusNode: focus,
                            maxLines: 3,
                            minLines: 1,
                            maxLength: 1000,
                            enabled: busy.isEmpty,
                            decoration: InputDecoration(
                              hintText: context.l10n.commentHint,
                              counterText: '',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: busy.isEmpty ? comment : null,
                          child: Text(context.l10n.send),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget publishButton() {
    if (usesMobileLayout(context)) {
      return IconButton(
        tooltip: context.l10n.newPost,
        icon: Icon(Icons.add_box_outlined, color: context.air.brand),
        onPressed: compose,
      );
    }
    return PopupMenuButton<PostKind>(
      tooltip: context.l10n.newPost,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      borderRadius: BorderRadius.circular(8),
      onSelected: compose,
      itemBuilder: (_) => [
        for (final kind in PostKind.values)
          PopupMenuItem(
            value: kind,
            child: Row(
              children: [
                Icon(kind.icon, size: 19, color: context.air.brand),
                const SizedBox(width: 12),
                Text(kind.label(context)),
              ],
            ),
          ),
      ],
      child: Ink(
        decoration: BoxDecoration(
          color: AirColors.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, color: Colors.white, size: 18),
            SizedBox(width: 5),
            Text(
              context.l10n.newPost,
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget tile(pb.Post p) {
    final name = api.name(p.authorId, context.l10n);
    final allowOpen = widget.author != p.authorId;
    void person() => _push<void>(
      context,
      TimelinePage(model: widget.model, author: p.authorId),
    );
    return Container(
      key: ValueKey(p.postId),
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.air.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: allowOpen ? person : null,
            child: Avatar(
              name,
              userId: p.authorId,
              url: api.avatar(p.authorId),
              size: 48,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: allowOpen ? person : null,
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: context.air.brand,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      timeLabel(context, p.publishedAtMs),
                      style: TextStyle(color: context.air.muted, fontSize: 12),
                    ),
                    if (p.authorId == api.owner)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_horiz, color: context.air.muted),
                        padding: EdgeInsets.zero,
                        tooltip: context.l10n.postActions,
                        onSelected: (_) => revoke(p),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'remove',
                            child: Text(
                              context.l10n.recall,
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                PostBody(api: api, post: p),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: busy.isNotEmpty ? null : () => react(p),
                      icon: Icon(
                        p.liked ? Icons.favorite : Icons.favorite_border,
                        size: 19,
                        color: p.liked ? Colors.redAccent : context.air.muted,
                      ),
                      label: Text(
                        '${p.liked ? context.l10n.liked : context.l10n.like}${p.likeCount > Int64.ZERO ? " ${p.likeCount}" : ""}',
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showPost(p, comment: true),
                      icon: Icon(
                        Icons.chat_bubble_outline,
                        size: 17,
                        color: context.air.muted,
                      ),
                      label: Text(
                        '${context.l10n.comment}${p.commentCount > Int64.ZERO ? " ${p.commentCount}" : ""}',
                      ),
                    ),
                    if (!detail)
                      IconButton(
                        tooltip: context.l10n.postDetails,
                        onPressed: () => showPost(p),
                        icon: Icon(
                          Icons.chevron_right,
                          color: context.air.muted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget discussion() => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (likes.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.favorite_border, size: 18, color: context.air.brand),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  likes
                      .map((e) => api.name(e.actorId, context.l10n))
                      .join(context.l10n.localeName == 'zh' ? '、' : ', '),
                  style: TextStyle(color: context.air.brand),
                ),
              ),
            ],
          ),
        if (likeCursor.isNotEmpty)
          TextButton(
            onPressed: more ? null : () => interactions(true),
            child: Text(context.l10n.moreLikes),
          ),
        const SizedBox(height: 12),
        if (comments.isEmpty)
          Text(
            context.l10n.noComments,
            style: TextStyle(color: context.air.muted),
          ),
        for (final item in comments)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        api.name(item.actorId, context.l10n),
                        style: TextStyle(
                          color: context.air.brand,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      timeLabel(context, item.createdAtMs),
                      style: TextStyle(color: context.air.muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SelectableText(item.text),
              ],
            ),
          ),
        if (commentCursor.isNotEmpty)
          TextButton(
            onPressed: more ? null : () => interactions(false),
            child: Text(context.l10n.moreComments),
          ),
      ],
    ),
  );
}
