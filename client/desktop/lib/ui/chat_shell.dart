import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:fixnum/fixnum.dart';

import '../core/chat_model.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;

import 'theme.dart';
import 'conversation_pane.dart';
import 'group_invite_dialog.dart';
import 'user_settings.dart';

class ChatShell extends StatefulWidget {
  final ChatModel model;
  final Future<void> Function()? switchAccount;
  const ChatShell({super.key, required this.model, this.switchAccount});
  @override
  State<ChatShell> createState() => _ChatShellState();
}

class _ChatShellState extends State<ChatShell> with WidgetsBindingObserver {
  int tab = 0;
  final search = TextEditingController();
  final searchFocus = FocusNode();
  String get query => search.text.trim().toLowerCase();
  bool foreground = true;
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
    if (!foreground || tab != 0 || reading || c == null || m.unread(c) == 0) {
      return;
    }
    reading = true;
    unawaited(m.run(() => m.markRead(c)).whenComplete(() => reading = false));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    unawaited(m.run(() => m.setActive(foreground)));
    if (foreground) markVisible();
  }

  @override
  void dispose() {
    search.dispose();
    searchFocus.dispose();
    m.removeListener(markVisible);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> prompt(
    String title,
    String label,
    Future<void> Function(String) action,
  ) async {
    final input = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 330,
          child: TextField(
            controller: input,
            autofocus: true,
            decoration: InputDecoration(labelText: label),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (input.text.trim().isNotEmpty) {
                Navigator.pop(ctx, input.text.trim());
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
    // Dialog widgets are disposed after the route's exit animation.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    input.dispose();
    if (value != null) await m.run(() => action(value));
  }

  Future<void> logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('退出当前账号？'),
        content: const Text('设备上的消息缓存会保留。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('退出登录'),
          ),
        ],
      ),
    );
    if (yes == true) await m.run(m.logout);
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
                                  onSelected: (v) {
                                    if (v == 'friend') {
                                      prompt('添加朋友', '对方的用户 ID', m.apply);
                                    } else {
                                      prompt('发起群聊', '群聊名称', m.createGroup);
                                    }
                                  },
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
                                prefixIcon: const Icon(Icons.search, size: 18),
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
                                        icon: const Icon(Icons.close, size: 16),
                                      ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: tab == 0
                                ? conversationList()
                                : contactList(),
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
    final count = index == 0 ? m.totalUnread : m.pendingApplications;
    return Semantics(
      selected: selected,
      child: IconButton(
        onPressed: () {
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
                index == 0 ? 'chat-unread-badge' : 'contact-unread-badge',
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

  Widget listPlaceholder(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
    child: Align(
      alignment: Alignment.topCenter,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(color: muted, height: 1.7, fontSize: 12),
      ),
    ),
  );

  Widget conversationList() {
    final rows = m.conversations
        .where((c) => m.title(c).toLowerCase().contains(query))
        .toList();
    if (rows.isEmpty) {
      return listPlaceholder(
        query.isNotEmpty ? '没有匹配的会话' : '暂无会话\n点击 + 添加朋友或创建群聊',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      itemCount: rows.length,
      itemBuilder: (_, index) {
        final c = rows[index];
        final entries = m.messages(c);
        final last = entries.isEmpty ? null : entries.last;
        final unread = m.unread(c);
        final selected = m.selected == conversationKey(c.peerId, c.groupId);
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Semantics(
            selected: selected,
            child: Material(
              color: selected ? mintSelection : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => m.run(() => m.select(c)),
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
                          m.title(c),
                          group: c.groupId.isNotEmpty,
                          size: 40,
                          url: m.profiles['${c.peerId}']?.avatarUrl,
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
                                    m.title(c),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: selected || unread > 0
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (last != null) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    timeLabel(last.sentAtMs),
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              last == null
                                  ? '暂无消息'
                                  : last.kind == msg.Kind.KIND_ENCRYPTED &&
                                        last.revokedAtMs == Int64.ZERO
                                  ? '[私密消息]'
                                  : messageText(last).replaceAll('\n', ' '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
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

  Widget contactList() {
    final requests = [
      for (final c in m.contacts)
        if (c.state == contact.State.STATE_PENDING &&
            (m
                    .title(ConversationState(peerId: c.peerId))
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
            m.title(c).toLowerCase().contains(query))
          c,
    ];
    if (requests.isEmpty && rows.isEmpty) {
      return listPlaceholder(
        query.isNotEmpty ? '没有匹配的联系人或群聊' : '点击 + 添加朋友或创建群聊',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      children: [
        if (requests.isNotEmpty) sectionLabel('好友申请'),
        for (final c in requests)
          Card(
            elevation: 0,
            margin: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            color: railSurface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.title(ConversationState(peerId: c.peerId)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (c.requestedBy == m.myId)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        '等待对方通过',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    )
                  else
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => m.run(() => m.respond(c, true)),
                          child: const Text('接受'),
                        ),
                        TextButton(
                          onPressed: () => m.run(() => m.respond(c, false)),
                          child: const Text('忽略'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        if (rows.any((c) => c.groupId.isEmpty)) sectionLabel('联系人'),
        for (final c in rows.where((c) => c.groupId.isEmpty)) contactRow(c),
        if (rows.any((c) => c.groupId.isNotEmpty)) sectionLabel('群聊'),
        for (final c in rows.where((c) => c.groupId.isNotEmpty)) contactRow(c),
      ],
    );
  }

  Widget sectionLabel(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 10, 10, 5),
    child: Text(
      label,
      style: const TextStyle(
        color: muted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget contactRow(ConversationState c) => Material(
    color: Colors.transparent,
    child: ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      leading: Avatar(
        m.title(c),
        group: c.groupId.isNotEmpty,
        size: 36,
        url: m.profiles['${c.peerId}']?.avatarUrl,
      ),
      title: Text(
        m.title(c),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13),
      ),
      onTap: () {
        setState(() {
          tab = 0;
          search.clear();
        });
        m.run(() => m.select(c));
      },
    ),
  );
}
