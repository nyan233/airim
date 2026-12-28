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
import 'shell_dialogs.dart';
import 'shell_lists.dart';
import 'theme.dart';
import 'timeline.dart';
import 'user_settings.dart';

class MobileChatShell extends StatefulWidget {
  final ChatModel model;
  final Future<void> Function()? switchAccount;

  const MobileChatShell({super.key, required this.model, this.switchAccount});

  @override
  State<MobileChatShell> createState() => _MobileChatShellState();
}

class _MobileChatShellState extends State<MobileChatShell>
    with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  final drafts = <String, ConversationDraftController>{};
  bool foreground =
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool openingConversation = false;
  ChatModel get model => widget.model;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final next = state == AppLifecycleState.resumed;
    if (foreground == next) return;
    setState(() => foreground = next);
  }

  Future<void> openConversation(ConversationState conversation) async {
    if (openingConversation) return;
    final nav = navigator.currentState;
    if (nav == null) return;
    openingConversation = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final key = conversationKey(conversation.peerId, conversation.groupId);
    try {
      await model.select(conversation, markAsRead: false);
      if (!mounted || !nav.mounted || !model.loggedIn) return;
      await nav.push<void>(
        MaterialPageRoute(
          builder: (_) => _MobileConversation(
            model: model,
            conversation: conversation,
            draft: drafts.putIfAbsent(key, ConversationDraftController.new),
          ),
        ),
      );
    } finally {
      openingConversation = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final draft in drafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = foreground && (ModalRoute.isCurrentOf(context) ?? true);
    return _SessionVisibility(
      visible: visible,
      child: NavigatorPopHandler<void>(
        onPopWithResult: (_) => navigator.currentState?.maybePop(),
        child: Navigator(
          key: navigator,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => _MobileHome(
              drafts: drafts,
              model: model,
              onOpen: openConversation,
              switchAccount: widget.switchAccount,
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionVisibility extends InheritedWidget {
  final bool visible;

  const _SessionVisibility({required this.visible, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SessionVisibility>()!.visible;

  @override
  bool updateShouldNotify(_SessionVisibility oldWidget) =>
      oldWidget.visible != visible;
}

class _MobileHome extends StatefulWidget {
  final ChatModel model;
  final Future<void> Function(ConversationState) onOpen;
  final Future<void> Function()? switchAccount;

  final Map<String, ConversationDraftController> drafts;
  const _MobileHome({
    required this.drafts,
    required this.model,
    required this.onOpen,
    this.switchAccount,
  });

  @override
  State<_MobileHome> createState() => _MobileHomeState();
}

class _MobileHomeState extends State<_MobileHome> {
  final search = TextEditingController();
  final searchFocus = FocusNode();
  int tab = 0;
  ChatModel get model => widget.model;

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  Future<void> add(String action) async {
    if (action == 'friend') {
      final chat = await findFriend(context, model);
      if (mounted && chat != null) widget.onOpen(chat);
    } else if (action == 'bots') {
      final choice = await botHub(context, model);
      if (mounted && choice != null) {
        widget.onOpen(botConversation(choice.item));
      }
    } else {
      final value = await showCreateGroupDialog(context, mobile: true);
      if (value == null || !mounted) return;
      final created = await model.run(() => model.createGroup(value));
      if (!mounted || !created) return;
      final group = model.active;
      if (group != null) widget.onOpen(group);
    }
  }

  Future<void> logout() async {
    final confirmed = await confirmShellLogout(context, mobile: true);
    if (mounted && confirmed == true) await model.run(model.logout);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: model,
    builder: (context, _) => Scaffold(
      backgroundColor: context.air.surface,
      appBar: tab == 2
          ? null
          : AppBar(
              backgroundColor: context.air.surface,
              title: listTitle(
                [
                  context.l10n.chats,
                  context.l10n.contacts,
                  context.l10n.moments,
                  context.l10n.me,
                ][tab],
                showBrand: tab == 0,
                fontSize: 22,
              ),
              actions: [
                if (tab < 2)
                  PopupMenuButton<String>(
                    useRootNavigator: false,
                    tooltip: context.l10n.newContactOrGroup,
                    icon: const Icon(Icons.add, size: 24),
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
                      PopupMenuItem(
                        value: 'bots',
                        child: Text(context.l10n.bots),
                      ),
                    ],
                  ),
              ],
            ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            _MobileError(model),
            if (tab < 2)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextField(
                  key: const ValueKey('shell-search'),
                  controller: search,
                  focusNode: searchFocus,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: tab == 0
                        ? context.l10n.searchChats
                        : context.l10n.searchContacts,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.text.isEmpty
                        ? null
                        : IconButton(
                            key: const ValueKey('shell-clear-search'),
                            tooltip: context.l10n.clearSearch,
                            onPressed: () => setState(search.clear),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
            Expanded(child: buildTab(context)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: context.air.rail,
        indicatorColor: context.air.selected,
        selectedIndex: tab,
        onDestinationSelected: (index) {
          if (tab == index) return;
          searchFocus.unfocus();
          setState(() {
            tab = index;
            search.clear();
          });
        },
        destinations: [
          NavigationDestination(
            icon: badge(
              'chat-unread-badge',
              Icons.chat_bubble_outline_rounded,
              model.totalUnread,
            ),
            label: context.l10n.chats,
          ),
          NavigationDestination(
            icon: badge(
              'contact-unread-badge',
              Icons.contacts_outlined,
              model.pendingApplications,
            ),
            label: context.l10n.contacts,
          ),
          NavigationDestination(
            icon: badge(
              'timeline-unread-badge',
              Icons.camera_outlined,
              model.timelineUnread,
            ),
            label: context.l10n.moments,
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: context.l10n.me,
          ),
        ],
      ),
    ),
  );

  Widget badge(String key, IconData icon, int count) => Badge(
    key: ValueKey(key),
    isLabelVisible: count > 0,
    label: Text(count > 99 ? '99+' : '$count'),
    child: Icon(icon),
  );

  Widget buildTab(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    return switch (tab) {
      0 => ShellConversationList(
        hasDraft: (key) => widget.drafts[key]?.text.trim().isNotEmpty ?? false,
        m: model,
        query: query,
        onOpen: (chat) async {
          await widget.onOpen(chat);
          if (mounted) setState(() {});
        },
        mobile: true,
      ),
      1 => ShellContactList(
        m: model,
        query: query,
        onOpen: widget.onOpen,
        mobile: true,
      ),
      2 => TimelinePage(model: model),
      _ => ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          ListTile(
            title: Row(
              children: [
                Avatar(
                  model.myName,
                  url: model.state.session.profile.avatarUrl,
                  size: 68,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    model.myName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showUserSettings(context, model),
          ),
          const Divider(),
          const AppearanceButton(tile: true),
          ListTile(
            leading: const Icon(Icons.lock_outline_rounded),
            title: Text(context.l10n.chatDefaults),
            onTap: () => showChatDefaults(context, model),
          ),
          ListTile(
            leading: const Icon(Icons.block_outlined),
            title: Text(context.l10n.blockedContacts),
            onTap: () => showUserSettings(context, model, blacklist: true),
          ),
          ListTile(
            leading: Icon(
              Icons.sync,
              color: model.online ? context.air.brand : const Color(0xffaa681d),
            ),
            title: Text(context.l10n.reconnect),
            subtitle: Text(
              model.online ? context.l10n.online : context.l10n.offline,
            ),
            onTap: () => model.run(model.sync),
          ),
          ListTile(
            leading: const Icon(Icons.videocam_outlined),
            title: Text(context.l10n.callVideoSettings),
            onTap: () => showCallSettings(context, model.calls.settings),
          ),
          if (LanguageScope.of(context)?.onChanged != null)
            ListTile(
              leading: const Icon(Icons.language_rounded),
              title: Text(context.l10n.language),
              onTap: () => chooseLanguage(context),
            ),
          if (widget.switchAccount != null)
            ListTile(
              leading: const Icon(Icons.switch_account_outlined),
              title: Text(context.l10n.switchAccount),
              onTap: widget.switchAccount,
            ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(context.l10n.signOut),
            onTap: logout,
          ),
        ],
      ),
    };
  }
}

class _MobileConversation extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final ConversationDraftController draft;

  const _MobileConversation({
    required this.model,
    required this.conversation,
    required this.draft,
  });

  @override
  State<_MobileConversation> createState() => _MobileConversationState();
}

class _MobileConversationState extends State<_MobileConversation> {
  bool visible = false;
  bool reading = false;
  bool readScheduled = false;
  Animation<double>? routeAnimation;
  ChatModel get model => widget.model;

  ConversationState get conversation {
    final initial = widget.conversation;
    for (final current in model.conversations) {
      if (current.peerId == initial.peerId &&
          current.groupId == initial.groupId) {
        return current;
      }
    }
    return ConversationState(peerId: initial.peerId, groupId: initial.groupId);
  }

  @override
  void initState() {
    super.initState();
    model.addListener(scheduleRead);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final animation = route?.animation;
    if (routeAnimation != animation) {
      routeAnimation?.removeStatusListener(onRouteAnimation);
      routeAnimation = animation;
      routeAnimation?.addStatusListener(onRouteAnimation);
    }
    final shellVisible = _SessionVisibility.of(context);
    visible = (route?.isCurrent ?? false) && shellVisible;
    scheduleRead();
  }

  void onRouteAnimation(AnimationStatus status) {
    if (status == AnimationStatus.completed) scheduleRead();
  }

  void scheduleRead() {
    if (!visible ||
        routeAnimation?.status != AnimationStatus.completed ||
        reading ||
        readScheduled ||
        !model.loggedIn) {
      return;
    }
    readScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      readScheduled = false;
      if (!mounted ||
          !visible ||
          routeAnimation?.status != AnimationStatus.completed ||
          !(ModalRoute.of(context)?.isCurrent ?? false) ||
          !model.loggedIn) {
        return;
      }
      final current = conversation;
      if (model.unread(current) == 0) return;
      final messageIds = {for (final entry in current.messages) entry.msgId};

      reading = true;
      final marked = await model.run(() => model.markRead(current));
      reading = false;
      // A later unread message can arrive while the previous request is running.
      if (mounted &&
          marked &&
          conversation.messages.any(
            (entry) => !messageIds.contains(entry.msgId),
          )) {
        scheduleRead();
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    });
  }

  @override
  void dispose() {
    model.removeListener(scheduleRead);
    routeAnimation?.removeStatusListener(onRouteAnimation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: model,
    builder: (context, _) {
      if (!model.loggedIn) return const SizedBox.shrink();
      final current = conversation;
      return Scaffold(
        backgroundColor: context.air.chat,
        body: SafeArea(
          child: Column(
            children: [
              _MobileError(model),
              Expanded(
                child: ConversationPane(
                  model: model,
                  conversation: current,
                  mobile: true,
                  draftController: widget.draft,
                  onBack: () => Navigator.pop(context),
                  onInvite: () => showDialog<void>(
                    context: context,
                    useRootNavigator: false,
                    barrierDismissible: false,
                    builder: (_) =>
                        GroupInviteDialog(model: model, conversation: current),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _MobileError extends StatelessWidget {
  final ChatModel model;

  const _MobileError(this.model);

  @override
  Widget build(BuildContext context) {
    final error = model.error;
    if (error == null) return const SizedBox.shrink();
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.deepOrange, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n.errorText(error),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: context.l10n.dismiss,
              onPressed: model.dismissError,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
