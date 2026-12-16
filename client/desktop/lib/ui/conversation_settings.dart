import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/key/api.pb.dart' as k;
import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'theme.dart';

Future<Set<String>?> showConversationSettings(
  BuildContext context,
  ChatModel model,
  ConversationState conversation,
  Set<String> selected, {
  bool useRootNavigator = true,
}) => showDialog<Set<String>>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (_) => ConversationSettings(
    model: model,
    conversation: conversation,
    selected: selected,
  ),
);

class ConversationSettings extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final Set<String> selected;
  const ConversationSettings({
    super.key,
    required this.model,
    required this.conversation,
    required this.selected,
  });
  @override
  State<ConversationSettings> createState() => _ConversationSettingsState();
}

class _ConversationSettingsState extends State<ConversationSettings> {
  bool loading = true, busy = false;
  String? error;
  List<k.Bundle> devices = [];
  late Set<String> selected = {...widget.selected};
  ChatModel get m => widget.model;
  ConversationState get c => widget.conversation;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    error = null;
    try {
      await m.loadPreferences(c);
      devices = await m.privacy.devices(m.state, c.peerId);
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> action(Future<void> Function() work) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> verify(k.Bundle device) async {
    final code = m.privacy.securityCode(device);
    final accepted = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.verifyCode),
        content: SizedBox(
          width: 350,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QrImageView(data: 'airim-identity-v1:$code', size: 180),
                const SizedBox(height: 12),
                SelectableText(
                  code,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
                ),
                const SizedBox(height: 16),
                Text(
                  context.l10n.verifyCodeHelp,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.verifyLater),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.codesMatch),
          ),
        ],
      ),
    );
    if (accepted == true) await action(() => m.privacy.trust(device, true));
  }

  @override
  Widget build(BuildContext context) {
    final shared =
        m
            .preferences[conversationKey(c.peerId, c.groupId)]
            ?.shareReadReceipts ??
        false;
    return AdaptiveDialog(
      title: Text(context.l10n.chatPrivacy),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                key: const ValueKey('read-receipts-switch'),
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.shareReceipts),
                subtitle: Text(
                  context.l10n.receiptHint,
                  style: TextStyle(fontSize: 12),
                ),
                value: shared,
                onChanged: loading || busy
                    ? null
                    : (v) => action(() => m.shareReceipts(c, v)),
              ),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                context.l10n.recipientDevices,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.privateHint,
                style: TextStyle(color: muted, fontSize: 12),
              ),
              if (loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (!loading && error == null && devices.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(context.l10n.noDeviceKeys),
                ),
              for (final device in devices)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: chromeLine),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      CheckboxListTile(
                        value: selected.contains(device.deviceId),
                        onChanged:
                            busy || !device.online || m.privacy.changed(device)
                            ? null
                            : (v) => setState(() {
                                if (v == true) {
                                  selected.add(device.deviceId);
                                } else {
                                  selected.remove(device.deviceId);
                                }
                              }),
                        title: Text(
                          device.deviceId,
                          style: const TextStyle(fontSize: 12),
                        ),
                        subtitle: Text(
                          '${device.online ? context.l10n.deviceOnline : context.l10n.deviceOffline} · ${m.privacy.changed(device)
                              ? context.l10n.identityChanged
                              : m.privacy.verified(device)
                              ? context.l10n.verified
                              : context.l10n.unverified}',
                          style: TextStyle(
                            fontSize: 11,
                            color: m.privacy.changed(device)
                                ? Colors.red
                                : muted,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: busy ? null : () => verify(device),
                        icon: const Icon(Icons.qr_code, size: 17),
                        label: Text(context.l10n.viewCode),
                      ),
                    ],
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy || loading
              ? null
              : () {
                  setState(() => loading = true);
                  load();
                },
          child: Text(context.l10n.refreshDevices),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.close),
        ),
        FilledButton(
          onPressed: loading || busy || selected.isEmpty
              ? null
              : () => Navigator.pop(context, selected),
          child: Text(context.l10n.usePrivate),
        ),
      ],
    );
  }
}
