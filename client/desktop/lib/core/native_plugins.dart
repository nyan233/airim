import 'dart:io';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';

/// Windows registers each native plugin once per engine on its platform thread.
/// Older runners and the other platforms register the plugins at startup.
Future<void> ensureWindowsPlugin(String name) async {
  if (!Platform.isWindows) return;
  try {
    await const MethodChannel('airim/plugins').invokeMethod<void>(name);
  } on MissingPluginException {
    // A previous runner already registered the plugins.
  }
}

Future<void>? _player;
Future<void> ensureDesktopPlayback() => _player ??= _initializePlayback();

Future<void> _initializePlayback() async {
  try {
    await ensureWindowsPlugin('playback');
    MediaKit.ensureInitialized();
  } catch (_) {
    _player = null;
    rethrow;
  }
}
