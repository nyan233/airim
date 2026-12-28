import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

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
  final bool mobile;
  const EmojiPicker({super.key, required this.onSelected, this.mobile = false});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.emoji,
    icon: const Icon(LucideIcons.smile),
    onPressed: () async {
      final value = mobile
          ? await showModalBottomSheet<String>(
              context: context,
              useSafeArea: true,
              builder: (context) =>
                  SafeArea(top: false, child: emojiGrid(context)),
            )
          : await showDialog<String>(
              context: context,
              builder: (context) => Dialog(
                child: SizedBox(width: 368, child: emojiGrid(context)),
              ),
            );
      if (value != null && context.mounted) onSelected(value);
    },
  );

  Widget emojiGrid(BuildContext context) => Padding(
    padding: EdgeInsets.all(mobile ? 12 : 16),
    child: LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 2.0;
        final columns = mobile
            ? ((constraints.maxWidth + spacing) / (44 + spacing)).floor().clamp(
                1,
                8,
              )
            : 8;
        final grid = GridView.count(
          key: const ValueKey('emoji-grid'),
          crossAxisCount: columns,
          shrinkWrap: !mobile,
          mainAxisExtent: mobile ? 48 : null,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          children: [
            for (final emoji in emojiChoices)
              Tooltip(
                message: emoji,
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => Navigator.pop(context, emoji),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
                ),
              ),
          ],
        );
        return Column(
          mainAxisSize: mobile ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  context.l10n.emoji,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  tooltip: context.l10n.closeEmoji,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(child: grid),
          ],
        );
      },
    ),
  );
}
