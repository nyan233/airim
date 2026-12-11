import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fixnum/fixnum.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/message/api.pb.dart' as msg;

const green = Color(0xff07a85d);
const ink = Color(0xff242827);
const muted = Color(0xff929895);

ThemeData airimTheme() => ThemeData(
  useMaterial3: true,
  fontFamilyFallback: const ['PingFang SC', 'Microsoft YaHei', 'sans-serif'],
  colorScheme: ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    surface: Colors.white,
  ),
  scaffoldBackgroundColor: const Color(0xfff5f6f5),
  textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 14, color: ink)),
  dividerColor: const Color(0xffe6e8e6),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xfff1f3f1),
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: green,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
    ),
  ),
);

class AirimApp extends StatelessWidget {
  final ChatModel model;
  final String gateway;
  final Future<void> Function()? changeServer;
  const AirimApp({
    super.key,
    required this.model,
    required this.gateway,
    this.changeServer,
  });
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AirIM',
    debugShowCheckedModeBanner: false,
    theme: airimTheme(),
    home: AnimatedBuilder(
      animation: model,
      builder: (_, _) => model.loggedIn
          ? ChatShell(model: model)
          : LoginPage(
              model: model,
              gateway: gateway,
              changeServer: changeServer,
            ),
    ),
  );
}

class Brand extends StatelessWidget {
  final double size;
  const Brand({super.key, this.size = 56});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: green,
      borderRadius: BorderRadius.circular(size * .25),
    ),
    child: Icon(Icons.forum_rounded, size: size * .53, color: Colors.white),
  );
}

class Avatar extends StatelessWidget {
  final String name;
  final bool group;
  final double size;
  const Avatar(this.name, {super.key, this.group = false, this.size = 44});
  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xffdcebe3),
      Color(0xffe5e8f4),
      Color(0xfff0e5d6),
      Color(0xffe5e0ee),
      Color(0xffdce9ed),
    ];
    final color = colors[name.runes.fold(0, (a, b) => a + b) % colors.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: group
          ? Icon(
              Icons.people_alt_rounded,
              size: size * .48,
              color: const Color(0xff5a7665),
            )
          : Text(
              name.isEmpty ? '?' : name.characters.first,
              style: TextStyle(
                fontSize: size * .4,
                color: const Color(0xff496052),
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}

class LoginPage extends StatefulWidget {
  final ChatModel model;
  final String gateway;
  final Future<void> Function()? changeServer;
  const LoginPage({
    super.key,
    required this.model,
    required this.gateway,
    this.changeServer,
  });
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final account = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool register = false;
  @override
  void dispose() {
    account.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.model.busy ||
        account.text.trim().isEmpty ||
        password.text.isEmpty) {
      return;
    }
    final ok = await widget.model.run(
      () => widget.model.authenticate(
        account.text.trim(),
        password.text,
        name.text.trim(),
        register,
      ),
    );
    if (ok) password.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          if (box.maxWidth > 850)
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xffe3eee7), Color(0xfff1f5ef)],
                  ),
                ),
                padding: const EdgeInsets.all(56),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Brand(size: 34),
                        SizedBox(width: 12),
                        Text(
                          'AirIM',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      '让交流，\n自然发生。',
                      style: TextStyle(
                        fontSize: 46,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      '从一条消息开始，连接每一个重要的人。',
                      style: TextStyle(color: Color(0xff64776a), fontSize: 15),
                    ),
                    const SizedBox(height: 45),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded, color: green),
                          SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              '熟悉的聊天方式，更轻盈的桌面体验。',
                              style: TextStyle(color: Color(0xff64776a)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'AirIM · 桌面客户端',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(
            width: box.maxWidth > 850 ? 430 : box.maxWidth,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: Brand()),
                    const SizedBox(height: 28),
                    Text(
                      register ? '创建你的账号' : '欢迎回来',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      register ? '和朋友开启新的对话' : '登录 AirIM，继续你的对话',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 32),
                    TextField(
                      controller: account,
                      enabled: !widget.model.busy,
                      decoration: const InputDecoration(
                        labelText: '账号',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: password,
                      enabled: !widget.model.busy,
                      obscureText: true,
                      onSubmitted: (_) => submit(),
                      decoration: const InputDecoration(
                        labelText: '密码',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    if (register) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: name,
                        decoration: const InputDecoration(labelText: '昵称（可选）'),
                      ),
                    ],
                    if (widget.model.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          widget.model.error!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 26),
                    FilledButton(
                      onPressed: widget.model.busy ? null : submit,
                      child: Text(
                        widget.model.busy
                            ? '正在连接…'
                            : register
                            ? '注册并登录'
                            : '登 录',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: widget.model.busy
                          ? null
                          : () => setState(() {
                              register = !register;
                              widget.model.dismissError();
                            }),
                      child: Text(register ? '已有账号？返回登录' : '还没有账号？立即注册'),
                    ),
                    const SizedBox(height: 30),
                    TextButton.icon(
                      onPressed: widget.model.busy ? null : widget.changeServer,
                      icon: const Icon(Icons.dns_outlined, size: 15),
                      label: Text(
                        widget.gateway,
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class ChatShell extends StatefulWidget {
  final ChatModel model;
  const ChatShell({super.key, required this.model});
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
                        Tooltip(
                          message: '${m.myName}\n用户 ID：${m.myId}',
                          child: GestureDetector(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: '${m.myId}'),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('已复制你的用户 ID')),
                              );
                            },
                            child: Avatar(m.myName, size: 38),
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
                          tooltip: '同步消息',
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
                          onSelected: (_) => logout(),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              enabled: false,
                              child: Text('${m.myName} · ${m.myId}'),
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
                            onInvite: () => prompt(
                              '邀请成员',
                              '用户 ID',
                              (id) => m.invite(active, id),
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
    icon: Icon(
      icon,
      color: tab == index ? green : const Color(0xff727d74),
      size: 25,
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

String timeLabel(Int64 millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis.toInt());
  final now = DateTime.now();
  if (date.year != now.year || date.month != now.month || date.day != now.day) {
    return '${date.month}/${date.day}';
  }
  return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class ConversationPane extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final VoidCallback onInvite;
  const ConversationPane({
    super.key,
    required this.model,
    required this.conversation,
    required this.onInvite,
  });
  @override
  State<ConversationPane> createState() => _ConversationPaneState();
}

class _ConversationPaneState extends State<ConversationPane> {
  final draft = TextEditingController();
  final focus = FocusNode();
  bool sending = false;
  String? retryText;
  String? retryId;
  bool loadingHistory = false;
  ChatModel get m => widget.model;
  ConversationState get c => widget.conversation;
  @override
  void dispose() {
    draft.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = draft.text;
    if (sending || text.trim().isEmpty) return;
    if (retryText != text || retryId == null) {
      retryText = text;
      retryId = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    }
    setState(() => sending = true);
    final ok = await m.run(() => m.send(c, text, retryId!));
    if (!mounted) return;
    if (ok) {
      retryId = null;
      retryText = null;
      if (draft.text == text) draft.clear();
    }
    setState(() => sending = false);
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final messages = m.messages(c);
    final pending = m.state.pendingSends
        .where((p) => p.peerId == c.peerId && p.groupId == c.groupId)
        .toList();
    return Column(
      children: [
        Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xffe5e8e5))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.title(c),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      c.groupId.isEmpty
                          ? 'ID：${c.peerId}'
                          : '群聊 · ${c.groupId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (c.groupId.isNotEmpty)
                IconButton(
                  onPressed: widget.onInvite,
                  tooltip: '邀请成员',
                  icon: const Icon(Icons.person_add_alt_outlined, size: 21),
                ),
            ],
          ),
        ),
        Expanded(
          child: messages.isEmpty
              ? const Center(
                  child: Text(
                    '还没有消息，打个招呼吧',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                )
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 22,
                  ),
                  itemCount: messages.length + 1,
                  itemBuilder: (_, index) {
                    if (index == messages.length) {
                      return Center(
                        child: TextButton(
                          onPressed:
                              loadingHistory ||
                                  m.historyMore[m.selected] == false
                              ? null
                              : () async {
                                  setState(() => loadingHistory = true);
                                  await m.run(() => m.history(c));
                                  if (mounted) {
                                    setState(() => loadingHistory = false);
                                  }
                                },
                          child: Text(
                            loadingHistory
                                ? '正在加载…'
                                : m.historyMore[m.selected] == false
                                ? '没有更早的消息了'
                                : '查看更早的消息',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      );
                    }
                    final e = messages[messages.length - index - 1];
                    return bubble(e);
                  },
                ),
        ),
        if (pending.isNotEmpty)
          Container(
            color: const Color(0xfffff5df),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${pending.length} 条消息等待确认；同步将使用原标识重试',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: () => m.run(m.sync),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        Container(
          height: 183,
          decoration: const BoxDecoration(
            color: Color(0xfffafbfa),
            border: Border(top: BorderSide(color: Color(0xffe5e8e5))),
          ),
          padding: const EdgeInsets.fromLTRB(24, 9, 24, 15),
          child: Column(
            children: [
              Row(
                children: [
                  PopupMenuButton<String>(
                    tooltip: '表情',
                    icon: const Icon(
                      Icons.sentiment_satisfied_alt_outlined,
                      size: 21,
                      color: Color(0xff6c776e),
                    ),
                    onSelected: (v) {
                      draft.text += v;
                      draft.selection = TextSelection.collapsed(
                        offset: draft.text.length,
                      );
                      focus.requestFocus();
                    },
                    itemBuilder: (_) => ['😀', '😊', '👍', '🎉', '❤️', '🙏']
                        .map((e) => PopupMenuItem(value: e, child: Text(e)))
                        .toList(),
                  ),
                  const Spacer(),
                  const Text(
                    'Enter 发送 · Shift + Enter 换行',
                    style: TextStyle(fontSize: 10, color: muted),
                  ),
                ],
              ),
              Expanded(
                child: Focus(
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.enter &&
                        !HardwareKeyboard.instance.isShiftPressed &&
                        draft.value.composing.isCollapsed) {
                      send();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: draft,
                    focusNode: focus,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                      hintText: '输入消息…',
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 32,
                    child: FilledButton(
                      onPressed: sending ? null : send,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 27,
                          vertical: 0,
                        ),
                      ),
                      child: Text(
                        sending ? '发送中…' : '发送',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget bubble(msg.Entry e) {
    final mine = e.senderId == m.myId;
    if (e.revokedAtMs > Int64.ZERO) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Text(
            mine ? '你撤回了一条消息' : '对方撤回了一条消息',
            style: const TextStyle(color: muted, fontSize: 11),
          ),
        ),
      );
    }
    final name = mine
        ? m.myName
        : m.profiles['${e.senderId}']?.name ??
              (c.groupId.isEmpty ? m.title(c) : '用户 ${e.senderId}');
    final body = Flexible(
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '$name  ·  ${timeLabel(e.sentAtMs)}',
              style: const TextStyle(color: muted, fontSize: 10),
            ),
          ),
          GestureDetector(
            onSecondaryTapUp: (details) async {
              final choice = await showMenu<String>(
                context: context,
                position: RelativeRect.fromLTRB(
                  details.globalPosition.dx,
                  details.globalPosition.dy,
                  details.globalPosition.dx,
                  details.globalPosition.dy,
                ),
                items: [
                  const PopupMenuItem(value: 'copy', child: Text('复制')),
                  if (mine)
                    const PopupMenuItem(value: 'revoke', child: Text('撤回')),
                ],
              );
              if (choice == 'copy') {
                await Clipboard.setData(ClipboardData(text: messageText(e)));
              }
              if (choice == 'revoke') await m.run(() => m.revoke(c, e));
            },
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: mine ? const Color(0xffa9e87b) : Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: mine
                    ? null
                    : Border.all(color: const Color(0xffe7ebe7)),
              ),
              child: SelectableText(
                messageText(e),
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ),
          ),
          if (mine && c.groupId.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                e.msgId <= c.peerRead.readThrough ||
                        c.peerRead.extra.any(
                          (r) => e.msgId >= r.first && e.msgId <= r.last,
                        )
                    ? '已读'
                    : '已发送',
                style: const TextStyle(color: muted, fontSize: 9),
              ),
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: mine
            ? [
                const SizedBox(width: 45),
                body,
                const SizedBox(width: 10),
                Avatar(name, size: 34),
              ]
            : [
                Avatar(name, size: 34),
                const SizedBox(width: 10),
                body,
                const SizedBox(width: 45),
              ],
      ),
    );
  }
}
