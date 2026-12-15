import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';

import 'package:flutter/foundation.dart';

import 'theme.dart';
import 'timeline.dart';
import 'shell_dialogs.dart';
import 'contact_discovery.dart';
import 'bot_hub.dart';
import 'shell_lists.dart';
import 'mobile_shell.dart';
import 'conversation_pane.dart';
import 'group_invite_dialog.dart';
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
              color: const Color(0xfffff0eb),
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
                        m.error!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    IconButton(
                      onPressed: m.dismissError,
                      tooltip: '关闭提示',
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
                    width: 64,
                    color: railSurface,
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        IconButton(
                          tooltip: '编辑个人资料',
                          onPressed: () => showUserSettings(context, m),
                          icon: Avatar(
                            m.myName,
                            size: 38,
                            url: m.state.session.profile.avatarUrl,
                          ),
                        ),
                        const SizedBox(height: 22),
                        nav(Icons.chat_bubble_outline_rounded, '聊天', 0),
                        const SizedBox(height: 10),
                        nav(Icons.contacts_outlined, '通讯录', 1),
                        const SizedBox(height: 10),
                        nav(Icons.camera_outlined, '朋友圈', 2),
                        const SizedBox(height: 10),
                        nav(Icons.smart_toy_outlined, '机器人', 3),
                        const Spacer(),
                        Tooltip(
                          message: m.online ? '实时连接正常' : '等待实时连接',
                          child: Column(
                            children: [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: m.online
                                    ? green
                                    : const Color(0xffaa681d),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                m.online ? '已连接' : '未连接',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                        PopupMenuButton<String>(
                          tooltip: '设置',
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Color(0xff6c7770),
                          ),
                          onSelected: (value) {
                            if (value == 'sync') {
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
                            const PopupMenuItem(
                              value: 'profile',
                              child: Text('个人资料'),
                            ),
                            const PopupMenuItem(
                              value: 'blacklist',
                              child: Text('黑名单管理'),
                            ),
                            const PopupMenuItem(
                              value: 'sync',
                              child: Text('重新连接 / 检查更新'),
                            ),
                            if (widget.switchAccount != null)
                              const PopupMenuItem(
                                value: 'switch',
                                child: Text('切换账号'),
                              ),
                            const PopupMenuItem(
                              value: 'logout',
                              child: Text('退出登录'),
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
                        decoration: const BoxDecoration(
                          color: listSurface,
                          border: Border(right: BorderSide(color: chromeLine)),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      tab == 0 ? '聊天' : '通讯录',
                                      style: const TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: '添加朋友或创建群聊',
                                    icon: const Icon(Icons.add, size: 22),
                                    onSelected: add,
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'friend',
                                        child: Text('添加朋友'),
                                      ),
                                      PopupMenuItem(
                                        value: 'group',
                                        child: Text('创建群聊'),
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
                                  hintText: tab == 0 ? '搜索会话' : '搜索通讯录',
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
                                          tooltip: '清除搜索',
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
          Icon(
            tab == 0 ? Icons.forum_outlined : Icons.people_outline,
            size: 36,
            color: muted,
          ),
          const SizedBox(height: 14),
          Text(
            tab == 0 ? '选择一个会话' : '通讯录',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            tab == 0 ? '从左侧列表打开聊天' : '选择联系人或群聊，或者处理好友申请',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13),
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
          foregroundColor: selected ? const Color(0xff086344) : muted,
          minimumSize: const Size(50, 48),
          backgroundColor: selected ? mintSelection : Colors.transparent,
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
            Text(label, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
