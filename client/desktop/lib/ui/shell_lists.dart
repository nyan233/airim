import 'package:fixnum/fixnum.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'contact_profile.dart';
import 'theme.dart';
import 'timeline.dart';

Widget listTitle(
  String label, {
  required bool showBrand,
  required double fontSize,
}) {
  final title = Text(
    label,
    style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
  );
  if (!showBrand) return title;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Brand(size: 28),
      const SizedBox(width: 8),
      Flexible(child: title),
    ],
  );
}

Widget listPlaceholder(BuildContext context, String label) => Padding(
  padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
  child: Align(
    alignment: Alignment.topCenter,
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(color: context.air.muted, height: 1.7, fontSize: 12),
    ),
  ),
);

enum _ChatFilter { all, unread, groups }

class ShellConversationList extends StatefulWidget {
  final ChatModel m;
  final String query;
  final ValueChanged<ConversationState> onOpen;
  final bool mobile;
  final bool Function(String key)? hasDraft;

  const ShellConversationList({
    super.key,
    required this.m,
    required this.query,
    required this.onOpen,
    this.hasDraft,
    this.mobile = false,
  });

  @override
  State<ShellConversationList> createState() => _ShellConversationListState();
}

class _ShellConversationListState extends State<ShellConversationList> {
  _ChatFilter filter = _ChatFilter.all;
  bool pinnedOnly = false;
  ChatModel get m => widget.m;
  bool get mobile => widget.mobile;

  @override
  Widget build(BuildContext context) {
    final query = widget.query;
    final chats = m.conversations;
    final unread = {
      for (final c in chats)
        if (m.unread(c) > 0) conversationKey(c.peerId, c.groupId),
    };
    final rows = chats.where((c) {
      if (query.isNotEmpty) {
        return m.title(c, context.l10n).toLowerCase().contains(query);
      }
      if (pinnedOnly && !m.pinned(c)) return false;
      return switch (filter) {
        _ChatFilter.all => true,
        _ChatFilter.unread => unread.contains(
          conversationKey(c.peerId, c.groupId),
        ),
        _ChatFilter.groups => c.groupId.isNotEmpty,
      };
    }).toList();
    final compact = !mobile && MediaQuery.sizeOf(context).width <= 980;
    final inset = mobile
        ? 8.0
        : compact
        ? 6.0
        : 10.0;
    return Column(
      children: [
        if (query.isEmpty) filters(context, unread.length, compact),
        Expanded(
          child: rows.isEmpty
              ? listPlaceholder(
                  context,
                  query.isNotEmpty
                      ? context.l10n.noMatchingChats
                      : chats.isEmpty
                      ? context.l10n.noChats
                      : context.l10n.noFilteredChats,
                )
              : ListView.builder(
                  key: const PageStorageKey('conversations'),
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, 12),
                  itemCount: rows.length,
                  itemBuilder: (_, index) =>
                      tile(context, rows[index], compact),
                ),
        ),
      ],
    );
  }

  Widget filters(BuildContext context, int unread, bool compact) {
    final colors = context.air;
    final l = context.l10n;
    final labels = [l.all, l.filterUnread, l.filterGroups];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact
            ? 14
            : mobile
            ? 12
            : 20,
        mobile ? 3 : 9,
        compact ? 8 : 12,
        mobile ? 3 : 7,
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in _ChatFilter.values)
                    Semantics(
                      selected: item == filter,
                      child: TextButton(
                        key: ValueKey('filter-${item.name}'),
                        style: TextButton.styleFrom(
                          foregroundColor: item == filter
                              ? colors.brand
                              : colors.secondary,
                          backgroundColor: item == filter
                              ? colors.selected
                              : null,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 9 : 11,
                          ),
                          minimumSize: Size(0, mobile ? 36 : 29),
                          tapTargetSize: mobile
                              ? MaterialTapTargetSize.padded
                              : MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: item == filter
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        onPressed: () => setState(() => filter = item),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(labels[item.index]),
                            if (item == _ChatFilter.unread && unread > 0) ...[
                              const SizedBox(width: 5),
                              Text(
                                '$unread',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: l.onlyPinned,
            isSelected: pinnedOnly,
            style: IconButton.styleFrom(
              foregroundColor: pinnedOnly ? colors.brand : colors.secondary,
              backgroundColor: pinnedOnly ? colors.selected : null,
              minimumSize: Size.square(mobile ? 44 : 34),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => setState(() => pinnedOnly = !pinnedOnly),
            icon: Icon(
              pinnedOnly ? LucideIcons.pin : LucideIcons.listFilter,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget tile(BuildContext context, ConversationState c, bool compact) {
    final colors = context.air;
    final greeting = m.greeting(c);
    final latest = m.chatRows(c).lastOrNull;
    final last = latest?.entry;
    final failed = latest?.failure != null;
    final key = conversationKey(c.peerId, c.groupId);
    final selected = !mobile && m.selected == key;
    final hasDraft = !selected && !failed && widget.hasDraft?.call(key) == true;
    final String preview;
    if (!failed && greeting != null) {
      preview = context.l10n.greeting;
    } else if (last == null) {
      preview = context.l10n.noMessages;
    } else {
      final summary =
          last.kind == msg.Kind.KIND_ENCRYPTED && last.revokedAtMs == Int64.ZERO
          ? context.l10n.privatePreview
          : m.displayText(c, last, context.l10n).replaceAll('\n', ' ');
      final sender = last.senderId == m.myId
          ? context.l10n.me
          : m.profiles['${last.senderId}']?.name;
      preview = failed
          ? context.l10n.failedPreview(summary)
          : c.groupId.isNotEmpty &&
                sender != null &&
                sender.isNotEmpty &&
                last.revokedAtMs == Int64.ZERO
          ? '$sender: $summary'
          : summary;
    }
    final unread = m.unread(c);
    final radius = BorderRadius.circular(12);
    return Padding(
      key: ValueKey('chat-$key'),
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        selected: selected,
        child: Material(
          color: selected ? colors.selected : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () => widget.onOpen(c),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 9 : 12,
                vertical: mobile ? 12 : 11,
              ),
              child: Row(
                children: [
                  Avatar(
                    m.title(c, context.l10n),
                    group: c.groupId.isNotEmpty,
                    size: compact ? 48 : 54,
                    url:
                        greeting?.avatarUrl ??
                        m.profiles['${c.peerId}']?.avatarUrl,
                  ),
                  SizedBox(width: compact ? 9 : 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      m.title(c, context.l10n),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                  if (m.pinned(c)) ...[
                                    const SizedBox(width: 6),
                                    Transform.rotate(
                                      angle: .64,
                                      child: Icon(
                                        LucideIcons.pin,
                                        size: 14,
                                        color: colors.brand,
                                        semanticLabel: context.l10n.pinnedChat,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (last != null || greeting != null) ...[
                              const SizedBox(width: 6),
                              Text(
                                timeLabel(
                                  context,
                                  failed
                                      ? last!.sentAtMs
                                      : greeting?.acceptedAtMs ??
                                            last!.sentAtMs,
                                ),
                                style: TextStyle(
                                  color: colors.quiet,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (hasDraft)
                              Text(
                                '${context.l10n.draftLabel} ',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 13,
                                ),
                              ),
                            Expanded(
                              child: Text(
                                preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: failed
                                      ? Theme.of(context).colorScheme.error
                                      : colors.muted,
                                  fontSize: 13,
                                  height: 1.45,
                                ),
                              ),
                            ),
                            if (unread > 0) ...[
                              const SizedBox(width: 6),
                              Badge(
                                label: Text(unread > 99 ? '99+' : '$unread'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShellContactList extends StatelessWidget {
  final ChatModel m;
  final String query;
  final ValueChanged<ConversationState> onOpen;
  final bool mobile;

  const ShellContactList({
    super.key,
    required this.m,
    required this.query,
    required this.onOpen,
    this.mobile = false,
  });
  @override
  Widget build(BuildContext context) {
    final requests = [
      for (final c in m.contacts)
        if (m.activeApplication(c) &&
            (m
                    .title(ConversationState(peerId: c.peerId), context.l10n)
                    .toLowerCase()
                    .contains(query) ||
                '${c.peerId}'.contains(query)))
          c,
    ];
    final peers = {
      for (final c in m.contacts)
        if (c.state == contact.State.STATE_ACCEPTED) c.peerId,
    };
    final rows = [
      for (final c in m.conversations)
        if ((c.groupId.isNotEmpty || peers.contains(c.peerId)) &&
            m.title(c, context.l10n).toLowerCase().contains(query))
          c,
    ];
    if (requests.isEmpty && rows.isEmpty) {
      return listPlaceholder(
        context,
        query.isNotEmpty
            ? context.l10n.noMatchingContacts
            : context.l10n.addContactHint,
      );
    }
    return ListView(
      key: const PageStorageKey('contacts'),
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      children: [
        if (requests.isNotEmpty)
          sectionLabel(context, context.l10n.friendRequests),
        for (final c in requests)
          Card(
            elevation: 0,
            margin: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            color: context.air.rail,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => viewProfile(context, c.peerId),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.title(
                              ConversationState(peerId: c.peerId),
                              context.l10n,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: context.air.muted,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                  if (c.requestedBy == m.myId)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        context.l10n.waitingForFriend,
                        style: TextStyle(
                          color: context.air.muted,
                          fontSize: 12,
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => m.run(() => m.respond(c, true)),
                          child: Text(context.l10n.accept),
                        ),
                        TextButton(
                          onPressed: () => m.run(() => m.respond(c, false)),
                          child: Text(context.l10n.ignore),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        if (rows.any((c) => c.groupId.isEmpty))
          sectionLabel(context, context.l10n.people),
        for (final c in rows.where((c) => c.groupId.isEmpty))
          contactRow(context, c),
        if (rows.any((c) => c.groupId.isNotEmpty))
          sectionLabel(context, context.l10n.groupChat),
        for (final c in rows.where((c) => c.groupId.isNotEmpty))
          contactRow(context, c),
      ],
    );
  }

  Widget sectionLabel(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 10, 10, 5),
    child: Text(
      label,
      style: TextStyle(
        color: context.air.muted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Future<void> viewProfile(BuildContext context, Int64 id) async {
    final chat = await contactProfile(context, m, id, allowChat: true);
    if (context.mounted && chat != null) onOpen(chat);
  }

  Widget contactRow(BuildContext context, ConversationState c) => Material(
    color: Colors.transparent,
    child: ListTile(
      dense: !mobile,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      leading: InkWell(
        onTap: c.groupId.isNotEmpty || m.profiles['${c.peerId}']?.isBot == true
            ? null
            : () => viewProfile(context, c.peerId),
        child: Avatar(
          m.title(c, context.l10n),
          group: c.groupId.isNotEmpty,
          size: mobile ? 48 : 44,
          url: m.profiles['${c.peerId}']?.avatarUrl,
        ),
      ),
      title: Text(
        m.title(c, context.l10n),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14),
      ),
      trailing: m.profiles['${c.peerId}']?.isBot == true
          ? Icon(Icons.smart_toy_outlined, color: context.air.muted, size: 20)
          : c.groupId.isNotEmpty
          ? null
          : IconButton(
              tooltip: context.l10n.friendMoments,
              icon: Icon(
                Icons.camera_outlined,
                size: 21,
                color: context.air.muted,
              ),
              onPressed: () => openFriendTimeline(context, m, c.peerId),
            ),
      onTap: () => onOpen(c),
    ),
  );
}
