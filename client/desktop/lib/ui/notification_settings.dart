import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/notification_content.dart';
import '../l10n/strings.dart';
import 'account_page.dart';

Future<void> showNotificationSettings(BuildContext context, ChatModel m) async {
  final n = m.notifications!;
  final settings = n.endpoint;
  final host = n.platform;
  await openAccountPage<void>(
    context,
    (context) => ListenableBuilder(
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
        return AccountPage(
          scrollable: true,

          title: Text(l.notifySettings),
          content: SizedBox(
            width: 392,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (host.isAndroid)
                  _AndroidNotificationGuide(model: m)
                else ...[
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
                ],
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.notifyPause),
                  subtitle: Text(l.notifyPauseHint, style: hint),
                  value: settings.paused,
                  onChanged: n.pause,
                ),
                if (host.isAndroid)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.notifyHideCaller),
                    subtitle: Text(l.notifyHideCallerHint, style: hint),
                    value: settings.hideCaller,
                    onChanged: n.hideCaller,
                  ),
                if (!host.isAndroid && (Platform.isWindows || Platform.isMacOS))
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.notifyBackground),
                    subtitle: Text(
                      !n.trayReady
                          ? l.notifyStayFailed
                          : Platform.isWindows
                          ? l.notifyTrayHint
                          : l.notifyMenuBarHint,
                      style: hint,
                    ),
                    value: n.trayReady && settings.resident,
                    onChanged: n.trayReady ? n.stayResident : null,
                  ),
                if (host.isAndroid || !Platform.isWindows) ...[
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
                  if (!host.isAndroid || settings.firebase.configured)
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
        );
      },
    ),
  );
}

class _AndroidNotificationGuide extends StatefulWidget {
  const _AndroidNotificationGuide({required this.model});
  final ChatModel model;

  @override
  State<_AndroidNotificationGuide> createState() =>
      _AndroidNotificationGuideState();
}

class _AndroidNotificationGuideState extends State<_AndroidNotificationGuide> {
  bool busy = false;
  String? error;

  Future<void> run(Future<void> Function() action, String failure) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => error = failure);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.model.notifications!;
    final host = n.platform;
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final openPermissionSettings = n.endpoint.prompted;
    final requestBattery =
        host.batteryExempt == false && !n.endpoint.firebase.configured;

    Widget entry(
      IconData icon,
      String title,
      String hint,
      Future<void> Function() open,
    ) => ListTile(
      contentPadding: EdgeInsets.zero,
      minLeadingWidth: 24,
      horizontalTitleGap: 12,
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      subtitle: Text(hint, style: Theme.of(context).textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: busy ? null : () => run(open, l.notifySettingsFailed),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        entry(
          host.allowed
              ? Icons.notifications_active_outlined
              : Icons.notifications_off_outlined,
          !host.ready
              ? l.notifyUnavailable
              : host.allowed
              ? l.notifyPermissionOn
              : l.notifyDenied,
          host.disabledChannels.isNotEmpty
              ? l.notifyChannels
              : l.notifySharedHint,
          host.openSettings,
        ),
        if (!host.allowed && host.ready)
          FilledButton(
            onPressed: busy
                ? null
                : () => run(
                    openPermissionSettings
                        ? host.openSettings
                        : () => n.refresh(request: true),
                    l.notifySettingsFailed,
                  ),
            child: Text(
              openPermissionSettings ? l.notifyOpenSettings : l.notifyAllow,
            ),
          ),
        entry(
          Icons.phone_android_outlined,
          l.notifyAlerts,
          host.allowed && !host.alertsEnabled
              ? l.notifyAlertsOff
              : l.notifyAlertsHint,
          host.allowed ? host.openAlertSettings : host.openSettings,
        ),
        if (host.fullScreenAllowed != null)
          entry(
            Icons.phone_in_talk_outlined,
            l.notifyLockCall,
            !host.fullScreenAllowed!
                ? l.notifyLockCallOff
                : host.quietMode
                ? l.notifyLockCallQuiet
                : l.notifyLockCallOn,
            host.openFullScreenSettings,
          ),
        if (host.xiaomiCallSettings)
          entry(
            Icons.lock_outline,
            l.notifyXiaomiCalls,
            l.notifyXiaomiCallsHint,
            host.openXiaomiCallSettings,
          ),
        entry(
          Icons.battery_saver_outlined,
          l.notifyBattery,
          host.batteryExempt == true
              ? l.notifyBatteryExempt
              : requestBattery
              ? l.notifyBatteryRequest
              : l.notifyBatteryHint,
          () => host.openBatterySettings(request: requestBattery),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed:
              busy || n.endpoint.paused || !host.canShowKind(NoticeKind.test)
              ? null
              : () => run(
                  () => n.previewAlert(widget.model),
                  l.notifyUnavailable,
                ),
          icon: const Icon(Icons.send_outlined, size: 18),
          label: Text(l.notifyPreview),
        ),
        if (error != null) Text(error!, style: TextStyle(color: colors.error)),
      ],
    );
  }
}
