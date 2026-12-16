import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../l10n/strings.dart';
import 'chat_shell.dart';
import 'language.dart';
import 'login_page.dart';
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
  final ValueChanged<Locale?>? onLocaleChanged;

  const AirimApp({
    super.key,
    required this.model,
    this.startup,
    this.navigatorKey,
    this.messengerKey,
    this.switchAccount,
    this.locale,
    this.onLocaleChanged,
  }) : assert(model != null || startup != null);

  @override
  Widget build(BuildContext context) {
    final session = model;
    return LanguageScope(
      locale: locale,
      onChanged: onLocaleChanged,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: messengerKey,
        title: 'AirIM',
        debugShowCheckedModeBanner: false,
        theme: airimTheme(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: session == null
            ? Builder(builder: startup!)
            : AnimatedBuilder(
                key: ObjectKey(session),
                animation: session,
                builder: (_, _) => session.loggedIn
                    ? ChatShell(model: session, switchAccount: switchAccount)
                    : LoginPage(model: session, switchAccount: switchAccount),
              ),
      ),
    );
  }
}
