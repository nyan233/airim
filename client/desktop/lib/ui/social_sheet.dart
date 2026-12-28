import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'progress_ring.dart';
import 'theme.dart';

class SocialSheet extends StatelessWidget {
  final String title;
  final Widget child;
  final bool busy;
  final String? error;
  final List<Widget> actions;
  final double height;
  const SocialSheet({
    super.key,
    required this.title,
    required this.child,
    this.busy = false,
    this.error,
    this.actions = const [],
    this.height = 500,
  });
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      backgroundColor: context.air.surface,
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 456,
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (busy) ProgressRing(label: context.l10n.loading),
                  IconButton(
                    tooltip: context.l10n.close,
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: busy ? null : () => Navigator.maybePop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 2),
            Expanded(
              child: IgnorePointer(ignoring: busy, child: child),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                child: Text(
                  error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 13,
                  ),
                ),
              ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IgnorePointer(
                    ignoring: busy,
                    child: OverflowBar(
                      spacing: 6,
                      overflowSpacing: 4,
                      children: actions,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class SocialHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const SocialHint(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: context.air.muted, size: 32),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.air.muted, height: 1.55),
          ),
        ],
      ),
    ),
  );
}

Future<bool> confirmSocial(
  BuildContext context,
  String title,
  String body,
  String confirm,
) async =>
    await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;
