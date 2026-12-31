part of 'chat_model.dart';

String _keyOf(ConversationState c) => conversationKey(c.peerId, c.groupId);
StoreChat _targetOf(ConversationState c) => StoreChat(
  peerId: c.peerId,
  groupId: c.groupId,
  joinedRevision: c.joinedRevision,
);

typedef _Summary = ({
  int version,
  int joined,
  int unread,
  int mentions,
  int firstMention,
  int last,
  int time,
});
typedef _Query = ({String key, Int64 joined, int anchor, int direction});

/// Only this window can own delivered message bodies in the Flutter model.
/// RuntimeState carries protocol headers and stays independent of the view.
class _MessageWindows {
  final ChatModel model;
  final MessagePages host;
  final bool mobile;
  _MessageWindows(this.model, this.host, this.mobile);
  final summaries = <String, _Summary>{};
  final _headers = <String, ConversationState>{};
  final _previews = <String, msg.Entry?>{};
  final _requested = <String, ConversationState>{};
  final _positions = <String, int>{};
  int get pageSize => mobile ? 30 : 50;
  int get pageBytes => mobile ? 256 * 1024 : 512 * 1024;
  int get pages => mobile ? 3 : 5;
  int get owner => model.myId.toInt();
  int revision = -1, generation = 0, session = 0;
  ConversationState? window;
  bool newer = false;
  _Query? _query;
  Future<void>? _pending;
  bool _loadingPreviews = false;

  void reset() {
    model._cachedDirectory = null;
    session++;
    revision = -1;
    _headers.clear();
    summaries.clear();
    _previews.clear();
    _requested.clear();
    _positions.clear();
    release();
  }

  void release() {
    generation++;
    window = null;
    newer = false;
    _query = null;
    _pending = null;
    _trimPlaintext();
  }

  void _trimPlaintext() {
    final keep = <String>{};
    if (window case final active?) {
      for (final e in active.messages) {
        if (e.kind == msg.Kind.KIND_ENCRYPTED && e.revokedAtMs == Int64.ZERO) {
          keep.add(model.privacy.cacheKey(active, e));
        }
      }
    }
    bool drop(String key) => !key.contains('/local-') && !keep.contains(key);
    model.privacy.cleartext.removeWhere((key, _) => drop(key));
    model.privacy.failures.removeWhere((key, _) => drop(key));
  }

  void remember(ConversationState c, int? id) {
    final key = model.draftKey(_keyOf(c));
    if (id == null) {
      _positions.remove(key);
    } else {
      _positions[key] = id;
    }
  }

  int? position(ConversationState c) => _positions[model.draftKey(_keyOf(c))];

  ConversationState? header(String key) => _headers[key];

  Future<void> prepare(RuntimeState next) async {
    if (next.session.sessionToken.isEmpty) {
      reset();
      return;
    }
    final current = session;
    final (rev, resetAll, rows) = await host.summaries(
      next.ownerId.toInt(),
      revision,
    );
    if (current != session || model.disposed) return;
    if (resetAll || !host.incremental || rows.length > 32) {
      model._cachedDirectory = null;
    }
    if (resetAll) {
      _headers.clear();
      summaries.clear();
      _previews.clear();
    }
    for (final row in rows) {
      final key = conversationKey(Int64(row[0] as int), row[1] as String);
      final previous = summaries[key];
      if (previous == null || row[5] == null || previous.joined != row[8]) {
        model._cachedDirectory = null;
      }
      _previews.remove(key);
      if (row[5] == null) {
        _headers.remove(key);
        summaries.remove(key);
        continue;
      }
      if (host.incremental) {
        _headers[key] = ConversationState.fromBuffer(row[2] as Uint8List);
      }
      summaries[key] = (
        unread: row[3] as int,
        mentions: row[4] as int,
        version: row[5] as int,
        last: row[6] as int,
        time: row[7] as int,
        joined: row[8] as int,
        firstMention: row[9] as int? ?? 0,
      );
      if (host.incremental && previous != null) {
        model._cachedDirectory?.replace(
          model,
          key,
          _headers[key]!,
          previous.unread,
        );
      }
    }
    if (host.incremental) {
      next.conversations.addAll(_headers.values);
    } else {
      _headers
        ..clear()
        ..addEntries(next.conversations.map((c) => MapEntry(_keyOf(c), c)));
    }
    revision = rev;
  }

  Future<void> refresh(int oldRevision) async {
    final active = window;
    if (active == null) return;
    final key = _keyOf(active);
    final summary = summaries[key];
    final next = header(key);
    if (_query != null && _query!.key != key) return;
    if (next == null && summary == null && active.messages.isEmpty) return;
    if (next == null ||
        next.joinedRevision != active.joinedRevision ||
        (summary != null && summary.joined != active.joinedRevision.toInt())) {
      release();
      if (next != null &&
          model.selected == key &&
          next.joinedRevision.toInt() == summary?.joined) {
        await load(next);
      }
    } else if (oldRevision < 0 ||
        revision < oldRevision ||
        summary == null ||
        summary.version > oldRevision) {
      final last = active.messages.lastOrNull?.msgId.toInt() ?? 0;
      final fixed = (newer || position(active) != null) && last > 0;
      await load(
        next,
        anchor: fixed ? last : 0,
        direction: fixed ? -2 : -1,
        refresh: true,
      );
    }
  }

  msg.Entry? preview(ConversationState c) {
    final key = _keyOf(c);
    if (summaries[key]?.joined != c.joinedRevision.toInt()) return null;
    if (_previews.containsKey(key)) return _previews[key];
    if ((summaries[key]?.last ?? 0) == 0) return null;
    if (_requested.isEmpty && !_loadingPreviews) {
      scheduleMicrotask(_readPreviews);
    }
    _requested[key] = ConversationState(
      peerId: c.peerId,
      groupId: c.groupId,
      joinedRevision: c.joinedRevision,
    );
    return null;
  }

  Future<void> _readPreviews() async {
    if (_loadingPreviews || _requested.isEmpty || model.disposed) return;
    _loadingPreviews = true;
    try {
      final current = session;
      final batch = _requested.entries.take(50).toList();
      final versions = [for (final item in batch) summaries[item.key]];
      for (final item in batch) {
        _requested.remove(item.key);
      }
      final result = await host.previews(owner, [
        for (final e in batch)
          (
            e.value.peerId.toInt(),
            e.value.groupId,
            e.value.joinedRevision.toInt(),
          ),
      ]);
      if (model.disposed || current != session) return;
      for (var i = 0; i < result.length; i++) {
        final key = batch[i].key;
        if (summaries[key] != versions[i]) continue;
        _previews[key] = result[i] == null
            ? null
            : msg.Entry.fromBuffer(result[i]!);
      }
      while (_previews.length > 150) {
        _previews.remove(_previews.keys.first);
      }
      model._notify();
    } catch (e) {
      if (!model.disposed && model.loggedIn) model.reportError(e);
    } finally {
      _loadingPreviews = false;
      if (_requested.isNotEmpty) scheduleMicrotask(_readPreviews);
    }
  }

  Future<void> load(
    ConversationState c, {
    int anchor = 0,
    int direction = -1,
    bool refresh = false,
    bool remote = false,
  }) {
    final query = (
      key: _keyOf(c),
      joined: c.joinedRevision,
      anchor: anchor,
      direction: direction,
    );
    if (_query == query && _pending != null) return _pending!;
    final ticket = ++generation;
    _query = query;
    return _pending = _load(c, ticket, anchor, direction, refresh, remote)
        .whenComplete(() {
          if (ticket == generation) {
            _query = null;
            _pending = null;
          }
        });
  }

  Future<void> _load(
    ConversationState c,
    int ticket,
    int anchor,
    int direction,
    bool refresh,
    bool remote,
  ) async {
    final current = model.timelineSession;
    final key = _keyOf(c);
    final old = window;
    final same =
        old != null &&
        _keyOf(old) == key &&
        old.joinedRevision == c.joinedRevision;
    final extending = same && !refresh && anchor != 0 && direction != 0;
    bool valid() =>
        !model.disposed &&
        current == model.timelineSession &&
        ticket == generation &&
        model.loggedIn;
    Future<(int, bool, bool, ConversationState)> read() => host.window(
      owner,
      c,
      anchor: anchor,
      direction: direction,
      count: refresh && same ? max(pageSize, old.messages.length) : pageSize,
      budget: refresh ? pageBytes * pages : pageBytes,
    );
    var result = await read();
    if (!valid()) return;
    if ((result.$4.messages.isEmpty ||
            direction == 0 &&
                !result.$4.messages.any((e) => e.msgId.toInt() == anchor)) &&
        remote &&
        (direction == 0 || direction < 0 && result.$2)) {
      if (direction == 0 && anchor == 0x7fffffffffffffff) return;
      await model.call(
        'message/History',
        msg.HistoryRequest(
          sessionToken: model.state.session.sessionToken,
          peerId: c.peerId,
          groupId: c.groupId,
          beforeMsgId: Int64(direction == 0 ? anchor + 1 : anchor),
          limit: pageSize,
        ),
        msg.PageResponse.fromBuffer,
      );
      if (!valid()) return;
      result = await read();
    }
    if (!valid()) return;
    final latest = header(key);
    if (latest != null && latest.joinedRevision != c.joinedRevision) return;
    if ((summaries[key]?.version ?? 0) > result.$1) return;
    final page = result.$4;
    if (direction == 0 &&
        anchor != 0 &&
        !page.messages.any((m) => m.msgId.toInt() == anchor)) {
      return;
    }
    final next =
        latest?.deepCopy() ??
        ConversationState(
          peerId: c.peerId,
          groupId: c.groupId,
          joinedRevision: c.joinedRevision,
        );
    final older = direction < 0;
    final entries = <Int64, msg.Entry>{
      if (extending)
        for (final e in old.messages) e.msgId: e,
      for (final e in page.messages) e.msgId: e,
    }.values.toList()..sort((a, b) => a.msgId.compareTo(b.msgId));
    final keep = <msg.Entry>[];
    var size = 0;
    for (final e in extending && older ? entries : entries.reversed) {
      final bytes = extending ? e.writeToBuffer().length : 0;
      if (keep.length >= pages * pageSize ||
          keep.isNotEmpty && size + bytes > pages * pageBytes) {
        break;
      }
      size += bytes;
      keep.add(e);
    }
    next.messages.addAll(extending && older ? keep : keep.reversed);
    final ids = keep.map((e) => e.msgId).toSet();
    for (final b in [...page.blocks, if (extending) ...old.blocks]) {
      if (!ids.contains(b.msgId)) continue;
      final bytes = extending ? b.writeToBuffer().length : 0;
      if (size + bytes > pageBytes * pages && next.blocks.isNotEmpty) break;
      next.blocks.add(b);
      size += bytes;
    }
    final trimmed = entries.length > keep.length;
    newer = extending && older ? (newer || trimmed) : result.$3;
    model.historyMore[key] = extending && !older
        ? ((model.historyMore[key] ?? false) || trimmed)
        : result.$2;
    window = next;
    _trimPlaintext();
    await model.privacy.decrypt(model.state, next, next.messages);
    if (!valid()) {
      _trimPlaintext();
      return;
    }
    if (model.selected == key) model._notify();
  }

  Future<void> mark(
    ConversationState c, {
    required bool all,
    required bool Function()? visible,
  }) async {
    final key = _keyOf(c);
    final upper = summaries[key]?.last ?? 0;
    final ticket = session;
    bool valid() =>
        !model.disposed &&
        ticket == session &&
        model.inForeground &&
        model.calls.current == null &&
        (all ||
            model.selected == key &&
                !newer &&
                position(c) == null &&
                (visible?.call() ?? true)) &&
        header(key)?.joinedRevision == c.joinedRevision;
    var after = c.ownRead.readThrough.toInt();
    final ranges = <msg.ReadRange>[];
    var sent = false;
    Future<void> flush() async {
      if (!valid() || ranges.isEmpty) return;
      await model.core.invoke(
        'message/MarkRead',
        msg.MarkReadRequest(
          sessionToken: model.state.session.sessionToken,
          peerId: c.peerId,
          groupId: c.groupId,
          ranges: ranges,
        ),
      );
      ranges.clear();
      sent = true;
    }

    while (after < upper && valid()) {
      final rows = await host.candidates(owner, _targetOf(c), after, upper);
      if (!valid() || rows.isEmpty) break;
      for (final (id, kind) in rows) {
        after = id;
        final mid = Int64(id);
        if (c.ownRead.extra.any((r) => mid >= r.first && mid <= r.last)) {
          continue;
        }
        if (kind == msg.Kind.KIND_ENCRYPTED.value) {
          final encrypted = c.messages.where((m) => m.msgId == mid).firstOrNull;
          if (encrypted == null ||
              !model.privacy.cleartext.containsKey(
                model.privacy.cacheKey(c, encrypted),
              )) {
            continue;
          }
        }
        if (ranges.isNotEmpty && ranges.last.last + Int64.ONE == mid) {
          ranges.last.last = mid;
        } else {
          if (ranges.length >= 100) {
            await flush();
            if (!valid()) break;
          }
          ranges.add(msg.ReadRange(first: mid, last: mid));
        }
      }
    }
    await flush();
    if (sent && ticket == session && !model.disposed) {
      if (!host.incremental) await model.core.invoke('runtime/Sync', Empty());
      await model.refresh();
    }
  }
}

extension ChatPaging on ChatModel {
  Future<StoreReply?> streamPage(
    ConversationState c,
    Int64 id,
    Int64 first,
  ) async {
    final pages = _windows;
    if (pages == null) return null;
    return pages.host.read(
      pages.owner,
      StoreRequest(
        operation: StoreOperation.STORE_BLOCKS,
        chat: _targetOf(c),
        messageId: id,
        afterId: first,
      ),
    );
  }

  /// Only materialize unread candidates for the duration of the notification.
  Future<T?> withNotice<T>(
    ConversationState c,
    Int64? newId,
    T? Function(ConversationState) render,
  ) async {
    final pages = _windows;
    if (pages == null) return render(c);
    final ticket = pages.session;
    final chat = c.deepCopy();
    final key = _keyOf(c);
    bool valid() =>
        !disposed && pages.session == ticket && identical(c, pages.header(key));
    Future<msg.Entry?> notice(Int64 before) async {
      final reply = await pages.host.read(
        pages.owner,
        StoreRequest(
          operation: StoreOperation.STORE_NOTICE,
          chat: _targetOf(c),
          messageId: before,
        ),
      );
      return reply.entries.firstOrNull;
    }

    Future<void> hydrate(msg.Entry e) async {
      chat.messages.add(e);
      if (e.kind == msg.Kind.KIND_ENCRYPTED) {
        await privacy.decrypt(state, chat, [e]);
      }
      if (e.kind == msg.Kind.KIND_MULTI_BLOCK) {
        final reply = await streamPage(c, e.msgId, Int64.ZERO);
        if (reply != null) chat.blocks.addAll(reply.blocks);
      }
    }

    try {
      if (newId != null) {
        final e = await notice(newId);
        if (!valid() || e == null || e.msgId != newId) return null;
        await hydrate(e);
        if (!valid() || render(chat) == null) return null;
      }
      var before = Int64.MAX_VALUE;
      while (valid() && before > Int64.ZERO) {
        final latest = await notice(before);
        if (!valid()) return null;
        if (latest == null || latest.msgId == newId) break;
        await hydrate(latest);
        if (!valid()) return null;
        final result = render(chat);
        if (result != null) return result;
        before = latest.msgId - Int64.ONE;
        chat.messages.removeLast();
        chat.blocks.clear();
        pages._trimPlaintext();
      }
      return valid() ? render(chat) : null;
    } finally {
      pages._trimPlaintext();
    }
  }

  bool get paged => _windows != null;
  ConversationState? headerFor(String key) => _windows != null
      ? _windows.header(key)
      : state.conversations.where((c) => _keyOf(c) == key).firstOrNull;
  void hideMessages() {
    if (_windows == null) return;
    _windows.release();
    _notify();
  }

  bool get hasNewer => _windows?.newer ?? false;
  int? savedPosition(ConversationState c) => _windows?.position(c);
  void rememberPosition(ConversationState c, Int64? id) =>
      _windows?.remember(c, id?.toInt());
  void releaseConversation(String key) {
    if (_windows == null || selected != key) return;
    selected = null;
    _windows.release();
    _notify();
  }

  Future<void> newerMessages(ConversationState c) async {
    final after = c.messages.lastOrNull?.msgId.toInt();
    if (after != null) await _windows?.load(c, anchor: after, direction: 1);
  }

  Future<void> latestMessages(ConversationState c) async {
    rememberPosition(c, null);
    await _windows?.load(c);
  }

  Future<void> around(ConversationState c, Int64 id) async {
    await _windows?.load(c, anchor: id.toInt(), direction: 0, remote: true);
  }

  Int64? firstMention(ConversationState c) {
    final id = _windows?.summaries[_keyOf(c)]?.firstMention ?? 0;
    return id > 0 ? Int64(id) : null;
  }

  int mentionCount(ConversationState c) =>
      _windows?.summaries[_keyOf(c)]?.mentions ?? 0;
  ChatRow? listPreview(ConversationState c) {
    if (_windows == null) return chatRows(c).lastOrNull;
    final last = _windows.preview(c);
    return chatRows(
      ConversationState(
        peerId: c.peerId,
        groupId: c.groupId,
        messages: last == null ? [] : [last],
      ),
    ).lastOrNull;
  }
}
