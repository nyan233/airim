import 'dart:async';
import 'dart:ui' as ui;

import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/social.dart';
import '../l10n/strings.dart';
import 'theme.dart';

const _channel = MethodChannel('airim/contact_camera');

/// Pick a document first so a stale activity result never exports another account's QR.
Future<bool> saveContactQR(SocialSession api, Uint8List png) async {
  final chosen = await _channel.invokeMethod<bool>('chooseDestination');
  if (chosen != true) return false;
  api.check();
  await _channel.invokeMethod<void>('save', png);
  return true;
}

Future<Int64?> scanContactCamera(BuildContext context, SocialSession api) =>
    showDialog<Int64>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => _Scanner(api),
    );

class _Scanner extends StatefulWidget {
  final SocialSession api;
  const _Scanner(this.api);

  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> with WidgetsBindingObserver {
  int generation = 0;
  bool running = false;
  ui.Image? preview;
  String? error;
  SocialSession get api => widget.api;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    api.model.addListener(checkSession);
    start();
  }

  void checkSession() {
    if (!api.current && mounted) {
      stop();
      if (ModalRoute.isCurrentOf(context) == true) Navigator.pop(context);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Android's permission prompt can briefly make the app inactive during startup.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached ||
        (state == AppLifecycleState.inactive && preview != null)) {
      if (running) setState(stop);
    } else if (state == AppLifecycleState.resumed &&
        !running &&
        error == null &&
        api.current) {
      start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    api.model.removeListener(checkSession);
    stop();
    super.dispose();
  }

  void stop() {
    generation++;
    preview?.dispose();
    preview = null;
    if (running) {
      running = false;
      unawaited(_channel.invokeMethod<void>('stop').catchError((Object _) {}));
    }
  }

  bool current(int id) => mounted && id == generation && api.current;

  Future<void> start() async {
    if (running || !api.current) return;
    final id = ++generation;
    setState(() {
      error = null;
      running = true;
    });
    try {
      await _channel
          .invokeMethod<void>('start')
          .timeout(const Duration(seconds: 45));
      if (!current(id)) return;
      final elapsed = Stopwatch()..start();
      int nextCheck = 0, lastFrame = 0;
      while (current(id)) {
        final bytes = await _channel
            .invokeMethod<Uint8List>('frame')
            .timeout(const Duration(seconds: 6));
        if (!current(id)) return;
        if (bytes != null && bytes.isNotEmpty) {
          lastFrame = elapsed.elapsedMilliseconds;
          final codec = await ui.instantiateImageCodec(bytes);
          late final ui.FrameInfo frame;
          try {
            frame = await codec.getNextFrame();
          } finally {
            codec.dispose();
          }
          if (!current(id)) {
            frame.image.dispose();
            return;
          }
          // Camera pixels never enter the shared Flutter image cache.
          final previous = preview;
          setState(() => preview = frame.image);
          previous?.dispose();
          if (lastFrame >= nextCheck) {
            nextCheck = lastFrame + 300;
            final peer = await api.scanFrame(bytes);
            if (!current(id)) return;
            if (peer != null) {
              stop();
              if (mounted && ModalRoute.isCurrentOf(context) == true) {
                Navigator.pop(context, peer);
              }
              return;
            }
          }
        } else if (elapsed.elapsedMilliseconds - lastFrame > 6000) {
          throw TimeoutException('camera');
        }
        await Future<void>.delayed(const Duration(milliseconds: 65));
      }
    } catch (e) {
      if (!current(id)) return;
      setState(() {
        stop();
        error = switch (e) {
          PlatformException(code: 'permission') =>
            context.l10n.cameraPermission,
          PlatformException() ||
          MissingPluginException() ||
          TimeoutException() => context.l10n.cameraUnavailable,
          _ => context.l10n.errorText(e, action: ErrorAction.scan),
        };
      });
    }
  }

  void cancel() {
    stop();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (popped, _) {
      if (popped) stop();
    },
    child: Dialog(
      backgroundColor: context.air.surface,
      insetPadding: const EdgeInsets.all(14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: SizedBox(
        width: 520,
        height: 520,
        child: Column(
          children: [
            ListTile(
              title: Text(
                context.l10n.scan,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
              ),
              trailing: IconButton(
                onPressed: cancel,
                tooltip: context.l10n.closeScanner,
                icon: const Icon(Icons.close),
              ),
            ),
            Expanded(
              child: error != null
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(
                              Icons.no_photography_outlined,
                              color: context.air.muted,
                              size: 38,
                            ),
                            const SizedBox(height: 16),
                            Text(error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: start,
                              child: Text(context.l10n.retry),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ColoredBox(
                      color: const Color(0xff15241e),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (preview != null)
                            RawImage(image: preview, fit: BoxFit.contain)
                          else
                            const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            if (error == null)
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(context.l10n.scanHint, textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    ),
  );
}
