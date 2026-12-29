// The app's text in the user's language: context.l10n.libraryTitle.
// The messages are in app_en.arb (English, the template) and its
// translations; flutter gen-l10n writes app_localizations*.dart from them.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../core/feed/feed_reconciler.dart' show FeedFallbackTitles;
import 'app_localizations.dart';

export 'app_localizations.dart';

/// English, for a widget with no app localizations above it (a screen
/// pumped alone in a widget test): its text as the template has it.
final AppLocalizations _english = lookupAppLocalizations(const Locale('en'));

extension L10n on BuildContext {
  AppLocalizations get l10n => Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _english;
}

/// The navigation items' names, in the shell's order (kLibrarySection...).
/// The words for titles a catalog leaves out, in [l]'s language.
FeedFallbackTitles feedFallbackTitles(AppLocalizations l) => FeedFallbackTitles(
      feed: l.feedFallbackPage,
      browse: l.feedFallbackBrowse,
      publications: l.feedFallbackPublications,
      group: l.feedFallbackGroup,
      up: l.feedFallbackUp,
      untitled: l.feedFallbackUntitled,
      unknown: l.feedFallbackUnknown,
    );

List<String> navSectionLabels(AppLocalizations l) => [l.navLibrary, l.navCatalogs, l.navSettings];

/// A credit's role, as the metadata names it (Writer, Penciller...: the
/// English keys formatArtistCredits works with), in the language; any
/// other role as it is.
String creditRole(AppLocalizations l, String role) => switch (role) {
      'Writer' => l.roleWriter,
      'Author' => l.roleAuthor,
      'Artist' => l.roleArtist,
      'Penciller' => l.rolePenciller,
      'Inker' => l.roleInker,
      'Colorist' => l.roleColorist,
      'Letterer' => l.roleLetterer,
      'Cover Artist' => l.roleCoverArtist,
      'Editor' => l.roleEditor,
      'Contributor' => l.roleContributor,
      _ => role,
    };

/// A file's size: bytes, or KB / MB to one decimal, GB to two, with the
/// language's decimal mark.
String fileSize(AppLocalizations l, int bytes) {
  String n(double v, int decimals) => NumberFormat.decimalPatternDigits(locale: l.localeName, decimalDigits: decimals).format(v);
  const k = 1024;
  if (bytes < k) return l.sizeBytes('$bytes');
  if (bytes < k * k) return l.sizeKB(n(bytes / k, 1));
  if (bytes < k * k * k) return l.sizeMB(n(bytes / (k * k), 1));
  return l.sizeGB(n(bytes / (k * k * k), 2));
}
