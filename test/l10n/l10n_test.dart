// The app's text comes from the ARB files (lib/l10n): the app provides
// them; every message has a description for translators.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/l10n/l10n.dart';
import 'package:comiccatcher_flutter/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every English message has a description for translators', () {
    final arb = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
    final messages = arb.keys.where((k) => !k.startsWith('@'));
    expect(messages, isNotEmpty);
    for (final key in messages) {
      final meta = arb['@$key'];
      expect(meta is Map && (meta['description'] as String? ?? '').trim().isNotEmpty, isTrue, reason: key);
    }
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

}
