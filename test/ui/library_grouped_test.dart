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
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/no_scan.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

Finder _section(String title) =>
    find.byWidgetPredicate((w) => w is GroupedSection && w.title == title, skipOffstage: false);

void main() {
  testWidgets("a comic with no series or title: its group and label in the app's language", (tester) async {
    SharedPreferences.setMockInitialValues({
      kSettingLibraryDir: '/books',
      kSettingViewMode: kViewModeGroup,
      kSettingGroupBy: kGroupBySeries,
      kSettingShowMiscGroup: false,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() => db.into(db.comics).insert(ComicsCompanion.insert(filePath: '/books/a.cbz', fileMtime: 0)));
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      noScan(db),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: [GivenLanguage(_OtherLanguage()), DefaultMaterialLocalizations.delegate, DefaultWidgetsLocalizations.delegate],
        home: const LibraryTab(),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(_section('Sans série'), findsOneWidget);
    expect(find.text('BD inconnue', skipOffstage: false), findsWidgets);
    expect(find.text('Unknown Comic', skipOffstage: false), findsNothing);
  });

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
      noScan(db),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: LibraryTab()),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Alpha, Lone, Zeta: one carousel each, titled with their issues.
    expect(_section('Alpha 1,2'), findsOneWidget);
    expect(_section('Lone 3'), findsOneWidget);
    // The same header as the browser's sections.
    expect(find.descendant(of: _section('Lone 3'), matching: find.byType(SectionHeaderRow)), findsOneWidget);

    await tester.runAsync(() => container.read(settingsProvider.notifier).setShowMiscGroup(true));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Alpha, Zeta, Miscellaneous (Lone): Miscellaneous takes the place
    // Zeta's carousel had.
    // Python: Miscellaneous counts its comics.
    expect(_section('1 Miscellaneous'), findsOneWidget);
    expect(find.descendant(of: _section('1 Miscellaneous'), matching: find.byType(CardRibbon)), findsNothing);
    expect(find.descendant(of: _section('Zeta 4,5'), matching: find.byType(CardRibbon)), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
  /// Grouped by series (Alpha: 2, Zeta: 3); taps Zeta #4.
  Future<void> openZeta4(WidgetTester tester, {bool skip = false}) async {
    SharedPreferences.setMockInitialValues({
      kSettingLibraryDir: '/books',
      kSettingViewMode: kViewModeGroup,
      kSettingGroupBy: kDefaultGroupBy,
      kSettingShowMiscGroup: false,
      kSettingLibrarySkipDetail: skip,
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
      noScan(db),
        appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
        appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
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
  }

  testWidgets("a comic's shelf is its group", (tester) async {
    await openZeta4(tester);
    final detail = tester.widget<ComicDetailView>(find.byType(ComicDetailView));
    expect(detail.localShelf!.map((c) => c.issue), ['3', '4', '5']);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });


  testWidgets("Skip book details screen: a comic opens in the reader, reading on through its group", (tester) async {
    await openZeta4(tester, skip: true);
    expect(find.byType(ComicDetailView), findsNothing);
    final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
    expect(reader.shelf!.length, 3, reason: 'its group');
    expect(reader.shelfIndex, 1);
    expect(reader.book.title, reader.shelf!.bookAt(1).title);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets("right-click a group's header: its menu; Mark Group as Read marks its comics", (tester) async {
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
      for (final series in ['Alpha', 'Alpha', 'Zeta', 'Zeta']) {
        await db.into(db.comics).insert(ComicsCompanion.insert(
              filePath: '/books/${n++}.cbz',
              fileMtime: 0,
              series: Value(series),
              issue: Value('$n'),
              pageCount: const Value(10),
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
      noScan(db),
        appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
        appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
      ],
      child: const MaterialApp(home: LibraryTab()),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final header = find.descendant(of: _section('Zeta 3,4'), matching: find.byType(SectionHeaderRow));
    // Touch: a long press opens the same menu.
    await tester.longPressAt(tester.getCenter(header));
    await tester.pump();
    expect(find.text('Mark Group as Read'), findsOneWidget);
    // And a right-click (it moves the menu to where it was pressed).
    await tester.tapAt(tester.getCenter(header), buttons: kSecondaryButton);
    await tester.pump();
    for (final item in ['Mark Group as Read', 'Mark Group as Unread', 'Expand All', 'Collapse All', 'Delete Group']) {
      expect(find.text(item), findsOneWidget, reason: item);
    }
    await tester.tap(find.text('Mark Group as Read'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    final read = await tester.runAsync(() => db.select(db.comics).get());
    expect({for (final c in read!) c.series: c.currentPage}, {'Alpha': isNot(10), 'Zeta': 10});

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the grid follows the saved sort', (tester) async {
    SharedPreferences.setMockInitialValues({
      kSettingLibraryDir: '/books',
      kSettingViewMode: kViewModeGrid,
      kSettingLibrarySortDirection: kSortDescending,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      for (final (i, series) in ['Alpha', 'Beta'].indexed) {
        await db.into(db.comics).insert(ComicsCompanion.insert(
              filePath: '/books/$i.cbz',
              fileMtime: 0,
              series: Value(series),
              issue: const Value('1'),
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
      noScan(db),
        appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
        appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
      ],
      child: const MaterialApp(home: LibraryTab()),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.getTopLeft(find.text('Beta #1')).dx, lessThan(tester.getTopLeft(find.text('Alpha #1')).dx));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  group('librarySectionTitle (Python _rebuild_grouped_view)', () {
    Comic comic(String? issue) => Comic(
          id: 0,
          filePath: '/books/x.cbz',
          fileMtime: 0,
          issue: issue,
          currentPage: 0,
          pageCount: 0,
        );

    test('a series: its whole-numbered issues, as ranges', () {
      final comics = [for (final i in ['7', '3', '1', '2', '5', '4', '03', '7.5', '7a', null]) comic(i)];
      expect(librarySectionTitle(en, 'Saga', comics, kGroupBySeries), 'Saga 1-5,7');
      expect(librarySectionTitle(en, 'Saga', [comic(null), comic('1.5')], kGroupBySeries), 'Saga',
          reason: 'no whole numbers: the name alone');
    });

    test('other groupings: the name; Miscellaneous: its count', () {
      expect(librarySectionTitle(en, 'Image', [comic('1'), comic('2')], 'publisher'), 'Image');
      expect(librarySectionTitle(en, kMiscGroup, [comic('1'), comic('9')], kGroupBySeries), '2 Miscellaneous');
    });

    test("Miscellaneous and the groups lacking a field are shown in the language (their keys aren't); other groups as they are", () {
      final other = _OtherLanguage();
      expect(librarySectionTitle(other, kMiscGroup, [comic('1'), comic('9')], kGroupBySeries), '2 Divers');
      expect(libraryGroupName(other, kMiscGroup), 'Divers');
      expect(libraryGroupName(other, 'Saga'), 'Saga');
      expect(librarySectionTitle(other, kFallbackSeries, [comic('1'), comic('2')], kGroupBySeries), 'Sans série 1,2');
      expect(librarySectionTitle(other, kFallbackPublisher, [comic('1')], kGroupByPublisher), 'Éditeur inconnu');
      expect(libraryGroupName(other, kFallbackWriter), 'Scénariste inconnu');
      expect(libraryGroupName(other, kFallbackArtist), 'Dessinateur inconnu');
    });
  });
}

/// A stand-in language naming Miscellaneous otherwise.
class _OtherLanguage extends AppLocalizationsEn {
  @override
  String get libraryMiscGroup => 'Divers';
  @override
  String libraryMiscGroupCount(int count) => '$count Divers';
  @override
  String get libraryNoSeries => 'Sans série';
  @override
  String get libraryUnknownPublisher => 'Éditeur inconnu';
  @override
  String get libraryUnknownWriter => 'Scénariste inconnu';
  @override
  String get libraryUnknownArtist => 'Dessinateur inconnu';
  @override
  String get libraryUnknownComic => 'BD inconnue';
}
