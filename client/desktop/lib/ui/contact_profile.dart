import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart' show newMessageId;
import '../core/social.dart';
import '../generated/client/bindings.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../l10n/strings.dart';
import 'social_sheet.dart';
import 'theme.dart';

Future<ConversationState?> contactProfile(
  BuildContext context,
  ChatModel model,
  Int64 peer, {
  bool allowChat = false,
}) {
  final api = SocialSession(model);
  return showDialog<ConversationState>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: false,
    builder: (_) => _Profile(api, peer, allowChat),
  );
}

class _Profile extends StatefulWidget {
  final SocialSession api;
  final Int64 peer;
  final bool allowChat;
  const _Profile(this.api, this.peer, this.allowChat);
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

  @override
  Widget build(BuildContext context) {
    final p = preview?.profile;
    final row = preview?.contact;
    final accepted = row?.state == contact.State.STATE_ACCEPTED;
    final pending = row != null && model.activeApplication(row);
    final incoming = pending && row.requestedBy == widget.peer;
    final self = widget.peer == api.owner;
    return SocialSheet(
      title: context.l10n.profile,
      height: 408,
      busy: busy,
      error: error,
      actions: [
        TextButton(
          onPressed: () => load(),
          child: Text(
            error == null
                ? context.l10n.refreshProfile
                : context.l10n.viewAgain,
          ),
        ),
        if (p != null && !self && !p.isBot)
          if (accepted) ...[
            if (widget.allowChat)
              FilledButton(
                onPressed: () => Navigator.pop(
                  context,
                  ConversationState(peerId: widget.peer),
                ),
                child: Text(context.l10n.messageContact),
              ),
          ] else if (incoming) ...[
            TextButton(
              onPressed: () => load(respond: false),
              child: Text(context.l10n.decline),
            ),
            FilledButton(
              onPressed: () => load(respond: true),
              child: Text(context.l10n.accept),
            ),
          ] else if (!pending)
            FilledButton(
              onPressed: () => load(apply: true),
              child: Text(context.l10n.sendFriendRequest),
            ),
      ],
      child: p == null
          ? const SizedBox()
          : ListView(
              padding: const EdgeInsets.fromLTRB(26, 24, 26, 10),
              children: [
                Row(
                  children: [
                    Avatar(p.name, url: p.avatarUrl, size: 80),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.isBot
                                ? context.l10n.bots
                                : self
                                ? context.l10n.me
                                : accepted
                                ? context.l10n.alreadyFriends
                                : pending
                                ? (incoming
                                      ? context.l10n.incomingFriend
                                      : context.l10n.waitingForFriend)
                                : context.l10n.notFriends,
                            style: TextStyle(color: context.air.brand),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Divider(),
                const SizedBox(height: 12),
                if (p.signature.isNotEmpty)
                  field(context.l10n.signature, p.signature),
                if (p.mood.isNotEmpty) field(context.l10n.status, p.mood),
                if (p.gender.isNotEmpty)
                  field(
                    context.l10n.gender,
                    {
                          'male': context.l10n.male,
                          'female': context.l10n.female,
                          'other': context.l10n.other,
                        }[p.gender] ??
                        p.gender,
                  ),
                if (row != null && row.remark.isNotEmpty)
                  field(context.l10n.note, row.remark),
                if (pending && row.expiresAtMs > Int64.ZERO)
                  field(
                    context.l10n.expires,
                    dateTimeLabel(
                      context,
                      DateTime.fromMillisecondsSinceEpoch(
                        row.expiresAtMs.toInt(),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget field(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(label, style: TextStyle(color: context.air.muted)),
        ),
        Expanded(child: Text(value)),
      ],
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
      await api.sendCard(widget.chat, id, ids.putIfAbsent(id, newMessageId));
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
                        leading: Avatar(title, url: p?.avatarUrl),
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
