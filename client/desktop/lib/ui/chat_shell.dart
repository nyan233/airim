import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/notification_content.dart';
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
import 'media_cache_dialog.dart';
import 'mobile_shell.dart';
import 'notification_settings.dart';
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
  bool openingNotice = false;
  ChatModel get m => widget.model;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    m.addListener(markVisible);
    m.notifications?.connect(openNotice);
    m.notifications?.visible = noticeVisible;
  }

  bool noticeVisible(String key) =>
      mounted &&
      tab == 0 &&
      m.selected == key &&
      (ModalRoute.of(context)?.isCurrent ?? false) &&
      m.calls.current == null;

  void openNotice(NoticeKind kind, ConversationState? chat) {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      tab = kind == NoticeKind.contact ? 1 : 0;
      search.clear();
      if (tab == 0 && chat == null) m.selected = null;
    });
    if (chat != null) {
      openingNotice = true;
      unawaited(m.run(() => m.select(chat, markAsRead: false)));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        openingNotice = false;
        if (mounted) markVisible();
      });
    }
  }

  void markVisible() {
    final c = m.active;
    if (openingNotice ||
        !m.inForeground ||
        ModalRoute.of(context)?.isCurrent == false ||
        tab != 0 ||
        reading ||
        c == null ||
        c.groupId.isNotEmpty ||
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
    m.notifications?.disconnect(openNotice);
    if (m.notifications?.visible == noticeVisible) {
      m.notifications?.visible = null;
    }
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
    final size = MediaQuery.sizeOf(context);
    final compact = size.width <= 980;
    final gutter = compact ? 14.0 : 20.0;
    void startSearch() {
      if (tab == 2) setState(() => tab = 0);
      searchFocus.requestFocus();
      search.selection = TextSelection(
        baseOffset: 0,
        extentOffset: search.text.length,
      );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            startSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): startSearch,
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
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
                        width: compact ? 62 : 76,
                        decoration: BoxDecoration(
                          color: context.air.rail,
                          border: Border(
                            right: BorderSide(color: context.air.line),
                          ),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            ProfileButton(
                              model: m,
                              onPressed: () => showUserSettings(context, m),
                            ),
                            SizedBox(height: size.height <= 750 ? 12 : 24),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  children: [
                                    nav(
                                      LucideIcons.messageCircleMore,
                                      context.l10n.chats,
                                      0,
                                    ),
                                    const SizedBox(height: 8),
                                    nav(
                                      LucideIcons.usersRound,
                                      context.l10n.contacts,
                                      1,
                                    ),
                                    const SizedBox(height: 8),
                                    nav(
                                      LucideIcons.compass,
                                      context.l10n.moments,
                                      2,
                                    ),
                                    const SizedBox(height: 8),
                                    nav(LucideIcons.bot, context.l10n.bots, 3),
                                  ],
                                ),
                              ),
                            ),
                            if (!m.online)
                              Tooltip(
                                message: context.l10n.waitingLive,
                                child: Icon(
                                  LucideIcons.cloudOff,
                                  size: 19,
                                  color: context.air.muted,
                                ),
                              ),
                            const AppearanceButton(),
                            PopupMenuButton<String>(
                              tooltip: context.l10n.settings,
                              icon: const Icon(LucideIcons.settings, size: 22),
                              onSelected: (value) {
                                if (value == 'notifications') {
                                  showNotificationSettings(context, m);
                                } else if (value == 'mediaCache') {
                                  showMediaCache(context, m.media.cache);
                                } else if (value == 'proxy') {
                                  showProxySettings(context);
                                } else if (value == 'videoSettings') {
                                  showCallSettings(context, m.calls.settings);
                                } else if (value == 'chatDefaults') {
                                  showChatDefaults(context, m);
                                } else if (value == 'language') {
                                  chooseLanguage(context);
                                } else if (value == 'sync') {
                                  m.sync();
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
                                  value: 'mediaCache',
                                  child: Text(context.l10n.mediaCache),
                                ),
                                if (m.notifications != null)
                                  PopupMenuItem(
                                    value: 'notifications',
                                    child: Text(context.l10n.notifySettings),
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
                                if (LanguageScope.of(context)?.onChanged !=
                                    null)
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
                          width: compact
                              ? 278
                              : (constraints.maxWidth * .24).clamp(
                                  308.0,
                                  360.0,
                                ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: context.air.surface,
                              border: Border(
                                right: BorderSide(color: context.air.line),
                              ),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: desktopBarHeight(size.height),
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      left: gutter,
                                      right: gutter - 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: listTitle(
                                            tab == 0
                                                ? context.l10n.chats
                                                : context.l10n.contacts,
                                            showBrand: tab == 0,
                                            fontSize: 24,
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          tooltip:
                                              context.l10n.newContactOrGroup,
                                          icon: const NewChatIcon(),
                                          onSelected: add,
                                          itemBuilder: (_) => [
                                            PopupMenuItem(
                                              value: 'friend',
                                              child: Text(
                                                context.l10n.addFriend,
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'group',
                                              child: Text(
                                                context.l10n.createGroup,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: gutter,
                                  ),
                                  child: ShellSearch(
                                    controller: search,
                                    focus: searchFocus,
                                    contacts: tab == 1,
                                    onChanged: () => setState(() {}),
                                  ),
                                ),
                                Expanded(
                                  child: tab == 0
                                      ? ShellConversationList(
                                          hasDraft: (key) =>
                                              drafts[m.draftKey(key)]?.text
                                                  .trim()
                                                  .isNotEmpty ??
                                              false,
                                          m: m,
                                          query: query,
                                          onOpen: (c) =>
                                              m.run(() => m.select(c)),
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
                                    m.draftKey(m.selected!),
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
        ),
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
        padding: const EdgeInsets.all(10),
        style: IconButton.styleFrom(
          foregroundColor: selected ? context.air.brand : context.air.secondary,
          minimumSize: const Size.square(46),
          backgroundColor: selected ? context.air.mint : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        icon: Badge(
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
          child: Icon(icon, size: 24),
        ),
      ),
    );
  }
}
