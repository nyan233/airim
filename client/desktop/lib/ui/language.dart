import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../l10n/strings.dart';

class LanguagePreference {
  final File file;
  Future<void> _writes = Future.value();

  LanguagePreference(Directory directory)
    : file = File(p.join(directory.path, 'language.txt'));

  Future<Locale?> load() async {
    try {
      final code = (await file.readAsString()).trim();
      return AppLocalizations.supportedLocales
          .where((locale) => locale.languageCode == code)
          .firstOrNull;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<void> save(Locale? locale) =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        await file.writeAsString(locale?.languageCode ?? '', flush: true);
      });
}

class LanguageScope extends InheritedWidget {
  final Locale? locale;
  final ValueChanged<Locale?>? onChanged;
  const LanguageScope({
    super.key,
    required this.locale,
    required this.onChanged,
    required super.child,
  });

  static LanguageScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>();

  @override
  bool updateShouldNotify(LanguageScope oldWidget) =>
      locale != oldWidget.locale || onChanged != oldWidget.onChanged;
}

Future<void> chooseLanguage(BuildContext context) async {
  final settings = LanguageScope.of(context);
  final change = settings?.onChanged;
  if (change == null) return;
  final current = settings?.locale?.languageCode ?? '';
  final code = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(ctx.l10n.language),
      children: [
        for (final (code, label) in [
          ('', ctx.l10n.systemLanguage),
          ('zh', '简体中文'),
          ('en', 'English'),
        ])
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(label),
            selected: code == current,
            trailing: code == current ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.pop(ctx, code),
          ),
      ],
    ),
  );
  if (code != null && context.mounted) {
    change(code.isEmpty ? null : Locale(code));
  }
}

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (LanguageScope.of(context)?.onChanged == null) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      icon: const Icon(Icons.language_rounded, size: 18),
      label: Text(context.l10n.language),
      onPressed: () => chooseLanguage(context),
    );
  }
}
