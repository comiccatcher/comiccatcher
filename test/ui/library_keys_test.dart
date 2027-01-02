// The library's keys and select mode: the catalog browser's, shared
// (Python's BaseBrowserView and KeyboardBrowserNavigator), with the
// library's own actions.

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/local/local_covers.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/feed/book_list_row.dart';
import 'package:comiccatcher_flutter/ui/feed/nav_list_row.dart';
import 'package:comiccatcher_flutter/ui/components/section_header.dart';
import 'package:comiccatcher_flutter/ui/components/book_card.dart';
import 'package:comiccatcher_flutter/ui/components/card_grid.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/ui/keys/app_keys.dart';
import 'package:comiccatcher_flutter/ui/screens/comic_detail_view.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind, kSecondaryButton;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart' show navIndexProvider;
import 'package:comiccatcher_flutter/ui/window_title.dart' show kLibrarySection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/ui/keys/menu_back.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

const List<String> _series = ['Alpha', 'Alpha', 'Alpha', 'Zeta', 'Zeta'];

/// A database time no file on disk is newer than.
const double _keptMtime = 1e15;

/// A comic per [series] entry ('Alpha #1', 'Alpha #2' ...), in [dir],
/// which has a sub-folder Sub. [misc]: Misc grouping on.
Future<(ProviderContainer, AppDatabase)> _pump(
  WidgetTester tester, {
  required String viewMode,
  required Directory dir,
  List<String> series = _series,
  double width = 1200,
  bool misc = false,
  bool tv = false,
  bool lists = false,
  String dataDir = '/nonexistent',
}) async {
  SharedPreferences.setMockInitialValues({
    if (tv) kSettingAppMode: 'tv',
    kSettingLibraryDir: dir.path,
    kSettingViewMode: viewMode,
    kSettingGroupBy: kGroupBySeries,
    kSettingShowMiscGroup: misc,
    kSettingShowLabels: true,
    if (lists) kSettingLibraryLayout: kCatalogLayoutLists,
  });
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.runAsync(() async {
    var n = 0;
    for (final series in series) {
      n++;
      // On disk too, and newer in the database than on disk: the scan when
      // the library opens leaves them be.
      File('${dir.path}/$n.cbz').writeAsBytesSync(const []);
      await db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: '${dir.path}/$n.cbz',
            fileMtime: _keptMtime,
            series: Value(series),
            issue: Value('$n'),
            title: Value('$series #$n'),
            pageCount: const Value(10),
          ));
    }
  });
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    databaseProvider.overrideWithValue(db),
    appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
    appDataDirProvider.overrideWith((ref) async => dataDir),
  ]);
  addTearDown(container.dispose);
  // With the app-wide keys (Esc), as the app has them.
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      navigatorKey: navigator,
      builder: (context, child) => AppKeys(navigatorKey: navigator, child: child!),
      home: const LibraryTab(),
    ),
  ));
  await _settle(tester);
  return (container, db);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Directory _dir() {
  final dir = Directory.systemTemp.createTempSync('cc_library_keys');
  Directory('${dir.path}/Sub').createSync();
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

Finder _card(String title) => find.ancestor(of: find.text(title), matching: find.byType(BookCard));
BookCard _cardOf(WidgetTester tester, String title) => tester.widget<BookCard>(_card(title));
List<String> _atCursor(WidgetTester tester) =>
    [for (final c in tester.widgetList<BookCard>(find.byType(BookCard))) if (c.atCursor) c.title!];

Finder _row(String title) => find.ancestor(of: find.text(title), matching: find.byType(BookRow));
List<String> _rowsAtCursor(WidgetTester tester) =>
    [for (final r in tester.widgetList<BookRow>(find.byType(BookRow))) if (r.atCursor) r.title!];

/// The group header the cursor is on, if any.
String? _headerAtCursor(WidgetTester tester) =>
    tester.widgetList<SectionHeaderRow>(find.byType(SectionHeaderRow)).where((h) => h.atCursor).singleOrNull?.title;

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

void main() {
  // As main.dart: before the test app's own Back handler.
  setUpAll(() => WidgetsBinding.instance.addObserver(MenuBack.instance));
  tearDownAll(() => WidgetsBinding.instance.removeObserver(MenuBack.instance));

  testWidgets('Grid: Ctrl + arrows move the cursor; Enter opens its comic', (tester) async {
    await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    expect(_atCursor(tester), ['Alpha #1']);
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    expect(_atCursor(tester), ['Alpha #2']);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).localComic?.title, 'Alpha #2');
    await _end(tester);
  });

  testWidgets('TV: the cursor starts on the first comic; plain arrows move it; Enter opens', (tester) async {
    await _pump(tester, viewMode: kViewModeGrid, dir: _dir(), tv: true);
    expect(_atCursor(tester), ['Alpha #1'], reason: 'no key needed');
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(_atCursor(tester), ['Alpha #2']);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).localComic?.title, 'Alpha #2');
    await _end(tester);
  });

  testWidgets('TV folders: Enter goes into a folder; one Esc back up, the cursor staying on', (tester) async {
    final dir = _dir();
    await _pump(tester, viewMode: kViewModeFile, dir: dir, tv: true);
    for (var i = 0; i < 20 && find.text('Sub').evaluate().isEmpty; i++) {
      await _settle(tester);
    }
    expect(_atCursor(tester), ['Sub']);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('> ${dir.path}/Sub'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('> ${dir.path}'), findsOneWidget);
    expect(_atCursor(tester), isNotEmpty);
    await _end(tester);
  });

  testWidgets('Grouped: the cursor goes from group to group; \\ and [ collapse', (tester) async {
    await _pump(tester, viewMode: kViewModeGroup, dir: _dir());
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _ctrl(tester, LogicalKeyboardKey.arrowDown);
    expect(_headerAtCursor(tester), isNotNull, reason: "the next group's header first");
    expect(_atCursor(tester), isEmpty);
    await _ctrl(tester, LogicalKeyboardKey.arrowDown);
    expect(_atCursor(tester), ['Zeta #4']);

    await _key(tester, LogicalKeyboardKey.backslash);
    expect(find.text('Alpha #1'), findsNothing);
    expect(find.text('Zeta #4'), findsNothing);
    await _key(tester, LogicalKeyboardKey.backslash);
    expect(find.text('Zeta #4'), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.bracketLeft);
    expect(find.text('Alpha #1'), findsNothing, reason: 'the first group on screen');
    expect(find.text('Zeta #4'), findsOneWidget);
    await _end(tester);
  });

  testWidgets("Grouped: a group's header is a stop; Enter collapses and expands it; a collapsed group is passed "
      'by its header', (tester) async {
    await _pump(tester, viewMode: kViewModeGroup, dir: _dir());
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    expect(_atCursor(tester), ['Alpha #1']);
    await _ctrl(tester, LogicalKeyboardKey.arrowUp);
    final first = _headerAtCursor(tester);
    expect(first, isNotNull, reason: 'up from the top row: its header');
    expect(_atCursor(tester), isEmpty, reason: 'one thing marked at a time');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('Alpha #1'), findsNothing, reason: 'collapsed');
    expect(_headerAtCursor(tester), first, reason: 'the cursor stays on it');
    await _ctrl(tester, LogicalKeyboardKey.arrowDown);
    final next = _headerAtCursor(tester);
    expect(next, allOf(isNotNull, isNot(first)), reason: "past the collapsed group: the next one's header");
    await _ctrl(tester, LogicalKeyboardKey.arrowUp);
    expect(_headerAtCursor(tester), first, reason: 'back up to the collapsed one');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('Alpha #1'), findsOneWidget, reason: 'expanded');
    await _ctrl(tester, LogicalKeyboardKey.arrowDown);
    expect(_atCursor(tester), ['Alpha #1'], reason: 'down from the header: its cards');
    await _end(tester);
  });

  testWidgets("TV, grouped: Select held on a group's header opens its menu, the first item focused once let go; "
      "Back closes it; Select tapped collapses the group (on release)", (tester) async {
    await _pump(tester, viewMode: kViewModeGroup, dir: _dir(), tv: true);
    expect(_atCursor(tester), ['Alpha #1'], reason: 'where the cursor starts');
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(_headerAtCursor(tester), startsWith('Alpha'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(find.text(en.libraryMarkGroupRead), findsOneWidget, reason: 'its menu');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('Alpha #1'), findsOneWidget, reason: 'the hold did not collapse it');
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(focused?.findAncestorWidgetOfExactType<MenuItemButton>(), isNotNull, reason: 'on a menu item');
    // A remote's Back on Android: its key (the simulator needs a physical
    // key for it), then, for a key up the app leaves, the system Back.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.goBack, physicalKey: PhysicalKeyboardKey.escape);
    await _settle(tester);
    if (!await tester.sendKeyUpEvent(LogicalKeyboardKey.goBack, physicalKey: PhysicalKeyboardKey.escape)) {
      expect(await tester.binding.handlePopRoute(), isTrue, reason: 'the system Back goes no further');
    }
    await _settle(tester);
    expect(find.text(en.libraryMarkGroupRead), findsNothing, reason: "a remote's Back closes it");
    await _key(tester, LogicalKeyboardKey.select);
    expect(find.text('Alpha #1'), findsNothing, reason: 'a tap collapses it');
    await _end(tester);
  });

  testWidgets("TV, grouped: the system Back (a remote's Back on Android) closes a header's open menu, nothing else",
      (tester) async {
    await _pump(tester, viewMode: kViewModeGroup, dir: _dir(), tv: true);
    await _key(tester, LogicalKeyboardKey.arrowUp);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text(en.libraryMarkGroupRead), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue, reason: 'taken');
    await _settle(tester);
    expect(find.text(en.libraryMarkGroupRead), findsNothing, reason: 'the menu closed');
    expect(await tester.binding.handlePopRoute(), isFalse, reason: 'none open: not taken');
    await _end(tester);
  });

  testWidgets("Grouped: in Miscellaneous's grid the cursor's row is the grid's row on screen", (tester) async {
    final (container, _) = await _pump(tester,
        viewMode: kViewModeGroup,
        dir: _dir(),
        misc: true,
        width: 1000,
        series: ['Alpha', 'Alpha', for (var i = 1; i <= 9; i++) 'S0$i']);
    // The catalog's column rule; Miscellaneous holds S01 #3 ... S09 #11.
    final columns = cardColumns(1000, libraryCardMetrics(container.read(settingsProvider)));
    expect(columns, lessThan(9), reason: 'a second row to go down to');
    final below = 'S0${1 + columns} #${3 + columns}';
    expect(tester.getTopLeft(find.text(below)).dy, greaterThan(tester.getTopLeft(find.text('S01 #3')).dy),
        reason: 'on screen, the next row starts there');
    expect(tester.getTopLeft(find.text('S0$columns #${2 + columns}')).dy, tester.getTopLeft(find.text('S01 #3')).dy);
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _ctrl(tester, LogicalKeyboardKey.arrowDown); // its header
    await _ctrl(tester, LogicalKeyboardKey.arrowDown);
    expect(_atCursor(tester), ['S01 #3']);
    await _ctrl(tester, LogicalKeyboardKey.arrowDown);
    expect(_atCursor(tester), [below]);
    await _end(tester);
  });

  testWidgets('Folders: Enter goes into a folder; Esc back up', (tester) async {
    final dir = _dir();
    await _pump(tester, viewMode: kViewModeFile, dir: dir);
    // Folders come from the scan when the library opens.
    for (var i = 0; i < 20 && find.text('Sub').evaluate().isEmpty; i++) {
      await _settle(tester);
    }
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    expect(_atCursor(tester), ['Sub']);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('> ${dir.path}/Sub'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('> ${dir.path}'), findsOneWidget);
    await _end(tester);
  });

  testWidgets("Android's back as Esc: leaves select mode, goes up a folder, then leaves the app", (tester) async {
    var leftApp = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') leftApp++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await _settle(tester);
    }

    final dir = _dir();
    final (container, _) = await _pump(tester, viewMode: kViewModeFile, dir: dir);
    // The Library is the tab shown (its tab takes the back).
    container.read(navIndexProvider.notifier).state = kLibrarySection;
    for (var i = 0; i < 20 && find.text('Sub').evaluate().isEmpty; i++) {
      await _settle(tester);
    }
    // At the top: select mode is left, the app not.
    await tester.tap(find.byTooltip(en.selectMode));
    await _settle(tester);
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget);
    await back();
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing);
    expect(leftApp, 0);

    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(find.text('> ${dir.path}/Sub'), findsOneWidget);
    await back();
    expect(find.text('> ${dir.path}'), findsOneWidget);
    expect(leftApp, 0);
    await back();
    expect(leftApp, 1, reason: 'from the top, back leaves the app');
    await _end(tester);
  });

  testWidgets("Grid: the catalog's cards and grid (plus Python's progress strip)", (tester) async {
    final (container, _) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    final settings = container.read(settingsProvider);
    final metrics = libraryCardMetrics(settings);
    final catalog = CardMetrics.of(settings.cardScale, showLabels: settings.showLabels);
    expect(metrics.width, catalog.width);
    expect(metrics.height, catalog.height + metrics.progressStrip);
    expect(tester.getSize(_card('Alpha #1')), Size(metrics.width, metrics.height));
    // The cards of a row: as many as the catalog's rule fits, in equal shares.
    final columns = cardColumns(1200, metrics);
    final share = (1200 - 2 * UIConstants.gridGutter) / columns;
    final xs = [for (final t in ['Alpha #1', 'Alpha #2']) tester.getCenter(_card(t)).dx];
    expect(xs[1] - xs[0], closeTo(share, 0.01));
    expect(xs[0], closeTo(UIConstants.gridGutter + share / 2, 0.01));
    await _end(tester);
  });

  testWidgets("a comic's card: a bar while part read; dimmed on its last page (Python's rules)", (tester) async {
    final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    // 10 pages each; currentPage counts from 0, as Python's.
    await tester.runAsync(
        () => (db.update(db.comics)..where((c) => c.title.equals('Alpha #1'))).write(const ComicsCompanion(currentPage: Value(4))));
    await _settle(tester);
    await tester.runAsync(
        () => (db.update(db.comics)..where((c) => c.title.equals('Alpha #2'))).write(const ComicsCompanion(currentPage: Value(9))));
    await _settle(tester);
    expect(_cardOf(tester, 'Alpha #1').progress, 0.4);
    expect(_cardOf(tester, 'Alpha #1').finished, isFalse);
    expect(find.descendant(of: _card('Alpha #1'), matching: find.byKey(const ValueKey('progress-bar'))), findsOneWidget);
    expect(_cardOf(tester, 'Alpha #2').finished, isTrue);
    expect(_cardOf(tester, 'Zeta #4').progress, 0, reason: 'not begun');
    expect(find.descendant(of: _card('Zeta #4'), matching: find.byKey(const ValueKey('progress-bar'))), findsNothing);
    await _end(tester);
  });

  group('Layout: Lists', () {
    testWidgets('All Comics: a row per comic, one height, no cards; the TV cursor moves down them; Enter opens',
        (tester) async {
      await _pump(tester, viewMode: kViewModeGrid, dir: _dir(), tv: true, lists: true);
      expect(find.byType(BookCard), findsNothing);
      expect(tester.getSize(_row('Alpha #1')).height, UIConstants.s(kBookRowHeight));
      expect(tester.getSize(_row('Alpha #2')).height, UIConstants.s(kBookRowHeight));
      expect(_rowsAtCursor(tester), ['Alpha #1']);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(_rowsAtCursor(tester), ['Alpha #2'], reason: 'one column');
      await _key(tester, LogicalKeyboardKey.enter);
      expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).localComic?.title, 'Alpha #2');
      await _end(tester);
    });

    testWidgets("a comic's row: its card's labels; a bar while part read, dimmed when done", (tester) async {
      final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir(), lists: true);
      await tester.runAsync(() =>
          (db.update(db.comics)..where((c) => c.title.equals('Alpha #1'))).write(const ComicsCompanion(currentPage: Value(4))));
      await _settle(tester);
      await tester.runAsync(() =>
          (db.update(db.comics)..where((c) => c.title.equals('Alpha #2'))).write(const ComicsCompanion(currentPage: Value(9))));
      await _settle(tester);
      final part = tester.widget<BookRow>(_row('Alpha #1'));
      expect((part.progress, part.finished), (0.4, false));
      expect(find.descendant(of: _row('Alpha #1'), matching: find.byKey(const ValueKey('progress-bar'))), findsOneWidget);
      expect(tester.widget<BookRow>(_row('Alpha #2')).finished, isTrue);
      expect(find.descendant(of: _row('Zeta #4'), matching: find.byKey(const ValueKey('progress-bar'))), findsNothing);
      await _end(tester);
    });

    testWidgets('File: a folder is a link row; a tap goes into it', (tester) async {
      final dir = _dir();
      final (container, _) = await _pump(tester, viewMode: kViewModeFile, dir: dir, tv: true, lists: true);
      for (var i = 0; i < 20 && find.text('Sub').evaluate().isEmpty; i++) {
        await _settle(tester);
      }
      expect(find.widgetWithText(LinkListRow, 'Sub'), findsOneWidget);
      expect(tester.widget<LinkListRow>(find.widgetWithText(LinkListRow, 'Sub')).atCursor, isTrue);
      expect(find.byType(BookRow), findsWidgets, reason: 'its comics as book rows');
      for (var i = 0; i < 100 && container.read(scanStateProvider).isScanning; i++) {
        await _settle(tester);
      }
      await tester.tap(find.widgetWithText(LinkListRow, 'Sub'));
      await _settle(tester);
      expect(find.text('> ${dir.path}/Sub'), findsOneWidget);
      await _end(tester);
    });

    testWidgets("Grouped: each group's rows under its header; Down goes from a group's last row to the next header; "
        'Enter on a header collapses it', (tester) async {
      await _pump(tester, viewMode: kViewModeGroup, dir: _dir(), tv: true, lists: true);
      expect(find.byType(BookCard), findsNothing);
      final card = find.descendant(of: _row('Alpha #1'), matching: find.byType(Material)).first;
      expect(tester.getSize(card), Size(UIConstants.s(kListMaxWidth), UIConstants.s(kBookRowHeight)),
          reason: 'a list under the header, not a carousel');
      expect(_headerAtCursor(tester), isNull);
      expect(_rowsAtCursor(tester), ['Alpha #1']);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(_rowsAtCursor(tester), ['Alpha #3'], reason: 'down the rows');
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(_headerAtCursor(tester), isNotNull, reason: "the next group's header");
      final header = _headerAtCursor(tester)!;
      await _key(tester, LogicalKeyboardKey.enter);
      expect(tester.widget<SectionHeaderRow>(find.widgetWithText(SectionHeaderRow, header)).collapsed, isTrue);
      await _end(tester);
    });

    testWidgets("a row right-clicked: quick details beside the click, with its cover on a wide window; select mode's "
        'tap checks it', (tester) async {
      final dir = _dir();
      final data = Directory.systemTemp.createTempSync('cc_library_data');
      addTearDown(() => data.deleteSync(recursive: true));
      final cover = File(localCoverPath(data.path, '${dir.path}/1.cbz'))..createSync(recursive: true);
      cover.writeAsBytesSync(const [0]);
      final (container, _) = await _pump(tester, viewMode: kViewModeGrid, dir: dir, lists: true, dataDir: data.path);
      // The opening scan's overlay takes taps until it's done.
      for (var i = 0; i < 100 && container.read(scanStateProvider).isScanning; i++) {
        await _settle(tester);
      }
      expect(container.read(scanStateProvider).isScanning, isFalse);
      final click = tester.getCenter(find.text('Alpha #1'));
      await tester.tapAt(click, buttons: kSecondaryButton);
      await _settle(tester);
      final popover = tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover));
      expect((popover.showCover, popover.arrowSide), (true, 'left'));
      expect(tester.getRect(find.byType(MiniDetailPopover)).left, moreOrLessEquals(click.dx));
      await tester.tap(find.byTooltip(en.commonSelect));
      await _settle(tester);
      expect(tester.widget<BookRow>(_row('Alpha #1')).selected, isTrue);
      await tester.tap(_row('Alpha #2'));
      await _settle(tester);
      expect(tester.widget<BookRow>(_row('Alpha #2')).selected, isTrue, reason: 'select mode: a tap checks');
      await _end(tester);
    });
  });

  testWidgets('P, G, T, Z change the view', (tester) async {
    final (container, _) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    SettingsState settings() => container.read(settingsProvider);
    await _key(tester, LogicalKeyboardKey.keyP);
    expect(settings().viewMode, kViewModeFile, reason: 'Folders, Grouped, Grid, round again');
    await _key(tester, LogicalKeyboardKey.keyP);
    expect(settings().viewMode, kViewModeGroup);
    await _key(tester, LogicalKeyboardKey.keyG);
    expect(settings().groupBy, kGroupByPublisher);
    await _key(tester, LogicalKeyboardKey.keyT);
    expect(settings().showLabels, isFalse);
    await _key(tester, LogicalKeyboardKey.keyZ);
    expect(settings().cardScale, 1.1);
    await _end(tester);
  });

  testWidgets('A-Z sorts by the card labels, numbers by value', (tester) async {
    await _pump(tester, viewMode: kViewModeGrid, dir: _dir(), series: List.filled(10, 'Alpha'));
    final titles = [for (final c in tester.widgetList<BookCard>(find.byType(BookCard))) c.title];
    expect(titles.take(3), ['Alpha #1', 'Alpha #2', 'Alpha #3'], reason: 'not #1, #10, #2');
    expect(titles, contains('Alpha #10'));
    expect(titles.indexOf('Alpha #10'), greaterThan(titles.indexOf('Alpha #9')));
    await _end(tester);
  });

  testWidgets('pinch and Ctrl + wheel change card size, in Grid and Grouped', (tester) async {
    final (container, _) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    double scale() => container.read(settingsProvider).cardScale;
    final c = tester.getCenter(find.byType(Scrollable).first);
    final a = await tester.startGesture(c - const Offset(60, 0), pointer: 1);
    final b = await tester.startGesture(c + const Offset(60, 0), pointer: 2);
    for (var i = 1; i <= 5; i++) {
      final d = 60 + 30 * i / 5; // x1.5: one step
      await a.moveTo(c - Offset(d, 0));
      await b.moveTo(c + Offset(d, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await _settle(tester);
    expect(scale(), 1.1);

    container.read(settingsProvider.notifier).setViewMode(kViewModeGroup);
    await _settle(tester);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    final mouse = TestPointer(3, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(c));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 100)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(tester);
    expect(scale(), 1.0);
    expect(scrollable.position.pixels, 0, reason: 'the wheel resized and did not scroll');
    await _end(tester);
  });

  testWidgets("select mode: the browser's bar and badge; a click selects; Esc leaves it", (tester) async {
    await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    await tester.tap(find.byTooltip(en.selectMode));
    await _settle(tester);
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget);
    await tester.tap(find.text('Alpha #2'));
    await _settle(tester);
    expect(find.byType(ComicDetailView), findsNothing);
    expect(_cardOf(tester, 'Alpha #2').selected, isTrue);
    expect(find.descendant(of: _card('Alpha #2'), matching: find.byKey(const ValueKey('selection-badge'))), findsOneWidget);
    expect(find.text('1 item'), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing);
    expect(_cardOf(tester, 'Alpha #2').selected, isFalse);
    await _end(tester);
  });

  testWidgets('S, Space on the cursor, Mark Read: marks them and ends select mode', (tester) async {
    final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.space);
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget, reason: 'Space turns select mode on');
    expect(_cardOf(tester, 'Alpha #1').selected, isTrue);
    await tester.tap(find.text('Mark Read'));
    await _settle(tester);
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing);
    final comics = await tester.runAsync(() => db.select(db.comics).get());
    expect({for (final c in comics!) c.title: c.currentPage}, {'Alpha #1': 10, 'Alpha #2': 0, 'Alpha #3': 0, 'Zeta #4': 0, 'Zeta #5': 0});

    await _key(tester, LogicalKeyboardKey.keyS);
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.keyS);
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing);
    await _end(tester);
  });

  testWidgets('D asks before deleting the selection', (tester) async {
    final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    await tester.tap(find.byTooltip(en.selectMode));
    await _settle(tester);
    await tester.tap(find.text('Zeta #5'));
    await _settle(tester);
    await _key(tester, LogicalKeyboardKey.keyD);
    expect(find.text('Confirm Bulk Delete'), findsOneWidget);
    await tester.tap(find.text('No'));
    await _settle(tester);
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.keyD);
    await tester.tap(find.text('Yes'));
    await _settle(tester);
    final comics = await tester.runAsync(() => db.select(db.comics).get());
    expect([for (final c in comics!) c.title], isNot(contains('Zeta #5')));
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing);
    await _end(tester);
  });

  // Python _on_item_context_menu: format_library_metadata, as the reader's
  // info: the same artist merged into one credit, no made-up description.
  testWidgets("a comic's quick details are Python's library metadata", (tester) async {
    final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    await tester.runAsync(() => (db.update(db.comics)..where((c) => c.title.equals('Alpha #1'))).write(
        const ComicsCompanion(writer: Value('Wri Ter'), penciller: Value('Same Hand'), inker: Value('Same Hand'))));
    await _settle(tester);
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.contextMenu);
    final popover = tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover));
    expect(popover.credits, ['Writer: Wri Ter', 'Artist: Same Hand']);
    expect(popover.description, isNull);
    expect(popover.pages, 10);
    await _end(tester);
  });

  // Not in Python: a phone's popover would cover its card anyway.
  testWidgets('on a phone the quick details are centred, without a tail; wider, beside the card', (tester) async {
    for (final (width, phone) in [(400.0, true), (1200.0, false)]) {
      await _pump(tester, viewMode: kViewModeGrid, dir: _dir(), width: width);
      await _ctrl(tester, LogicalKeyboardKey.arrowRight);
      await _key(tester, LogicalKeyboardKey.contextMenu);
      final finder = find.byType(MiniDetailPopover);
      final popover = tester.widget<MiniDetailPopover>(finder);
      if (phone) {
        expect(popover.arrowSide, kPopoverNoArrow);
        expect(tester.getCenter(finder), tester.getCenter(find.byType(Overlay).first));
      } else {
        expect(popover.arrowSide, isNot(kPopoverNoArrow));
      }
      await _end(tester);
    }
  });

  testWidgets("Menu shows the cursor's comic's quick details; its Select starts select mode", (tester) async {
    await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.contextMenu);
    expect(tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).title, 'Alpha #1');
    await tester.tap(find.byTooltip('Select'));
    await _settle(tester);
    expect(_cardOf(tester, 'Alpha #1').selected, isTrue);
    await _end(tester);
  });

  testWidgets('in select mode R marks the selection read, U unread', (tester) async {
    final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: _dir());
    Future<Map<String?, int>> pages() async =>
        {for (final c in (await tester.runAsync(() => db.select(db.comics).get()))!) c.title: c.currentPage};

    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.space);
    await _key(tester, LogicalKeyboardKey.keyR);
    expect((await pages())['Alpha #1'], 10);
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing, reason: 'select mode ends, as with the button');

    await _ctrl(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.space);
    await _key(tester, LogicalKeyboardKey.keyU);
    expect((await pages())['Alpha #1'], 0);
    await _end(tester);
  });

  testWidgets('opening the library scans it: a comic put in the folder shows', (tester) async {
    final dir = _dir();
    // An unreadable file still counts: the scanner adds it by its name.
    File('${dir.path}/New Arrival.cbz').writeAsBytesSync(const []);
    final (_, db) = await _pump(tester, viewMode: kViewModeGrid, dir: dir);
    for (var i = 0; i < 20; i++) {
      await _settle(tester);
      final comics = await tester.runAsync(() => db.select(db.comics).get());
      if (comics!.any((c) => c.filePath.endsWith('New Arrival.cbz'))) break;
    }
    final comics = await tester.runAsync(() => db.select(db.comics).get());
    expect([for (final c in comics!) c.filePath], contains('${dir.path}/New Arrival.cbz'));
    expect(comics.length, _series.length + 1, reason: 'the others kept');
    await _end(tester);
  });
}
