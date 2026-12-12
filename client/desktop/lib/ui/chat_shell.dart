import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:fixnum/fixnum.dart';

import '../core/chat_model.dart';
import '../generated/contact/api.pb.dart' as contact;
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
  String search = '';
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
                    width: 68,
                    color: const Color(0xffe7ebe7),
                    child: Column(
                      children: [
                        const SizedBox(height: 28),
                        IconButton(
                          tooltip: '编辑个人资料',
                          onPressed: () => showUserSettings(context, m),
                          icon: Avatar(
                            m.myName,
                            size: 38,
                            url: m.state.session.profile.avatarUrl,
                          ),
                        ),
                        const SizedBox(height: 30),
                        nav(Icons.chat_bubble_outline_rounded, '聊天', 0),
                        const SizedBox(height: 12),
                        nav(Icons.contacts_outlined, '通讯录', 1),
                        const Spacer(),
                        Tooltip(
                          message: m.online ? '实时连接正常' : '等待实时连接',
                          child: Icon(
                            Icons.circle,
                            size: 8,
                            color: m.online ? green : Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 18),
                        IconButton(
                          onPressed: () => m.run(m.sync),
                          tooltip: '重新连接 / 检查更新',
                          icon: const Icon(
                            Icons.sync_rounded,
                            color: Color(0xff6c7770),
                            size: 22,
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: '设置',
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Color(0xff6c7770),
                          ),
                          onSelected: (value) {
                            if (value == 'switch') {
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
                    width: constraints.maxWidth < 900 ? 246 : 286,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xfff7f8f7),
                        border: Border(
                          right: BorderSide(color: Color(0xffe5e8e5)),
                        ),
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 24, 12, 18),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 35,
                                    child: TextField(
                                      onChanged: (s) =>
                                          setState(() => search = s),
                                      style: const TextStyle(fontSize: 12),
                                      decoration: const InputDecoration(
                                        hintText: '搜索联系人 / 会话',
                                        prefixIcon: Icon(
                                          Icons.search,
                                          size: 18,
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: '添加',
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
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 13),
                            child: Row(
                              children: [
                                Text(
                                  tab == 0 ? '消息' : '通讯录',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${tab == 0 ? m.conversations.length : m.contacts.length}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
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
                        : Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  tab == 0
                                      ? Icons.forum_outlined
                                      : Icons.people_outline,
                                  size: 64,
                                  color: const Color(0xffc8d2ca),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  tab == 0 ? '让每一次对话，都有温度' : '朋友，都在这里',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    color: Color(0xff7d8b80),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  tab == 0
                                      ? '选择一个会话，开始聊天'
                                      : '选择联系人发消息，或处理新的好友申请',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget nav(IconData icon, String tooltip, int index) => IconButton(
    onPressed: () {
      setState(() => tab = index);
      markVisible();
    },
    tooltip: tooltip,
    style: IconButton.styleFrom(
      backgroundColor: tab == index
          ? const Color(0xffd4e6d8)
          : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    icon: Badge(
      key: ValueKey(index == 0 ? 'chat-unread-badge' : 'contact-unread-badge'),
      isLabelVisible: (index == 0 ? m.totalUnread : m.pendingApplications) > 0,
      label: Text(
        (index == 0 ? m.totalUnread : m.pendingApplications) > 99
            ? '99+'
            : '${index == 0 ? m.totalUnread : m.pendingApplications}',
      ),
      child: Icon(
        icon,
        color: tab == index ? green : const Color(0xff727d74),
        size: 25,
      ),
    ),
  );
  Widget conversationList() {
    final rows = m.conversations
        .where((c) => m.title(c).toLowerCase().contains(search.toLowerCase()))
        .toList();
    if (rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '暂无会话\n点击 + 添加朋友或创建群聊',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, height: 1.8, fontSize: 12),
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (_, index) {
        final c = rows[index];
        final entries = m.messages(c);
        final last = entries.isEmpty ? null : entries.last;
        final unread = m.unread(c);
        return Material(
          color: m.selected == conversationKey(c.peerId, c.groupId)
              ? const Color(0xffe2e9e2)
              : Colors.transparent,
          child: InkWell(
            onTap: () => m.run(() => m.select(c)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
              child: Row(
                children: [
                  Badge(
                    isLabelVisible: unread > 0,
                    label: Text(unread > 99 ? '99+' : '$unread'),
                    child: Avatar(m.title(c), group: c.groupId.isNotEmpty),
                  ),
                  const SizedBox(width: 12),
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (last != null)
                              Text(
                                timeLabel(last.sentAtMs),
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 10,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          last == null
                              ? '打个招呼吧'
                              : last.kind == msg.Kind.KIND_ENCRYPTED &&
                                    last.revokedAtMs == Int64.ZERO
                              ? '[私密消息]'
                              : messageText(last).replaceAll('\n', ' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xff929a93),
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
        );
      },
    );
  }

  Widget contactList() => ListView(
    children: [
      for (final c in m.contacts.where(
        (c) => c.state == contact.State.STATE_PENDING,
      ))
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Card(
            elevation: 0,
            color: const Color(0xffedf2eb),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.profiles['${c.peerId}']?.name ?? '用户 ${c.peerId}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  if (c.requestedBy == m.myId)
                    const Text(
                      '等待对方通过',
                      style: TextStyle(color: muted, fontSize: 12),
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
        ),
      for (final c in m.conversations.where(
        (c) => m.title(c).toLowerCase().contains(search.toLowerCase()),
      ))
        ListTile(
          leading: Avatar(m.title(c), group: c.groupId.isNotEmpty, size: 36),
          title: Text(
            m.title(c),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
          subtitle: Text(
            c.groupId.isEmpty ? 'ID：${c.peerId}' : '群聊',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          onTap: () {
            setState(() => tab = 0);
            m.run(() => m.select(c));
          },
        ),
      if (m.contacts.isEmpty && m.groups.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '点击 +，添加你的第一位朋友',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ),
    ],
  );
}
