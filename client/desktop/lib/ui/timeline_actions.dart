part of 'timeline.dart';

void _notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String text,
  String button,
) async =>
    await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(button),
          ),
        ],
      ),
    ) ??
    false;

Widget _empty(String text, VoidCallback retry) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
  child: Column(
    children: [
      const Icon(Icons.camera_outlined, color: muted, size: 38),
      const SizedBox(height: 16),
      Text(text, style: const TextStyle(color: muted)),
      TextButton.icon(
        onPressed: retry,
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text('重新加载'),
      ),
    ],
  ),
);
