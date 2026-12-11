import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/chat_model.dart';
import 'core/native_core.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(
      size: Size(1120, 760),
      minimumSize: Size(760, 560),
      center: true,
      title: 'AirIM',
      backgroundColor: Color(0xfff5f6f5),
    ),
    () async {
      await windowManager.show();
      await windowManager.focus();
    },
  );
  runApp(const DesktopBootstrap());
}

class DesktopBootstrap extends StatefulWidget {
  const DesktopBootstrap({super.key});
  @override
  State<DesktopBootstrap> createState() => _DesktopBootstrapState();
}

class _DesktopBootstrapState extends State<DesktopBootstrap>
    with WindowListener {
  ChatModel? model;
  String gateway = 'http://localhost:8080';
  String? failure;
  bool opening = false;
  bool closing = false;
  late Directory support;
  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    unawaited(windowManager.setPreventClose(true));
    unawaited(initialize());
  }

  Future<void> initialize() async {
    try {
      support = await getApplicationSupportDirectory();
      await support.create(recursive: true);
      final file = File(p.join(support.path, 'settings.json'));
      if (await file.exists()) {
        gateway =
            (jsonDecode(await file.readAsString()) as Map)['gateway'] as String;
      }
      await open();
    } catch (e) {
      if (mounted) setState(() => failure = e.toString());
    }
  }

  Future<void> open() async {
    if (opening) return;
    setState(() {
      opening = true;
      failure = null;
    });
    ChatModel? next;
    try {
      final executable = File(Platform.resolvedExecutable).parent.path;
      final library =
          Platform.environment['AIRIM_LIBRARY'] ??
          (Platform.isMacOS
              ? p.normalize(
                  p.join(executable, '..', 'Frameworks', 'libairim.dylib'),
                )
              : p.join(executable, 'airim.dll'));
      final state =
          Platform.environment['AIRIM_STATE'] ??
          p.join(
            support.path,
            'device-${sha256.convert(utf8.encode(gateway)).toString().substring(0, 16)}.pb',
          );
      final core = await NativeCore.open(library, gateway, state);
      next = ChatModel(core);
      await next.refresh();
      if (next.loggedIn) {
        final loaded = next;
        await loaded.run(() => loaded.refresh(directory: true));
      }
      if (mounted) setState(() => model = next);
    } catch (e) {
      await next?.shutdown();
      if (mounted) setState(() => failure = e.toString());
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  Future<void> changeServer() async {
    final controller = TextEditingController(text: gateway);
    // A separate Navigator belongs to the application's MaterialApp.
    final nav = navigatorKey.currentContext;
    if (nav == null) return;
    final value = await showDialog<String>(
      context: nav,
      builder: (ctx) => AlertDialog(
        title: const Text('服务器地址'),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'http://localhost:8080',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              final uri = Uri.tryParse(value);
              if (uri != null &&
                  (uri.scheme == 'http' || uri.scheme == 'https') &&
                  uri.host.isNotEmpty &&
                  uri.userInfo.isEmpty &&
                  !uri.hasQuery &&
                  !uri.hasFragment) {
                Navigator.pop(ctx, value.replaceAll(RegExp(r'/+$'), ''));
              }
            },
            child: const Text('连接'),
          ),
        ],
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (value == null || !mounted) return;
    await model?.shutdown();
    model?.dispose();
    setState(() {
      model = null;
      gateway = value;
    });
    try {
      await File(
        p.join(support.path, 'settings.json'),
      ).writeAsString(jsonEncode({'gateway': gateway}), flush: true);
      await open();
    } catch (e) {
      if (mounted) setState(() => failure = e.toString());
    }
  }

  final navigatorKey = GlobalKey<NavigatorState>();
  @override
  void onWindowClose() async {
    if (closing) return;
    closing = true;
    await model?.shutdown();
    await windowManager.destroy();
  }

  @override
  void onWindowFocus() {
    final m = model;
    if (m != null) unawaited(m.run(() => m.setActive(true)));
  }

  @override
  void onWindowBlur() {
    final m = model;
    if (m != null) unawaited(m.run(() => m.setActive(false)));
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    model?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    title: 'AirIM',
    debugShowCheckedModeBanner: false,
    theme: airimTheme(),
    home: model == null
        ? Scaffold(
            body: Center(
              child: SizedBox(
                width: 490,
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Brand(),
                      const SizedBox(height: 24),
                      Text(
                        failure == null ? '正在打开 AirIM…' : '客户端启动失败',
                        style: const TextStyle(fontSize: 22),
                      ),
                      const SizedBox(height: 18),
                      if (failure != null) ...[
                        SelectableText(
                          failure!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: opening ? null : open,
                          child: const Text('重试'),
                        ),
                        TextButton(
                          onPressed: opening ? null : changeServer,
                          child: const Text('修改服务器地址'),
                        ),
                      ] else
                        const CircularProgressIndicator(),
                    ],
                  ),
                ),
              ),
            ),
          )
        : AnimatedBuilder(
            animation: model!,
            builder: (_, _) => model!.loggedIn
                ? ChatShell(model: model!)
                : LoginPage(
                    model: model!,
                    gateway: gateway,
                    changeServer: changeServer,
                  ),
          ),
  );
}
