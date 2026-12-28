import 'package:fixnum/fixnum.dart';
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

class ShellConversationList extends StatelessWidget {
  final ChatModel m;
  final String query;
  final ValueChanged<ConversationState> onOpen;
  final bool mobile;

  const ShellConversationList({
    super.key,
    required this.m,
    required this.query,
    required this.onOpen,
    this.mobile = false,
  });
  @override
  Widget build(BuildContext context) {
    final rows = m.conversations
        .where((c) => m.title(c, context.l10n).toLowerCase().contains(query))
        .toList();
    if (rows.isEmpty) {
      return listPlaceholder(
        context,
        query.isNotEmpty ? context.l10n.noMatchingChats : context.l10n.noChats,
      );
    }
    return ListView.builder(
      key: const PageStorageKey('conversations'),
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      itemCount: rows.length,
      itemBuilder: (_, index) {
        final c = rows[index];
        final greeting = m.greeting(c);
        final latest = m.chatRows(c).lastOrNull;
        final last = latest?.entry;
        final failed = latest?.failure != null;
        final String preview;
        if (!failed && greeting != null) {
          preview = context.l10n.greeting;
        } else if (last == null) {
          preview = context.l10n.noMessages;
        } else {
          final summary =
              last.kind == msg.Kind.KIND_ENCRYPTED &&
                  last.revokedAtMs == Int64.ZERO
              ? context.l10n.privatePreview
              : m.displayText(c, last, context.l10n).replaceAll('\n', ' ');
          preview = failed ? context.l10n.failedPreview(summary) : summary;
        }
        final unread = m.unread(c);
        final selected =
            !mobile && m.selected == conversationKey(c.peerId, c.groupId);
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Semantics(
            selected: selected,
            child: Material(
              color: selected ? context.air.selected : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => onOpen(c),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Badge(
                        isLabelVisible: unread > 0,
                        label: Text(unread > 99 ? '99+' : '$unread'),
                        child: Avatar(
                          m.title(c, context.l10n),
                          group: c.groupId.isNotEmpty,
                          size: 52,
                          url:
                              greeting?.avatarUrl ??
                              m.profiles['${c.peerId}']?.avatarUrl,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.title(c, context.l10n),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: selected || unread > 0
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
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
                                      color: context.air.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: failed
                                    ? Theme.of(context).colorScheme.error
                                    : context.air.muted,
                                fontSize: 13,
                              ),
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
      },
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
