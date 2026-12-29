import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../l10n/strings.dart';

/// As with the language, appearance belongs to the device, not a chat session.
class AppearancePreference {
  final File file;
  Future<void> _writes = Future.value();

  AppearancePreference(Directory directory)
    : file = File(p.join(directory.path, 'theme.txt'));

  Future<ThemeMode> load() async {
    try {
      final value = (await file.readAsString()).trim();
      return ThemeMode.values.where((mode) => mode.name == value).firstOrNull ??
          ThemeMode.system;
    } on FileSystemException {
      return ThemeMode.system;
    } on FormatException {
      return ThemeMode.system;
    }
  }

  Future<void> save(ThemeMode mode) =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        await file.writeAsString(mode.name, flush: true);
      });
}

class AppearanceScope extends InheritedWidget {
  final ValueChanged<ThemeMode>? onChanged;
  final ThemeMode mode;
  const AppearanceScope({
    required this.mode,
    super.key,
    required this.onChanged,
    required super.child,
  });

  @override
  bool updateShouldNotify(AppearanceScope oldWidget) =>
      mode != oldWidget.mode || onChanged != oldWidget.onChanged;
}

class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key, this.tile = false});
  final bool tile;

  @override
  Widget build(BuildContext context) {
    final change = context
        .dependOnInheritedWidgetOfExactType<AppearanceScope>()
        ?.onChanged;
    if (change == null) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final icon = Icon(dark ? LucideIcons.sun : LucideIcons.moon);
    final label = dark ? context.l10n.lightMode : context.l10n.darkMode;
    void toggle() => change(dark ? ThemeMode.light : ThemeMode.dark);
    return tile
        ? ListTile(leading: icon, title: Text(label), onTap: toggle)
        : IconButton(tooltip: label, icon: icon, onPressed: toggle);
  }
}
