import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../l10n/strings.dart';
import 'appearance.dart';
import 'language.dart';
import 'proxy_dialog.dart';
import 'proxy_scope.dart';
import 'theme.dart';

class LoginPage extends StatefulWidget {
  final ChatModel model;
  final Future<void> Function()? switchAccount;
  const LoginPage({super.key, required this.model, this.switchAccount});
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
  bool showValidation = false;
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
    if (widget.model.busy) return;
    if (!(form.currentState?.validate() ?? false)) {
      setState(() => showValidation = true);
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
    final compact = MediaQuery.sizeOf(context).width < 480;
    final busy = widget.model.busy;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [context.air.mint, context.air.chat, context.air.selected],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(compact ? 12 : 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 404),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: context.air.line),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x10054d34),
                        blurRadius: 60,
                        offset: Offset(0, 18),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 18 : 30),
                    child: AutofillGroup(
                      child: Form(
                        key: form,
                        autovalidateMode: showValidation
                            ? AutovalidateMode.always
                            : AutovalidateMode.disabled,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Row(
                              children: [
                                Brand(size: 33),
                                SizedBox(width: 12),
                                Text(
                                  'AirIM',
                                  style: TextStyle(
                                    fontSize: 24,
                                    letterSpacing: -.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Spacer(),
                                AppearanceButton(),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Text(
                              register
                                  ? context.l10n.createAccount
                                  : context.l10n.signInTitle,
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
                              validator: (value) => (value ?? '').trim().isEmpty
                                  ? context.l10n.enterAccount
                                  : null,
                              decoration: InputDecoration(
                                labelText: context.l10n.account,
                              ),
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
                              onFieldSubmitted: register
                                  ? null
                                  : (_) => submit(),
                              validator: (value) => (value ?? '').isEmpty
                                  ? context.l10n.enterPassword
                                  : null,
                              decoration: InputDecoration(
                                labelText: context.l10n.password,
                                suffixIcon: IconButton(
                                  onPressed: busy
                                      ? null
                                      : () => setState(
                                          () => showPassword = !showPassword,
                                        ),
                                  tooltip: showPassword
                                      ? context.l10n.hidePassword
                                      : context.l10n.showPassword,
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
                                decoration: InputDecoration(
                                  labelText: context.l10n.optionalName,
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
                                  if (code.isEmpty) {
                                    return context.l10n.enterInvitationCode;
                                  }
                                  if (!invitationPattern.hasMatch(code)) {
                                    return context.l10n.invalidInvitationFormat;
                                  }
                                  return null;
                                },
                                decoration: InputDecoration(
                                  labelText: context.l10n.invitationCode,
                                ),
                              ),
                            ],
                            if (widget.model.error != null)
                              Semantics(
                                liveRegion: true,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    context.l10n.errorText(
                                      widget.model.error!,
                                      action: register
                                          ? ErrorAction.register
                                          : ErrorAction.login,
                                    ),
                                    style: TextStyle(
                                      color: colors.error,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: busy ? null : submit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                              ),
                              child: Text(
                                busy
                                    ? context.l10n.connecting
                                    : register
                                    ? context.l10n.registerAndSignIn
                                    : context.l10n.signIn,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      register = !register;
                                      showValidation = false;
                                      showPassword = false;
                                      widget.model.dismissError();
                                    }),
                              child: Text(
                                register
                                    ? context.l10n.backToSignIn
                                    : context.l10n.goToRegister,
                              ),
                            ),
                            if (widget.switchAccount != null ||
                                LanguageScope.of(context)?.onChanged != null ||
                                ProxyScope.of(context) != null)
                              const Divider(height: 20),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const LanguageButton(),
                                if (ProxyScope.of(context) != null)
                                  ProxyButton(busy: busy),
                                if (widget.switchAccount != null)
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : widget.switchAccount,
                                    child: Text(context.l10n.switchAccount),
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
      ),
    );
  }
}
