import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageRoute;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'theme.dart';

/// Only the desktop list and conversation are under this scope. Their pages
/// open beside the chat. Subsequent pushes stay in that pane's own navigator.
class DetailTarget extends InheritedWidget {
  final GlobalKey<NavigatorState> navigator;
  final VoidCallback reveal;
  const DetailTarget({
    super.key,
    required this.navigator,
    required this.reveal,
    required super.child,
  });
  @override
  bool updateShouldNotify(DetailTarget oldWidget) =>
      oldWidget.navigator != navigator;
}

Future<T?> openAccountPage<T>(BuildContext context, WidgetBuilder builder) {
  FocusManager.instance.primaryFocus?.unfocus();
  final target = context.getInheritedWidgetOfExactType<DetailTarget>();
  final nav = target?.navigator.currentState ?? Navigator.of(context);
  if (target != null) {
    target.reveal();
    nav.popUntil((r) => r.isFirst);
  }
  if (usesMobileLayout(context) && !MediaQuery.disableAnimationsOf(context)) {
    // Interactive edge-pop, including devices with three-button navigation.
    return nav.push<T>(CupertinoPageRoute<T>(builder: builder));
  }
  return nav.push<T>(
    PageRouteBuilder<T>(
      pageBuilder: (ctx, _, _) => builder(ctx),
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      reverseTransitionDuration: Duration.zero,
      transitionsBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(.08, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: FadeTransition(opacity: animation, child: child),
      ),
    ),
  );
}

class AccountPage extends StatelessWidget {
  final Widget title, content;
  final List<Widget> actions;
  final bool scrollable, edge;
  final Widget? trailing;
  const AccountPage({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.scrollable = false,
    this.edge = false,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) {
    final mobile = usesMobileLayout(context);
    final body = Padding(
      padding: edge ? EdgeInsets.zero : const EdgeInsets.all(16),
      child: content,
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.maybePop(context),
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: mobile ? context.l10n.back : context.l10n.close,
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(mobile ? Icons.arrow_back : Icons.close),
            ),
            centerTitle: true,
            title: DefaultTextStyle.merge(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: title,
            ),
            actions: [?trailing],
          ),
          backgroundColor: context.air.chat,
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: scrollable
                          ? SingleChildScrollView(child: body)
                          : body,
                    ),
                    if (actions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                        child: OverflowBar(
                          alignment: MainAxisAlignment.end,
                          spacing: 8,
                          overflowSpacing: 4,
                          children: actions,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
