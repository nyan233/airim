part of 'chat_model.dart';

typedef _Rank = ({String key, int activity, bool pinned});

/// Keep only headers here. An outgoing transfer, a widget holding the
/// directory or a previous selection must never pin a delivered page.
class _ChatDirectory {
  final Map<String, ConversationState> headers;
  final Map<String, Int64> localTimes;
  final Map<String, Greeting> greetings;
  final List<_Rank> order = [];
  final Map<String, _Rank> _ranks = {};
  final List<contact.Contact> contacts;
  final List<group.Group> groups;
  final _MessageWindows? pages;
  int unread = 0, unreadChats = 0;
  _ChatDirectory(ChatModel m, this.headers, this.localTimes)
    : contacts = m.contacts,
      groups = m.groups,
      pages = m._windows,
      greetings = {
        for (final g in m.state.greetings) conversationKey(g.peerId, ''): g,
      } {
    for (final item in headers.entries) {
      final rank = _rank(m, item.key, item.value);
      _ranks[item.key] = rank;
      order.add(rank);
      if (pages == null) continue;
      final count = m.unread(item.value);
      unread += count;
      if (count != 0) unreadChats++;
    }
    order.sort(_compare);
  }

  _Rank _rank(ChatModel m, String key, ConversationState c) {
    final greeting = greetings[key];
    final last =
        greeting?.acceptedAtMs.toInt() ??
        pages?.summaries[key]?.time ??
        c.messages.lastOrNull?.sentAtMs.toInt() ??
        0;
    return (
      key: key,
      activity: max(last, localTimes[key]?.toInt() ?? 0),
      pinned: greeting?.pinned ?? m.preferences[key]?.pinned ?? false,
    );
  }

  static int _compare(_Rank a, _Rank b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    final time = b.activity.compareTo(a.activity);
    return time != 0 ? time : a.key.compareTo(b.key);
  }

  int _lowerBound(_Rank rank) {
    int lo = 0, hi = order.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (_compare(order[mid], rank) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void rerank(ChatModel m, String key) {
    final old = _ranks[key];
    if (old == null) return;
    final next = _rank(m, key, headers[key]!);
    if (old == next) return;
    order.removeAt(_lowerBound(old));
    order.insert(_lowerBound(next), next);
    _ranks[key] = next;
  }

  void replace(
    ChatModel m,
    String key,
    ConversationState c,
    int previousUnread,
  ) {
    if (!headers.containsKey(key)) return;
    headers[key] = c;
    final count = m.unread(c);
    unread += count - previousUnread;
    if (count == 0 && previousUnread > 0) unreadChats--;
    if (count > 0 && previousUnread == 0) unreadChats++;
    rerank(m, key);
  }

  ConversationState? find(String? key) {
    final c = headers[key];
    final w = pages?.window;
    if (c != null &&
        w != null &&
        w.peerId == c.peerId &&
        w.groupId == c.groupId &&
        w.joinedRevision == c.joinedRevision) {
      return w;
    }
    return c;
  }
}

class _DirectoryView extends ListBase<ConversationState> {
  _DirectoryView(this.directory);
  final _ChatDirectory directory;
  @override
  int get length => directory.order.length;
  @override
  ConversationState operator [](int index) =>
      directory.find(directory.order[index].key)!;
  @override
  void operator []=(int index, ConversationState value) =>
      throw UnsupportedError('read-only');
  @override
  set length(int len) => throw UnsupportedError('read-only');
}
