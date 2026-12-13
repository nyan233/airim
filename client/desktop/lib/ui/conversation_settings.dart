import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/key/api.pb.dart' as k;
import 'theme.dart';
import 'adaptive_dialog.dart';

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
      error = e.toString();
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
      error = e.toString();
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> verify(k.Bundle device) async {
    final code = m.privacy.securityCode(device);
    final accepted = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) => AlertDialog(
        title: const Text('核对设备安全码'),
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
                const Text(
                  '双方打开对应设备的安全码，通过当面或独立可信渠道比对一致后，再标记为已核对。不要仅依赖本会话中发送的截图。',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('暂不核对'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('已确认一致'),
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
      title: const Text('会话与隐私'),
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
                title: const Text('共享已读回执'),
                subtitle: const Text(
                  '双方开启后，才会显示对方的已读状态。',
                  style: TextStyle(fontSize: 12),
                ),
                value: shared,
                onChanged: loading || busy
                    ? null
                    : (v) => action(() => m.shareReceipts(c, v)),
              ),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                '端到端加密 · 接收设备',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                '私密消息（含附件和链接）只发送给选中的在线设备，本机保存加密副本。此功能仅用于单聊，目前不具备前向保密。',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              if (loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (!loading && error == null && devices.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('对方尚未发布设备密钥，请对方登录新版客户端。'),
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
                          '${device.online ? '在线' : '离线'} · ${m.privacy.changed(device)
                              ? '身份已变化，暂停发送'
                              : m.privacy.verified(device)
                              ? '已人工核对'
                              : '尚未人工核对'}',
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
                        label: const Text('查看 / 核对安全码'),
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
          child: const Text('刷新设备'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
        FilledButton(
          onPressed: loading || busy || selected.isEmpty
              ? null
              : () => Navigator.pop(context, selected),
          child: const Text('使用所选设备私密发送'),
        ),
      ],
    );
  }
}
