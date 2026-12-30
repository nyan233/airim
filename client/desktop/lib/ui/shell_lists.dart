import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/failed_messages.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';
import 'contact_profile.dart';
import 'theme.dart';
import 'group_details.dart';
import 'timeline.dart';

class ShellSearch extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onChanged;
  final bool contacts;
  final bool mobile;
  const ShellSearch({
    super.key,
    required this.controller,
    required this.focus,
    required this.onChanged,
    required this.contacts,
    this.mobile = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.air;
    void clear() {
      controller.clear();
      onChanged();
      focus.requestFocus();
    }

    final side = mobile ? 44.0 : 38.0;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide.none,
    );
    return Padding(
      padding: EdgeInsets.only(
        left: mobile ? 17 : 0,
        right: mobile ? 17 : 0,
        bottom: contacts ? 12 : 0,
      ),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (!controller.value.composing.isCollapsed) return;
            if (controller.text.isNotEmpty) {
              clear();
            } else {
              focus.unfocus();
            }
          },
        },
        child: TextField(
          key: const ValueKey('shell-search'),
          controller: controller,
          focusNode: focus,
          onChanged: (_) => onChanged(),
          style: TextStyle(fontSize: mobile ? 16 : 13),
          decoration: InputDecoration(
            isDense: true,
            constraints: BoxConstraints(minHeight: side),
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            enabledBorder: border,
            hintText: contacts
                ? context.l10n.searchContacts
                : context.l10n.searchChats,
            hintStyle: TextStyle(
              color: colors.quiet,
              fontSize: mobile ? 14 : 13,
            ),
            prefixIcon: Icon(LucideIcons.search, size: 17, color: colors.quiet),
            prefixIconConstraints: BoxConstraints.tightFor(
              width: side,
              height: side,
            ),
            suffixIconConstraints: BoxConstraints(
              minWidth: side,
              maxHeight: side,
            ),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
                    key: const ValueKey('shell-clear-search'),
                    onPressed: clear,
                    tooltip: context.l10n.clearSearch,
                    padding: EdgeInsets.zero,
                    icon: const Icon(LucideIcons.x, size: 16),
                  )
                : mobile
                ? null
                : Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Center(
                      widthFactor: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: colors.quiet.withValues(alpha: .26),
                          ),
                        ),
                        child: Text(
                          defaultTargetPlatform == TargetPlatform.macOS
                              ? '⌘ K'
                              : 'Ctrl K',
                          style: TextStyle(fontSize: 11, color: colors.quiet),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class ProfileButton extends StatelessWidget {
  final ChatModel model;
  final VoidCallback onPressed;
  final double size;
  const ProfileButton({
    super.key,
    required this.model,
    required this.onPressed,
    this.size = 48,
  });
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.myProfileTitle,
    padding: const EdgeInsets.all(2),
    onPressed: onPressed,
    icon: Stack(
      children: [
        Avatar(
          model.myName,
          userId: model.myId,
          size: size,
          url: model.state.session.profile.avatarUrl,
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Tooltip(
            message: model.online
                ? context.l10n.connectedLive
                : context.l10n.waitingLive,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: model.online ? const Color(0xff22c887) : Colors.orange,
                border: Border.all(color: context.air.surface, width: 2),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class NewChatIcon extends StatelessWidget {
  const NewChatIcon({super.key});
  @override
  Widget build(BuildContext context) => Container(
    height: 32,
    width: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.air.soft,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(LucideIcons.plus, size: 21, color: context.air.ink),
  );
}

Widget listTitle(
  String label, {
  required bool showBrand,
  required double fontSize,
}) {
  final title = Text(
    showBrand ? 'AirIM' : label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: showBrand ? -.8 : 0,
    ),
  );
  if (!showBrand) return title;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Brand(size: fontSize >= 24 ? 33 : 28),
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
    final unread = <String, int>{};
    for (final c in chats) {
      final count = m.unread(c);
      if (count > 0) unread[conversationKey(c.peerId, c.groupId)] = count;
    }
    final rows = chats.where((c) {
      if (query.isNotEmpty) {
        return m.title(c, context.l10n).toLowerCase().contains(query);
      }
      if (pinnedOnly && !m.pinned(c)) return false;
      return switch (filter) {
        _ChatFilter.all => true,
        _ChatFilter.unread => unread.containsKey(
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
                  itemBuilder: (_, index) {
                    final c = rows[index];
                    return tile(
                      context,
                      c,
                      compact,
                      unread[conversationKey(c.peerId, c.groupId)] ?? 0,
                    );
                  },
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
                          textStyle: Theme.of(context).textTheme.labelLarge!
                              .copyWith(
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

  Widget tile(
    BuildContext context,
    ConversationState c,
    bool compact,
    int unread,
  ) {
    final colors = context.air;
    final greeting = m.greeting(c);
    final latest = m.listPreview(c);
    final key = conversationKey(c.peerId, c.groupId);
    var activeSend = false;
    var earlierFailure = m.failedSends.any((f) => f.belongsTo(c));
    for (final job in m.outbox.items) {
      if (job.key != key) continue;
      if (job.stage == SendStage.failed) {
        earlierFailure = true;
      } else {
        activeSend = true;
      }
    }
    final last = latest?.entry;
    final failed =
        latest?.failure != null || latest?.outgoing?.stage == SendStage.failed;
    final selected = !mobile && m.selected == key;
    final hasDraft = !selected && !failed && widget.hasDraft?.call(key) == true;
    final String preview;
    if (!failed && greeting != null && latest?.outgoing == null) {
      preview = context.l10n.greeting;
    } else if (last == null) {
      preview = context.l10n.noMessages;
    } else {
      final summary =
          (last.kind == msg.Kind.KIND_ENCRYPTED ||
                  latest?.outgoing?.private == true) &&
              last.revokedAtMs == Int64.ZERO
          ? context.l10n.privatePreview
          : m.displayText(c, last, context.l10n).replaceAll('\n', ' ');
      final sender = last.senderId == m.myId
          ? context.l10n.me
          : m.profiles['${last.senderId}']?.name;
      preview = failed
          ? context.l10n.failedPreview(summary)
          : latest?.outgoing != null
          ? '${context.l10n.sending} $summary'
          : c.groupId.isNotEmpty &&
                sender != null &&
                sender.isNotEmpty &&
                last.revokedAtMs == Int64.ZERO
          ? '$sender: $summary'
          : summary;
    }
    final radius = BorderRadius.circular(mobile ? 12 : 8);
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
            child: Container(
              constraints: mobile ? null : const BoxConstraints(minHeight: 63),
              padding: EdgeInsets.symmetric(
                horizontal: mobile
                    ? 12
                    : compact
                    ? 8
                    : 10,
                vertical: mobile ? 12 : 8,
              ),
              child: Row(
                children: [
                  if (c.groupId.isNotEmpty)
                    RoomAvatar(m, c.groupId, size: mobile ? 54 : 36)
                  else
                    Avatar(
                      m.title(c, context.l10n),
                      userId: c.peerId,
                      size: mobile ? 54 : 36,
                      url:
                          m.profiles['${c.peerId}']?.avatarUrl ??
                          greeting?.avatarUrl,
                    ),
                  SizedBox(width: mobile ? 12 : 10),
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
                                      style: TextStyle(
                                        fontWeight: mobile || unread > 0
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        fontSize: mobile ? 15 : 14,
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
                                  fontSize: mobile ? 12 : 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: mobile ? 6 : 2),
                        Row(
                          children: [
                            if (m.paged
                                ? m.mentionCount(c) > 0
                                : m.mentionsFor(c).isNotEmpty)
                              Text(
                                '[${context.l10n.roomMentionMe}] ',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            if (!failed &&
                                (earlierFailure ||
                                    (activeSend && latest?.outgoing == null)))
                              Padding(
                                padding: const EdgeInsets.only(right: 5),
                                child: Icon(
                                  earlierFailure
                                      ? Icons.error_outline
                                      : LucideIcons.clock,
                                  size: 14,
                                  color: earlierFailure
                                      ? Theme.of(context).colorScheme.error
                                      : colors.brand,
                                  semanticLabel: earlierFailure
                                      ? context.l10n.sendFailed
                                      : context.l10n.sending,
                                ),
                              ),
                            if (hasDraft)
                              Text(
                                '${context.l10n.draftLabel} ',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: mobile ? 13 : 12,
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
                                  fontSize: mobile ? 13 : 12,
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
                          LucideIcons.chevronRight,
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
        child: c.groupId.isNotEmpty
            ? RoomAvatar(m, c.groupId, size: mobile ? 48 : 44)
            : Avatar(
                m.title(c, context.l10n),
                userId: c.peerId,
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
          ? Icon(LucideIcons.bot, color: context.air.muted, size: 20)
          : c.groupId.isNotEmpty
          ? null
          : IconButton(
              tooltip: context.l10n.friendMoments,
              icon: Icon(
                LucideIcons.compass,
                size: 21,
                color: context.air.muted,
              ),
              onPressed: () => openFriendTimeline(context, m, c.peerId),
            ),
      onTap: () => onOpen(c),
    ),
  );
}
