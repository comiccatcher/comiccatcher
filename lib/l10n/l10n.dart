// The app's text in the user's language: context.l10n.libraryTitle.
// The messages are in app_en.arb (English, the template) and its
// translations; flutter gen-l10n writes app_localizations*.dart from them.

import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// English, for a widget with no app localizations above it (a screen
/// pumped alone in a widget test): its text as the template has it.
final AppLocalizations _english = lookupAppLocalizations(const Locale('en'));

extension L10n on BuildContext {
  AppLocalizations get l10n => Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _english;
}

/// The navigation items' names, in the shell's order (kLibrarySection...).
List<String> navSectionLabels(AppLocalizations l) => [l.navLibrary, l.navCatalogs, l.navSettings];
