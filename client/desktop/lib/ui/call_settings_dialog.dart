import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/call_settings.dart';
import '../l10n/strings.dart';

Future<void> showCallSettings(
  BuildContext context,
  CallSettings settings,
) async {
  var zero = settings.zeroPlayoutDelay;
  var preset = settings.preset;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final l = context.l10n;
        final active = settings.activeZeroPlayoutDelay;
        return AlertDialog(
          scrollable: true,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          title: Text(l.callVideoSettings),
          content: SizedBox(
            width: 360,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.callLowLatency),
                  subtitle: const Text('zeroPlayoutDelay'),
                  value: zero,
                  onChanged: (on) => update(() => zero = on),
                ),
                Text(l.callLowLatencyHint),
                if (active != null && active != zero)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l.callRestart,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Divider(height: 32),
                Text(
                  l.callCameraTarget,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                DropdownButton<VideoPreset>(
                  value: preset,
                  isExpanded: true,
                  items: [
                    for (final p in VideoPreset.values)
                      DropdownMenuItem(value: p, child: Text(p.label)),
                  ],
                  onChanged: (p) {
                    if (p != null) update(() => preset = p);
                  },
                ),
                Text(l.callCameraHint),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.ok),
            ),
          ],
        );
      },
    ),
  );
  if (confirmed != true) return;
  try {
    await settings.save(zeroPlayoutDelay: zero, preset: preset);
    if (settings.activeZeroPlayoutDelay == null ||
        settings.activeZeroPlayoutDelay == zero) {
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.callRestart)));
    }
  } on FileSystemException {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.callSaveFailed)));
    }
  }
}
