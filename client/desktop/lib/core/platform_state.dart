import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Resolve the bundled Go core from the executable, independent of the working directory.
String nativeLibraryPath({String? desktopOverride}) {
  if (Platform.isIOS) return '';
  if (Platform.isAndroid) return 'libairim.so';
  if (desktopOverride != null) return desktopOverride;
  final executable = File(Platform.resolvedExecutable).parent;
  if (Platform.isMacOS) {
    return p.join(executable.parent.path, 'Frameworks', 'libairim.dylib');
  }
  if (Platform.isLinux) return p.join(executable.path, 'lib', 'libairim.so');
  return p.join(executable.path, 'airim.dll');
}

/// Excludes the iOS runtime state directory from iCloud and Finder backups.
Future<void> excludeMobileStateFromBackup(Directory directory) async {
  if (!Platform.isIOS) return;
  const channel = MethodChannel('io.github.nyan233.airim/state');
  await channel.invokeMethod<void>('excludeFromBackup', directory.path);
}
