import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart' show newMessageId;
import '../core/social.dart';
import '../generated/client/bindings.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/message/api.pb.dart' as msg;
import '../generated/user/api.pb.dart' as user;
import '../l10n/strings.dart';
import 'account_page.dart';
import 'profile_card.dart';
import 'progress_ring.dart';
import 'social_sheet.dart';
import 'theme.dart';
import 'timeline.dart';

Future<ConversationState?> contactProfile(
  BuildContext context,
  ChatModel model,
  Int64 peer, {
  bool allowChat = false,
  ValueChanged<bool>? dial,
  ValueChanged<BuildContext>? privacy,
}) {
  final api = SocialSession(model);
  return openAccountPage<ConversationState>(
    context,
    (_) => _Profile(api, peer, allowChat, dial, privacy),
  );
}

class _Profile extends StatefulWidget {
  final SocialSession api;
  final Int64 peer;
  final bool allowChat;
  final ValueChanged<bool>? dial;
  final ValueChanged<BuildContext>? privacy;
  const _Profile(this.api, this.peer, this.allowChat, this.dial, this.privacy);
  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  RuntimeContactPreview? preview;
  Timer? timer;
  String? error;
  bool busy = false;
  SocialSession get api => widget.api;
  ChatModel get model => api.model;
  Object? stamp;
  Object get revision {
    final relation = model.contacts
        .where((v) => v.peerId == widget.peer)
        .firstOrNull;
    return (model.inForeground, relation?.state, relation?.applicationVersion);
  }

  @override
  void initState() {
    super.initState();
    stamp = revision;
    model.addListener(changed);
    load();
  }

  void changed() {
    if (!api.current || busy || !mounted || revision == stamp) return;
    stamp = revision;
    if (model.inForeground) load();
  }

  @override
  void dispose() {
    model.removeListener(changed);
    timer?.cancel();
    super.dispose();
  }

  Future<void> load({bool? respond, bool apply = false}) async {
    if (busy) return;
    timer?.cancel();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (apply) {
        final result = await api.apply(widget.peer);
        preview!.contact = result;
        await model.run(() => model.refresh(directory: true));
      } else if (respond != null) {
        api.check();
        await model.respond(preview!.contact, respond);
      }
      preview = await api.profile(widget.peer);
      final row = preview!.contact;
      if (row.state == contact.State.STATE_PENDING &&
          row.expiresAtMs > Int64.ZERO) {
        final delay =
            row.expiresAtMs.toInt() - DateTime.now().millisecondsSinceEpoch;
        if (mounted && delay > 0) {
          timer = Timer(Duration(milliseconds: delay + 120), load);
        }
      }
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          stamp = revision;
        });
      }
    }
  }

  Future<void> editRemark() async {
    final value = await openAccountPage<String>(
      context,
      (_) => _Remark(preview!.contact.remark),
    );
    if (!mounted || value == null || !api.current) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await model.setRemark(widget.peer, value);
      api.check();
      preview!.contact.remark = value;
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> toggleBlock(bool blocked) async {
    final l = context.l10n;
    if (!blocked &&
        !await confirmSocial(
          context,
          l.blockQuestion(preview!.profile.name),
          l.blockHint,
          l.block,
        )) {
      return;
    }
    if (!mounted || !api.current) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await model.setBlocked(widget.peer, !blocked);
      if (mounted && api.current) Navigator.pop(context);
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final peer = widget.peer;
    final row = preview?.contact;
    final cached = model.contacts.where((c) => c.peerId == peer).firstOrNull;
    final p =
        preview?.profile ??
        model.profiles['$peer'] ??
        user.Profile(
          id: peer,
          name: model.title(ConversationState(peerId: peer), l),
        );
    final self = peer == api.owner;
    final known = preview != null && error == null && !busy;
    final accepted = row?.state == contact.State.STATE_ACCEPTED;
    final pending = row != null && model.activeApplication(row);
    final incoming = pending && row.requestedBy == peer;
    final blocked =
        model.preferences[conversationKey(peer, '')]?.blocked == true;
    final relation = !known
        ? null
        : p.isBot
        ? l.bots
        : self
        ? l.me
        : blocked
        ? l.blockedByMe
        : accepted
        ? l.alreadyFriends
        : pending
        ? incoming
              ? l.incomingFriend
              : l.waitingForFriend
        : l.notFriends;
    final friend = known && !self && !p.isBot && accepted;
    Widget shortcut(
      IconData icon,
      String label,
      VoidCallback action,
    ) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: context.air.surface,
          borderRadius: BorderRadius.circular(15),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: action,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
              child: Column(
                children: [
                  Icon(icon, color: context.air.brand),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: context.air.brand),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return AccountPage(
      title: Text(l.profile),
      edge: true,
      trailing: PopupMenuButton<String>(
        tooltip: l.profileExtra,
        icon: const Icon(Icons.more_horiz),
        onSelected: (value) {
          if (value == 'refresh') load();
          if (value == 'block') toggleBlock(blocked);
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'refresh',
            enabled: !busy,
            child: Text(l.refreshProfile),
          ),
          if (friend)
            PopupMenuItem(
              value: 'block',
              child: Text(blocked ? l.unblock : l.block),
            ),
        ],
      ),
      content: ListView(
        children: [
          ProfileCard(
            p,
            remark: row?.remark ?? cached?.remark,
            relation: relation,
          ),
          if (busy)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Center(child: ProgressRing(label: l.loadingProfile)),
            ),
          if (error != null)
            ListTile(
              title: Text(error!),
              trailing: TextButton(onPressed: load, child: Text(l.viewAgain)),
            ),
          if (friend && !blocked) ...[
            if (widget.dial != null || widget.privacy != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
                child: Row(
                  children: [
                    if (widget.dial != null) ...[
                      shortcut(
                        LucideIcons.phone,
                        l.callAudio,
                        () => widget.dial!(false),
                      ),
                      shortcut(
                        LucideIcons.video,
                        l.callVideo,
                        () => widget.dial!(true),
                      ),
                    ],
                    if (widget.privacy != null)
                      shortcut(
                        LucideIcons.shieldCheck,
                        l.chatPrivacy,
                        () => widget.privacy!(context),
                      ),
                  ],
                ),
              ),
            if (widget.allowChat)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, ConversationState(peerId: peer)),
                  child: Text(l.messageContact),
                ),
              ),
            AccountGroup([
              AccountItem(
                LucideIcons.compass,
                l.moments,
                () => openFriendTimeline(context, model, peer),
              ),
            ]),
            AccountGroup([
              AccountItem(
                LucideIcons.pencil,
                l.editRemark,
                editRemark,
                tint: Colors.orange,
              ),
            ]),
          ] else if (friend && blocked)
            AccountGroup([
              AccountItem(LucideIcons.ban, l.unblock, () => toggleBlock(true)),
            ])
          else if (known && !p.isBot && !self && !accepted)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (pending && row.expiresAtMs > Int64.ZERO)
                    Text(
                      '${l.expires} ${dateTimeLabel(context, DateTime.fromMillisecondsSinceEpoch(row.expiresAtMs.toInt()))}',
                    ),
                  if (incoming)
                    Wrap(
                      spacing: 12,
                      children: [
                        TextButton(
                          onPressed: () => load(respond: false),
                          child: Text(l.decline),
                        ),
                        FilledButton(
                          onPressed: () => load(respond: true),
                          child: Text(l.accept),
                        ),
                      ],
                    )
                  else if (!pending)
                    FilledButton(
                      onPressed: () => load(apply: true),
                      child: Text(l.sendFriendRequest),
                    ),
                ],
              ),
            ),
          if (p.gender.isNotEmpty)
            AccountGroup([
              ListTile(
                title: Text(l.gender),
                trailing: Text(
                  {
                        'male': l.male,
                        'female': l.female,
                        'other': l.other,
                      }[p.gender] ??
                      p.gender,
                ),
              ),
            ]),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _Remark extends StatefulWidget {
  final String initial;
  const _Remark(this.initial);
  @override
  State<_Remark> createState() => _RemarkState();
}

class _RemarkState extends State<_Remark> {
  late final value = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AccountPage(
    title: Text(context.l10n.editRemark),
    scrollable: true,
    trailing: TextButton(
      onPressed: () => Navigator.pop(context, value.text.trim()),
      child: Text(context.l10n.profileSave),
    ),
    content: TextField(
      autofocus: true,
      controller: value,
      maxLength: 80,
      decoration: InputDecoration(
        labelText: context.l10n.note,
        helperText: context.l10n.remarkHint,
        helperMaxLines: 3,
      ),
    ),
  );
}

Future<void> shareContact(
  BuildContext context,
  ChatModel model,
  ConversationState chat,
) {
  final api = SocialSession(model);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: false,
    builder: (_) => _ShareCard(api, chat),
  );
}

class _ShareCard extends StatefulWidget {
  final SocialSession api;
  final ConversationState chat;
  const _ShareCard(this.api, this.chat);
  @override
  State<_ShareCard> createState() => _ShareCardState();
}

class _ShareCardState extends State<_ShareCard> {
  String query = '';
  String? error;
  bool busy = false;
  final ids = <Int64, String>{};
  Future<void> send(Int64 id, String name) async {
    final api = widget.api;
    if (!await confirmSocial(
          context,
          context.l10n.shareContact,
          context.l10n.shareContactQuestion(
            name,
            api.model.title(widget.chat, context.l10n),
          ),
          context.l10n.sendCard,
        ) ||
        !mounted) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      api.check();
      api.model.outbox.enqueue(
        widget.chat,
        msg.Entry(
          clientMsgId: ids.putIfAbsent(id, newMessageId),
          kind: msg.Kind.KIND_CONTACT_CARD,
          content: msg.MessageContent(
            contactCard: msg.ContactCardContent(contactId: id, userName: name),
          ),
        ),
        (job) => api.sendCard(job.target, id, job.id),
      );
      if (mounted) Navigator.pop(context);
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
  Widget build(BuildContext context) {
    final model = widget.api.model;
    final rows = model.contacts
        .where(
          (p) =>
              p.state == contact.State.STATE_ACCEPTED &&
              p.peerId != widget.chat.peerId &&
              p.peerId != model.myId &&
              model.profiles['${p.peerId}']?.isBot != true &&
              model
                  .title(ConversationState(peerId: p.peerId), context.l10n)
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
    return SocialSheet(
      title: context.l10n.recommendFriend,
      busy: busy,
      error: error,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: context.l10n.searchContacts,
              ),
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? SocialHint(
                    Icons.contacts_outlined,
                    context.l10n.noFriendsToShare,
                  )
                : ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final peer = rows[i].peerId;
                      final p = model.profiles['$peer'];
                      final title = model.title(
                        ConversationState(peerId: peer),
                        context.l10n,
                      );
                      return ListTile(
                        leading: Avatar(title, userId: peer, url: p?.avatarUrl),
                        title: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: p == null || p.signature.isEmpty
                            ? null
                            : Text(
                                p.signature,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        onTap: () => send(peer, title),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
