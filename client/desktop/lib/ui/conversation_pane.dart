import 'dart:async';
import 'dart:math';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import 'group_voice.dart';
import '../core/failed_messages.dart';
import '../core/media_transfers.dart' show newMessageId;
import '../core/social.dart';
import '../generated/bot/api.pb.dart' as bot;
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'bot_hub.dart';
import 'account_home.dart';
import 'contact_profile.dart';
import 'conversation_settings.dart';
import 'emoji_picker.dart';
import 'media_bubble.dart';
import 'media_composer.dart';
import 'proxy_scope.dart';
import 'theme.dart';
import 'group_details.dart';
import 'mention_draft.dart';
import 'progress_ring.dart';
import '../generated/group/api.pb.dart' as group;

class ConversationDraftController extends MentionDraft {
  int _revision = 0;
  @override
  set value(TextEditingValue next) {
    if (next.text != value.text) _revision++;
    super.value = next;
  }

  Set<String> _selectedDevices = {};
  bot.Installation? _mention;
  ({String text, Set<String>? devices, String? mention, String id})? _retry;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ConversationPane extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final VoidCallback onInvite;
  final bool mobile;
  final bool readEnabled;
  final VoidCallback? onBack;
  final ValueChanged<ConversationState>? openChat;
  final ConversationDraftController? draftController;
  const ConversationPane({
    super.key,
    required this.model,
    required this.conversation,
    required this.onInvite,
    this.mobile = false,
    this.readEnabled = true,
    this.onBack,
    this.openChat,
    this.draftController,
  });
  @override
  State<ConversationPane> createState() => _ConversationPaneState();
}

class _ConversationPaneState extends State<ConversationPane> {
  final _localDraft = ConversationDraftController();
  ConversationDraftController get draft =>
      widget.draftController ?? _localDraft;
  final focus = FocusNode();
  final feed = ScrollController();
  Map<Int64, group.Member> _speakers = {};
  Object? _speakerKey;
  Future<void> _loadSpeakers() async {
    if (c.groupId.isEmpty || c.messages.isEmpty) return;
    final model = m;
    final id = c.groupId;
    final revision = m.room(id)?.revision;
    final visible = c.messages.reversed
        .take(100)
        .map((e) => e.senderId)
        .where((uid) => uid != model.myId)
        .toSet();
    final key = (model.myId, id, revision, visible.join(','));
    if (key == _speakerKey) return;
    _speakerKey = key;
    if (visible.isEmpty) return;
    try {
      final result = await model.lookupMembers(id, visible);
      if (!mounted || m != model || _speakerKey != key || c.groupId != id) {
        return;
      }
      setState(() => _speakers = {for (final p in result) p.userId: p});
    } catch (_) {
      // A failed profile load must not block reading the chat.
      if (key == _speakerKey) _speakerKey = null;
    }
  }

  final _viewport = GlobalKey();
  final _rendered = <Int64, BuildContext>{};
  Timer? _readTimer, _highlightTimer;
  Int64? _highlight;
  bool _reading = false, _locating = false;

  bool get _trackVisible =>
      c.groupId.isNotEmpty ||
      c.messages.any(
        (e) =>
            e.kind == msg.Kind.KIND_ENCRYPTED &&
            m.isUnread(c, e) &&
            m.privacy.cleartext.containsKey(m.privacy.cacheKey(c, e)),
      );

  void _scheduleRead() {
    if (!mounted || !widget.readEnabled || _locating) return;
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(milliseconds: 260), _readVisible);
  }

  Future<void> _readVisible() async {
    if (!mounted ||
        !widget.readEnabled ||
        _reading ||
        _locating ||
        !m.inForeground ||
        m.calls.current != null ||
        !feed.hasClients ||
        feed.position.isScrollingNotifier.value) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    if (route?.animation != null &&
        route!.animation!.status != AnimationStatus.completed) {
      _scheduleRead();
      return;
    }
    final viewport = _viewport.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.attached || !viewport.hasSize) {
      return;
    }
    final top = viewport.localToGlobal(Offset.zero).dy;
    final bottom = top + viewport.size.height;
    final ids = <Int64>{};
    _rendered.removeWhere((_, ctx) => !ctx.mounted);
    for (final item in _rendered.entries) {
      final render = item.value.findRenderObject();
      if (render is! RenderBox ||
          !render.attached ||
          !render.hasSize ||
          render.size.height == 0) {
        continue;
      }
      final y = render.localToGlobal(Offset.zero).dy;
      if (min(bottom, y + render.size.height) - max(top, y) >=
          min(viewport.size.height, render.size.height) * .6) {
        ids.add(item.key);
      }
    }
    if (!c.messages.any(
      (e) =>
          ids.contains(e.msgId) &&
          m.isUnread(c, e) &&
          (c.groupId.isNotEmpty ||
              m.privacy.cleartext.containsKey(m.privacy.cacheKey(c, e))),
    )) {
      return;
    }
    _reading = true;
    final model = m, chat = c;
    final ok = await model.run(
      () => model.markRead(
        chat,
        visible: ids,
        stillVisible: () =>
            mounted &&
            model.inForeground &&
            c.groupId == chat.groupId &&
            (route?.isCurrent ?? true),
      ),
    );
    _reading = false;
    if (ok && mounted && chat.groupId == c.groupId) _scheduleRead();
  }

  Future<void> _jumpToMention(
    Int64 id, {
    bool highlight = true,
    double? offset,
  }) async {
    if (_locating || !feed.hasClients) return;
    final key = conversationKey(c.peerId, c.groupId);
    _locating = true;
    try {
      if (m.paged && !c.messages.any((e) => e.msgId == id)) {
        if (!await m.run(() => m.around(c, id))) return;
        await WidgetsBinding.instance.endOfFrame;
      }
      // Variable-height rows are lazy. Seek by the mounted interval, then
      // center the exact message rather than assuming a fixed row height.
      for (
        var tries = 0;
        tries < 24 &&
            mounted &&
            conversationKey(c.peerId, c.groupId) == key &&
            feed.hasClients;
        tries++
      ) {
        final target = _rendered[id];
        if (target != null && target.mounted) {
          if (offset != null) {
            final y = _offset(target);
            if (y != null) {
              feed.jumpTo(
                (feed.offset + offset - y).clamp(
                  0.0,
                  feed.position.maxScrollExtent,
                ),
              );
            }
          } else {
            await Scrollable.ensureVisible(target, alignment: .5);
          }
          if (!mounted) return;
          m.rememberPosition(c, id);
          if (!highlight) return;
          setState(() => _highlight = id);
          _highlightTimer?.cancel();
          _highlightTimer = Timer(const Duration(milliseconds: 1600), () {
            if (mounted) setState(() => _highlight = null);
          });
          return;
        }
        final rows = m.chatRows(c);
        final index = rows.indexWhere((r) => r.entry.msgId == id);
        if (index < 0) return;
        final visible = rows.indexWhere(
          (r) => _rendered[r.entry.msgId]?.mounted == true,
        );
        final maxOffset = feed.position.maxScrollExtent;
        final estimate = maxOffset / max(1, rows.length - 1);
        final delta = visible < 0 ? 0 : visible - index;
        final next = tries == 0
            ? (rows.length - index - 1) * estimate
            : feed.offset + delta * max(estimate, 40.0);
        feed.jumpTo(next.clamp(0.0, maxOffset));
        await WidgetsBinding.instance.endOfFrame;
      }
    } finally {
      _locating = false;
      _scheduleRead();
    }
  }

  bool expanded = false;
  double? _offset(BuildContext ctx) {
    if (!ctx.mounted) return null;
    final box = ctx.findRenderObject();
    final viewport = _viewport.currentContext?.findRenderObject();
    if (box is! RenderBox ||
        viewport is! RenderBox ||
        !box.attached ||
        !viewport.attached ||
        !box.hasSize ||
        !viewport.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero).dy -
        viewport.localToGlobal(Offset.zero).dy;
  }

  (Int64, double)? _anchor() {
    _rendered.removeWhere((_, ctx) => !ctx.mounted);
    (Int64, double)? first;
    for (final row in _rendered.entries) {
      final y = _offset(row.value);
      if (y != null && y >= 0 && (first == null || y < first.$2)) {
        first = (row.key, y);
      }
    }
    return first;
  }

  void _scroll() {
    _scheduleRead();
    if (!m.paged || _locating || loadingHistory || !feed.hasClients) return;
    final atEnd = feed.offset <= 1;
    m.rememberPosition(c, atEnd && !m.hasNewer ? null : _anchor()?.$1);
    if (atEnd && m.hasNewer && feed.position.isScrollingNotifier.value) {
      unawaited(_page(false));
    }
  }

  Future<void> _page(bool older) async {
    if (loadingHistory || _locating) return;
    final anchor = m.paged ? _anchor() : null;
    final key = conversationKey(c.peerId, c.groupId);
    setState(() => loadingHistory = true);
    try {
      final ok = await m.run(() => older ? m.history(c) : m.newerMessages(c));
      if (ok && anchor != null) {
        await WidgetsBinding.instance.endOfFrame;
        if (mounted &&
            conversationKey(c.peerId, c.groupId) == key &&
            c.messages.any((e) => e.msgId == anchor.$1)) {
          await _jumpToMention(anchor.$1, highlight: false, offset: anchor.$2);
        }
      }
    } finally {
      if (mounted) setState(() => loadingHistory = false);
    }
  }

  Future<void> _latest() async {
    if (m.hasNewer) {
      if (!await m.run(() => m.latestMessages(c))) return;
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || !feed.hasClients) return;
    m.rememberPosition(c, null);
    await feed.animateTo(
      0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  late int _outboxRevision;
  bool loadingPrivacy = false;
  int? _privacyFailedAt;
  bool get privacyFailed => _privacyFailedAt != null;
  bool get direct => c.groupId.isEmpty && !isBot;
  bool get privacyReady => !direct || (!loadingPrivacy && !privacyFailed);
  bool get privateSend =>
      direct && m.preferences[conversationKey(c.peerId, '')]?.e2ee == true;
  Set<String> get selectedDevices => draft._selectedDevices;
  bool get isBot =>
      c.groupId.isEmpty && m.profiles['${c.peerId}']?.isBot == true;

  @override
  void initState() {
    super.initState();
    focus.onKeyEvent = _memberKeys;
    unawaited(_loadSpeakers());
    feed.addListener(_scroll);
    final id = m.savedPosition(c);
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_jumpToMention(Int64(id), highlight: false));
      });
    }
    _outboxRevision = m.outbox.revision;
    unawaited(loadPrivacy());
  }

  @override
  void didUpdateWidget(ConversationPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != m ||
        oldWidget.conversation.groupId != c.groupId ||
        oldWidget.conversation.peerId != c.peerId) {
      _speakers = {};
      _speakerKey = null;
      _rendered.clear();
    }
    unawaited(_loadSpeakers());
    if (oldWidget.model != m ||
        oldWidget.conversation.peerId != c.peerId ||
        oldWidget.conversation.groupId != c.groupId ||
        (privacyFailed && _privacyFailedAt != m.syncRevision)) {
      _closeMembers();
      unawaited(loadPrivacy());
    }
  }

  Future<void> loadPrivacy() async {
    if (!direct) return;
    final model = m, peer = c.peerId;
    loadingPrivacy = true;
    _privacyFailedAt = null;
    bool failed = false;
    try {
      await model.loadPreferences(c);
    } catch (_) {
      failed = true;
    }
    if (!mounted || m != model || peer != c.peerId) return;
    setState(() {
      loadingPrivacy = false;
      _privacyFailedAt = failed ? model.syncRevision : null;
    });
  }

  Future<void> regular() async {
    if (!privacyReady || !privateSend) return;
    final activeDraft = draft;
    setState(() => loadingPrivacy = true);
    final ok = await m.run(() => m.setChatPrivacy(c, e2ee: false));
    if (!mounted || !identical(activeDraft, draft)) return;
    setState(() {
      loadingPrivacy = false;
      if (ok) draft._selectedDevices.clear();
    });
  }

  Future<void> _dial(bool video) async {
    if (!direct) return;
    final peer = c.peerId, calls = m.calls;
    if (ProxyScope.of(context)?.notifier?.value.enabled == true) {
      final l = context.l10n;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l.callProxyNotice),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(video ? l.callVideo : l.callAudio),
            ),
          ],
        ),
      );
      if (!mounted ||
          proceed != true ||
          peer != c.peerId ||
          calls != m.calls ||
          !direct) {
        return;
      }
    }
    await calls.dial(peer, video);
  }

  Future<void> robots() async {
    if (privateSend) return;
    final choice = await botHub(context, m, chat: c);
    if (!mounted || choice == null || !choice.mention) return;
    setState(() => draft._mention = choice.item);
    focus.requestFocus();
  }

  Future<void> person(Int64 id) async {
    if (id == m.myId) {
      await showMyProfile(context, m);
      return;
    }
    if (m.profiles['$id']?.isBot == true) {
      await robots();
      return;
    }
    final current = direct && id == c.peerId;
    final selected = await contactProfile(
      context,
      m,
      id,
      allowChat: !current && widget.openChat != null,
      dial: current
          ? (video) {
              if (mounted && c.peerId == id) _dial(video);
            }
          : null,
      privacy: current
          ? (ctx) {
              if (mounted && c.peerId == id) settings(ctx);
            }
          : null,
    );
    if (mounted && selected != null) widget.openChat?.call(selected);
  }

  Future<void> settings([BuildContext? source]) async {
    if (loadingPrivacy) return;
    final activeDraft = draft;
    final devices = await showConversationSettings(
      source ?? context,
      m,
      c,
      selectedDevices,
    );
    if (mounted && identical(draft, activeDraft)) {
      setState(() {
        if (devices != null) draft._selectedDevices = devices;
        if (!privateSend) draft._selectedDevices.clear();
      });
      if (privacyFailed) await loadPrivacy();
    }
  }

  bool loadingHistory = false;
  ChatModel get m => widget.model;
  ConversationState get c => widget.conversation;
  @override
  void dispose() {
    _closeMembers();
    _choiceScroll.dispose();
    _readTimer?.cancel();
    _highlightTimer?.cancel();
    _localDraft.dispose();
    feed.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> details({bool photo = false, Int64? member}) async {
    final left = await groupDetails(
      context,
      m,
      c,
      photo: photo,
      member: member,
    );
    if (mounted && left == true && widget.mobile) widget.onBack?.call();
  }

  bool get mayInvite {
    final g = m.room(c.groupId);
    return g == null ||
        !g.hasSelf() ||
        g.self.role.value >= group.Role.ROLE_ADMIN.value;
  }

  Timer? _memberTimer;
  int _memberRequest = 0, _highlighted = 0;
  MentionQuery? _target;
  List<group.Member> _choices = [];
  bool _finding = false;
  Object? _lookupError;
  final _choiceScroll = ScrollController();

  void _closeMembers() {
    _memberTimer?.cancel();
    _memberRequest++;
    _target = null;
    _choices = [];
    _highlighted = 0;
    _finding = false;
    _lookupError = null;
  }

  void _findMembers() {
    if (!mounted || c.groupId.isEmpty) return;
    final q = draft.query;
    if (q == _target) return;
    final id = c.groupId, account = m.myId;
    setState(() {
      _closeMembers();
      _target = q;
      _finding = q != null;
    });
    if (q == null) return;
    final request = _memberRequest;
    _memberTimer = Timer(const Duration(milliseconds: 120), () async {
      try {
        final model = m;
        final recent = q.query.isEmpty
            ? c.messages.reversed
                  .take(50)
                  .where(
                    (e) => e.senderId != account && e.revokedAtMs == Int64.ZERO,
                  )
                  .map((e) => e.senderId)
                  .toSet()
                  .take(12)
                  .toList()
            : <Int64>[];
        final page = await model.findMembers(id, q.query);
        if (!mounted || request != _memberRequest || account != model.myId) {
          return;
        }
        final known = await model.lookupMembers(id, recent);
        final members = {
          for (final p in [...known, ...page.members]) p.userId: p,
        };
        final ordered = {
          ...recent,
          ...members.keys,
        }.map((uid) => members[uid]).whereType<group.Member>();
        if (!mounted ||
            request != _memberRequest ||
            id != c.groupId ||
            account != m.myId) {
          return;
        }
        setState(() {
          _choices = ordered
              .where((p) => p.userId != account && !p.isBot)
              .toList();
          _finding = false;
        });
      } catch (e) {
        if (mounted && request == _memberRequest) {
          setState(() {
            _lookupError = e;
            _finding = false;
          });
        }
      }
    });
  }

  void _choose(group.Member p) {
    final target = _target;
    if (target == null) return;
    if (!draft.choose(
      target,
      p.userId,
      groupLabel(p),
      limit: draft._mention == null ? 16 : 15,
    )) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.roomLimit)));
    }
    setState(_closeMembers);
    focus.requestFocus();
  }

  KeyEventResult _memberKeys(FocusNode node, KeyEvent event) {
    if (_target == null ||
        event is! KeyDownEvent ||
        !draft.value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      setState(_closeMembers);
      return KeyEventResult.handled;
    }
    if (_choices.isNotEmpty &&
        (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown)) {
      setState(
        () => _highlighted =
            (_highlighted + (key == LogicalKeyboardKey.arrowUp ? -1 : 1)) %
            _choices.length,
      );
      if (_choiceScroll.hasClients) {
        _choiceScroll.jumpTo(
          min(_choiceScroll.position.maxScrollExtent, 52.0 * _highlighted),
        );
      }
      return KeyEventResult.handled;
    }
    if (_choices.isNotEmpty &&
        key == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed) {
      _choose(_choices[_highlighted]);
      return KeyEventResult.handled;
    }
    if ([
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.home,
      LogicalKeyboardKey.end,
    ].contains(key)) {
      setState(_closeMembers);
    }
    return KeyEventResult.ignored;
  }

  Widget _picker(double height) {
    final l = context.l10n;
    return TextFieldTapRegion(
      child: Material(
        color: context.air.surface,
        child: SizedBox(
          height: min(max(44.0, height * .26), 52.0 * max(1, _choices.length)),
          child: _finding
              ? Center(child: ProgressRing(label: l.loadingMembers))
              : _lookupError != null
              ? TextButton(
                  onPressed: () {
                    _target = null;
                    _findMembers();
                  },
                  child: Text('${l.errorText(_lookupError!)} · ${l.retry}'),
                )
              : _choices.isEmpty
              ? Center(child: Text(l.roomEmpty))
              : ListView.builder(
                  controller: _choiceScroll,
                  itemExtent: 52,
                  itemCount: _choices.length,
                  itemBuilder: (context, i) {
                    final p = _choices[i];
                    return InkWell(
                      onTap: () => _choose(p),
                      child: Container(
                        color: _highlighted == i ? context.air.mint : null,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Avatar(
                              groupLabel(p),
                              userId: p.userId,
                              size: 34,
                              url: p.avatarUrl,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                groupLabel(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${p.userId} · ${groupRole(l, p.role)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Future<void> send() async {
    final activeDraft = draft;
    final text = activeDraft.text;
    if (loadingPrivacy || text.trim().isEmpty) return;
    if (direct && privacyFailed) {
      await loadPrivacy();
      if (!mounted ||
          !privacyReady ||
          !identical(activeDraft, draft) ||
          activeDraft.text != text) {
        return;
      }
    }
    final devices = privateSend ? {...selectedDevices} : null;
    final mention = activeDraft._mention;
    if (mention != null && devices != null) return;
    final parts = activeDraft.hasMembers ? activeDraft.nodes() : null;
    final fingerprint = parts == null
        ? mention?.installationId
        : '${mention?.installationId}:${parts.map((n) => n.writeToBuffer().join(",")).join(";")}';
    if (parts != null &&
        parts
                    .map((n) => n.mentionUserId)
                    .where((i) => i > Int64.ZERO)
                    .toSet()
                    .length +
                (mention == null ? 0 : 1) >
            16) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.roomLimit)));
      return;
    }
    setState(_closeMembers);
    final retry = activeDraft._retry;
    final id =
        retry != null &&
            retry.text == text &&
            retry.mention == fingerprint &&
            setEquals(retry.devices, devices)
        ? retry.id
        : newMessageId();
    final model = m;
    final conversation = c;
    final social = mention != null && parts == null
        ? SocialSession(model)
        : null;
    final rich = parts != null;
    final body = rich
        ? msg.MessageContent(
            richText: msg.RichTextContent(
              nodes: [
                if (mention != null) ...[
                  msg.RichTextNode(
                    text: '@${mention.bot.username}',
                    mentionUserId: mention.peerId,
                  ),
                  msg.RichTextNode(text: ' '),
                ],
                ...parts,
              ],
            ),
          )
        : msg.MessageContent(
            text: msg.TextContent(
              text: mention == null ? text : '@${mention.bot.username} $text',
            ),
          );
    activeDraft._retry = null;
    activeDraft._mention = null;
    activeDraft.clear();
    final revision = activeDraft._revision;
    model.outbox.enqueue(
      conversation,
      msg.Entry(
        clientMsgId: id,
        kind: rich ? msg.Kind.KIND_RICH_TEXT : msg.Kind.KIND_TEXT,
        content: body,
      ),
      (job) => social != null
          ? social.mention(job.target, mention!, text, id)
          : rich
          ? model.submit(
              msg.SendRequest(
                sessionToken: job.token,
                groupId: job.target.groupId,
                peerId: job.target.peerId,
                clientMsgId: id,
                kind: msg.Kind.KIND_RICH_TEXT,
                content: body,
              ),
            )
          : model.send(job.target, text, id, encryptedDevices: devices),
      private: devices != null,
      restore: (error) {
        final key = conversationKey(conversation.peerId, conversation.groupId);
        final currentPrivate = model.preferences[key]?.e2ee ?? false;
        if (currentPrivate != (devices != null) ||
            devices != null &&
                !setEquals(devices, activeDraft._selectedDevices)) {
          return false;
        }
        if (activeDraft._disposed ||
            activeDraft._revision != revision ||
            activeDraft._mention != null) {
          return false;
        }
        activeDraft._retry = recipientRejected(error)
            ? null
            : (text: text, devices: devices, mention: fingerprint, id: id);
        activeDraft._mention = mention;
        if (parts == null) {
          activeDraft.text = text;
        } else {
          activeDraft.restoreNodes(parts);
        }
        return true;
      },
    );
    if (mounted && identical(draft, activeDraft)) {
      setState(() {});
      if (!widget.mobile || focus.hasFocus) focus.requestFocus();
    }
  }

  Key rowKey(msg.Entry e) => e.senderId == m.myId && e.clientMsgId.isNotEmpty
      ? ValueKey((conversationKey(c.peerId, c.groupId), e.clientMsgId))
      : ValueKey(e.msgId);

  @override
  Widget build(BuildContext context) {
    if (_outboxRevision != m.outbox.revision) {
      _outboxRevision = m.outbox.revision;
      final key = conversationKey(c.peerId, c.groupId);
      if (m.outbox.latestChat == key) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              feed.hasClients &&
              conversationKey(c.peerId, c.groupId) == key) {
            if (m.hasNewer) {
              unawaited(_latest());
            } else {
              feed.jumpTo(0);
            }
          }
        });
      }
    }
    final messages = m.chatRows(c);
    final mentions = m.paged ? null : m.mentionsFor(c);
    final firstMention = m.paged
        ? m.firstMention(c)
        : mentions?.firstOrNull?.msgId;
    if (widget.readEnabled && _trackVisible && m.unread(c) > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduleRead();
      });
    }
    final memberCount = c.groupId.isEmpty
        ? 0
        : m.groups
                  .where((group) => group.groupId == c.groupId)
                  .firstOrNull
                  ?.memberCount
                  .toInt() ??
              0;
    // In this reversed list a new message shifts every visible row. Keep an
    // open viewer attached to its message until that message actually leaves.
    late final rowIndex = {
      for (var i = 0; i < messages.length; i++)
        rowKey(messages[i].entry): messages.length - 1 - i,
    };
    final hasMoreHistory =
        m.historyMore[conversationKey(c.peerId, c.groupId)] != false;
    return LayoutBuilder(
      builder: (context, box) {
        final horizontalPadding = widget.mobile
            ? 12.0
            : box.maxWidth >= 580
            ? 28.0
            : 16.0;
        return Column(
          children: [
            Container(
              height: widget.mobile
                  ? null
                  : desktopBarHeight(MediaQuery.sizeOf(context).height),
              constraints: widget.mobile
                  ? const BoxConstraints(minHeight: 64)
                  : null,
              padding: widget.mobile
                  ? const EdgeInsets.symmetric(horizontal: 4)
                  : EdgeInsets.symmetric(horizontal: horizontalPadding),
              decoration: BoxDecoration(
                color: context.air.surface,
                border: Border(bottom: BorderSide(color: context.air.line)),
              ),
              child: Row(
                children: [
                  if (widget.mobile && widget.onBack != null)
                    IconButton(
                      tooltip: context.l10n.backToChats,
                      icon: const Icon(LucideIcons.arrowLeft),
                      onPressed: widget.onBack,
                    ),
                  if (c.groupId.isEmpty) ...[
                    InkWell(
                      onTap: isBot ? robots : () => person(c.peerId),
                      child: Avatar(
                        m.title(c, context.l10n),
                        size: 44,
                        userId: c.peerId,
                        url: m.profiles['${c.peerId}']?.avatarUrl,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ] else ...[
                    InkWell(
                      onTap: () => details(photo: true),
                      child: RoomAvatar(m, c.groupId, size: 44),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: InkWell(
                      onTap: c.groupId.isEmpty
                          ? () => person(c.peerId)
                          : () => details(),
                      child: Column(
                        mainAxisSize: widget.mobile
                            ? MainAxisSize.min
                            : MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.title(c, context.l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.groupId.isNotEmpty
                                ? memberCount > 0
                                      ? context.l10n.memberTotal(memberCount)
                                      : context.l10n.groupChat
                                : isBot
                                ? context.l10n.botHint
                                : !privacyReady
                                ? (loadingPrivacy
                                      ? context.l10n.loading
                                      : context.l10n.privacyLoadFailed)
                                : privateSend
                                ? context.l10n.privateChat
                                : context.l10n.directChat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.air.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.mobile)
                    ListenableBuilder(
                      listenable: draft,
                      builder: (_, _) => conversationMenu(),
                    ),
                  if (!widget.mobile && box.maxWidth >= 580 && memberCount > 1)
                    _GroupPortraits(
                      key: ValueKey((m, m.myId, c.groupId, memberCount)),
                      model: m,
                      groupId: c.groupId,
                      count: memberCount,
                      onInvite: () => details(),
                    ),
                  if (!widget.mobile && (c.groupId.isNotEmpty || isBot))
                    IconButton(
                      onPressed: robots,
                      tooltip: context.l10n.botMenu,
                      icon: const Icon(LucideIcons.bot, size: 22),
                    ),
                  if (!widget.mobile && direct) ...[
                    for (final video in [false, true])
                      IconButton(
                        onPressed: () => _dial(video),
                        tooltip: video
                            ? context.l10n.callVideo
                            : context.l10n.callAudio,
                        icon: Icon(
                          video ? LucideIcons.video : LucideIcons.phone,
                          size: 22,
                        ),
                      ),
                    IconButton(
                      onPressed: loadingPrivacy ? null : settings,
                      tooltip: context.l10n.chatPrivacy,
                      icon: const Icon(LucideIcons.slidersHorizontal, size: 21),
                    ),
                  ],
                  if (!widget.mobile && c.groupId.isNotEmpty)
                    IconButton(
                      tooltip: context.l10n.roomDetails,
                      onPressed: () => details(),
                      icon: const Icon(LucideIcons.ellipsis),
                    ),
                  if (!widget.mobile && c.groupId.isNotEmpty && mayInvite)
                    IconButton(
                      onPressed: widget.onInvite,
                      tooltip: context.l10n.inviteMembers,
                      icon: const Icon(LucideIcons.userRoundPlus, size: 21),
                    ),
                ],
              ),
            ),
            if (c.groupId.isNotEmpty)
              GroupVoiceBar(
                key: ValueKey((m, m.myId, c.groupId)),
                model: m,
                groupId: c.groupId,
              ),
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: Text(
                        c.joinedAfterMsgId > Int64.ZERO
                            ? context.l10n.roomAfter
                            : context.l10n.greet,
                        style: TextStyle(
                          color: context.air.muted,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: ListView.builder(
                            key: _viewport,
                            controller: feed,
                            reverse: true,
                            findChildIndexCallback: (key) => rowIndex[key],
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                              vertical: 16,
                            ),
                            itemCount:
                                messages.length +
                                (messages.any(
                                      (row) => row.entry.msgId > Int64.ZERO,
                                    )
                                    ? 1
                                    : 0),
                            itemBuilder: (_, index) {
                              if (index == messages.length) {
                                return Center(
                                  child: TextButton(
                                    onPressed: loadingHistory || !hasMoreHistory
                                        ? null
                                        : () => _page(true),
                                    child: Text(
                                      loadingHistory
                                          ? context.l10n.loadingHistory
                                          : !hasMoreHistory
                                          ? context.l10n.historyStart
                                          : context.l10n.earlierMessages,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                );
                              }
                              final i = messages.length - index - 1;
                              final row = messages[i];
                              final widgetRow = bubble(
                                row,
                                box.maxWidth - horizontalPadding * 2,
                                first:
                                    i == 0 || !continues(messages[i - 1], row),
                                last:
                                    i == messages.length - 1 ||
                                    !continues(row, messages[i + 1]),
                              );
                              if (m.paged &&
                                  c.groupId.isEmpty &&
                                  row.entry.msgId > Int64.ZERO) {
                                return Builder(
                                  key: widgetRow.key,
                                  builder: (ctx) {
                                    _rendered[row.entry.msgId] = ctx;
                                    return widgetRow;
                                  },
                                );
                              }
                              if ((c.groupId.isEmpty &&
                                      row.entry.kind !=
                                          msg.Kind.KIND_ENCRYPTED) ||
                                  row.failure != null ||
                                  row.entry.msgId == Int64.ZERO) {
                                return widgetRow;
                              }
                              final id = row.entry.msgId;
                              final head = c.joinedAfterMsgId;
                              final boundary =
                                  head > Int64.ZERO &&
                                  id > head &&
                                  (i == 0 ||
                                      messages[i - 1].entry.msgId <= head);
                              final lastOld =
                                  head > Int64.ZERO &&
                                  id == head &&
                                  i == messages.length - 1;
                              return KeyedSubtree(
                                key: widgetRow.key,
                                child: Column(
                                  children: [
                                    if (boundary)
                                      Text(
                                        i == 0
                                            ? context.l10n.roomAfter
                                            : context.l10n.roomBefore,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.air.secondary,
                                        ),
                                      ),
                                    Builder(
                                      builder: (ctx) {
                                        _rendered[id] = ctx;
                                        return ColoredBox(
                                          color: _highlight == id
                                              ? context.air.mint
                                              : Colors.transparent,
                                          child: widgetRow,
                                        );
                                      },
                                    ),
                                    if (lastOld)
                                      Text(
                                        context.l10n.roomBefore,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.air.secondary,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        Positioned(
                          right: horizontalPadding,
                          bottom: 12,
                          child: ListenableBuilder(
                            listenable: feed,
                            builder: (_, button) =>
                                feed.hasClients &&
                                    (feed.offset > 140 || m.hasNewer)
                                ? button!
                                : const SizedBox.shrink(),
                            child: Material(
                              color: context.air.surface,
                              elevation: 2,
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: context.l10n.jumpLatest,
                                icon: const Icon(
                                  LucideIcons.arrowDown,
                                  size: 20,
                                ),
                                onPressed: _latest,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            if (direct &&
                privateSend &&
                selectedDevices.isEmpty &&
                privacyReady)
              TextButton(
                onPressed: settings,
                style: TextButton.styleFrom(
                  foregroundColor: context.air.secondary,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(
                  context.l10n.privateScopeHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            if (direct && privacyFailed)
              TextButton.icon(
                onPressed: () => setState(() {
                  unawaited(loadPrivacy());
                }),
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n.retry),
              ),
            if (firstMention != null)
              TextButton.icon(
                key: const ValueKey('jump-mention'),
                onPressed: () => _jumpToMention(firstMention),
                icon: const Icon(Icons.alternate_email),
                label: Text(
                  context.l10n.roomJump(mentions?.length ?? m.mentionCount(c)),
                ),
              ),
            if (_target != null) _picker(box.maxHeight),
            if (draft._mention != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 4),
                  child: InputChip(
                    label: Text('@${draft._mention!.bot.username}'),
                    onDeleted: () => setState(() => draft._mention = null),
                  ),
                ),
              ),
            if (c.groupId.isNotEmpty &&
                m.room(c.groupId)?.hasSelf() == true &&
                !m.room(c.groupId)!.canSend)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  m.room(c.groupId)!.self.muted
                      ? context.l10n.roomSelfMuted
                      : context.l10n.roomEveryoneMuted,
                ),
              )
            else
              ListenableBuilder(
                listenable: draft,
                builder: (_, _) =>
                    composer(horizontalPadding, box.maxWidth, box.maxHeight),
              ),
          ],
        );
      },
    );
  }

  Widget conversationMenu() => PopupMenuButton<String>(
    tooltip: context.l10n.chatActions,
    icon: const Icon(LucideIcons.ellipsis),
    onSelected: (action) {
      switch (action) {
        case 'audioCall':
        case 'videoCall':
          unawaited(_dial(action == 'videoCall'));
        case 'bots':
          unawaited(robots());
        case 'profile':
          person(c.peerId);
        case 'details':
          unawaited(details());
        case 'invite':
          widget.onInvite();
        case 'settings':
          unawaited(settings());
        case 'ordinary':
          unawaited(regular());
      }
    },
    itemBuilder: (_) => [
      if (c.groupId.isNotEmpty || isBot)
        PopupMenuItem(value: 'bots', child: Text(context.l10n.botMenu)),
      if (c.groupId.isNotEmpty)
        PopupMenuItem(value: 'details', child: Text(context.l10n.roomDetails)),
      if (c.groupId.isNotEmpty && mayInvite)
        PopupMenuItem(value: 'invite', child: Text(context.l10n.inviteMembers))
      else if (direct) ...[
        PopupMenuItem(value: 'audioCall', child: Text(context.l10n.callAudio)),
        PopupMenuItem(value: 'videoCall', child: Text(context.l10n.callVideo)),
        PopupMenuItem(value: 'profile', child: Text(context.l10n.viewProfile)),
        PopupMenuItem(
          value: 'settings',
          enabled: !loadingPrivacy,
          child: Text(context.l10n.chatPrivacy),
        ),
        if (privateSend)
          PopupMenuItem(
            value: 'ordinary',
            child: Text(context.l10n.switchRegular),
          ),
      ],
    ],
  );

  Widget composer(double horizontalPadding, double width, double height) {
    final mobile = widget.mobile;
    final tight = height <= 750;
    // The Scaffold may have already removed the keyboard insets. Keep the
    // editor mounted in the same row while the IME animates in and out.
    final keyboard =
        mobile && (View.of(context).viewInsets.bottom > 0 || height < 450);
    final inline = mobile || (tight && !expanded);
    final tools = [
      EmojiPicker(mobile: mobile, onSelected: insertEmoji),
      if (!keyboard) ...[
        IconButton(
          key: const ValueKey('attach-media'),
          tooltip: context.l10n.mediaTypes,
          onPressed: privacyReady ? () => chooseAttachment('media') : null,
          icon: const Icon(LucideIcons.image),
        ),
        IconButton(
          key: const ValueKey('attach-file'),
          tooltip: context.l10n.file,
          onPressed: privacyReady ? () => chooseAttachment('file') : null,
          icon: const Icon(LucideIcons.folderClosed),
        ),
      ],
      mediaMenu(),
    ];
    final editor = Focus(
      onKeyEvent: mobile
          ? null
          : (_, event) {
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.enter &&
                  !HardwareKeyboard.instance.isShiftPressed &&
                  draft.value.composing.isCollapsed) {
                unawaited(send());
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
      child: messageInput(keyboard: keyboard, height: height),
    );
    final inputRow = Row(
      key: const ValueKey('editor-row'),
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (keyboard) ...tools,
        Expanded(key: const ValueKey('draft'), child: editor),
        if (inline) sendButton(),
      ],
    );
    final padding = mobile ? 10.0 : horizontalPadding;
    final colors = context.air;
    final target = mobile
        ? 46.0
        : tight
        ? 34.0
        : 38.0;
    return ListenableBuilder(
      listenable: focus,
      builder: (_, child) => Container(
        height: mobile
            ? null
            : expanded
            ? min(280, height * .38)
            : tight
            ? 88
            : 130,
        margin: EdgeInsets.fromLTRB(
          padding,
          0,
          padding,
          mobile
              ? 9
              : tight
              ? 11
              : 16,
        ),
        padding: EdgeInsets.fromLTRB(
          keyboard ? 1 : 8,
          mobile ? 3 : 4,
          mobile ? 8 : 12,
          mobile
              ? 7
              : tight
              ? 6
              : 9,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(
            color: focus.hasFocus
                ? colors.brand.withValues(alpha: .55)
                : Color(colors.dark ? 0xff3c4a4a : 0xffdce5e3),
          ),
          borderRadius: BorderRadius.circular(17),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0b0f3029),
              blurRadius: 2,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
      child: IconButtonTheme(
        data: IconButtonThemeData(
          style: IconButton.styleFrom(
            minimumSize: Size.square(target),
            padding: EdgeInsets.zero,
            foregroundColor: colors.secondary,
            iconSize: 20,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!keyboard)
              SizedBox(
                height: target,
                child: Row(
                  children: [
                    ...tools,
                    Expanded(
                      child: direct && !mobile
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: privacyToggle(),
                            )
                          : const SizedBox.shrink(),
                    ),
                    IconButton(
                      key: const ValueKey('expand-composer'),
                      tooltip: expanded
                          ? context.l10n.collapseComposer
                          : context.l10n.expandComposer,
                      icon: Icon(
                        expanded
                            ? LucideIcons.minimize2
                            : LucideIcons.maximize2,
                        size: 18,
                      ),
                      onPressed: () => setState(() => expanded = !expanded),
                    ),
                  ],
                ),
              ),
            if (mobile) inputRow else Expanded(child: inputRow),
            if (!inline)
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Text(
                        width < 380 ? '' : context.l10n.keyboardHint,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: colors.muted),
                      ),
                    ),
                  ),
                  sendButton(),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget privacyToggle() => Tooltip(
    message: privateSend
        ? context.l10n.regularHint
        : context.l10n.selectDevices,
    child: TextButton.icon(
      key: const ValueKey('privacy-mode-toggle'),
      style: TextButton.styleFrom(
        foregroundColor: privateSend ? context.air.brand : context.air.muted,
        backgroundColor: privateSend ? context.air.selected : context.air.chat,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        minimumSize: const Size(0, 30),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: !privacyReady
          ? null
          : () {
              if (privateSend) {
                unawaited(regular());
              } else {
                unawaited(settings());
              }
            },
      icon: Icon(privateSend ? Icons.lock : Icons.lock_open, size: 16),
      label: Text(
        !privacyReady
            ? context.l10n.chatPrivacy
            : privateSend
            ? context.l10n.privateMode
            : context.l10n.regularMode,
        style: const TextStyle(fontSize: 12),
      ),
    ),
  );

  Widget messageInput({required bool keyboard, required double height}) =>
      TextField(
        key: const ValueKey('message-input'),
        controller: draft,
        onChanged: (_) => _findMembers(),
        onTap: () {
          if (_target != null) setState(_closeMembers);
        },
        focusNode: focus,
        minLines: widget.mobile
            ? (expanded && height >= 300 ? (keyboard ? 3 : 5) : 1)
            : null,
        maxLines: widget.mobile
            ? (expanded && height >= 300
                  ? (keyboard ? 5 : 8)
                  : height < 240
                  ? 2
                  : 4)
            : null,
        expands: !widget.mobile,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        style: const TextStyle(fontSize: 15, height: 1.5),
        textAlignVertical: widget.mobile
            ? TextAlignVertical.center
            : TextAlignVertical.top,
        decoration: InputDecoration(
          hintText: context.l10n.messageHint,
          isDense: true,
          filled: false,
          constraints: widget.mobile
              ? const BoxConstraints(minHeight: 44)
              : null,
          contentPadding: EdgeInsets.symmetric(
            horizontal: keyboard ? 4 : 9,
            vertical: widget.mobile ? 10 : 6,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      );

  Widget sendButton() {
    final mobile = widget.mobile;
    final keyboard = mobile && View.of(context).viewInsets.bottom > 0;
    final label = context.l10n.send;
    return FilledButton(
      key: const ValueKey('send-message'),
      onPressed: loadingPrivacy || draft.text.trim().isEmpty ? null : send,
      style: FilledButton.styleFrom(
        minimumSize: mobile ? Size(keyboard ? 44 : 58, 44) : const Size(86, 35),
        padding: EdgeInsets.symmetric(horizontal: mobile ? 9 : 15),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        disabledBackgroundColor: context.air.mint,
        disabledForegroundColor: context.air.brand,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 12 : 9),
        ),
      ),
      child: keyboard
          ? Tooltip(
              message: label,
              child: Icon(LucideIcons.sendHorizontal, size: 20),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label),
                if (!mobile) ...[
                  const SizedBox(width: 9),
                  const Icon(LucideIcons.sendHorizontal, size: 15),
                ],
              ],
            ),
    );
  }

  void insertEmoji(String emoji) {
    if (!mounted) return;
    final selection = draft.selection;
    final start = selection.isValid ? selection.start : draft.text.length;
    final end = selection.isValid ? selection.end : start;
    draft.value = TextEditingValue(
      text: draft.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    focus.requestFocus();
  }

  void chooseAttachment(String value) {
    if (!privacyReady) return;
    final devices = privateSend ? {...selectedDevices} : null;
    if (value == 'card') {
      if (devices == null) shareContact(context, m, c);
    } else if (value == 'link') {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: !widget.mobile,
        builder: (_) =>
            LinkComposer(model: m, conversation: c, devices: devices),
      );
    } else {
      composeAttachment(
        context,
        m,
        c,
        devices,
        asFile: value == 'file',
        useRootNavigator: !widget.mobile,
      );
    }
  }

  Widget mediaMenu() => PopupMenuButton<String>(
    key: const ValueKey('media-menu'),
    enabled: privacyReady,
    tooltip: context.l10n.attach,
    icon: Icon(LucideIcons.circlePlus, size: 20, color: context.air.secondary),
    padding: EdgeInsets.zero,
    onSelected: chooseAttachment,
    itemBuilder: (_) => [
      if (!privateSend && c.groupId.isEmpty && !isBot)
        PopupMenuItem(value: 'card', child: Text(context.l10n.contactCard)),
      PopupMenuItem(value: 'media', child: Text(context.l10n.mediaTypes)),
      PopupMenuItem(value: 'file', child: Text(context.l10n.file)),
      PopupMenuItem(value: 'link', child: Text(context.l10n.webLink)),
    ],
  );

  Future<void> messageActions(
    msg.Entry entry,
    Offset offset, {
    ImageActions? image,
  }) async {
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final position = overlay.globalToLocal(offset);
    final conversation = c;
    final model = m;
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromSize(
        Rect.fromPoints(position, position),
        overlay.size,
      ),
      items: [
        if (image != null) ...[
          PopupMenuItem(
            value: 'original',
            enabled: image.original != null,
            child: Text(context.l10n.originalImage),
          ),
          PopupMenuItem(
            value: 'save',
            enabled: image.save != null,
            child: Text(image.saveLabel),
          ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem(value: 'copy', child: Text(context.l10n.copy)),
        if (entry.senderId == model.myId && entry.msgId > Int64.ZERO)
          PopupMenuItem(value: 'revoke', child: Text(context.l10n.recall)),
      ],
    );
    if (!mounted) return;
    if (choice == 'original') image?.original?.call();
    if (choice == 'save') image?.save?.call();
    if (choice == 'copy') {
      await Clipboard.setData(
        ClipboardData(
          text: model.displayText(conversation, entry, context.l10n),
        ),
      );
    }
    if (choice == 'revoke') {
      await model.run(() => model.revoke(conversation, entry));
    }
  }

  Widget retryButton(FailedSend failure) {
    final busy = m.isSending(failure.send);
    return TextButton.icon(
      key: ValueKey('retry-${failure.send.clientMsgId}'),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(0, 40),
        tapTargetSize: widget.mobile
            ? MaterialTapTargetSize.padded
            : MaterialTapTargetSize.shrinkWrap,
        textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: busy ? null : () => m.run(() => m.retry(failure)),
      icon: busy
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh_rounded, size: 18),
      label: Text(busy ? context.l10n.retrying : context.l10n.retry),
    );
  }

  bool read(msg.Entry entry) =>
      c.groupId.isEmpty &&
      entry.msgId > Int64.ZERO &&
      (entry.msgId <= c.peerRead.readThrough ||
          c.peerRead.extra.any(
            (range) => entry.msgId >= range.first && entry.msgId <= range.last,
          ));

  // This only changes presentation. Each server row keeps its key, actions
  // and attachment state even if an adjacent message is recalled or retried.
  bool continues(ChatRow earlier, ChatRow later) {
    final a = earlier.entry, b = later.entry;
    return earlier.outgoing == null &&
        later.outgoing == null &&
        earlier.failure == null &&
        later.failure == null &&
        a.revokedAtMs == Int64.ZERO &&
        b.revokedAtMs == Int64.ZERO &&
        a.senderId == b.senderId &&
        a.sentAtMs > Int64.ZERO &&
        a.sentAtMs.toInt() ~/ 60000 == b.sentAtMs.toInt() ~/ 60000 &&
        (a.kind == msg.Kind.KIND_ENCRYPTED) ==
            (b.kind == msg.Kind.KIND_ENCRYPTED) &&
        (a.senderId != m.myId || read(a) == read(b));
  }

  Widget statusIcon(IconData icon, String label, double size, Color color) =>
      Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Icon(icon, semanticLabel: label, size: size, color: color),
      );

  Widget privateMark() => statusIcon(
    LucideIcons.lockKeyhole,
    context.l10n.privateLabel,
    13,
    context.air.quiet,
  );

  Widget deliveryMark(msg.Entry entry) => read(entry)
      ? statusIcon(
          LucideIcons.checkCheck,
          context.l10n.readReceipt,
          16,
          context.air.brand,
        )
      : statusIcon(LucideIcons.check, context.l10n.sent, 15, context.air.brand);

  Widget bubble(
    ChatRow row,
    double rowWidth, {
    required bool first,
    required bool last,
  }) {
    final e = row.entry;
    final failure = row.failure;
    final job = row.outgoing;
    final mine = e.senderId == m.myId;
    if (e.revokedAtMs > Int64.ZERO) {
      return Padding(
        key: rowKey(e),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Text(
            mine ? context.l10n.youRecalled : context.l10n.theyRecalled,
            style: TextStyle(color: context.air.muted, fontSize: 12),
          ),
        ),
      );
    }
    final member = _speakers[e.senderId];
    final name = mine
        ? m.myName
        : member != null
        ? groupLabel(member)
        : m.profiles['${e.senderId}']?.name ??
              (c.groupId.isEmpty
                  ? m.title(c, context.l10n)
                  : context.l10n.userId(e.senderId));
    final isPrivate = job?.private == true || e.kind == msg.Kind.KIND_ENCRYPTED;
    final clock = timeLabel(context, e.sentAtMs);
    final meta = TextStyle(color: context.air.quiet, fontSize: 11.5);
    const avatarSize = 44.0;
    final gap = widget.mobile ? 9.0 : 12.0;
    final oppositeMargin = widget.mobile ? 16.0 : 24.0;
    final maxWidth = min(
      rowWidth >= 480 ? min(690.0, rowWidth * .72) : rowWidth,
      max(0.0, rowWidth - avatarSize - gap - oppositeMargin),
    );
    final avatar = first
        ? Semantics(
            label: context.l10n.viewProfile,
            button: true,
            child: InkWell(
              onTap: () => person(e.senderId),
              child: Avatar(
                name,
                userId: mine ? m.myId : e.senderId,
                size: avatarSize,
                url: mine
                    ? m.state.session.profile.avatarUrl
                    : member?.avatarUrl.isNotEmpty == true
                    ? member!.avatarUrl
                    : m.profiles['${e.senderId}']?.avatarUrl,
              ),
            ),
          )
        : const SizedBox(width: avatarSize);
    const round = Radius.circular(15), tip = Radius.circular(4);
    final content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: job?.file != null
          ? OutgoingAttachment(model: m, job: job!, mobile: widget.mobile)
          : RichMessage(
              key: ValueKey(('body', rowKey(e))),
              model: m,
              conversation: c,
              entry: e,
              openProfile: person,
              selectable: !widget.mobile,
              frame: (child, {image}) => GestureDetector(
                onSecondaryTapUp: (d) =>
                    messageActions(e, d.globalPosition, image: image),
                onLongPressStart: widget.mobile
                    ? (d) => messageActions(e, d.globalPosition, image: image)
                    : null,
                child: image != null
                    ? child
                    : Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.mobile ? 12 : 15,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: mine
                              ? context.air.outgoing
                              : context.air.bubble,
                          borderRadius: BorderRadius.only(
                            topLeft: mine ? round : tip,
                            topRight: mine ? tip : round,
                            bottomLeft: round,
                            bottomRight: round,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x160f3029),
                              offset: Offset(0, 1),
                              blurRadius: 1.6,
                            ),
                          ],
                        ),
                        child: child,
                      ),
              ),
            ),
    );
    final body = Flexible(
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (!mine && first)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.air.secondary,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isPrivate) ...[privateMark(), const SizedBox(width: 5)],
                  Text(clock, style: meta),
                ],
              ),
            ),
          if (failure != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (failure.send.content.hasRichText() && c.groupId.isNotEmpty)
                  IconButton(
                    tooltip: context.l10n.roomReedit,
                    onPressed: () => setState(() {
                      if (draft.text.isEmpty) {
                        draft.restoreNodes(failure.send.content.richText.nodes);
                        draft._retry = null;
                        focus.requestFocus();
                      }
                    }),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                retryButton(failure),
                const SizedBox(width: 3),
                Flexible(child: content),
              ],
            )
          else if (!widget.mobile && job == null)
            _MessageHover(
              wide: rowWidth >= 480,
              mine: mine,
              onMenu: (position) => messageActions(e, position),
              child: content,
            )
          else
            content,
          if (failure != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                context.l10n.failedSendReason(failure),
                key: ValueKey('failure-${e.clientMsgId}'),
                textAlign: TextAlign.end,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          if (job != null && job.stage == SendStage.failed)
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  context.l10n.errorText(job.error!),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                TextButton(
                  onPressed: () => m.outbox.retry(job),
                  child: Text(context.l10n.retry),
                ),
                TextButton(
                  onPressed: () => m.outbox.discard(job),
                  child: Text(context.l10n.remove),
                ),
              ],
            ),
          if (mine && last)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 5,
                children: [
                  if (isPrivate) privateMark(),
                  Text(clock, style: meta),
                  if (job != null) ...[
                    if (job.stage == SendStage.sending)
                      statusIcon(
                        LucideIcons.clock,
                        context.l10n.sending,
                        15,
                        context.air.quiet,
                      ),
                    if (job.stage == SendStage.waiting) ...[
                      Text(context.l10n.waitingConfirmation, style: meta),
                      TextButton(
                        onPressed: m.sync,
                        child: Text(context.l10n.retry),
                      ),
                    ],
                    if (job.stage == SendStage.queued)
                      Text(context.l10n.uploadQueued, style: meta),
                    if (job.stage == SendStage.preparing)
                      Text(context.l10n.preparingAttachment, style: meta),
                    if (job.stage == SendStage.verifying)
                      Text(context.l10n.uploadVerifying, style: meta),
                  ],
                  if (failure == null && e.msgId > Int64.ZERO) deliveryMark(e),
                ],
              ),
            ),
        ],
      ),
    );
    return Padding(
      key: rowKey(e),
      padding: EdgeInsets.only(bottom: last ? 13 : 8),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mine)
            SizedBox(width: oppositeMargin)
          else ...[
            avatar,
            SizedBox(width: gap),
          ],
          body,
          if (mine) ...[
            SizedBox(width: gap),
            avatar,
          ] else
            SizedBox(width: oppositeMargin),
        ],
      ),
    );
  }
}

// The header requests only the first few members.
class _GroupPortraits extends StatefulWidget {
  const _GroupPortraits({
    required super.key,
    required this.model,
    required this.groupId,
    required this.count,
    required this.onInvite,
  });
  final ChatModel model;
  final String groupId;
  final int count;
  final VoidCallback onInvite;

  @override
  State<_GroupPortraits> createState() => _GroupPortraitsState();
}

class _GroupPortraitsState extends State<_GroupPortraits> {
  late final members = widget.model.groupMemberPreview(widget.groupId);
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Int64>>(
    future: members,
    builder: (context, snapshot) {
      final ids = snapshot.data;
      // The count, invitation and bot actions remain available offline.
      if (ids == null || ids.isEmpty) return const SizedBox.shrink();
      final profiles = widget.model.profiles;
      final remaining = widget.count - ids.length;
      final portraits = [
        for (final id in ids)
          Avatar(
            profiles['$id']?.name ?? context.l10n.userId(id),
            size: 34,
            userId: id,
            url: profiles['$id']?.avatarUrl,
          ),
        if (remaining > 0)
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.air.soft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              remaining > 99 ? '99+' : '+$remaining',
              style: TextStyle(fontSize: 12, color: context.air.secondary),
            ),
          ),
      ];
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: context.l10n.inviteMembers,
            child: InkWell(
              onTap: widget.onInvite,
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: (portraits.length - 1) * 29.0 + 38,
                height: 38,
                child: Stack(
                  children: [
                    for (final (index, avatar) in portraits.indexed)
                      Positioned(
                        left: index * 29.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.air.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: avatar,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 22, child: VerticalDivider(width: 32)),
        ],
      );
    },
  );
}

class _MessageHover extends StatefulWidget {
  const _MessageHover({
    required this.wide,
    required this.mine,
    required this.onMenu,
    required this.child,
  });
  final bool wide, mine;
  final ValueChanged<Offset> onMenu;
  final Widget child;

  @override
  State<_MessageHover> createState() => _MessageHoverState();
}

class _MessageHoverState extends State<_MessageHover> {
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final action = SizedBox.square(
      dimension: widget.wide ? 36 : 0,
      child: !widget.wide || !hovered
          ? null
          : Builder(
              builder: (anchor) => IconButton(
                tooltip: context.l10n.moreMessageActions,
                icon: const Icon(LucideIcons.ellipsis, size: 18),
                onPressed: () {
                  final button = anchor.findRenderObject() as RenderBox;
                  widget.onMenu(
                    button.localToGlobal(button.size.center(Offset.zero)),
                  );
                },
              ),
            ),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.mine) action,
          Flexible(child: widget.child),
          if (!widget.mine) action,
        ],
      ),
    );
  }
}
