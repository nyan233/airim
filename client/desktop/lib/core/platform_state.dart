import 'dart:io';

import 'package:flutter/services.dart';

/// Excludes the iOS runtime state directory from iCloud and Finder backups.
Future<void> excludeMobileStateFromBackup(Directory directory) async {
  if (!Platform.isIOS) return;
  const channel = MethodChannel('io.airim/state');
  await channel.invokeMethod<void>('excludeFromBackup', directory.path);
}
