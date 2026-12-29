import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../l10n/strings.dart';
import 'account_home.dart';
import 'account_page.dart';
import 'conversation_settings.dart';
import 'theme.dart';

/// Keep the conversation mounted while the inspector changes width. At
/// narrow sizes the inspector occupies just the conversation column.
class DesktopAccount extends StatefulWidget {
  final Widget child;
  final ChatModel model;
  final double listWidth;
  final VoidCallback logout;
  final VoidCallback? switchAccount;
  final ValueChanged<bool> onVisibility;
  const DesktopAccount({
    super.key,
    required this.model,
    required this.child,
    required this.listWidth,
    required this.logout,
    this.switchAccount,
    required this.onVisibility,
  });
  @override
  State<DesktopAccount> createState() => DesktopAccountState();
}

enum _Section { me, settings, contact }

class DesktopAccountState extends State<DesktopAccount> {
  final nav = GlobalKey<NavigatorState>();
  late final observer = _PaneObserver(checkClosed);
  _Section? _section;
  String? selected;
  String? lastSettings;
  void Function(BuildContext)? reopen;
  bool get visible => _section != null;

  void _setPanel(_Section? value) {
    if (_section == value) return;
    setState(() => _section = value);
    widget.onVisibility(visible);
  }

  void checkClosed() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && nav.currentState?.canPop() == false) _setPanel(null);
    });
  }

  void close() {
    nav.currentState?.popUntil((r) => r.isFirst);
    if (mounted) _setPanel(null);
  }

  void personal() {
    _setPanel(_Section.me);
    choose('me', (ctx) => showMyProfile(ctx, widget.model));
  }

  void settings() {
    _setPanel(_Section.settings);
    choose(
      lastSettings ?? 'defaults',
      reopen ?? (ctx) => showChatDefaults(ctx, widget.model),
    );
  }

  void choose(String key, void Function(BuildContext) open) {
    final navigator = nav.currentState!;
    navigator.popUntil((route) => route.isFirst);
    setState(() => selected = key);
    if (_section == _Section.settings) {
      lastSettings = key;
      reopen = open;
    }
    open(navigator.overlay!.context);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final global = _section == _Section.me || _section == _Section.settings;
      final sidebar = (box.maxWidth * .30).clamp(245.0, 320.0);
      final available = box.maxWidth - widget.listWidth;
      final wide = available >= 792;
      final detailWidth = wide
          ? (available - 480).clamp(312.0, 360.0)
          : available;
      final inset = global ? sidebar : box.maxWidth - detailWidth;
      final peer = _section == _Section.contact;
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            right: peer && wide ? detailWidth : 0,
            child: Offstage(
              offstage: global,
              child: DetailTarget(
                navigator: nav,
                reveal: () => _setPanel(_Section.contact),
                child: widget.child,
              ),
            ),
          ),
          if (global)
            Positioned(
              left: 0,
              width: sidebar,
              top: 0,
              bottom: 0,
              child: ColoredBox(
                color: context.air.chat,
                child: Column(
                  children: [
                    SizedBox(
                      height: 62,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 22),
                          child: Text(
                            _section == _Section.me
                                ? context.l10n.me
                                : context.l10n.settings,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: SettingsDirectory(
                        model: widget.model,
                        logout: widget.logout,
                        switchAccount: widget.switchAccount,
                        selected: selected,
                        choose: choose,
                        personal: _section == _Section.me,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            key: const ValueKey('account-panel'),
            left: inset,
            top: 0,
            bottom: 0,
            right: 0,
            child: Offstage(
              offstage: !visible,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: context.air.line)),
                  color: context.air.chat,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 1),
                  child: Navigator(
                    key: nav,
                    observers: [observer],
                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                      builder: (_) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _PaneObserver extends NavigatorObserver {
  final VoidCallback changed;
  _PaneObserver(this.changed);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    changed();
  }
}
