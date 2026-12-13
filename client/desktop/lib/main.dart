import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/account_catalog.dart';
import 'core/chat_model.dart';
import 'core/native_core.dart';
import 'core/platform_state.dart';
import 'ui/app.dart';
import 'ui/platform_media.dart';

bool get _isMobile => Platform.isAndroid || Platform.isIOS;

String get _defaultGateway {
  const configured = String.fromEnvironment('AIRIM_GATEWAY');
  if (configured.isNotEmpty) return configured;
  return Platform.isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!_isMobile) {
    MediaKit.ensureInitialized();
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
  }
  runApp(const DesktopBootstrap());
}

class DesktopBootstrap extends StatefulWidget {
  const DesktopBootstrap({super.key});
  @override
  State<DesktopBootstrap> createState() => _DesktopBootstrapState();
}

class _DesktopBootstrapState extends State<DesktopBootstrap>
    with WindowListener, WidgetsBindingObserver {
  ChatModel? model;
  String gateway = _defaultGateway;
  String? failure;
  bool opening = false;
  bool closing = false;
  bool initialized = false;
  bool active = true;
  late Directory support;
  late AccountCatalog catalog;
  String slot = '';
  @override
  void initState() {
    super.initState();
    if (_isMobile) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
      WidgetsBinding.instance.addObserver(this);
    } else {
      windowManager.addListener(this);
      unawaited(windowManager.setPreventClose(true));
    }
    unawaited(initialize());
    if (Platform.isAndroid) unawaited(checkInterruptedPhotoSelection());
  }

  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  Future<void> checkInterruptedPhotoSelection() async {
    final notice = await interruptedPhotoSelection(ImagePicker());
    if (notice == null || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text(notice)));
    }
  }

  Future<void> initialize() async {
    if (opening) return;
    setState(() {
      opening = true;
      failure = null;
    });
    try {
      final supportOverride = Platform.environment['AIRIM_SUPPORT_DIR'];
      support = supportOverride == null || supportOverride.isEmpty
          ? await getApplicationSupportDirectory()
          : Directory(supportOverride);
      await support.create(recursive: true);
      await excludeMobileStateFromBackup(support);
      catalog = AccountCatalog(support);
      await catalog.load();
      final file = File(p.join(support.path, 'settings.json'));
      if (await file.exists()) {
        gateway =
            (jsonDecode(await file.readAsString()) as Map)['gateway'] as String;
      }
      slot = catalog.active(gateway);
      initialized = true;
      await loadModel();
    } catch (e) {
      if (mounted) setState(() => failure = e.toString());
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  Future<void> open() async {
    if (opening) return;
    setState(() {
      opening = true;
      failure = null;
    });
    try {
      await loadModel();
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  String nativeLibrary() {
    if (Platform.isIOS) return '';
    if (Platform.isAndroid) return 'libairim.so';
    final override = Platform.environment['AIRIM_LIBRARY'];
    if (override != null) return override;
    final executable = File(Platform.resolvedExecutable).parent.path;
    return Platform.isMacOS
        ? p.normalize(p.join(executable, '..', 'Frameworks', 'libairim.dylib'))
        : p.join(executable, 'airim.dll');
  }

  Future<void> loadModel() async {
    ChatModel? pending;
    try {
      final state = catalog.statePath(
        gateway,
        slot,
        override: _isMobile ? null : Platform.environment['AIRIM_STATE'],
      );
      final core = await NativeCore.open(nativeLibrary(), gateway, state);
      final next = ChatModel(core);
      pending = next;
      await next.refresh();
      if (next.loggedIn) await next.run(() => next.refresh(directory: true));
      if (!mounted || closing) return;
      setState(() => model = next);
      pending = null;
      next.addListener(rememberAccount);
      rememberAccount();
      if (!active) unawaited(next.run(() => next.setActive(false)));
    } catch (e) {
      if (mounted) setState(() => failure = e.toString());
    } finally {
      if (pending != null) {
        await pending.run(pending.shutdown);
        pending.dispose();
      }
    }
  }

  void rememberAccount() {
    final current = model;
    if (current == null || !current.loggedIn) return;
    unawaited(
      catalog
          .remember(gateway, slot, '${current.myId}', current.myName)
          .catchError((Object e) {
            if (mounted && identical(model, current)) {
              current.error = '保存账号列表失败：$e';
            }
          }),
    );
  }

  Future<void> switchAccount() async {
    if (opening || model?.busy == true) return;
    final nav = navigatorKey.currentContext;
    if (nav == null) return;
    final target = await showDialog<String>(
      context: nav,
      builder: (ctx) => AlertDialog(
        title: const Text('切换账号'),
        scrollable: true,
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in catalog.accounts(gateway).entries)
                ListTile(
                  leading: Avatar((entry.value as Map)['name'] as String),
                  title: Text(
                    (entry.value as Map)['name'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('ID ${(entry.value as Map)['id']}'),
                  trailing: entry.key == slot ? const Text('当前') : null,
                  enabled: entry.key != slot,
                  onTap: () => Navigator.pop(ctx, entry.key),
                ),
              ListTile(
                leading: const Icon(Icons.person_add_outlined),
                title: const Text('添加账号'),
                onTap: () => Navigator.pop(ctx, catalog.newSlot()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    await replaceModel(() async {
      slot = target;
      await catalog.select(gateway, slot);
    });
  }

  Future<void> changeServer() async {
    if (opening || model?.busy == true) return;
    final nav = navigatorKey.currentContext;
    if (nav == null) return;
    final form = GlobalKey<FormState>();
    var address = gateway;
    final value = await showDialog<String>(
      context: nav,
      builder: (ctx) {
        void connect() {
          if (form.currentState?.validate() == true) {
            Navigator.pop(ctx, address.trim().replaceAll(RegExp(r'/+$'), ''));
          }
        }

        return AlertDialog(
          title: const Text('服务器地址'),
          scrollable: true,
          content: SizedBox(
            width: 360,
            child: Form(
              key: form,
              child: TextFormField(
                initialValue: gateway,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                onChanged: (value) => address = value,
                onFieldSubmitted: (_) => connect(),
                decoration: InputDecoration(hintText: _defaultGateway),
                validator: (value) {
                  final uri = Uri.tryParse(value?.trim() ?? '');
                  if (uri != null &&
                      (uri.scheme == 'http' || uri.scheme == 'https') &&
                      uri.host.isNotEmpty &&
                      uri.userInfo.isEmpty &&
                      !uri.hasQuery &&
                      !uri.hasFragment) {
                    return null;
                  }
                  return '请输入有效的 HTTP 或 HTTPS 地址';
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(onPressed: connect, child: const Text('连接')),
          ],
        );
      },
    );
    if (value == null || !mounted || value == gateway) return;
    await replaceModel(() async {
      await File(
        p.join(support.path, 'settings.json'),
      ).writeAsString(jsonEncode({'gateway': value}), flush: true);
      gateway = value;
      slot = catalog.active(gateway);
    });
  }

  Future<void> replaceModel(Future<void> Function() updateSettings) async {
    if (opening) return;
    final previous = model;
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      // Unmount the old session and its nested routes before opening another.
      model = null;
      opening = true;
      failure = null;
    });
    previous?.removeListener(rememberAccount);
    try {
      try {
        await previous?.shutdown();
      } finally {
        previous?.dispose();
      }
      await updateSettings();
      await loadModel();
    } catch (e) {
      if (mounted) setState(() => failure = e.toString());
    } finally {
      if (mounted) setState(() => opening = false);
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
  void onWindowFocus() => setActive(true);

  @override
  void onWindowBlur() => setActive(false);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setActive(state == AppLifecycleState.resumed);
  }

  void setActive(bool value) {
    if (active == value) return;
    active = value;
    final current = model;
    if (current != null) unawaited(current.run(() => current.setActive(value)));
  }

  @override
  void dispose() {
    if (_isMobile) {
      WidgetsBinding.instance.removeObserver(this);
    } else {
      windowManager.removeListener(this);
    }
    final current = model;
    current?.removeListener(rememberAccount);
    if (current != null) {
      unawaited(current.run(current.shutdown));
      current.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    scaffoldMessengerKey: messengerKey,
    title: 'AirIM',
    debugShowCheckedModeBanner: false,
    theme: airimTheme(),
    home: model == null
        ? Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 490),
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
                            onPressed: opening
                                ? null
                                : (initialized ? open : initialize),
                            child: const Text('重试'),
                          ),
                          if (initialized) ...[
                            TextButton(
                              onPressed: opening ? null : switchAccount,
                              child: const Text('切换账号'),
                            ),
                            TextButton(
                              onPressed: opening ? null : changeServer,
                              child: const Text('修改服务器地址'),
                            ),
                          ],
                        ] else
                          const CircularProgressIndicator(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        : AnimatedBuilder(
            animation: model!,
            builder: (_, _) => model!.loggedIn
                ? ChatShell(
                    key: ObjectKey(model),
                    model: model!,
                    switchAccount: switchAccount,
                  )
                : LoginPage(
                    model: model!,
                    gateway: gateway,
                    changeServer: changeServer,
                    switchAccount: switchAccount,
                  ),
          ),
  );
}
