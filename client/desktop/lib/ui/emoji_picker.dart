import 'package:material_ui/material_ui.dart';

const emojiChoices = [
  '😀',
  '😃',
  '😄',
  '😁',
  '😆',
  '😅',
  '😂',
  '🙂',
  '😊',
  '😍',
  '🥰',
  '😘',
  '😎',
  '🤔',
  '🤗',
  '🙃',
  '😴',
  '😭',
  '😮',
  '😤',
  '👍',
  '👎',
  '👏',
  '🙏',
  '💪',
  '🤝',
  '👋',
  '👌',
  '❤️',
  '💚',
  '💙',
  '💜',
  '🎉',
  '🎊',
  '✨',
  '🌟',
  '🔥',
  '🌈',
  '☀️',
  '🌙',
  '🌿',
  '🌸',
  '🍀',
  '☕',
  '🍰',
  '🍎',
  '🍉',
  '🍜',
  '🎂',
  '🎁',
  '🎵',
  '🎮',
  '🚀',
  '🏠',
  '💻',
  '📱',
  '✅',
  '💡',
  '📌',
  '📷',
  '🐱',
  '🐶',
  '🐼',
  '🦊',
];

class EmojiPicker extends StatelessWidget {
  final ValueChanged<String> onSelected;
  const EmojiPicker({super.key, required this.onSelected});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '表情',
    icon: const Icon(Icons.sentiment_satisfied_alt_outlined),
    onPressed: () async {
      final value = await showDialog<String>(
        context: context,
        builder: (context) => Dialog(
          child: SizedBox(
            width: 368,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        '表情',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: '关闭表情',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  GridView.count(
                    key: const ValueKey('emoji-grid'),
                    crossAxisCount: 8,
                    shrinkWrap: true,
                    mainAxisSpacing: 2,
                    crossAxisSpacing: 2,
                    children: [
                      for (final emoji in emojiChoices)
                        Tooltip(
                          message: emoji,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => Navigator.pop(context, emoji),
                            child: Center(
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (value != null) onSelected(value);
    },
  );
}
