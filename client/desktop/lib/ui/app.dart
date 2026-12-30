import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/desktop_proxy.dart';
import '../l10n/strings.dart';
import 'call_overlay.dart';
import 'chat_shell.dart';
import 'appearance.dart';
import 'language.dart';
import 'login_page.dart';
import 'proxy_scope.dart';
import 'theme.dart';

export 'chat_shell.dart';
export 'login_page.dart';
export 'theme.dart';

class AirimApp extends StatelessWidget {
  final ChatModel? model;
  final WidgetBuilder? startup;
  final GlobalKey<NavigatorState>? navigatorKey;
  final GlobalKey<ScaffoldMessengerState>? messengerKey;
  final Future<void> Function()? switchAccount;
  final Locale? locale;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeChanged;
  final DesktopProxy? proxy;
  final ValueChanged<Locale?>? onLocaleChanged;

  const AirimApp({
    super.key,
    required this.model,
    this.startup,
    this.navigatorKey,
    this.messengerKey,
    this.switchAccount,
    this.locale,
    this.onThemeChanged,
    this.themeMode = ThemeMode.system,
    this.proxy,
    this.onLocaleChanged,
  }) : assert(model != null || startup != null);

  @override
  Widget build(BuildContext context) {
    final session = model;
    return ProxyScope(
      model: session,
      notifier: proxy,
      core: session?.core,
      child: LanguageScope(
        locale: locale,
        onChanged: onLocaleChanged,
        child: AppearanceScope(
          mode: themeMode,
          onChanged: onThemeChanged,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            scaffoldMessengerKey: messengerKey,
            title: 'AirIM',
            debugShowCheckedModeBanner: false,
            theme: airimTheme(),
            darkTheme: airimTheme(brightness: Brightness.dark),
            themeMode: themeMode,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => session == null
                ? child!
                : CallOverlay(model: session, child: child!),
            home: session == null
                ? Builder(builder: startup!)
                : AnimatedBuilder(
                    key: ObjectKey(session),
                    animation: session,
                    builder: (_, _) => session.loggedIn
                        ? ChatShell(
                            model: session,
                            switchAccount: switchAccount,
                          )
                        : LoginPage(
                            model: session,
                            switchAccount: switchAccount,
                          ),
                  ),
          ),
        ),
      ),
    );
  }
}
