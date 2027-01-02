// The library's view preferences panel: View, Sort, Cards; grouping only
// in the grouped view; the group choices without icons; picks saved.

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/local/database.dart' show kCatalogLayoutLists;
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/screens/library_view_options.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

Future<ProviderContainer> _open(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({kSettingViewMode: kViewModeGrid});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs), appModeProvider.overrideWithValue(AppMode.touch)]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: Builder(
          builder: (anchor) => TextButton(onPressed: () => showLibraryViewOptions(anchor), child: const Text('open')),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('grouping is greyed out until the view is grouped; the group choices have no icons', (tester) async {
    final container = await _open(tester);
    final groupBy = find.byKey(const ValueKey('setting-group-by'));
    bool misc() => tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, en.libraryMiscGrouping)).onChanged != null;
    expect((tester.widget<ListTile>(groupBy).enabled, misc()), (false, false));

    await tester.tap(find.byKey(const ValueKey('setting-view')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('setting-option-${en.libraryGroupMode}')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).viewMode, kViewModeGroup);
    expect(groupBy, findsOneWidget, reason: 'a page of choices alone: the pick goes back to the list');
    expect((tester.widget<ListTile>(groupBy).enabled, misc()), (true, true));

    await tester.tap(groupBy);
    await tester.pumpAndSettle();
    final writer = find.byKey(ValueKey('setting-option-${en.libraryWriter}'));
    expect(find.descendant(of: writer, matching: find.byType(AppIcon)), findsNothing);
    await tester.tap(writer);
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).groupBy, kGroupByWriter);
  });

  testWidgets("Layout: Cards or Lists, saved; in Lists the cards' own settings greyed (their stepper takes no tap)",
      (tester) async {
    final container = await _open(tester);
    bool labels() => tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, en.libraryShowLabels)).onChanged != null;
    final bigger = find.byTooltip(en.libraryLargerCards);
    expect(labels(), isTrue);
    await tester.ensureVisible(bigger);
    await tester.pumpAndSettle();
    final start = container.read(settingsProvider).cardScale;
    await tester.tap(bigger);
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).cardScale, greaterThan(start), reason: 'live with Cards');
    await tester.ensureVisible(find.byKey(const ValueKey('setting-layout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('setting-layout')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('setting-option-${en.viewLayoutMixed}')), findsNothing, reason: 'no Mixed in the library');
    await tester.tap(find.byKey(ValueKey('setting-option-${en.viewLayoutLists}')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).libraryLayout, kCatalogLayoutLists);
    expect((await SharedPreferences.getInstance()).getString(kSettingLibraryLayout), kCatalogLayoutLists);
    expect(labels(), isFalse);
    final scale = container.read(settingsProvider).cardScale;
    await tester.ensureVisible(bigger);
    await tester.pumpAndSettle();
    await tester.tap(bigger, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).cardScale, scale, reason: 'Card Size greyed');
  });

  testWidgets('View Mode: File, All Comics, Grouped', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('setting-view')));
    await tester.pumpAndSettle();
    for (final mode in [en.libraryFileMode, 'All Comics', 'Grouped']) {
      expect(find.byKey(ValueKey('setting-option-$mode')), findsOneWidget, reason: mode);
    }
  });

  testWidgets('Sort By: its choices with icons, Last Read a clock; a pick is saved', (tester) async {
    final container = await _open(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('setting-sort-by')));
    await tester.tap(find.byKey(const ValueKey('setting-sort-by')));
    await tester.pumpAndSettle();
    final lastRead = find.byKey(ValueKey('setting-option-${en.libraryLastRead}'));
    expect(tester.widget<AppIcon>(find.descendant(of: lastRead, matching: find.byType(AppIcon))).name, 'clock');
    await tester.tap(lastRead);
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).librarySortOrder, kSortLastRead);
  });
}
