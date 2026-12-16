import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

bool usesMobileLayout(BuildContext context) =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS ||
    MediaQuery.sizeOf(context).width < 700;

/// Keeps editing space and actions visible above the phone keyboard.
class AdaptiveDialog extends StatelessWidget {
  final Widget title, content;
  final List<Widget> actions;
  const AdaptiveDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    if (!usesMobileLayout(context)) {
      return AlertDialog(title: title, content: content, actions: actions);
    }
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: context.l10n.back,
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back),
          ),
          title: title,
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: content,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  children: actions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
