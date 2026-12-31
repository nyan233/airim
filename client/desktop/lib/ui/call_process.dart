import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';
import '../core/calls.dart';
import '../core/desktop_core.dart';
import '../core/native_plugins.dart';
import '../generated/client/desktop_ipc.pb.dart';
import '../l10n/generated/app_localizations.dart';
import 'call_overlay.dart';
import 'theme.dart';

/// This entry point never constructs a ChatModel, account store or tray.
class CallProcess extends StatefulWidget {
  const CallProcess(this.host, {super.key});
  final DesktopCore host;
  @override
  State<CallProcess> createState() => _CallProcessState();
}

class _CallProcessState extends State<CallProcess> with WindowListener {
  late final controller = CallController(widget.host);
  bool closing = false;
  String peer = '';
  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    widget.host.onDisconnect = finish;
    widget.host.windows.listen((_) async {
      if (await windowManager.isMinimized()) await windowManager.restore();
      await windowManager.show();
      await windowManager.focus();
    });
    widget.host.calls.listen((e) {
      if (e.action == DesktopCall_Action.END) unawaited(finish());
    });
    widget.host.signals.listen((e) {
      if (e.hasNotification()) {
        controller.event(e.notification.eventType, e.notification.payload);
      } else {
        controller.sync();
      }
    });
    unawaited(start());
  }

  Future<void> start() async {
    try {
      await ensureWindowsPlugin('rtc');
      if (closing) return;
      final grant = await widget.host.call(
        DesktopCall(action: DesktopCall_Action.READY),
      );
      if (closing) return;
      setState(() => peer = grant.name);
      controller.addListener(checkEnded);
      await controller.grant(grant);
      checkEnded();
    } catch (_) {
      await finish();
    }
  }

  void checkEnded() {
    if (controller.current == null) unawaited(finish());
  }

  Future<void> finish() async {
    if (closing) return;
    closing = true;
    controller.removeListener(checkEnded);
    controller.dispose();
    await controller.released.timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );
    await widget.host.close();
    await windowManager.destroy();
  }

  @override
  void onWindowClose() => unawaited(_hide());

  Future<void> _hide() async {
    if (closing) return;
    await windowManager.hide();
    _report(false);
  }

  void _report(bool visible) {
    if (closing) return;
    unawaited(
      widget.host
          .lifecycle(
            visible
                ? DesktopWindow_Action.VISIBLE
                : DesktopWindow_Action.HIDDEN,
          )
          .catchError((Object _) {}),
    );
  }

  @override
  void onWindowMinimize() => _report(false);

  @override
  void onWindowFocus() => _report(true);

  @override
  void dispose() {
    windowManager.removeListener(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AirIM',
    theme: airimTheme(),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: CallOverlay.standalone(
      controller: controller,
      peerName: peer,
      child: const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
  );
}
