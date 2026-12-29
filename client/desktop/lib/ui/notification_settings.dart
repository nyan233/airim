import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../l10n/strings.dart';

Future<void> showNotificationSettings(BuildContext context, ChatModel m) async {
  final n = m.notifications!;
  final settings = n.endpoint;
  final host = n.platform;
  await showDialog<void>(
    context: context,
    builder: (context) => ListenableBuilder(
      listenable: Listenable.merge([m, settings]),
      builder: (context, _) {
        final l = context.l10n;
        final remote = !settings.firebase.configured
            ? l.notifyUnconfigured
            : settings.pending && settings.remote
            ? l.notifyPending
            : settings.ready
            ? l.notifyReady
            : settings.failed && settings.remote
            ? l.notifyUnavailable
            : l.notifyDisabled;
        final hint = Theme.of(context).textTheme.bodySmall;
        return AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          title: Text(l.notifySettings),
          content: SizedBox(
            width: 392,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    host.allowed
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                  ),
                  title: Text(
                    !host.ready
                        ? l.notifyUnavailable
                        : host.allowed
                        ? l.notifyGranted
                        : l.notifyDenied,
                  ),
                  subtitle: Text(
                    host.disabledChannels.isNotEmpty
                        ? l.notifyChannels
                        : l.notifyAllow,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (!host.allowed && host.ready && !Platform.isWindows)
                      FilledButton(
                        onPressed: () => n.refresh(request: true),
                        child: Text(l.notifyAllow),
                      ),
                    TextButton(
                      onPressed: () async {
                        try {
                          await host.openSettings();
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l.notifyUnavailable)),
                            );
                          }
                        }
                      },
                      child: Text(l.notifyOpenSettings),
                    ),
                  ],
                ),
                const Divider(height: 24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    m.online
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                  ),
                  title: const Text('MQTT'),
                  trailing: Text(m.online ? l.online : l.offline),
                ),
                if (Platform.isAndroid) Text(l.notifyResident, style: hint),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.notifyPause),
                  subtitle: Text(l.notifyPauseHint, style: hint),
                  value: settings.paused,
                  onChanged: n.pause,
                ),
                if (Platform.isWindows || Platform.isMacOS)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.notifyBackground),
                    subtitle: n.trayReady ? null : Text(l.notifyStayFailed),
                    value: n.trayReady && settings.resident,
                    onChanged: n.trayReady ? n.stayResident : null,
                  ),
                if (!Platform.isWindows) ...[
                  const Divider(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.notifyRemote),
                    subtitle: Text(remote),
                    value: settings.remote && settings.firebase.configured,
                    onChanged:
                        settings.firebase.configured &&
                            (settings.remote ||
                                host.allowed && !settings.paused)
                        ? (enabled) => settings.update(enableRemote: enabled)
                        : null,
                  ),
                  Text(l.notifyPrivacy, style: hint),
                ],
                if (settings.failed) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.notifySyncFailed,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  TextButton(
                    onPressed: () => n.refresh(),
                    child: Text(l.retry),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: Navigator.of(context).pop,
              child: Text(l.close),
            ),
          ],
        );
      },
    ),
  );
}
