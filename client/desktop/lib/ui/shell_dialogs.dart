import 'package:material_ui/material_ui.dart';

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
        title: const Text('退出当前账号？'),
        content: const Text('设备上的消息缓存会保留。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: mobile
                ? FilledButton.styleFrom(minimumSize: const Size(64, 48))
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('退出登录'),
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
    title: Text('发起群聊'),
    content: SizedBox(
      width: 330,
      child: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: '群聊名称'),
        onSubmitted: (_) => submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(
        style: widget.mobile
            ? FilledButton.styleFrom(minimumSize: const Size(64, 48))
            : null,
        onPressed: submit,
        child: const Text('确定'),
      ),
    ],
  );
}
