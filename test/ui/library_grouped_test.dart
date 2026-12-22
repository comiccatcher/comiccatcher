// Library grouped view: the Miscellaneous group is a grid, whichever
// position it lands in when the groups change.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/card_ribbon.dart';
import 'package:comiccatcher_flutter/ui/components/grouped_section.dart';
import 'package:comiccatcher_flutter/ui/components/section_header.dart';
import 'package:comiccatcher_flutter/ui/screens/comic_detail_view.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _section(String title) =>
    find.byWidgetPredicate((w) => w is GroupedSection && w.title == title, skipOffstage: false);

void main() {
  testWidgets('turning on Misc Grouping shows Miscellaneous as a grid', (tester) async {
    SharedPreferences.setMockInitialValues({
      kSettingLibraryDir: '/books',
      kSettingViewMode: kViewModeGroup,
      kSettingGroupBy: kDefaultGroupBy,
      kSettingShowMiscGroup: false,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      var n = 0;
      for (final series in ['Alpha', 'Alpha', 'Lone', 'Zeta', 'Zeta']) {
        await db.into(db.comics).insert(ComicsCompanion.insert(
              filePath: '/books/${n++}.cbz',
              fileMtime: 0,
              series: Value(series),
              issue: Value('$n'),
            ));
      }
    });
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: LibraryTab()),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Alpha, Lone, Zeta: one carousel each.
    expect(_section('Lone'), findsOneWidget);
    // The same header as the browser's sections.
    expect(find.descendant(of: _section('Lone'), matching: find.byType(SectionHeaderRow)), findsOneWidget);

    await tester.runAsync(() => container.read(settingsProvider.notifier).setShowMiscGroup(true));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Alpha, Zeta, Miscellaneous (Lone): Miscellaneous takes the place
    // Zeta's carousel had.
    expect(_section('Miscellaneous'), findsOneWidget);
    expect(find.descendant(of: _section('Miscellaneous'), matching: find.byType(CardRibbon)), findsNothing);
    expect(find.descendant(of: _section('Zeta'), matching: find.byType(CardRibbon)), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
  testWidgets("a comic's shelf is its group", (tester) async {
    SharedPreferences.setMockInitialValues({
      kSettingLibraryDir: '/books',
      kSettingViewMode: kViewModeGroup,
      kSettingGroupBy: kDefaultGroupBy,
      kSettingShowMiscGroup: false,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      var n = 0;
      for (final series in ['Alpha', 'Alpha', 'Zeta', 'Zeta', 'Zeta']) {
        await db.into(db.comics).insert(ComicsCompanion.insert(
              filePath: '/books/${n++}.cbz',
              fileMtime: 0,
              series: Value(series),
              issue: Value('$n'),
            ));
      }
    });
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
      ],
      child: const MaterialApp(home: LibraryTab()),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('Zeta #4'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final detail = tester.widget<ComicDetailView>(find.byType(ComicDetailView));
    expect(detail.localShelf!.map((c) => c.issue), ['3', '4', '5']);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
