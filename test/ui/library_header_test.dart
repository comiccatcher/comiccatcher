// Library's top bar: separate buttons on wide screens; on a phone, one
// More menu with the same actions and view preferences.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/ui/keys/menu_back.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/l10n.dart';
import '../support/no_scan.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<String> _wideButtons = ['Select Mode', 'Scan Library', 'View Options'];

Future<ProviderContainer> _pump(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues({kSettingLibraryDir: '/books', kSettingShowLabels: false});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    databaseProvider.overrideWithValue(db),
      noScan(db),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const MaterialApp(home: LibraryTab())));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  return container;
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  // As main.dart: before the test app's own Back handler.
  setUpAll(() => WidgetsBinding.instance.addObserver(MenuBack.instance));
  tearDownAll(() => WidgetsBinding.instance.removeObserver(MenuBack.instance));

  testWidgets("the title says the view: files, a grid, or grouped by what", (tester) async {
    final container = await _pump(tester, const Size(1200, 900));
    Finder title(String view) => find.text('${en.libraryTitle} · $view', findRichText: true);
    expect(title(en.libraryViewBySeries), findsOneWidget, reason: 'the default: grouped by series');
    expect(find.byKey(const Key('library-header-logo')), findsOneWidget, reason: "the app's logo, as a catalog's");
    final settings = container.read(settingsProvider.notifier);
    Future<void> step(Future<void> Function() change) async {
      await tester.runAsync(change);
      await tester.pump();
    }

    await step(() => settings.setViewMode(kViewModeGrid));
    expect(title(en.libraryViewGrid), findsOneWidget);

    await step(() => settings.setViewMode(kViewModeFile));
    expect(title(en.libraryViewFiles), findsOneWidget);
    await step(() => settings.setViewMode(kViewModeGroup));
    expect(title(en.libraryViewBySeries), findsOneWidget);
    for (final (by, view) in [
      (kGroupByPublisher, en.libraryViewByPublisher),
      (kGroupByWriter, en.libraryViewByWriter),
      (kGroupByArtist, en.libraryViewByArtist),
      (kGroupBySeries, en.libraryViewBySeries),
    ]) {
      await step(() => settings.setGroupBy(by));
      expect(title(view), findsOneWidget, reason: by);
    }
    await _end(tester);
  });

  testWidgets('wide: separate buttons, no More menu', (tester) async {
    await _pump(tester, const Size(1200, 900));
    for (final label in _wideButtons) {
      expect(find.byTooltip(label), findsOneWidget, reason: label);
    }
    expect(find.byTooltip(en.headerMore), findsNothing);
    await _end(tester);
  });

  testWidgets('phone: one More menu with the actions and View Preferences, which opens them in a sheet', (tester) async {
    final container = await _pump(tester, const Size(390, 844));
    for (final label in _wideButtons) {
      expect(find.byTooltip(label), findsNothing, reason: label);
    }
    await tester.tap(find.byTooltip(en.headerMore));
    await tester.pumpAndSettle();
    for (final label in [en.selectMode, en.libraryScan, en.libraryViewPreferences]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text(en.libraryViewPreferences));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    // The headings ("Cards" is also the Layout's value).
    for (final label in [en.librarySectionView, en.librarySectionSort, en.viewSectionCards]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    final before = container.read(settingsProvider).showLabels;
    await tester.ensureVisible(find.text(en.libraryShowLabels));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.libraryShowLabels));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).showLabels, !before);
    await _end(tester);
  });

  testWidgets("phone: the system Back (Android's back gesture) closes the More menu, nothing else", (tester) async {
    await _pump(tester, const Size(390, 844));
    await tester.tap(find.byTooltip(en.headerMore));
    await tester.pumpAndSettle();
    expect(find.text(en.libraryScan), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text(en.libraryScan), findsNothing);
    await _end(tester);
  });

  testWidgets('phone: Select Mode fits, its actions as icons', (tester) async {
    await _pump(tester, const Size(360, 640));
    await tester.tap(find.byTooltip(en.headerMore));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select Mode'));
    await tester.pumpAndSettle();
    // The bar the catalog browser has, under the header.
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget);
    expect(find.text('0 items'), findsOneWidget);
    for (final action in ['Cancel', 'Mark Read', 'Mark Unread', 'Delete Selected']) {
      expect(find.byTooltip(action), findsOneWidget, reason: action);
    }
    expect(tester.takeException(), isNull, reason: 'no overflow');
    await _end(tester);
  });

  testWidgets('wide: Select Mode keeps its labelled buttons', (tester) async {
    await _pump(tester, const Size(1200, 900));
    await tester.tap(find.byTooltip('Select Mode'));
    await tester.pumpAndSettle();
    for (final action in ['Cancel', 'Mark Read', 'Mark Unread', 'Delete Selected']) {
      expect(find.text(action), findsOneWidget, reason: action);
    }
    await _end(tester);
  });
}
