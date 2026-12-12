import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';

import 'theme.dart';

class LoginPage extends StatefulWidget {
  final ChatModel model;
  final String gateway;
  final Future<void> Function()? changeServer;
  final Future<void> Function()? switchAccount;
  const LoginPage({
    super.key,
    required this.model,
    required this.gateway,
    this.changeServer,
    this.switchAccount,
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
                    if (widget.switchAccount != null)
                      TextButton.icon(
                        onPressed: widget.model.busy
                            ? null
                            : widget.switchAccount,
                        icon: const Icon(Icons.switch_account_outlined),
                        label: const Text('切换账号'),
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
