// The facets panel with several groups: a line each with its active
// choice, opening the group's page; Back to the list; a pick returns it.
// Made-up groups.

import 'package:comiccatcher_flutter/core/feed/facets.dart';
import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations.dart';
import 'package:comiccatcher_flutter/ui/feed/facets_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _groups = [
  FacetGroup('Sort', [
    FacetOption(title: 'Title', url: 'https://example.test/?sort=title', active: true),
    FacetOption(title: 'Date', url: 'https://example.test/?sort=date'),
  ]),
  FacetGroup('Language', [
    FacetOption(title: 'English', url: 'https://example.test/?lang=en', count: 12),
    FacetOption(title: 'French', url: 'https://example.test/?lang=fr', count: 3, active: true),
  ]),
];

void main() {
  testWidgets('several groups: a line each with its active choice; its page; Back to the list; a pick returns it',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    (FacetGroup, FacetOption)? picked;
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs), appModeProvider.overrideWithValue(AppMode.touch)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (anchor) => TextButton(
              onPressed: () async => picked = await showFacets(anchor, _groups),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    Finder line(String group) => find.byKey(ValueKey('setting-facet-${_groups.indexWhere((g) => g.title == group)}'));
    expect(find.descendant(of: line('Sort'), matching: find.text('Title')), findsOneWidget);
    expect(find.descendant(of: line('Language'), matching: find.text('French')), findsOneWidget);

    await tester.tap(line('Language'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('setting-option-English')), findsOneWidget);
    expect(line('Sort'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('settings-back')));
    await tester.pumpAndSettle();
    expect(line('Sort'), findsOneWidget);

    await tester.tap(line('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('setting-option-Date')));
    await tester.pumpAndSettle();
    expect((picked?.$1.title, picked?.$2.title), ('Sort', 'Date'));
    expect(find.byKey(const ValueKey('setting-option-Date')), findsNothing, reason: 'closed');
  });
}
