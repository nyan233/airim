import 'package:material_ui/material_ui.dart';

import '../core/media_transfers.dart' show newMessageId;
import '../core/social.dart';
import '../generated/bot/api.pb.dart' as bot;
import '../l10n/strings.dart';
import 'social_sheet.dart';
import 'theme.dart';

String receiveLabel(BuildContext context, bot.ReceiveMode mode) =>
    switch (mode) {
      bot.ReceiveMode.ALL => context.l10n.readAll,
      bot.ReceiveMode.MENTION => context.l10n.mentionsOnly,
      _ => context.l10n.noBotMessages,
    };

class BotPermissions extends StatefulWidget {
  final SocialSession api;
  final bot.Bot info;
  final String group, target, invitation;
  final bot.Installation? installed;
  const BotPermissions({
    super.key,
    required this.api,
    required this.info,
    required this.group,
    required this.target,
    this.invitation = '',
    this.installed,
  });
  @override
  State<BotPermissions> createState() => _BotPermissionsState();
}

class _BotPermissionsState extends State<BotPermissions> {
  late bot.ReceiveMode mode =
      widget.installed?.receiveMode ?? bot.ReceiveMode.MENTION;
  late bool activeSend = widget.installed?.canSendMessage ?? false;
  final ids = <(bot.ReceiveMode, bool), String>{};
  bool busy = false;
  String? error;
  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final installed = await widget.api.save(
        bot.InstallRequest(
          installationId: widget.installed?.installationId,
          botId: widget.info.botId,
          invitationCode: widget.invitation,
          groupId: widget.group,
          receiveMode: mode,
          canSendMessage: activeSend,
          requestId: ids.putIfAbsent((mode, activeSend), newMessageId),
        ),
      );
      if (mounted) Navigator.pop(context, installed);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = context.l10n.errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.info;
    return SocialSheet(
      title: widget.installed == null
          ? context.l10n.addBot
          : context.l10n.botPermissions,
      height: 548,
      busy: busy,
      error: error,
      actions: [
        TextButton(
          onPressed: () => Navigator.maybePop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: busy ? null : submit,
          child: Text(
            widget.installed == null
                ? context.l10n.confirmAdd
                : context.l10n.savePermissions,
          ),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        children: [
          Row(
            children: [
              Avatar(b.name, url: b.avatarUrl, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '@${b.username} · ${b.merchant}',
                      style: TextStyle(color: context.air.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (b.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(b.description),
            ),
          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 10),
          Text(
            context.l10n.permissionScope(widget.target),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.botPrivacy(b.merchant),
            style: TextStyle(color: context.air.muted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          RadioGroup<bot.ReceiveMode>(
            groupValue: mode,
            onChanged: (v) {
              if (v != null) setState(() => mode = v);
            },
            child: Column(
              children: [
                for (final option in [
                  bot.ReceiveMode.NONE,
                  bot.ReceiveMode.MENTION,
                  if (b.canReadAll) bot.ReceiveMode.ALL,
                ])
                  RadioListTile<bot.ReceiveMode>(
                    contentPadding: EdgeInsets.zero,
                    value: option,
                    title: Text(receiveLabel(context, option)),
                    dense: true,
                  ),
              ],
            ),
          ),
          if (b.canSendMessage)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.allowBotSend),
              value: activeSend,
              onChanged: (v) => setState(() => activeSend = v),
            ),
          if (widget.group.isNotEmpty)
            Text(
              context.l10n.groupBotAdmins,
              style: TextStyle(color: context.air.muted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}
