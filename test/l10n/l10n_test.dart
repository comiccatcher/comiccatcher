// The app's text comes from the ARB files (lib/l10n): the app provides
// them; every message has a description for translators.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/metadata/formatting.dart';
import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/core/reader/fit_zoom.dart';
import 'package:comiccatcher_flutter/core/reader/page_background.dart';
import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/core/reader/spreads.dart';
import 'package:comiccatcher_flutter/data/platform/ui_sounds.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart' show ScanPhase;
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart' show scanPhaseText;
import 'package:comiccatcher_flutter/l10n/l10n.dart';
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/ui/components/app_storage_comics.dart' show appStorageName;
import 'package:comiccatcher_flutter/ui/reader/reader_labels.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart' show appModeLabel, buildLabel, uiSoundLabel;
import 'package:comiccatcher_flutter/ui/screens/settings_view.dart' show kLanguageNames;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

void main() {
  test("the app's own library folder: named in the language, private or in Files (iOS)", () {
    final fr = lookupAppLocalizations(const Locale('fr'));
    for (final l in [en, fr]) {
      expect(appStorageName(l, inFiles: false), l.storageAppPrivate);
      expect(appStorageName(l, inFiles: true), l.storageAppInFiles);
    }
    expect(appStorageName(en, inFiles: false), isNot(appStorageName(en, inFiles: true)));
  });

  test("the About section's build line: commit and date, or a development build, with its date when stamped", () {
    expect(buildLabel(en, commit: 'e53dee3', date: '2026-12-23T14:25:00-08:00'), 'Build e53dee3 · 2026-12-23T14:25:00-08:00');
    expect(buildLabel(en, commit: 'e53dee3-dirty', date: ''), 'Build e53dee3-dirty');
    expect(buildLabel(en, commit: '', date: '2026-12-23T14:25:00+00:00'),
        '${en.settingsDevelopmentBuild} · 2026-12-23T14:25:00+00:00');
    expect(buildLabel(en), en.settingsDevelopmentBuild, reason: 'tests run unstamped');
    final fr = lookupAppLocalizations(const Locale('fr'));
    expect(buildLabel(fr, commit: 'e53dee3', date: ''), fr.settingsBuild('e53dee3'));
  });

  test('a library scan: each stage its own words; done says nothing', () {
    String text(ScanPhase phase) => scanPhaseText(en, ScanState(isScanning: true, current: 3, total: 10, phase: phase));
    expect(text(ScanPhase.starting), en.libraryScanStarting);
    expect(text(ScanPhase.discovering), en.libraryScanDiscovering);
    expect(text(ScanPhase.updating), en.libraryScanUpdated(3, 10));
    expect(text(ScanPhase.updating), 'Updated 3/10...');
    expect(text(ScanPhase.done), isEmpty);
  });

  test("a catalog's untitled parts: each its own message", () {
    final t = feedFallbackTitles(en);
    expect([t.feed, t.browse, t.publications, t.group, t.up, t.untitled, t.unknown], [
      en.feedFallbackPage,
      en.feedFallbackBrowse,
      en.feedFallbackPublications,
      en.feedFallbackGroup,
      en.feedFallbackUp,
      en.feedFallbackUntitled,
      en.feedFallbackUnknown,
    ]);
  });

  test('every English message has a description for translators', () {
    final arb = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    final messages = arb.keys.where((k) => !k.startsWith('@'));
    expect(messages, isNotEmpty);
    for (final key in messages) {
      final meta = arb['@$key'];
      expect(meta is Map && (meta['description'] as String? ?? '').trim().isNotEmpty, isTrue, reason: key);
    }
  });

  test("every language: every English message, with the same placeholders; named in itself on the Language page", () {
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    final messages = en.keys.where((k) => !k.startsWith('@')).toList();
    final placeholder = RegExp(r'\{(\w+)[,}]');
    Set<String> names(String text) => {for (final m in placeholder.allMatches(text)) m.group(1)!};
    for (final locale in AppLocalizations.supportedLocales) {
      final code = locale.languageCode;
      expect(kLanguageNames[code], isNotNull, reason: '$code: a name on the Language page');
      if (code == 'en') continue;
      final arb = jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync()) as Map<String, dynamic>;
      for (final key in messages) {
        expect(arb[key], isA<String>(), reason: '$code: $key');
        expect(names(arb[key] as String), names(en[key] as String), reason: '$code: $key');
      }
    }
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode), containsAll(['de', 'it', 'pt']));
  });

  testWidgets("the app provides its localizations (not the lookup's English stand-in)", (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const ComicCatcherApp(),
    ));
    await tester.pump();
    final context = tester.element(find.text(lookupAppLocalizations(const Locale('en')).navLibrary).first);
    expect(Localizations.of<AppLocalizations>(context, AppLocalizations), isNotNull);
    expect(Intl.defaultLocale, Localizations.localeOf(context).toLanguageTag(), reason: "intl's formatting (dates) in the app's language");
    expect(formatPublicationDate(3, 2024), 'March 2024', reason: "the language's date data is loaded");
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a widget pumped alone (no app above it) reads English', (tester) async {
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(builder: (context) => Text(context.l10n.navLibrary)),
    ));
    expect(find.text('Library'), findsOneWidget);
  });

  test('file sizes: bytes, KB and MB to one decimal, GB to two (as the popover always showed them)', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(fileSize(en, 512), '512 B');
    expect(fileSize(en, 1536), '1.5 KB');
    expect(fileSize(en, 5 * 1024 * 1024 + 300 * 1024), '5.3 MB');
    expect(fileSize(en, 3 * 1024 * 1024 * 1024 ~/ 2), '1.50 GB');
  });


  test("credit roles: the metadata's English keys read as themselves in English; others pass through", () {
    final en = lookupAppLocalizations(const Locale('en'));
    for (final role in ['Writer', 'Author', 'Artist', 'Penciller', 'Inker', 'Colorist', 'Letterer', 'Cover Artist', 'Editor', 'Contributor']) {
      expect(creditRole(en, role), role);
    }
    expect(creditRole(en, 'Translator'), 'Translator');
  });

  test("the reader's and settings' choices each have their own name", () {
    final en = lookupAppLocalizations(const Locale('en'));
    void distinct<T>(List<T> values, String Function(AppLocalizations, T) name) {
      final names = [for (final v in values) name(en, v)];
      expect(names.toSet(), hasLength(values.length), reason: '$names');
      expect(names.every((n) => n.isNotEmpty), isTrue);
    }

    distinct(FitMode.values, fitLabel);
    distinct(PageLayout.values, layoutLabel);
    distinct(BackgroundMode.values, backgroundLabel);
    distinct(PageQuality.values, qualityLabel);
    distinct(TapTurn.values, tapTurnLabel);
    distinct(SwipeTurn.values, swipeTurnLabel);
    distinct(AppMode.values, appModeLabel);
    distinct(UiSoundLevel.values, uiSoundLabel);
    expect(appModeLabel(en, AppMode.tv), 'TV');
    expect(uiSoundLabel(en, UiSoundLevel.imperceptible), 'Imperceptible');
    expect(backgroundLabel(en, BackgroundMode.black), 'Black');
    expect(fitLabel(en, FitMode.fitWidth), 'Full Width');
  });

}
