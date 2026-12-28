import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../l10n/strings.dart';
import 'bot_hub.dart';
import 'call_settings_dialog.dart';
import 'contact_discovery.dart';
import 'conversation_pane.dart';
import 'conversation_settings.dart';
import 'group_invite_dialog.dart';
import 'appearance.dart';
import 'language.dart';
import 'mobile_shell.dart';
import 'proxy_dialog.dart';
import 'proxy_scope.dart';
import 'shell_dialogs.dart';
import 'shell_lists.dart';
import 'theme.dart';
import 'timeline.dart';
import 'user_settings.dart';

class ChatShell extends StatelessWidget {
  final ChatModel model;
  final Future<void> Function()? switchAccount;
  const ChatShell({super.key, required this.model, this.switchAccount});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      final platform = defaultTargetPlatform;
      final mobile =
          platform == TargetPlatform.android ||
          platform == TargetPlatform.iOS ||
          constraints.maxWidth < 700;
      final session = ValueKey((model, model.myId, model.timelineSession));
      return mobile
          ? MobileChatShell(
              key: session,
              model: model,
              switchAccount: switchAccount,
            )
          : _DesktopChatShell(
              key: session,
              model: model,
              switchAccount: switchAccount,
            );
    },
  );
}

class _DesktopChatShell extends StatefulWidget {
  final ChatModel model;
  final Future<void> Function()? switchAccount;
  const _DesktopChatShell({super.key, required this.model, this.switchAccount});
  @override
  State<_DesktopChatShell> createState() => _ChatShellState();
}

class _ChatShellState extends State<_DesktopChatShell>
    with WidgetsBindingObserver {
  int tab = 0;
  final search = TextEditingController();
  final searchFocus = FocusNode();
  // The shell is keyed by account and session. Switching tabs can dispose the
  // conversation pane while a draft or a retry is still pending.
  final drafts = <String, ConversationDraftController>{};
  String get query => search.text.trim().toLowerCase();
  bool reading = false;
  ChatModel get m => widget.model;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    m.addListener(markVisible);
  }

  void markVisible() {
    final c = m.active;
    if (!m.inForeground ||
        ModalRoute.of(context)?.isCurrent == false ||
        tab != 0 ||
        reading ||
        c == null ||
        m.unread(c) == 0) {
      return;
    }
    reading = true;
    unawaited(m.run(() => m.markRead(c)).whenComplete(() => reading = false));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    unawaited(m.run(() => m.setActive(foreground)));
    if (foreground) markVisible();
  }

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    for (final draft in drafts.values) {
      draft.dispose();
    }
    m.removeListener(markVisible);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void openChat(ConversationState chat) {
    setState(() {
      tab = 0;
      search.clear();
    });
    m.run(() => m.select(chat));
  }

  Future<void> add(String action) async {
    if (action == 'friend') {
      final chat = await findFriend(context, m);
      if (mounted && chat != null) openChat(chat);
    } else if (action == 'bots') {
      final choice = await botHub(context, m);
      if (mounted && choice != null) openChat(botConversation(choice.item));
    } else {
      final value = await showCreateGroupDialog(context);
      if (!mounted || value == null) return;
      if (await m.run(() => m.createGroup(value)) && mounted) {
        setState(() {
          tab = 0;
          search.clear();
        });
      }
    }
  }

  Future<void> logout() async {
    final confirmed = await confirmShellLogout(context);
    if (mounted && confirmed == true) await m.run(m.logout);
  }

  @override
  Widget build(BuildContext context) {
    final active = m.active;
    return Scaffold(
      body: Column(
        children: [
          if (m.error != null)
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.deepOrange,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.l10n.errorText(m.error!),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    IconButton(
                      onPressed: m.dismissError,
                      tooltip: context.l10n.dismiss,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  Container(
                    width: context.l10n.localeName == 'en' ? 78 : 66,
                    color: context.air.rail,
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        IconButton(
                          tooltip: context.l10n.editProfile,
                          padding: const EdgeInsets.all(4),
                          onPressed: () => showUserSettings(context, m),
                          icon: Avatar(
                            m.myName,
                            size: 48,
                            url: m.state.session.profile.avatarUrl,
                          ),
                        ),
                        const SizedBox(height: 22),
                        nav(
                          Icons.chat_bubble_outline_rounded,
                          context.l10n.chats,
                          0,
                        ),
                        const SizedBox(height: 10),
                        nav(Icons.contacts_outlined, context.l10n.contacts, 1),
                        const SizedBox(height: 10),
                        nav(Icons.camera_outlined, context.l10n.moments, 2),
                        const SizedBox(height: 10),
                        nav(Icons.smart_toy_outlined, context.l10n.bots, 3),
                        const Spacer(),
                        Tooltip(
                          message: m.online
                              ? context.l10n.connectedLive
                              : context.l10n.waitingLive,
                          child: Column(
                            children: [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: m.online
                                    ? context.air.brand
                                    : const Color(0xffaa681d),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                m.online
                                    ? context.l10n.online
                                    : context.l10n.offline,
                                style: TextStyle(
                                  color: context.air.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                        const AppearanceButton(),
                        PopupMenuButton<String>(
                          tooltip: context.l10n.settings,
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Color(0xff6c7770),
                          ),
                          onSelected: (value) {
                            if (value == 'proxy') {
                              showProxySettings(context);
                            } else if (value == 'videoSettings') {
                              showCallSettings(context, m.calls.settings);
                            } else if (value == 'chatDefaults') {
                              showChatDefaults(context, m);
                            } else if (value == 'language') {
                              chooseLanguage(context);
                            } else if (value == 'sync') {
                              m.run(m.sync);
                            } else if (value == 'switch') {
                              widget.switchAccount?.call();
                            } else if (value == 'profile' ||
                                value == 'blacklist') {
                              showUserSettings(
                                context,
                                m,
                                blacklist: value == 'blacklist',
                              );
                            } else {
                              logout();
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              enabled: false,
                              child: Text(m.myName),
                            ),
                            PopupMenuItem(
                              value: 'profile',
                              child: Text(context.l10n.profile),
                            ),
                            PopupMenuItem(
                              value: 'chatDefaults',
                              child: Text(context.l10n.chatDefaults),
                            ),
                            PopupMenuItem(
                              value: 'blacklist',
                              child: Text(context.l10n.blockedContacts),
                            ),
                            PopupMenuItem(
                              value: 'sync',
                              child: Text(context.l10n.reconnect),
                            ),
                            PopupMenuItem(
                              value: 'videoSettings',
                              child: Text(context.l10n.callVideoSettings),
                            ),
                            if (ProxyScope.of(context) != null)
                              PopupMenuItem(
                                value: 'proxy',
                                child: Text(context.l10n.proxyTitle),
                              ),
                            if (LanguageScope.of(context)?.onChanged != null)
                              PopupMenuItem(
                                value: 'language',
                                child: Text(context.l10n.language),
                              ),
                            if (widget.switchAccount != null)
                              PopupMenuItem(
                                value: 'switch',
                                child: Text(context.l10n.switchAccount),
                              ),
                            PopupMenuItem(
                              value: 'logout',
                              child: Text(context.l10n.signOut),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                      ],
                    ),
                  ),
                  if (tab == 2)
                    Expanded(child: TimelineHost(model: m))
                  else ...[
                    SizedBox(
                      width: constraints.maxWidth < 900 ? 228 : 280,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.air.surface,
                          border: Border(
                            right: BorderSide(color: context.air.line),
                          ),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: listTitle(
                                      tab == 0
                                          ? context.l10n.chats
                                          : context.l10n.contacts,
                                      showBrand: tab == 0,
                                      fontSize: 21,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: context.l10n.newContactOrGroup,
                                    icon: const Icon(Icons.add, size: 22),
                                    onSelected: add,
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'friend',
                                        child: Text(context.l10n.addFriend),
                                      ),
                                      PopupMenuItem(
                                        value: 'group',
                                        child: Text(context.l10n.createGroup),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: TextField(
                                key: const ValueKey('shell-search'),
                                controller: search,
                                focusNode: searchFocus,
                                onChanged: (_) => setState(() {}),
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: tab == 0
                                      ? context.l10n.searchChats
                                      : context.l10n.searchContacts,
                                  prefixIcon: const Icon(
                                    Icons.search,
                                    size: 18,
                                  ),
                                  prefixIconConstraints: const BoxConstraints(
                                    minWidth: 36,
                                  ),
                                  suffixIconConstraints: const BoxConstraints(
                                    minWidth: 34,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 9,
                                  ),
                                  suffixIcon: search.text.isEmpty
                                      ? null
                                      : IconButton(
                                          key: const ValueKey(
                                            'shell-clear-search',
                                          ),
                                          onPressed: () {
                                            setState(search.clear);
                                            searchFocus.requestFocus();
                                          },
                                          constraints:
                                              const BoxConstraints.tightFor(
                                                width: 34,
                                                height: 34,
                                              ),
                                          padding: EdgeInsets.zero,
                                          tooltip: context.l10n.clearSearch,
                                          icon: const Icon(
                                            Icons.close,
                                            size: 16,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: tab == 0
                                  ? ShellConversationList(
                                      hasDraft: (key) =>
                                          drafts[key]?.text.trim().isNotEmpty ??
                                          false,
                                      m: m,
                                      query: query,
                                      onOpen: (c) => m.run(() => m.select(c)),
                                    )
                                  : ShellContactList(
                                      m: m,
                                      query: query,
                                      onOpen: openChat,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: tab == 0 && active != null
                          ? ConversationPane(
                              key: ValueKey(m.selected),
                              model: m,
                              conversation: active,
                              draftController: drafts.putIfAbsent(
                                m.selected!,
                                ConversationDraftController.new,
                              ),
                              onInvite: () => showDialog<void>(
                                context: context,
                                barrierDismissible: false,
                                builder: (_) => GroupInviteDialog(
                                  model: m,
                                  conversation: active,
                                ),
                              ),
                            )
                          : shellPlaceholder(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget shellPlaceholder() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tab == 0)
            const Brand()
          else
            Icon(Icons.people_outline, size: 36, color: context.air.muted),
          const SizedBox(height: 14),
          Text(
            tab == 0 ? context.l10n.selectChat : context.l10n.contacts,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            tab == 0 ? context.l10n.openFromList : context.l10n.chooseContact,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.air.muted, fontSize: 13),
          ),
        ],
      ),
    ),
  );

  Widget nav(IconData icon, String label, int index) {
    final selected = tab == index;
    final count = index == 0
        ? m.totalUnread
        : index == 1
        ? m.pendingApplications
        : index == 2
        ? m.timelineUnread
        : 0;
    return Semantics(
      selected: selected,
      child: IconButton(
        onPressed: () {
          if (index == 3) {
            add('bots');
            return;
          }
          if (tab == index) return;
          setState(() {
            tab = index;
            search.clear();
          });
          markVisible();
        },
        tooltip: label,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        style: IconButton.styleFrom(
          foregroundColor: selected ? context.air.brand : context.air.muted,
          minimumSize: const Size(50, 48),
          backgroundColor: selected ? context.air.selected : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              key: ValueKey(
                index == 0
                    ? 'chat-unread-badge'
                    : index == 1
                    ? 'contact-unread-badge'
                    : index == 2
                    ? 'timeline-unread-badge'
                    : 'bot-entry',
              ),
              isLabelVisible: count > 0,
              label: Text(count > 99 ? '99+' : '$count'),
              child: Icon(icon, size: 21),
            ),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
