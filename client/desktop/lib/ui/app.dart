import 'package:material_ui/material_ui.dart';
import '../core/chat_model.dart';
import 'theme.dart';
import 'chat_shell.dart';
import 'login_page.dart';
export 'theme.dart';
export 'chat_shell.dart';
export 'login_page.dart';

class AirimApp extends StatelessWidget {
  final ChatModel model;
  final String gateway;
  final Future<void> Function()? changeServer;
  const AirimApp({
    super.key,
    required this.model,
    required this.gateway,
    this.changeServer,
  });
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AirIM',
    debugShowCheckedModeBanner: false,
    theme: airimTheme(),
    home: AnimatedBuilder(
      animation: model,
      builder: (_, _) => model.loggedIn
          ? ChatShell(model: model)
          : LoginPage(
              model: model,
              gateway: gateway,
              changeServer: changeServer,
            ),
    ),
  );
}
