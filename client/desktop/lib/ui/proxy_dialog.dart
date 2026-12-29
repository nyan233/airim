import 'package:material_ui/material_ui.dart';

import '../core/desktop_proxy.dart';
import '../generated/client/bindings.pb.dart';
import '../l10n/strings.dart';
import 'account_page.dart';
import 'proxy_scope.dart';
import 'theme.dart';

Future<void> showProxySettings(BuildContext context) async {
  final scope = ProxyScope.of(context);
  if (scope == null) return;
  final saved = await openAccountPage<bool>(
    context,
    (_) => const _ProxyDialog(),
  );
  if (!context.mounted || saved == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      width: 300,
      duration: const Duration(seconds: 2),
      content: Text(
        saved ? context.l10n.proxyEnabled : context.l10n.proxyDisabled,
      ),
    ),
  );
}

class ProxyButton extends StatelessWidget {
  final bool busy;
  const ProxyButton({super.key, this.busy = false});

  @override
  Widget build(BuildContext context) {
    final proxy = ProxyScope.of(context)?.notifier;
    if (proxy == null) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: busy ? null : () => showProxySettings(context),
      icon: Icon(
        proxy.value.enabled ? Icons.vpn_lock : Icons.lan_outlined,
        size: 18,
      ),
      label: Text(context.l10n.proxy),
    );
  }
}

enum _Status { idle, testing, reached, unreachable, saving, failed }

class _ProxyDialog extends StatefulWidget {
  const _ProxyDialog();
  @override
  State<_ProxyDialog> createState() => _ProxyDialogState();
}

class _ProxyDialogState extends State<_ProxyDialog> {
  final form = GlobalKey<FormState>();
  late final TextEditingController host;
  late final TextEditingController port;
  late bool enabled;
  bool ready = false;
  _Status status = _Status.idle;
  bool get busy => status == _Status.saving || status == _Status.testing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ready) return;
    final saved = ProxyScope.of(context)!.notifier!.value;
    host = TextEditingController(text: saved.host);
    port = TextEditingController(text: saved.port.toString());
    enabled = saved.enabled;
    ready = true;
  }

  @override
  void dispose() {
    host.dispose();
    port.dispose();
    super.dispose();
  }

  void edited(String _) {
    if (status != _Status.idle) setState(() => status = _Status.idle);
  }

  Future<void> submit({bool test = false}) async {
    if (busy || (enabled && !form.currentState!.validate())) return;
    final scope = ProxyScope.of(context)!;
    final proxy = scope.notifier!;
    final next = enabled
        ? ProxySettings.manual(host.text, port.text)
        : proxy.value.disabled();
    setState(() => status = test ? _Status.testing : _Status.saving);
    try {
      if (test) {
        await scope.core!.invoke(
          'runtime/TestProxy',
          RuntimeProxy(address: next.address),
        );
        if (mounted) setState(() => status = _Status.reached);
      } else {
        await proxy.save(next, scope.core);
        if (mounted) Navigator.pop(context, enabled);
      }
    } catch (_) {
      if (mounted) {
        setState(() => status = test ? _Status.unreachable : _Status.failed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.l10n;
    final canTest = ProxyScope.of(context)?.core != null;
    final feedback = switch (status) {
      _Status.idle => null,
      _Status.testing => text.proxyTesting,
      _Status.reached => text.proxyPassed,
      _Status.unreachable => text.proxyFailed,
      _Status.saving => text.saving,
      _Status.failed => text.proxySaveFailed,
    };
    final color = status == _Status.reached
        ? context.air.brand
        : busy
        ? context.air.muted
        : Theme.of(context).colorScheme.error;
    return PopScope(
      canPop: status != _Status.saving,
      child: AccountPage(
        scrollable: true,
        title: Text(text.proxyTitle),
        content: SizedBox(
          width: 410,
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(text.proxyOn),
                  value: enabled,
                  onChanged: busy
                      ? null
                      : (value) {
                          setState(() {
                            enabled = value;
                            status = _Status.idle;
                          });
                          if (!value) form.currentState!.validate();
                        },
                ),
                Text(
                  text.proxyHint,
                  style: TextStyle(color: context.air.muted, fontSize: 14),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        key: const ValueKey('proxy-host'),
                        controller: host,
                        enabled: enabled && !busy,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        onChanged: edited,
                        decoration: InputDecoration(labelText: text.proxyHost),
                        validator: (value) =>
                            enabled &&
                                ProxySettings.parseHost(value ?? '') == null
                            ? text.proxyInvalidHost
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const ValueKey('proxy-port'),
                        controller: port,
                        enabled: enabled && !busy,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => submit(),
                        onChanged: edited,
                        decoration: InputDecoration(labelText: text.proxyPort),
                        validator: (value) =>
                            enabled &&
                                ProxySettings.parsePort(value ?? '') == null
                            ? text.proxyInvalidPort
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: feedback != null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (busy)
                        const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Icon(
                          feedback == null
                              ? Icons.info_outline
                              : status == _Status.reached
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          size: 18,
                          color: feedback == null ? context.air.muted : color,
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feedback ?? text.proxyAuthHint,
                          style: TextStyle(
                            fontSize: 13,
                            color: feedback == null ? context.air.muted : color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (canTest)
            TextButton(
              onPressed: enabled && !busy ? () => submit(test: true) : null,
              child: Text(text.proxyTest),
            ),
          TextButton(
            onPressed: status == _Status.saving
                ? null
                : () => Navigator.pop(context),
            child: Text(text.cancel),
          ),
          FilledButton(
            onPressed: busy ? null : () => submit(),
            child: Text(text.proxySave),
          ),
        ],
      ),
    );
  }
}
