import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

Future<String?> showCreateGroupDialog(
  BuildContext context, {
  bool mobile = false,
}) => showDialog<String>(
  context: context,
  useRootNavigator: !mobile,
  builder: (_) => _AddDialog(mobile: mobile),
);

Future<bool?> confirmShellLogout(BuildContext context, {bool mobile = false}) =>
    showDialog<bool>(
      context: context,
      useRootNavigator: !mobile,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.signOutQuestion),
        content: Text(context.l10n.signOutHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            style: mobile
                ? FilledButton.styleFrom(minimumSize: const Size(64, 48))
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.signOut),
          ),
        ],
      ),
    );

class _AddDialog extends StatefulWidget {
  final bool mobile;

  const _AddDialog({required this.mobile});

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void submit() {
    final value = controller.text.trim();
    if (value.isNotEmpty) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: widget.mobile,
    title: Text(context.l10n.startGroup),
    content: SizedBox(
      width: 330,
      child: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: context.l10n.groupName),
        onSubmitted: (_) => submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        style: widget.mobile
            ? FilledButton.styleFrom(minimumSize: const Size(64, 48))
            : null,
        onPressed: submit,
        child: Text(context.l10n.ok),
      ),
    ],
  );
}
