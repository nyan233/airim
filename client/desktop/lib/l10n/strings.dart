import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

export '../core/client_issue.dart';
export 'errors.dart';
export 'generated/app_localizations.dart';

// Also support standalone pages hosted outside AirimApp (e.g. widget tests).
final defaultStrings = lookupAppLocalizations(const Locale('zh'));

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      defaultStrings;
}
