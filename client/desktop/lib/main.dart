import 'dart:async';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/account_catalog.dart';
import 'core/desktop_core.dart';
import 'generated/client/desktop_ipc.pb.dart';
import 'ui/call_process.dart';
import 'core/call_settings.dart';
import 'core/chat_model.dart';
import 'core/desktop_proxy.dart';
import 'core/native_core.dart';
import 'core/platform_state.dart';
import 'core/system_notifications.dart';
import 'l10n/strings.dart';
import 'ui/app.dart';
import 'ui/appearance.dart';
import 'ui/language.dart';
import 'ui/notification_banner.dart';
import 'ui/notification_settings.dart';
import 'ui/notification_tray.dart';
import 'ui/platform_media.dart';
import 'ui/proxy_dialog.dart';

bool get _isMobile => Platform.isAndroid || Platform.isIOS;

String get buildGateway {
  const configured = String.fromEnvironment('AIRIM_GATEWAY');
  if (configured.isNotEmpty) return configured;
  return Platform.isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
}

DesktopCore? _desktop;
Future<void> main() async {
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();
  if (!_isMobile) {
    if (Platform.environment['AIRIM_CHILD'] == '1') {
      _desktop = await DesktopCore.connect();
    } else if (!Platform.isWindows &&
        Platform.environment['AIRIM_SINGLE_PROCESS'] == null) {
      final host = File(
        '${File(Platform.resolvedExecutable).parent.path}/airim-host',
      );
      if (await host.exists()) {
        await Process.start(host.path, [], mode: ProcessStartMode.detached);
        exit(0);
      }
    }
    // Limit decoded images retained for reuse, independently of the disk cache.
    imageCache.maximumSizeBytes = 24 << 20;
    await windowManager.ensureInitialized();
    await windowManager.setPreventClose(true);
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
  if (_desktop case final d? when d.isCall) {
    runApp(CallProcess(d));
    return;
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
  final gateway = buildGateway;
  Object? failure;
  Locale? locale;
  LanguagePreference? language;
  AppearancePreference? appearance;
  ThemeMode themeMode = ThemeMode.system;
  DesktopProxy? proxy;
  bool opening = false;
  bool closing = false;
  bool handlingClose = false;
  bool initialized = false;
  bool active = true;
  bool suspended = false;
  SystemNotifications? notifications;
  NotificationTray? tray;
  final banner = NotificationBanner();
  late Directory support;
  late AccountCatalog catalog;
  late CallSettings callSettings;
  String slot = '';
  Timer? release, heartbeat;
  bool hidden = false;
  Future<void> hostWindow(DesktopWindow w) async {
    if (closing) return;
    await restoreWindow();
    final m = model;
    if (m == null) return;
    if (w.action == DesktopWindow_Action.SETTINGS) {
      final nav = navigatorKey.currentContext;
      if (nav != null && nav.mounted && m.loggedIn) {
        await showNotificationSettings(nav, m);
      }
    } else if (w.reference == 'contact') {
      notifications?.contactFromHost();
    } else if (w.hasChat()) {
      final c = m.state.conversations
          .where(
            (c) =>
                c.peerId == w.chat.peerId &&
                c.groupId == w.chat.groupId &&
                c.joinedRevision == w.chat.joinedRevision,
          )
          .firstOrNull;
      if (c != null) notifications?.openFromHost(c);
    }
  }

  void scheduleRelease() {
    final mode = Platform.environment['AIRIM_TRAY_MODE'];
    if (mode == 'instant') return;
    release?.cancel();
    release = Timer(Duration(seconds: mode == 'memory' ? 15 : 300), detach);
  }

  Future<void> detach() async {
    final d = _desktop;
    if (d == null || !hidden || closing) return;
    if (opening ||
        model?.loggedIn != true ||
        model?.holdWindow == true ||
        navigatorKey.currentState?.canPop() == true) {
      await d.lifecycle(DesktopWindow_Action.HOLD, active: true);
      release = Timer(const Duration(seconds: 10), detach);
      return;
    }
    closing = true;
    heartbeat?.cancel();
    await d.lifecycle(DesktopWindow_Action.DETACH);
    try {
      await model?.shutdown();
    } finally {
      await windowManager.destroy();
    }
  }

  @override
  void initState() {
    super.initState();
    if (_isMobile) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
      WidgetsBinding.instance.addObserver(this);
    } else {
      windowManager.addListener(this);
      if (_desktop case final d?) {
        d.onDisconnect = () => unawaited(windowManager.destroy());
        d.windows.listen(hostWindow);
        heartbeat = Timer.periodic(const Duration(seconds: 3), (_) {
          if (active && !hidden && !closing) {
            unawaited(
              d
                  .lifecycle(DesktopWindow_Action.VISIBLE, active: true)
                  .catchError((Object _) {}),
            );
          }
        });
      }
    }
    unawaited(initialize());
  }

  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  Future<void> checkInterruptedPhotoSelection() async {
    final nav = navigatorKey.currentContext;
    if (nav == null) return;
    final notice = await interruptedPhotoSelection(ImagePicker(), nav.l10n);
    if (notice == null || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text(notice)));
    }
  }

  Future<void> changeAppearance(ThemeMode next) async {
    setState(() => themeMode = next);
    try {
      await appearance?.save(next);
    } on FileSystemException {
      final nav = navigatorKey.currentContext;
      if (nav != null && nav.mounted) {
        messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(nav.l10n.appearanceSaveFailed)),
        );
      }
    }
  }

  Future<void> changeLanguage(Locale? next) async {
    setState(() => locale = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(notifications?.refresh());
    });
    try {
      await language?.save(next);
    } on FileSystemException {
      final nav = navigatorKey.currentContext;
      if (nav != null && nav.mounted) {
        messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(nav.l10n.languageSaveFailed)),
        );
      }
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
      callSettings = CallSettings(support);
      await callSettings.load();
      language = LanguagePreference(support);
      appearance = AppearancePreference(support);
      final savedMode = await appearance!.load();
      final saved = await language!.load();
      if (!mounted) return;
      setState(() {
        locale = saved;
        themeMode = savedMode;
      });
      if ((!Platform.isLinux || _desktop != null) && notifications == null) {
        final bridge = SystemNotifications(
          support,
          strings: () => navigatorKey.currentContext?.l10n ?? defaultStrings,
          restore: restoreWindow,
          requiresCallConfirmation: () => proxy?.value.enabled == true,
          dismissBanner: banner.clear,
          banner: (notice, tap) =>
              banner.show(navigatorKey.currentState?.overlay, notice, tap),
          avatar: (notice) async {
            final nav = navigatorKey.currentContext;
            if (nav == null) return null;
            return cachedNotificationAvatar(
              nav,
              notice.avatarUrl ?? '',
              userId: notice.avatarUserId?.toInt(),
            );
          },
        );
        notifications = bridge;
        await bridge.initialize();
        if (!mounted) return;
        if (!_isMobile && _desktop == null) {
          tray = NotificationTray(bridge, quit, () async {
            await restoreWindow();
            final nav = navigatorKey.currentContext;
            final current = model;
            if (nav != null &&
                nav.mounted &&
                current != null &&
                current.loggedIn) {
              await showNotificationSettings(nav, current);
            }
          });
          await tray!.initialize();
        }
      }
      if (Platform.isAndroid) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(checkInterruptedPhotoSelection());
        });
      }
      if (!_isMobile) {
        proxy ??= DesktopProxy(support);
        await proxy!.load();
      }
      catalog = AccountCatalog(support);
      await catalog.load();
      slot = catalog.active(gateway);
      initialized = true;
      await loadModel();
    } catch (e) {
      if (mounted) setState(() => failure = e);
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

  Future<void> loadModel() async {
    ChatModel? pending;
    try {
      final state = catalog.statePath(
        gateway,
        slot,
        override: _isMobile ? null : Platform.environment['AIRIM_STATE'],
      );
      final ClientCore core;
      if (_desktop case final host?) {
        await host.attach(
          DesktopAttach(
            gateway: gateway,
            support: support.absolute.path,
            slot: slot,
            proxy: proxy?.value.address ?? '',
            doh: const String.fromEnvironment('AIRIM_DOH_URL'),
            httpdns: const String.fromEnvironment(
              'AIRIM_TENCENT_HTTPDNS_TOKEN',
            ),
          ),
          state,
        );
        core = host;
        await host.lifecycle(DesktopWindow_Action.VISIBLE, active: active);
      } else {
        core = await NativeCore.open(
          nativeLibraryPath(
            desktopOverride: Platform.environment['AIRIM_LIBRARY'],
          ),
          gateway,
          state,
          paged: true,
          proxyAddress: proxy?.value.address ?? '',
          dohUrl: const String.fromEnvironment('AIRIM_DOH_URL'),
          tencentHTTPDNSToken: const String.fromEnvironment(
            'AIRIM_TENCENT_HTTPDNS_TOKEN',
          ),
        );
      }
      final next = ChatModel(
        core,
        mediaDirectory: _desktop == null ? null : () async => support,
        callSettings: callSettings,
        notifications: notifications,
      );
      pending = next;
      await next.refresh();
      if (next.loggedIn && _desktop == null) {
        await next.refreshInBackground(directory: true);
      }
      if (!mounted || closing) return;
      setState(() => model = next);
      pending = null;
      next.addListener(rememberAccount);
      tray?.bind(next);
      if (_desktop case final d?) {
        final last = await d.ready();
        if (last != null && next.loggedIn) {
          final chat = next.state.conversations
              .where(
                (c) =>
                    c.peerId == last.peerId &&
                    c.groupId == last.groupId &&
                    c.joinedRevision == last.joinedRevision,
              )
              .firstOrNull;
          if (chat != null && next.selected == null) {
            await next.select(chat, markAsRead: false);
          }
        }
        if (next.loggedIn) unawaited(next.refreshInBackground(directory: true));
      }
      rememberAccount();
      if (!active) {
        unawaited(next.run(() => next.setActive(false, suspend: suspended)));
      }
    } catch (e) {
      if (mounted) setState(() => failure = e);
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
              current.reportError(ClientIssue.catalogFailed);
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
        title: Text(ctx.l10n.switchAccount),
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
                  trailing: entry.key == slot
                      ? Text(ctx.l10n.currentAccount)
                      : null,
                  enabled: entry.key != slot,
                  onTap: () => Navigator.pop(ctx, entry.key),
                ),
              ListTile(
                leading: const Icon(Icons.person_add_outlined),
                title: Text(ctx.l10n.addAccount),
                onTap: () => Navigator.pop(ctx, catalog.newSlot()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.cancel),
          ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    await replaceModel(target);
  }

  Future<void> replaceModel(String target) async {
    if (opening) return;
    final previous = model;
    if (_desktop case final d?) {
      if (previous?.calls.current != null || previous?.holdWindow == true) {
        return;
      }
      await catalog.select(gateway, target);
      closing = true;
      await d.lifecycle(DesktopWindow_Action.RESUME);
      await previous?.shutdown();
      await windowManager.destroy();
      return;
    }
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      // Unmount the old session and its nested routes before opening another.
      model = null;
      opening = true;
      failure = null;
    });
    previous?.removeListener(rememberAccount);
    tray?.bind(null);
    banner.clear();
    try {
      try {
        await notifications?.signOut();
        await previous?.shutdown();
      } finally {
        previous?.dispose();
      }
      await catalog.select(gateway, target);
      slot = target;
      await loadModel();
    } catch (e) {
      if (mounted) setState(() => failure = e);
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  final navigatorKey = GlobalKey<NavigatorState>();
  @override
  void onWindowClose() async {
    if (closing || handlingClose) return;
    if (_desktop != null &&
        (model == null || notifications?.endpoint.resident == false)) {
      await quit();
      return;
    }
    if (_desktop case final d?) {
      handlingClose = true;
      try {
        await d.hide(model?.active);
        hidden = true;
        setActive(false);
        model?.hideMessages();
        await windowManager.hide();
        scheduleRelease();
      } catch (_) {
        if (Platform.isLinux) {
          await quit();
        } else {
          await windowManager.minimize();
        }
      } finally {
        handlingClose = false;
      }
      return;
    }
    if (Platform.isLinux || notifications?.endpoint.resident == false) {
      await quit();
      return;
    }
    handlingClose = true;
    try {
      final canHide = await tray?.canHideWindow() == true;
      if (!mounted || closing) return;
      if (canHide) {
        setActive(false);
        model?.hideMessages();
        await windowManager.hide();
        return;
      }

      // Keep a way back to the window while the tray starts or if it fails.
      final nav = navigatorKey.currentContext;
      if (!opening && nav != null && nav.mounted) {
        final minimize = await showTrayUnavailableDialog(nav);
        if (!mounted || closing || minimize == null) return;
        if (!minimize) {
          await quit();
          return;
        }
      }
      setActive(false);
      model?.hideMessages();
      await windowManager.minimize();
    } finally {
      handlingClose = false;
    }
  }

  Future<void> restoreWindow() async {
    if (_isMobile || closing) return;
    hidden = false;
    release?.cancel();
    if (_desktop case final d?) {
      unawaited(d.lifecycle(DesktopWindow_Action.HOLD));
    }
    if (await windowManager.isMinimized()) await windowManager.restore();
    await windowManager.show();
    await windowManager.focus();
    if (_desktop != null) {
      setActive(true);
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  Future<void> quit() async {
    if (closing) return;
    closing = true;
    try {
      await tray?.close();
      if (_desktop case final d?) await d.lifecycle(DesktopWindow_Action.EXIT);
      await model?.shutdown();
    } finally {
      await windowManager.destroy();
    }
  }

  @override
  void onWindowFocus() => setActive(true);

  @override
  void onWindowBlur() => setActive(false);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      model?.hideMessages();
    }
    setActive(
      state == AppLifecycleState.resumed,
      suspend:
          Platform.isIOS &&
          (suspended && state != AppLifecycleState.resumed ||
              state == AppLifecycleState.paused ||
              state == AppLifecycleState.detached),
    );
  }

  void setActive(bool value, {bool suspend = false}) {
    if (hidden && value) return;
    if (active == value && suspended == suspend) return;
    active = value;
    suspended = suspend;
    if (value) {
      unawaited(notifications?.refresh());
    } else {
      banner.clear();
    }
    final current = model;
    if (current != null) {
      unawaited(current.run(() => current.setActive(value, suspend: suspend)));
    }
  }

  @override
  void dispose() {
    release?.cancel();
    heartbeat?.cancel();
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
    proxy?.dispose();
    banner.clear();
    if (!closing) unawaited(tray?.close());
    notifications?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AirimApp(
    navigatorKey: navigatorKey,
    messengerKey: messengerKey,
    locale: locale,
    onLocaleChanged: changeLanguage,
    themeMode: themeMode,
    onThemeChanged: changeAppearance,
    proxy: proxy,
    switchAccount: switchAccount,
    model: model,
    startup: (context) => Scaffold(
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
                    failure == null
                        ? context.l10n.starting
                        : context.l10n.startupFailed,
                    style: const TextStyle(fontSize: 22),
                  ),
                  const SizedBox(height: 18),
                  if (failure != null) ...[
                    SelectableText(
                      context.l10n.errorText(
                        failure!,
                        fallback: context.l10n.startupHint,
                      ),
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: opening
                          ? null
                          : (initialized ? open : initialize),
                      child: Text(context.l10n.retry),
                    ),
                    const LanguageButton(),
                    if (proxy != null) ProxyButton(busy: opening),
                    if (initialized) ...[
                      TextButton(
                        onPressed: opening ? null : switchAccount,
                        child: Text(context.l10n.switchAccount),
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
    ),
  );
}
