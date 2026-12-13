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
  static final invitationPattern = RegExp(r'^[0-9a-fA-F]{16}$');
  final account = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final invitationCode = TextEditingController();
  final form = GlobalKey<FormState>();
  bool register = false;
  bool showPassword = false;
  @override
  void dispose() {
    account.dispose();
    password.dispose();
    name.dispose();
    invitationCode.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.model.busy || !(form.currentState?.validate() ?? false)) {
      return;
    }
    final ok = await widget.model.run(
      () => widget.model.authenticate(
        account.text.trim(),
        password.text,
        name.text.trim(),
        register,
        invitationCode: register ? invitationCode.text : null,
      ),
    );
    if (ok && mounted) {
      password.clear();
      invitationCode.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.model.busy;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 416),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: chromeLine),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: AutofillGroup(
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Brand(size: 38),
                              SizedBox(width: 12),
                              Text(
                                'AirIM',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Text(
                            register ? '创建你的账号' : '登录 AirIM',
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 22),
                          TextFormField(
                            controller: account,
                            enabled: !busy,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            validator: (value) =>
                                (value ?? '').trim().isEmpty ? '请输入账号' : null,
                            decoration: const InputDecoration(labelText: '账号'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: password,
                            enabled: !busy,
                            obscureText: !showPassword,
                            autofillHints: [
                              register
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            textInputAction: register
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onFieldSubmitted: register ? null : (_) => submit(),
                            validator: (value) =>
                                (value ?? '').isEmpty ? '请输入密码' : null,
                            decoration: InputDecoration(
                              labelText: '密码',
                              suffixIcon: IconButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(
                                        () => showPassword = !showPassword,
                                      ),
                                tooltip: showPassword ? '隐藏密码' : '显示密码',
                                icon: Icon(
                                  showPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                          ),
                          if (register) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: name,
                              enabled: !busy,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: '昵称（可选）',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: invitationCode,
                              enabled: !busy,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => submit(),
                              validator: (value) {
                                final code = (value ?? '').trim();
                                if (code.isEmpty) return '请输入邀请码';
                                if (!invitationPattern.hasMatch(code)) {
                                  return '邀请码须为 16 位十六进制字符';
                                }
                                return null;
                              },
                              decoration: const InputDecoration(
                                labelText: '邀请码',
                              ),
                            ),
                          ],
                          if (widget.model.error != null)
                            Semantics(
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  widget.model.error!,
                                  style: TextStyle(
                                    color: colors.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: busy ? null : submit,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(42),
                            ),
                            child: Text(
                              busy
                                  ? '正在连接…'
                                  : register
                                  ? '注册并登录'
                                  : '登录',
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    register = !register;
                                    showPassword = false;
                                    widget.model.dismissError();
                                  }),
                            child: Text(register ? '已有账号？返回登录' : '还没有账号？立即注册'),
                          ),
                          const Divider(height: 20),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: busy ? null : widget.changeServer,
                                icon: const Icon(Icons.dns_outlined, size: 16),
                                label: Text(
                                  widget.gateway,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              if (widget.switchAccount != null)
                                TextButton(
                                  onPressed: busy ? null : widget.switchAccount,
                                  child: const Text('切换账号'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
