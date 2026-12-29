// The app's English text, as the tests find it (lib/l10n/app_en.arb).

import 'package:comiccatcher_flutter/l10n/l10n.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';

final AppLocalizations en = lookupAppLocalizations(const Locale('en'));

/// Gives the app [language] (a stand-in, say), whatever the locale: for a
/// MaterialApp's localizationsDelegates.
class GivenLanguage extends LocalizationsDelegate<AppLocalizations> {
  final AppLocalizations language;
  const GivenLanguage(this.language);
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) => SynchronousFuture(language);
  @override
  bool shouldReload(GivenLanguage old) => old.language != language;
}
