import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/key/api.pb.dart' as k;
import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'progress_ring.dart';
import 'theme.dart';

Future<void> showChatDefaults(BuildContext context, ChatModel model) =>
    showDialog<void>(
      context: context,
      useRootNavigator: !usesMobileLayout(context),
      builder: (_) => ConversationSettings(model: model),
    );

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
  final ConversationState? conversation;
  final Set<String> selected;
  const ConversationSettings({
    super.key,
    required this.model,
    this.conversation,
    this.selected = const {},
  });
  @override
  State<ConversationSettings> createState() => _ConversationSettingsState();
}

class _ConversationSettingsState extends State<ConversationSettings> {
  bool loading = true, ready = false, busy = false;
  String? error;
  List<k.Bundle> devices = [];
  late Set<String> selected = {...widget.selected};
  ChatModel get m => widget.model;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    error = null;
    ready = false;
    devices = [];
    final c = widget.conversation;
    try {
      if (c == null) {
        await m.loadChatDefaults();
        ready = true;
      } else {
        await m.loadPreferences(c);
        ready = true;
        if (mounted) devices = await m.privacy.devices(m.state, c.peerId);
      }
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> action(Future<void> Function() work) async {
    if (busy) return;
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
    final c = widget.conversation;
    final p = c == null
        ? null
        : m.preferences[conversationKey(c.peerId, c.groupId)];
    final shared = c == null
        ? m.chatDefaults?.shareReadReceipts
        : p?.shareReadReceipts;
    final encrypted = c == null ? m.chatDefaults?.e2ee : p?.e2ee;
    final l = context.l10n;
    final enabled = ready && !busy && !loading;
    String hint(String text, bool? custom) => custom == null
        ? text
        : '${custom ? l.customChatSetting : l.usingChatDefault} · $text';
    return PopScope(
      canPop: !busy,
      child: AdaptiveDialog(
        title: Text(c == null ? l.chatDefaults : l.chatPrivacy),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (c == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      l.chatDefaultsHint,
                      style: TextStyle(color: context.air.muted),
                    ),
                  ),
                if (loading) ProgressRing(label: l.loading),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                SwitchListTile(
                  key: const ValueKey('read-receipts-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.shareReceipts),
                  subtitle: Text(
                    hint(l.receiptHint, p?.shareReadReceiptsOverridden),
                    style: TextStyle(fontSize: 12),
                  ),
                  value: shared ?? false,
                  onChanged: !enabled
                      ? null
                      : (v) => action(
                          () => c == null
                              ? m.setChatDefaults(share: v)
                              : m.setChatPrivacy(c, share: v),
                        ),
                ),
                if (c != null && p?.shareReadReceiptsOverridden == true)
                  TextButton(
                    key: const ValueKey('inherit-receipts'),
                    onPressed: !enabled
                        ? null
                        : () => action(
                            () => m.setChatPrivacy(c, inheritShare: true),
                          ),
                    child: Text(l.inheritChatDefault),
                  ),
                SwitchListTile(
                  key: const ValueKey('e2ee-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.encrypted),
                  subtitle: Text(
                    hint(l.autoPrivateHint, p?.e2eeOverridden),
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: encrypted ?? false,
                  onChanged: !enabled
                      ? null
                      : (v) => action(
                          () => c == null
                              ? m.setChatDefaults(e2ee: v)
                              : m.setChatPrivacy(c, e2ee: v),
                        ),
                ),
                if (c != null && p?.e2eeOverridden == true)
                  TextButton(
                    key: const ValueKey('inherit-e2ee'),
                    onPressed: !enabled
                        ? null
                        : () => action(
                            () => m.setChatPrivacy(c, inheritE2ee: true),
                          ),
                    child: Text(l.inheritChatDefault),
                  ),
                if (c != null) ...[
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.recipientDevices,
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n.privateHint,
                    style: TextStyle(color: context.air.muted, fontSize: 12),
                  ),
                  if (widget.selected.isNotEmpty && encrypted == true)
                    TextButton(
                      onPressed: !enabled
                          ? null
                          : () => Navigator.pop(context, <String>{}),
                      child: Text(l.autoPrivate),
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
                        border: Border.all(color: context.air.line),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          CheckboxListTile(
                            value: selected.contains(device.deviceId),
                            onChanged:
                                busy ||
                                    (!selected.contains(device.deviceId) &&
                                        (!device.online ||
                                            m.privacy.changed(device)))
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
                                    : context.air.muted,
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
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (c != null || error != null)
            TextButton(
              onPressed: busy || loading
                  ? null
                  : () {
                      setState(() => loading = true);
                      load();
                    },
              child: Text(c == null ? l.retry : l.refreshDevices),
            ),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(context.l10n.close),
          ),
          if (c != null)
            FilledButton(
              onPressed:
                  !enabled ||
                      selected.isEmpty ||
                      !selected.every(
                        (id) => devices.any(
                          (d) =>
                              d.deviceId == id &&
                              d.online &&
                              !m.privacy.changed(d),
                        ),
                      )
                  ? null
                  : () => action(() async {
                      if (encrypted != true) {
                        await m.setChatPrivacy(c, e2ee: true);
                      }
                      if (context.mounted) Navigator.pop(context, selected);
                    }),
              child: Text(context.l10n.usePrivate),
            ),
        ],
      ),
    );
  }
}
