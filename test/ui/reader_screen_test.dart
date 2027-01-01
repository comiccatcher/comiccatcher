// The reader screen on a real (tiny) archive: open, overlays, counter,
// scrubber, help, menu, progress, two-page layout.

import 'package:comiccatcher_flutter/core/reader/page_background.dart';
import 'package:comiccatcher_flutter/core/reader/spreads.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/ui/reader/book_panels.dart';
import 'package:comiccatcher_flutter/ui/reader/page_scrubber.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_background.dart';
import 'package:comiccatcher_flutter/ui/reader/clip_overlay.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_chrome.dart';
import 'package:comiccatcher_flutter/ui/components/position_pill.dart';
import 'package:comiccatcher_flutter/ui/components/settings_panel.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/ui/keys/menu_back.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:comiccatcher_flutter/ui/reader/reader_labels.dart';

import '../support/l10n.dart';

/// Lets real time pass (the archive isolate) between frames. pumpAndSettle
/// cannot be used while a page spinner is animating.
Future<void> _realTime(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

class _Reader {
  final AppDatabase db;
  final SharedPreferences prefs;
  _Reader(this.db, this.prefs);
}

/// Opens the 6-page fixture book at page 3 (index 2) on a phone-sized
/// screen; then shows the overlays (hidden when a book opens) unless
/// [overlays] is false.
Future<_Reader> _open(WidgetTester tester,
    {Map<String, Object> prefs = const {}, WindowTitle? windowTitle, bool overlays = true, bool pushed = false}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefs);
  final sp = (await tester.runAsync(SharedPreferences.getInstance))!;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final comic = await tester.runAsync(() async {
    final id = await db.into(db.comics).insert(ComicsCompanion.insert(
          filePath: 'test/fixtures/reader_book.cbz',
          fileMtime: 0,
          series: const Value('Test Series'),
          issue: const Value('3'),
          title: const Value('Test Book'),
          currentPage: const Value(2),
        ));
    return (db.select(db.comics)..where((c) => c.id.equals(id))).getSingle();
  });

  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPreferencesProvider.overrideWithValue(sp),
      if (windowTitle != null) windowTitleProvider.overrideWithValue(windowTitle),
    ],
    child: MaterialApp(
      // [pushed]: over a page (the reader can then leave), as in the app.
      home: pushed
          ? Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => ReaderScreen(book: LocalReaderBook(comic!, db, _store(comic))))),
                  child: const Text('under the reader'),
                ),
              ),
            )
          : ReaderScreen(book: LocalReaderBook(comic!, db, _store(comic))),
    ),
  ));
  if (pushed) {
    await tester.tap(find.text('under the reader'));
    await tester.pump();
  }
  // Opening runs in an isolate: let real time pass.
  for (var i = 0; i < 50 && find.byType(ReaderViewport).evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  expect(find.byType(ReaderViewport), findsOneWidget);
  await _realTime(tester);
  if (overlays) await _showOverlays(tester);
  return _Reader(db, sp);
}

/// Waits out an overlay slide: a frame to start it, then past its length
/// (an animation ends only once its time is over), and the frame that then
/// drops slid-out bars.
Future<void> _slid(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(kOverlaySlide + const Duration(milliseconds: 1));
  await tester.pump();
}

/// Enter: shows the overlays (as a middle tap does), once any slide-out
/// has ended, and waits for them to slide in.
Future<void> _showOverlays(WidgetTester tester) async {
  await _slid(tester); // any slide-out ends
  expect(find.byType(ReaderHeader), findsNothing);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pump();
  expect(find.byType(ReaderHeader), findsOneWidget);
  await _slid(tester); // settled in place
}

/// TV: brings the overlays up with a held Select.
Future<void> _holdSelect(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
  await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
  await _slid(tester);
  expect(find.byType(ReaderHeader), findsOneWidget);
}

/// A book of the shelf: the fixture archive under its own title and info.
class _Named implements ReaderBook {
  final ReaderBook inner;
  final String name;
  final Map<String, dynamic> data;
  _Named(this.inner, this.name, [this.data = const {}]);

  @override
  String get title => name;
  @override
  String? get subtitle => null;
  @override
  BookInfo get info => BookInfo(data);
  @override
  Future<OpenedBook> open() => inner.open();
  @override
  void savePosition(int index, int pageCount) {}
  @override
  Future<void> close() => inner.close();
}

const _shelfTitles = ['Book A', 'Book B', 'Book C'];

/// Opens Book B (the fixture, at page 3) of a shelf of three, wide enough
/// for the info popup's cover. [moves] records where the reader moves on to.
/// Then shows the overlays unless [overlays] is false.
Future<void> _openShelf(
  WidgetTester tester, {
  bool rtl = false,
  int start = 1,
  List<int>? moves,
  WindowTitle? windowTitle,
  bool overlays = true,
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = const Size(1000, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final sp = (await tester.runAsync(SharedPreferences.getInstance))!;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final comic = (await tester.runAsync(() async {
    final id = await db.into(db.comics).insert(ComicsCompanion.insert(
          filePath: 'test/fixtures/reader_book.cbz',
          fileMtime: 0,
          currentPage: const Value(2),
        ));
    return (db.select(db.comics)..where((c) => c.id.equals(id))).getSingle();
  }))!;
  ReaderBook book(int i) =>
      _Named(LocalReaderBook(comic, db, _store(comic)), _shelfTitles[i], {'summary': 'About ${_shelfTitles[i]}', 'publisher': 'Pub Co', 'series': 'Night Owl #$i'});
  final shelf = ReaderShelf(
    length: _shelfTitles.length,
    bookAt: (i) => ShelfBook(title: _shelfTitles[i], cover: null, book: () => book(i)),
  );
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPreferencesProvider.overrideWithValue(sp),
      if (windowTitle != null) windowTitleProvider.overrideWithValue(windowTitle),
    ],
    child: MaterialApp(
      home: ReaderScreen(
        book: book(start),
        rtl: rtl,
        shelf: shelf,
        shelfIndex: start,
        onShelfMove: (i, _) => moves?.add(i),
      ),
    ),
  ));
  await _waitOpen(tester);
  if (overlays) await _showOverlays(tester);
}

/// Waits for the book to open (an isolate: real time must pass).
Future<void> _waitOpen(WidgetTester tester) async {
  for (var i = 0; i < 50 && find.byType(ReaderViewport).evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  expect(find.byType(ReaderViewport), findsOneWidget);
  await _realTime(tester, rounds: 5);
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// Brings the overlays up, if a reading action hid them, and waits for
/// them to settle: the counter and title are read from them.
Future<void> _bars(WidgetTester tester) async {
  await _slid(tester); // any slide-out ends
  if (find.byType(ReaderHeader).evaluate().isEmpty) await _showOverlays(tester);
}

/// The header's title, from the overlays.
Future<String> _title(WidgetTester tester) async {
  await _bars(tester);
  return tester.widget<Text>(find.byKey(const ValueKey('reader-title'))).data!;
}

/// Whether the footer's counter reads [text].
Future<bool> _counterIs(WidgetTester tester, String text) async {
  await _bars(tester);
  return find.text(text).evaluate().length == 1;
}

/// Leaves the reader so its timers stop and the archive closes.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
}

/// Opens the reader menu with a right-click and follows [path] (submenus,
/// then the entry).
/// The menu's Reader Settings entry: found while the menu is open.
Finder _settingsEntry() => find.byKey(const ValueKey('reader-settings-entry'));

Finder _settingsClose() => find.byKey(const ValueKey('settings-close'));

/// Opens Reader Settings from the menu.
Future<void> _openSettings(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 300), buttons: kSecondaryMouseButton);
  await tester.pump();
  // Desktop's menu has it; Touch and TV open the settings straight away.
  if (_settingsEntry().evaluate().isNotEmpty) {
    await tester.tap(_settingsEntry());
    await tester.pump(); // menu items act after the frame
  }
  await tester.pump();
}

/// Frame by frame: a new layout keeps the reader busy, never settled.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// In Reader Settings, opens the setting [label]'s page.
Future<void> _openPage(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await _frames(tester);
}

/// In Reader Settings, picks [label]: a switch on the list, or on the
/// setting [under]'s page (opened first) one of its choices or a switch.
/// Then closes the panel unless [close] is false.
Future<void> _setting(WidgetTester tester, String label, {String? under, bool close = true}) async {
  await _openSettings(tester);
  if (under != null) await _openPage(tester, under);
  final option = find.byKey(ValueKey('setting-option-$label'));
  final target = option.evaluate().isNotEmpty ? option : find.text(label);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
  if (close) {
    await tester.tap(_settingsClose());
    await tester.pump();
  }
}

void main() {
  // As main.dart: before the test app's own Back handler.
  setUpAll(() => WidgetsBinding.instance.addObserver(MenuBack.instance));
  tearDownAll(() => WidgetsBinding.instance.removeObserver(MenuBack.instance));

  testWidgets("the window title is the book's while it is open", (tester) async {
    final shown = <String>[];
    final title = WindowTitle(shown.add)..setSection(kLibrarySection, 'Library');
    await _open(tester, windowTitle: title);
    expect(shown.last, 'ComicCatcher - Test Series #3');
    await _close(tester);
    expect(shown.last, 'ComicCatcher - Library');
  });

  testWidgets('opens at the saved page with the overlays hidden; turns; saves progress', (tester) async {
    final r = await _open(tester, overlays: false);
    // Not Python (it shows them): the overlays are hidden on open.
    await tester.pump(const Duration(seconds: 20));
    expect(find.byType(ReaderHeader), findsNothing);
    // The counter sits in the footer.
    await _showOverlays(tester);
    expect(await _counterIs(tester, '3 / 6'), isTrue);
    // Labels as in the detail view: series info leads, the title follows.
    expect(find.text('Test Series #3'), findsOneWidget);
    expect(find.text('Test Book'), findsOneWidget);

    // Forward tap; wait for the page to load.
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await _realTime(tester);
    expect(await _counterIs(tester, '4 / 6'), isTrue);

    await tester.pump(kProgressSaveDelay + const Duration(milliseconds: 100));
    final saved = await tester.runAsync(() => r.db.select(r.db.comics).getSingle());
    expect(saved!.currentPage, 3);
    expect(saved.lastRead, isNotNull);
    await _close(tester);
  });

  testWidgets('overlays: the middle tap toggles them; they never hide by time', (tester) async {
    await _open(tester);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await _slid(tester);
    expect(find.byType(ReaderHeader), findsNothing);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    expect(find.byType(ReaderHeader), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    await _slid(tester);
    expect(find.byType(ReaderHeader), findsOneWidget, reason: 'no hiding by time');
    await _close(tester);
  });

  testWidgets('any reading action slides the overlays out at once: a turn, a zoom, a drag', (tester) async {
    await _open(tester);
    Future<void> hidden(String why) async {
      await _slid(tester);
      expect(find.byType(ReaderHeader), findsNothing, reason: why);
    }

    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await hidden('a tap turn');
    await _realTime(tester);
    expect(tester.state<ReaderViewportState>(find.byType(ReaderViewport)).index, 3);

    await _showOverlays(tester);
    await _key(tester, LogicalKeyboardKey.space);
    await hidden('a key step');

    await _showOverlays(tester);
    await _key(tester, LogicalKeyboardKey.equal);
    await hidden('a zoom');

    await _showOverlays(tester);
    await tester.dragFrom(const Offset(200, 400), const Offset(-40, -40));
    await hidden('a drag');
    await tester.pump(kDoubleTapTimeout);
    await _close(tester);
  });

  testWidgets('the overlays slide in from the top and bottom edges, and out again', (tester) async {
    await _open(tester, overlays: false);
    final screen = tester.getRect(find.byType(ReaderViewport));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(kOverlaySlide ~/ 2);
    expect(tester.getRect(find.byType(ReaderHeader)).top, lessThan(screen.top), reason: 'part way in');
    expect(tester.getRect(find.byType(ReaderFooter)).bottom, greaterThan(screen.bottom));
    await _slid(tester);
    expect(tester.getRect(find.byType(ReaderHeader)).top, screen.top);
    expect(tester.getRect(find.byType(ReaderFooter)).bottom, screen.bottom);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(kOverlaySlide ~/ 2);
    expect(tester.getRect(find.byType(ReaderHeader)).top, lessThan(screen.top), reason: 'part way out');
    await _slid(tester);
    expect(find.byType(ReaderHeader), findsNothing);
    await _close(tester);
  });

  for (final shown in [false, true])
    testWidgets('past the last page the overlays stay ${shown ? 'shown' : 'hidden'}', (tester) async {
      await _openShelf(tester, overlays: false);
      await _key(tester, LogicalKeyboardKey.end);
      await _realTime(tester, rounds: 5);
      if (shown) await _showOverlays(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      await _slid(tester);
      expect(find.text(en.readerNextComic), findsOneWidget);
      expect(find.byType(ReaderHeader), shown ? findsOneWidget : findsNothing);
      await _close(tester);
    });

  testWidgets("on a phone the status bar comes and goes with the overlays; the navigation bar stays hidden", (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method.startsWith('SystemChrome.setEnabledSystemUI')) calls.add(call);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await _open(tester, overlays: false);
      expect(calls.last.arguments, 'SystemUiMode.immersiveSticky', reason: 'none while reading');
      await _showOverlays(tester);
      expect(calls.last.method, 'SystemChrome.setEnabledSystemUIOverlays');
      expect(calls.last.arguments, ['SystemUiOverlay.top'], reason: 'the status bar only');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _slid(tester);
      expect(calls.last.arguments, 'SystemUiMode.immersiveSticky');
      await _close(tester);
      expect(calls.last.arguments, 'SystemUiMode.edgeToEdge', reason: 'both back on leaving');
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Page Scaling > Reset Zoom on Page Turn is saved for every book', (tester) async {
    final r = await _open(tester, overlays: false);
    expect(r.prefs.getBool(kSettingReaderResetZoom), isNull, reason: 'off by default');
    await _setting(tester, en.readerResetZoom);
    expect(r.prefs.getBool(kSettingReaderResetZoom), isTrue);
    expect(tester.widget<ReaderViewport>(find.byType(ReaderViewport)).resetZoomOnTurn, isTrue);
    await _close(tester);
  });

  testWidgets("Touch mode's Reader Settings set Tap and Swipe Page-Turn for every book; Desktop mode has neither",
      (tester) async {
    final r = await _open(tester, prefs: {kSettingAppMode: 'touch'}, overlays: false);
    int page() => tester.state<ReaderViewportState>(find.byType(ReaderViewport)).index;
    await _setting(tester, tapTurnLabel(en, TapTurn.disabled), under: en.readerTapTurn);
    expect(r.prefs.getString(kSettingReaderTapTurn), TapTurn.disabled.value);
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    expect(page(), 2, reason: 'a side tap no longer turns');
    await _setting(tester, swipeTurnLabel(en, SwipeTurn.disabled), under: en.readerSwipeTurn);
    expect(r.prefs.getString(kSettingReaderSwipeTurn), SwipeTurn.disabled.value);
    await _close(tester);

    await _open(tester, prefs: {kSettingAppMode: 'desktop'}, overlays: false);
    await _openSettings(tester);
    expect(find.text(en.readerResetZoom), findsOneWidget, reason: 'the settings are open');
    expect(find.text(en.readerTapTurn), findsNothing);
    expect(find.text(en.readerSwipeTurn), findsNothing);
    expect(find.text(en.readerTapZone), findsNothing);
    await tester.tap(_settingsClose());
    await tester.pump();
    await _close(tester);
  });

  testWidgets("Touch mode's Tap Zone Width moves where a side tap turns, for every book", (tester) async {
    final r = await _open(tester, prefs: {kSettingAppMode: 'touch'}, overlays: false);
    final width = tester.getSize(find.byType(ReaderViewport)).width;
    int page() => tester.state<ReaderViewportState>(find.byType(ReaderViewport)).index;
    // Inside the right 35 %, outside the default 15 %: the middle.
    final at = Offset(width * 0.70, 400);
    final start = page();
    await tester.tapAt(at);
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    expect(page(), start, reason: 'the middle at 15 %');
    await _setting(tester, tapZoneLabel(0.35), under: en.readerTapTurn);
    expect(r.prefs.getDouble(kSettingReaderTapZone), 0.35);
    await tester.tapAt(at);
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    expect(page(), start + 1, reason: 'a side at 35 %');
    await _close(tester);
  });

  testWidgets('scrubber: dragging moves only the counter; release goes to the page', (tester) async {
    await _open(tester);
    final scrubber = tester.getRect(find.byType(PageScrubber));
    final g = await tester.startGesture(Offset(scrubber.left + 20, scrubber.center.dy));
    await g.moveBy(const Offset(20, 0));
    await g.moveTo(Offset(scrubber.right - 5, scrubber.center.dy));
    await tester.pump();
    expect(find.text('6 / 6'), findsOneWidget, reason: 'the counter follows the drag');
    expect(find.byType(ScrubPreview), findsOneWidget);
    expect(tester.state<ReaderViewportState>(find.byType(ReaderViewport)).index, 2, reason: 'no page load yet');
    await tester.pump(const Duration(seconds: 20));
    expect(find.byType(ReaderHeader), findsOneWidget, reason: 'overlays stay up while scrubbing');
    await g.up();
    await _realTime(tester);
    expect(tester.state<ReaderViewportState>(find.byType(ReaderViewport)).index, 5);
    expect(find.byType(ScrubPreview), findsNothing);
    await _close(tester);
  });

  testWidgets('H shows help, any key closes it; M opens the menu', (tester) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
    await tester.pump();
    expect(find.text('Reader Controls'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.pump();
    expect(find.text('Reader Controls'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump();
    expect(_settingsEntry(), findsOneWidget);
    expect(find.text('Auto-Hide Controls'), findsNothing, reason: 'the overlays always hide');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await _close(tester);
  });

  testWidgets('the system Back (Android) closes the reader menu, the book staying open', (tester) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump();
    expect(_settingsEntry(), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pump();
    expect(_settingsEntry(), findsNothing);
    expect(find.byType(ReaderScreen), findsOneWidget);
    await _close(tester);
  });

  testWidgets('I shows the book info under the header; Esc closes it and the reader stays', (tester) async {
    await _openShelf(tester);
    await _key(tester, LogicalKeyboardKey.keyI);
    expect(find.text('About Book B'), findsOneWidget);
    expect(find.text('Pub Co'), findsOneWidget);
    expect(tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).series, isNull,
        reason: "no series line: the header's labels carry it");
    // Hangs from the header.
    final header = tester.getRect(find.byType(ReaderHeader));
    expect(tester.getRect(find.byType(ReaderBookInfo)).top, closeTo(header.bottom, 1));
    final info = tester.widget<ReaderBookInfo>(find.byType(ReaderBookInfo));
    if (!info.compact) {
      expect(find.descendant(of: find.byType(ReaderBookInfo), matching: find.text(info.title!)), findsNothing,
          reason: 'the header shows the title');
    }
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('About Book B'), findsNothing);
    expect(find.byType(ReaderScreen), findsOneWidget);
    await _close(tester);
  });

  testWidgets("on a phone the book info is the browser's quick details: no cover, the title and subtitle",
      (tester) async {
    await _open(tester, prefs: {kSettingAppMode: 'touch'}); // 400 x 800: compact
    await _key(tester, LogicalKeyboardKey.keyI);
    final info = find.byType(ReaderBookInfo);
    final w = tester.widget<ReaderBookInfo>(info);
    expect(w.compact, isTrue);
    expect(find.descendant(of: info, matching: find.byType(BookCoverView)), findsNothing);
    expect(w.title, isNotEmpty);
    expect(find.descendant(of: info, matching: find.text(w.title!)), findsOneWidget, reason: 'the whole title');
    expect(tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).series, isNull,
        reason: "not shown: the title and subtitle carry it");
    if (w.subtitle?.isNotEmpty ?? false) {
      expect(find.descendant(of: info, matching: find.text(w.subtitle!)), findsOneWidget);
    }
    expect(tester.getCenter(info).dx, closeTo(200, 1));
    expect(tester.getRect(info).top, closeTo(tester.getRect(find.byType(ReaderHeader)).bottom, 1));
    expect(tester.getSize(find.byType(MiniDetailPopover)).width, lessThanOrEqualTo(400));
    // The browser's popover's text size.
    expect(w.textScale, 1.0);
    // It fits on the screen.
    final r = tester.getRect(info);
    expect(r.top, greaterThanOrEqualTo(0));
    expect(r.bottom, lessThanOrEqualTo(800));
    await _close(tester);
  });

  testWidgets('a tap on the title shows the book info; a tap elsewhere closes it', (tester) async {
    await _openShelf(tester);
    await tester.tap(find.byKey(const ValueKey('reader-title-tap')));
    await tester.pump();
    expect(find.text('About Book B'), findsOneWidget);
    await tester.tapAt(const Offset(20, 700));
    await tester.pump();
    expect(find.text('About Book B'), findsNothing);
    await _close(tester);
  });

  testWidgets('past the last page the next book is offered; going on opens it in place', (tester) async {
    final moves = <int>[];
    final shown = <String>[];
    await _openShelf(tester, moves: moves, windowTitle: WindowTitle(shown.add)..setSection(kLibrarySection, 'Library'));
    await _key(tester, LogicalKeyboardKey.end);
    await _realTime(tester, rounds: 5);
    expect(await _counterIs(tester, '6 / 6'), isTrue);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text(en.readerNextComic), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('adjacent-title'))).data, 'Book C');
    // On the right, pointing right.
    expect(tester.getCenter(find.byType(AdjacentBookCard)).dx, greaterThan(500));
    expect(moves, isEmpty);

    await _key(tester, LogicalKeyboardKey.arrowRight);
    await _waitOpen(tester);
    expect(moves, [2]);
    expect(await _title(tester), 'Book C');
    expect(shown.last, 'ComicCatcher - Book C');
    expect(find.byType(AdjacentBookCard), findsNothing);
    await _close(tester);
  });

  testWidgets('a tap on the card opens the book; turning back dismisses it', (tester) async {
    final moves = <int>[];
    await _openShelf(tester, moves: moves);
    await _key(tester, LogicalKeyboardKey.home);
    await _realTime(tester, rounds: 5);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(find.text(en.readerPreviousComic), findsOneWidget);
    expect(tester.getCenter(find.byType(AdjacentBookCard)).dx, lessThan(500));
    await tester.tap(find.byType(AdjacentBookCard));
    await tester.pump();
    await _waitOpen(tester);
    expect(moves, [0]);
    expect(await _title(tester), 'Book A');

    // At Book A's end, Book B is offered; turning back a page dismisses it.
    await _key(tester, LogicalKeyboardKey.end);
    await _realTime(tester, rounds: 5);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.byType(AdjacentBookCard), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.pageUp);
    await _realTime(tester, rounds: 5);
    expect(find.byType(AdjacentBookCard), findsNothing);
    await _close(tester);
  });

  testWidgets('with no book beyond, the First page note; no card', (tester) async {
    await _openShelf(tester, start: 0);
    await _key(tester, LogicalKeyboardKey.home);
    await _realTime(tester, rounds: 5);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(find.byType(AdjacentBookCard), findsNothing);
    expect(find.text('First page'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('[ and ] jump to the previous / next book; right-to-left they swap', (tester) async {
    final moves = <int>[];
    await _openShelf(tester, moves: moves);
    await _key(tester, LogicalKeyboardKey.bracketRight);
    await _waitOpen(tester);
    expect(await _title(tester), 'Book C');
    await _key(tester, LogicalKeyboardKey.bracketRight); // nothing beyond
    await _key(tester, LogicalKeyboardKey.bracketLeft);
    await _waitOpen(tester);
    expect(moves, [2, 1]);
    await _close(tester);

    final rtl = <int>[];
    await _openShelf(tester, rtl: true, moves: rtl);
    await _key(tester, LogicalKeyboardKey.bracketRight);
    await _waitOpen(tester);
    expect(rtl, [0]);
    expect(await _title(tester), 'Book A');
    await _close(tester);
  });

  testWidgets('help lists I and [ / ]', (tester) async {
    await _openShelf(tester);
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(find.text('Show Book Information'), findsOneWidget);
    expect(find.text('Previous / Next Book (Flow sensitive)'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('R cycles the reading flow (LtR > RtL > Cont) and saves it for every book', (tester) async {
    final r = await _open(tester);
    ReaderViewport view() => tester.widget<ReaderViewport>(find.byType(ReaderViewport));
    expect(view().rtl, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(view().rtl, isTrue);
    expect(tester.widget<PageScrubber>(find.byType(PageScrubber)).rtl, isTrue);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowRtl);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    // Continuous reads top to bottom.
    expect(view().layout, PageLayout.continuous);
    expect(view().rtl, isFalse);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowContinuous);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(view().layout, PageLayout.single);
    expect(view().rtl, isFalse);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowLtr);
    await _close(tester);
  });

  testWidgets("the bottom bar: the scrubber across, under it the flow, the counter and the layout, centred; each button cycles and says what it is now", (tester) async {
    final r = await _open(tester);
    ReaderViewport view() => tester.widget<ReaderViewport>(find.byType(ReaderViewport));
    final flow = find.byKey(const Key('reader-flow-button'));
    final layout = find.byKey(const Key('reader-layout-button'));
    final counter = find.text(tester.widget<ReaderFooter>(find.byType(ReaderFooter)).counter);
    final scrubber = tester.getRect(find.byType(PageScrubber));
    expect(tester.getCenter(flow).dx, lessThan(tester.getCenter(counter).dx));
    expect(tester.getCenter(layout).dx, greaterThan(tester.getCenter(counter).dx));
    for (final f in [flow, counter, layout]) {
      expect(tester.getCenter(f).dy, greaterThan(scrubber.bottom), reason: 'under the scrubber');
    }
    expect(tester.getCenter(counter).dx, moreOrLessEquals(scrubber.center.dx, epsilon: 1), reason: 'centred');
    expect(scrubber.width, greaterThan(tester.view.physicalSize.width * 0.9), reason: 'across the bar');
    ReaderBarButton button(Finder f) => tester.widget<ReaderBarButton>(f);

    await tester.tap(flow);
    await tester.pump();
    expect(view().rtl, isTrue);
    expect(button(flow).icon, 'flow_rtl');
    expect(find.text(en.readerRtl), findsOneWidget);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowRtl);

    await tester.tap(layout);
    await tester.pump();
    expect(view().layout, PageLayout.single.nextInCycle);
    expect(button(layout).icon, kLayoutIcons[PageLayout.single.nextInCycle]);
    expect(find.text(layoutLabel(en, PageLayout.single.nextInCycle)), findsOneWidget);

    await tester.tap(flow);
    await tester.pump();
    expect(view().layout, PageLayout.continuous);
    expect(button(flow).icon, 'flow_continuous');
    expect(button(layout).enabled, isFalse, reason: 'no display mode in continuous flow');
    await tester.tap(layout);
    await tester.pump();
    expect(view().layout, PageLayout.continuous, reason: 'dimmed: does nothing');
    await _close(tester);
  });

  testWidgets('a book opens in saved continuous flow; choosing a display mode leaves it', (tester) async {
    final r = await _open(tester, prefs: {kSettingReaderFlow: kReaderFlowContinuous});
    ReaderViewport view() => tester.widget<ReaderViewport>(find.byType(ReaderViewport));
    expect(view().layout, PageLayout.continuous);
    expect(await _counterIs(tester, '3 / 6'), isTrue);
    await _key(tester, LogicalKeyboardKey.keyL);
    expect(view().layout, PageLayout.spread);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowLtr);
    await _close(tester);
  });

  testWidgets("Desktop's menu has Exit Reader, Show Help and Clip; Touch's only Clip and the settings; TV has no menu",
      (tester) async {
    await _open(tester, prefs: {kSettingAppMode: 'desktop'});
    await tester.tapAt(const Offset(10, 300), buttons: kSecondaryMouseButton);
    await tester.pump();
    expect(find.text(en.readerExit), findsOneWidget);
    expect(find.text(en.readerShowHelp), findsOneWidget);
    expect(find.text(en.readerClip), findsOneWidget);
    await tester.tap(find.text(en.readerShowHelp));
    await tester.pump();
    await tester.pump();
    expect(find.text('Reader Controls'), findsOneWidget);
    await _close(tester);

    await _open(tester, prefs: {kSettingAppMode: 'touch'});
    expect(find.byTooltip('Reader Settings'), findsNothing, reason: 'the button is a menu now');
    await tester.tap(find.byTooltip('Show menu'));
    await tester.pump();
    expect(find.text(en.readerClip), findsOneWidget);
    expect(_settingsEntry(), findsOneWidget);
    expect(find.text(en.readerExit), findsNothing, reason: 'the bar has Back');
    expect(find.text(en.readerShowHelp), findsNothing, reason: "the help is the keys'");
    await tester.tap(find.text(en.readerClip));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ClipOverlay), findsOneWidget, reason: 'clip mode, from the menu');
    await tester.tap(find.byKey(const ValueKey('clip-cancel')));
    await tester.pump();
    expect(find.byType(ClipOverlay), findsNothing);
    await _close(tester);

    await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
    await _slid(tester);
    await _holdSelect(tester); // the bars
    expect(tester.widget<ReaderBarButton>(find.ancestor(of: find.byTooltip('Reader Settings'), matching: find.byType(ReaderBarButton))).icon, 'sliders');
    await _close(tester);
  });

  testWidgets('H and Ctrl+H show the reader help; a key or a click closes it', (tester) async {
    await _open(tester);
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(find.text('Reader Controls'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.keyX);
    expect(find.text('Reader Controls'), findsNothing);
    expect(find.text('1 / 6'), findsNothing, reason: 'the closing key did nothing else');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await _key(tester, LogicalKeyboardKey.keyH);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(find.text('Reader Controls'), findsOneWidget);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump();
    expect(find.text('Reader Controls'), findsNothing);
    await _close(tester);
  });

  testWidgets('Page Quality: Fast draws pages nearest-pixel, and is saved', (tester) async {
    final r = await _open(tester);
    FilterQuality quality() => tester.widget<Image>(find.descendant(of: find.byType(ReaderViewport), matching: find.byType(Image))).filterQuality;
    expect(quality(), FilterQuality.medium);
    await _setting(tester, 'Fast', under: en.readerPageQuality);
    expect(quality(), FilterQuality.none);
    expect(r.prefs.getString(kSettingReaderScaling), 'fast');
    await _close(tester);
  });

  testWidgets('Background Color: a mode is saved; continuous flow shows black for a sampled one', (tester) async {
    final r = await _open(tester);
    BackgroundMode mode() => tester.widget<ReaderBackground>(find.byType(ReaderBackground)).mode;
    expect(mode(), BackgroundMode.black, reason: "Python's default");
    await _setting(tester, 'White', under: en.readerBackground);
    expect(mode(), BackgroundMode.white);
    expect(r.prefs.getString(kSettingReaderBgMode), 'white');
    await _setting(tester, 'Sampling: Edge Median', under: en.readerBackground);
    expect(mode(), BackgroundMode.median);
    await _key(tester, LogicalKeyboardKey.keyR);
    await _key(tester, LogicalKeyboardKey.keyR); // continuous
    expect(mode(), BackgroundMode.black);
    expect(r.prefs.getString(kSettingReaderBgMode), 'median', reason: 'the choice is kept');
    await _close(tester);
  });

  testWidgets('a two-page spread samples both its pages', (tester) async {
    await _open(tester, prefs: {kSettingReaderLayout: 'double'});
    expect(tester.widget<ReaderBackground>(find.byType(ReaderBackground)).pages, [1, 2]);
    await _close(tester);
  });

  testWidgets('Custom Color... asks for a colour; OK uses and saves it, Cancel changes nothing', (tester) async {
    final r = await _open(tester, prefs: {kSettingReaderBgMode: 'white', kSettingReaderBgColor: '#102030'});
    ReaderBackground bg() => tester.widget<ReaderBackground>(find.byType(ReaderBackground));
    expect(bg().custom, (r: 0x10, g: 0x20, b: 0x30), reason: 'the saved colour');
    await _setting(tester, 'Custom Color...', under: en.readerBackground, close: false);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(bg().mode, BackgroundMode.white);
    await tester.tap(_settingsClose());
    await tester.pump();
    await _setting(tester, 'Custom Color...', under: en.readerBackground, close: false);
    expect(find.text('Select Background Color'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('color-hex')), '#336699');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(bg().mode, BackgroundMode.custom);
    expect(bg().custom, (r: 0x33, g: 0x66, b: 0x99));
    expect(r.prefs.getString(kSettingReaderBgMode), 'custom');
    expect(r.prefs.getString(kSettingReaderBgColor), '#336699');
    await tester.tap(_settingsClose());
    await tester.pump();
    await _close(tester);
  });

  testWidgets('De-Yellow filters the page once its levels are known; not saved', (tester) async {
    final r = await _open(tester);
    final filtered = find.descendant(of: find.byType(ReaderViewport), matching: find.byType(ColorFiltered));
    expect(filtered, findsNothing);
    await _setting(tester, en.readerDeYellow);
    await _realTime(tester, rounds: 5);
    expect(filtered, findsOneWidget);
    expect(tester.widget<ReaderBackground>(find.byType(ReaderBackground)).deYellow, isTrue);
    expect(r.prefs.getKeys().where((k) => k.contains('yellow')), isEmpty);
    await _setting(tester, en.readerDeYellow);
    expect(filtered, findsNothing);
    await _close(tester);
  });

  testWidgets("Reader Settings' Reading Flow has Continuous Vertical", (tester) async {
    final r = await _open(tester);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    await _setting(tester, 'Continuous Vertical', under: en.readerReadingFlow);
    expect(tester.widget<ReaderViewport>(find.byType(ReaderViewport)).layout, PageLayout.continuous);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowContinuous);
    await _close(tester);
  });

  testWidgets('continuous: past the end the next book card is centred at the bottom, pointing down', (tester) async {
    await _openShelf(tester);
    await _key(tester, LogicalKeyboardKey.keyR); // right to left
    await _key(tester, LogicalKeyboardKey.keyR); // continuous
    await _key(tester, LogicalKeyboardKey.end);
    await _realTime(tester, rounds: 5);
    await _key(tester, LogicalKeyboardKey.space); // at the end: the next book
    await _realTime(tester, rounds: 5);
    final card = find.byKey(const ValueKey('adjacent-card'));
    expect(card, findsOneWidget);
    expect(tester.widget<AdjacentBookCard>(card).arrowSide, 'bottom');
    final r = tester.getRect(card);
    expect(r.center.dx, closeTo(500, 1));
    expect(r.bottom, greaterThan(600));
    await _close(tester);
  });

  testWidgets('a book opens in the saved reading flow', (tester) async {
    await _open(tester, prefs: {kSettingReaderFlow: kReaderFlowRtl});
    expect(tester.widget<ReaderViewport>(find.byType(ReaderViewport)).rtl, isTrue);
    await _close(tester);
  });

  testWidgets('a right-click opens the reader menu at the pointer; its Reader Settings set the flow', (tester) async {
    final r = await _open(tester);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    // Near the left edge: on this narrow screen a menu further right is
    // moved left to fit.
    const at = Offset(10, 300);
    await tester.tapAt(at, buttons: kSecondaryMouseButton);
    await tester.pump();
    final scaling = _settingsEntry();
    expect(scaling, findsOneWidget);
    // The menu's first entry starts at the pointer.
    expect((tester.getTopLeft(find.byType(MenuItemButton).first) - at).distance, lessThan(30));

    await tester.tap(_settingsEntry());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(en.readerReadingFlow));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('setting-option-${en.readerRtl}')));
    await tester.pump();
    await tester.tap(_settingsClose());
    await tester.pump();
    expect(tester.widget<ReaderViewport>(find.byType(ReaderViewport)).rtl, isTrue);
    expect(r.prefs.getString(kSettingReaderFlow), kReaderFlowRtl);
    await _close(tester);
  });

  testWidgets('Reader Settings: a sheet from the bottom on a phone, at the right on a wide window, grouped; Esc closes it',
      (tester) async {
    await _open(tester, overlays: false);
    final panel = find.byKey(const ValueKey('reader-settings'));
    Size screen() => tester.view.physicalSize / tester.view.devicePixelRatio;
    await _openSettings(tester);
    expect(tester.getRect(panel).bottom, screen().height);
    expect(tester.getRect(panel).width, screen().width);
    final headings = [en.readerSectionReading, en.readerSectionAppearance, en.readerSectionPageTurning]
        .map((t) => tester.getTopLeft(find.text(t)).dy)
        .toList();
    expect(headings, orderedEquals([...headings]..sort()), reason: 'reading, appearance, page turning');
    await tester.tap(_settingsClose());
    await tester.pump();
    expect(panel, findsNothing);

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    await _openSettings(tester);
    final rect = tester.getRect(panel);
    expect((rect.top, rect.right, rect.bottom), (0.0, screen().width, screen().height));
    expect(rect.width, kSettingsPanelWidth);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(panel, findsNothing);
    expect(find.byType(ReaderViewport), findsOneWidget, reason: 'the reader stays');
    await _close(tester);
  });

  testWidgets('Reader Settings: the phone sheet has a drag handle; dragged a little it springs back, far enough it closes',
      (tester) async {
    await _open(tester, overlays: false);
    final panel = find.byKey(const ValueKey('reader-settings'));
    final handle = find.byKey(const ValueKey('settings-drag-handle'));
    await _openSettings(tester);
    final top = tester.getRect(panel).top;
    await tester.drag(handle, const Offset(0, 30));
    await _frames(tester);
    expect(tester.getRect(panel).top, top, reason: 'sprang back');
    await tester.drag(handle, Offset(0, tester.getRect(panel).height / 2));
    await _frames(tester);
    expect(panel, findsNothing);
    expect(find.byType(ReaderViewport), findsOneWidget, reason: 'the reader stays');

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    await _openSettings(tester);
    expect(handle, findsNothing, reason: 'the side panel: no handle');
    await tester.tap(_settingsClose());
    await tester.pump();
    await _close(tester);
  });

  testWidgets("Reader Settings: a choice is a line with its icon and current choice; a tap opens its page, the "
      'current one checked; a pick goes back to the list, which shows it, in the same grey', (tester) async {
    await _open(tester, overlays: false);
    await _openSettings(tester);
    final line = find.byKey(const ValueKey('setting-quality'));
    final default_ = qualityLabel(en, PageQuality.parse(null));
    expect(find.descendant(of: line, matching: find.text(default_)), findsOneWidget, reason: 'the current choice');
    final defaultColor = tester.widget<Text>(find.descendant(of: line, matching: find.text(default_))).style?.color;
    expect(find.descendant(of: line, matching: find.byType(AppIcon)), findsOneWidget);
    final options = find.byWidgetPredicate((w) => '${w.key}'.contains('setting-option-'));
    expect(options, findsNothing);
    await _openPage(tester, en.readerPageQuality);
    expect(line, findsNothing, reason: 'its page instead of the list');
    expect(options, findsNWidgets(PageQuality.values.length));
    Finder check(String label) => find.descendant(of: find.byKey(ValueKey('setting-option-$label')), matching: find.byIcon(Icons.check));
    expect(check(default_), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('setting-option-Fast')));
    await _frames(tester);
    expect(options, findsNothing, reason: 'a page of choices alone: back to the list');
    final value = tester.widget<Text>(find.descendant(of: line, matching: find.text('Fast')));
    expect(value.style?.color, defaultColor, reason: 'not coloured for being off the default');
    await _openPage(tester, en.readerPageQuality);
    expect(check('Fast'), findsOneWidget);
    expect(check(default_), findsNothing);
    await tester.tap(find.byKey(const ValueKey('settings-back')));
    await _frames(tester);
    await tester.tap(_settingsClose());
    await tester.pump();
    await _close(tester);
  });

  testWidgets("Reader Settings: what would change nothing is greyed out, on its parent's page; swipe before tap",
      (tester) async {
    await _open(tester, prefs: {kSettingAppMode: 'touch', kSettingReaderLayout: PageLayout.single.value}, overlays: false);
    await _openSettings(tester);
    bool on(String label) => tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label)).onChanged != null;
    bool zone() => tester.widget<ListTile>(find.byKey(ValueKey('setting-option-${tapZoneLabel(0.35)}'))).enabled;
    Future<void> back() async {
      await tester.tap(find.byKey(const ValueKey('settings-back')));
      await _frames(tester);
    }

    expect(tester.getTopLeft(find.text(en.readerSwipeTurn)).dy, lessThan(tester.getTopLeft(find.text(en.readerTapTurn)).dy));
    await _openPage(tester, en.readerDisplayMode);
    expect((on(en.readerFirstPageCover), on(en.readerSwapOffset)), (false, false), reason: 'nothing to pair in single page');
    await tester.tap(find.byKey(ValueKey('setting-option-${layoutLabel(en, PageLayout.spread)}')));
    await _frames(tester);
    expect((on(en.readerFirstPageCover), on(en.readerSwapOffset)), (true, true));
    await back();
    await _openPage(tester, en.readerReadingFlow);
    // A page of choices alone: the pick goes back to the list.
    await tester.tap(find.byKey(ValueKey('setting-option-${en.readerContinuous}')));
    await _frames(tester);
    await _openPage(tester, en.readerDisplayMode);
    expect((on(en.readerFirstPageCover), on(en.readerSwapOffset)), (false, false), reason: 'nor in continuous');
    await back();

    await _openPage(tester, en.readerTapTurn);
    expect(zone(), isTrue);
    await tester.tap(find.byKey(ValueKey('setting-option-${tapTurnLabel(en, TapTurn.disabled)}')));
    await _frames(tester);
    expect(zone(), isFalse, reason: 'taps no longer turn');
    await tester.tap(_settingsClose());
    await tester.pump();
    await _close(tester);
  });

  testWidgets('a click outside the menu closes it and does not turn the page', (tester) async {
    await _open(tester);
    await tester.tapAt(const Offset(10, 300), buttons: kSecondaryMouseButton);
    await tester.pump();
    expect(_settingsEntry(), findsOneWidget);
    // On the forward tap zone, above the menu (which opens downwards from
    // the click) and below the header.
    await tester.tapAt(const Offset(390, 150));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await _realTime(tester, rounds: 5);
    expect(_settingsEntry(), findsNothing);
    expect(await _counterIs(tester, '3 / 6'), isTrue);
    await _close(tester);
  });

  testWidgets('the reader bars follow the interface mode', (tester) async {
    // The test host is desktop: desktop bars by default.
    await _open(tester);
    expect(tester.widget<ReaderHeader>(find.byType(ReaderHeader)).metrics, ReaderChromeMetrics.desktop);
    await _close(tester);
    await _open(tester, prefs: {kSettingAppMode: 'touch'});
    expect(tester.widget<ReaderHeader>(find.byType(ReaderHeader)).metrics, ReaderChromeMetrics.touch);
    await _close(tester);
  });

  group('two-page layout', () {
    List<(int, Rect)> shown(WidgetTester t) => t.state<ReaderViewportState>(find.byType(ReaderViewport)).controller.pageRects;

    testWidgets('opens on the spread holding the saved page; turns spread by spread; saves its first page',
        (tester) async {
      final r = await _open(tester, prefs: {kSettingReaderLayout: PageLayout.spread.value});
      await _realTime(tester, rounds: 5);
      // Saved page 3 (index 2): the cover is alone, so its spread is 2-3.
      expect(await _counterIs(tester, '2–3 / 6'), isTrue);
      final rects = shown(tester);
      expect([for (final (i, _) in rects) i], [1, 2]);
      // Side by side, the same height, no gap.
      expect(rects[0].$2.right, moreOrLessEquals(rects[1].$2.left));
      expect(rects[0].$2.height, moreOrLessEquals(rects[1].$2.height));

      await tester.tapAt(const Offset(390, 400));
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      await _realTime(tester);
      expect(await _counterIs(tester, '4–5 / 6'), isTrue);
      await tester.pump(kProgressSaveDelay + const Duration(milliseconds: 100));
      final saved = await tester.runAsync(() => r.db.select(r.db.comics).getSingle());
      expect(saved!.currentPage, 3);
      await _close(tester);
    });

    testWidgets('right-to-left, the first page of a spread is on the right', (tester) async {
      await _open(tester, prefs: {kSettingReaderLayout: PageLayout.spread.value, kSettingReaderFlow: kReaderFlowRtl});
      await _realTime(tester, rounds: 5);
      final rects = shown(tester);
      expect([for (final (i, _) in rects) i], [1, 2]);
      expect(rects[0].$2.left, greaterThan(rects[1].$2.left));
      await _close(tester);
    });

    testWidgets('O shifts the pairing for this book only, with a note', (tester) async {
      final r = await _open(tester, prefs: {kSettingReaderLayout: PageLayout.spread.value});
      await _realTime(tester, rounds: 5);
      await _key(tester, LogicalKeyboardKey.keyO);
      await _realTime(tester, rounds: 5);
      // Pairs from the cover now: 0-1 | 2-3 | 4-5; page 2 is in 2-3.
      expect(await _counterIs(tester, '3–4 / 6'), isTrue);
      expect(find.text('Two-page offset swapped'), findsOneWidget);
      expect(r.prefs.getKeys().where((k) => k.contains('offset')), isEmpty);
      await _key(tester, LogicalKeyboardKey.keyO);
      await _realTime(tester, rounds: 5);
      expect(find.text('Two-page offset reset'), findsOneWidget);
      expect(await _counterIs(tester, '2–3 / 6'), isTrue);
      await _close(tester);
    });

    testWidgets('the offset swap ends with the book', (tester) async {
      await _openShelf(tester);
      await _key(tester, LogicalKeyboardKey.keyL); // two-page
      await _realTime(tester, rounds: 5);
      await _key(tester, LogicalKeyboardKey.keyO);
      await _realTime(tester, rounds: 5);
      expect(await _counterIs(tester, '3–4 / 6'), isTrue);
      await _key(tester, LogicalKeyboardKey.bracketRight);
      await _waitOpen(tester);
      await _realTime(tester, rounds: 5);
      expect(await _title(tester), 'Book C');
      expect(await _counterIs(tester, '2–3 / 6'), isTrue);
      await _close(tester);
    });

    testWidgets('L cycles Single > Two-Page > Automatic, saved; Automatic pairs only when wide', (tester) async {
      final r = await _open(tester);
      expect(await _counterIs(tester, '3 / 6'), isTrue);
      await _key(tester, LogicalKeyboardKey.keyL);
      await _realTime(tester, rounds: 5);
      expect(r.prefs.getString(kSettingReaderLayout), PageLayout.spread.value);
      expect(await _counterIs(tester, '2–3 / 6'), isTrue);
      await _key(tester, LogicalKeyboardKey.keyL);
      await _realTime(tester, rounds: 5);
      expect(r.prefs.getString(kSettingReaderLayout), PageLayout.auto.value);
      // Portrait: one page, the one the book was opened at (no drift).
      expect(await _counterIs(tester, '3 / 6'), isTrue);
      tester.view.physicalSize = const Size(1200, 800);
      await _realTime(tester, rounds: 5);
      expect(await _counterIs(tester, '2–3 / 6'), isTrue);
      expect(shown(tester), hasLength(2));
      // The reader is on the spread's first page (what progress saves).
      expect(tester.state<ReaderViewportState>(find.byType(ReaderViewport)).index, 1);
      await _key(tester, LogicalKeyboardKey.keyL);
      expect(r.prefs.getString(kSettingReaderLayout), PageLayout.single.value);
      await _close(tester);
    });

    testWidgets('Reader Settings: Display Mode, and First Page Is Cover (saved)', (tester) async {
      final r = await _open(tester);
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      await _setting(tester, 'Two-Page Spread', under: en.readerDisplayMode);
      await _realTime(tester, rounds: 5);
      expect(r.prefs.getString(kSettingReaderLayout), PageLayout.spread.value);
      expect(await _counterIs(tester, '2–3 / 6'), isTrue);

      await _setting(tester, 'First Page Is Cover', under: en.readerDisplayMode);
      await _realTime(tester, rounds: 5);
      expect(r.prefs.getBool(kSettingReaderFirstPageCover), isFalse);
      expect(await _counterIs(tester, '3–4 / 6'), isTrue);
      await _close(tester);
    });
  });

  group('TV mode (remote or controller: arrows, Enter, Esc)', () {
    String? focused() => FocusManager.instance.primaryFocus?.debugLabel;

    /// The settings line or option the remote is on.
    Key? tile() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ListTile>()?.key;

    /// Opens the reader in TV mode and brings the overlays up.
    Future<void> openTv(WidgetTester tester, {bool pushed = false}) async {
      await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false, pushed: pushed);
      await _slid(tester);
      await _holdSelect(tester);
    }
    int page(WidgetTester t) => t.widget<ReaderViewport>(find.byType(ReaderViewport)).index;

    testWidgets('the flow and layout buttons: down from the scrubber, across between them, Enter cycles; up goes back', (tester) async {
      await openTv(tester);
      final flow = find.byKey(const Key('reader-flow-button'));
      final layout = find.byKey(const Key('reader-layout-button'));
      bool has(Finder f) =>
          FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ReaderBarButton>() == tester.widget(f);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(focused(), 'reader scrubber');
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(has(flow), isTrue, reason: 'the nearer of the row under the scrubber');
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(has(layout), isTrue, reason: 'across the counter');
      await _key(tester, LogicalKeyboardKey.arrowLeft);
      expect(has(flow), isTrue);
      await _key(tester, LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tester.widget<ReaderViewport>(find.byType(ReaderViewport)).rtl, isTrue);
      await _key(tester, LogicalKeyboardKey.arrowUp);
      expect(focused(), 'reader scrubber');
      await _close(tester);
    });

    testWidgets('the overlays take D-pad focus on the menu button; Esc hides them and the arrows turn again',
        (tester) async {
      await openTv(tester);
      expect(focused(), 'reader menu button');
      final at = page(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(page(tester), at, reason: 'with the overlays up, the arrows move focus, not pages');
      await _key(tester, LogicalKeyboardKey.escape);
      expect(focused(), 'reader', reason: 'at once, not once the bars have slid away');
      await _slid(tester);
      expect(find.byType(ReaderHeader), findsNothing);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(page(tester), at + 1);
      await _close(tester);
    });

    testWidgets('down from the menu button to the scrubber, where Left and Right move through the book',
        (tester) async {
      await openTv(tester);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(focused(), 'reader scrubber');
      final at = page(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(page(tester), at + 1);
      await _key(tester, LogicalKeyboardKey.arrowLeft);
      await _key(tester, LogicalKeyboardKey.arrowLeft);
      expect(page(tester), at - 1);
      expect(find.byType(ReaderHeader), findsOneWidget, reason: 'the overlays stay up');
      await _close(tester);
    });

    testWidgets("the remote's Back (a system back) puts away the overlays, then the zoom, then leaves; the bars' "
        'Back button leaves at once', (tester) async {
      await openTv(tester, pushed: true);
      await tester.binding.handlePopRoute();
      await _slid(tester);
      expect(find.byType(ReaderHeader), findsNothing);
      expect(find.byType(ReaderScreen), findsOneWidget);
      await _key(tester, LogicalKeyboardKey.select); // zooms
      await tester.pumpAndSettle();
      final viewport = tester.state<ReaderViewportState>(find.byType(ReaderViewport));
      expect(viewport.controller.zoomed, isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(viewport.controller.zoomed, isFalse);
      expect(find.byType(ReaderScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ReaderScreen), findsNothing);

      await tester.tap(find.text('under the reader'));
      await tester.pump();
      for (var i = 0; i < 50 && find.byType(ReaderViewport).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      await _realTime(tester);
      await _slid(tester);
      await _holdSelect(tester);
      await tester.tap(find.byTooltip('Exit Reader'));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderScreen), findsNothing);
    });

    testWidgets('a long hold of Select shows the bars and nothing more: the focus reaches the menu button only once '
        'Select is let go (the hold would press it); the settings open on their first choice', (tester) async {
      await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
      await _slid(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await tester.pump();
      }
      expect(find.byType(ReaderHeader), findsOneWidget);
      expect(focused(), 'reader', reason: 'still on the page while Select is down');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
      await tester.pump();
      await _slid(tester);
      expect(find.byKey(const ValueKey('reader-settings')), findsNothing, reason: 'the settings did not open');
      expect(focused(), 'reader menu button');

      await _key(tester, LogicalKeyboardKey.select);
      await tester.pump();
      await tester.pump();
      expect(tile(), const ValueKey('setting-flow'));
      await _close(tester);
    });

    testWidgets("Reader Settings: the remote starts on the first line; Enter opens its page on the current choice; "
        'Esc back to the list on that line, then closes, back on the page', (tester) async {
      await openTv(tester);
      await _key(tester, LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump();
      expect(tile(), const ValueKey('setting-flow'));
      await _key(tester, LogicalKeyboardKey.enter);
      await _frames(tester);
      expect(tile(), ValueKey('setting-option-${en.readerLtr}'));
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(tile(), ValueKey('setting-option-${en.readerRtl}'));
      await _key(tester, LogicalKeyboardKey.enter);
      await _frames(tester);
      expect(tester.widget<ReaderViewport>(find.byType(ReaderViewport)).rtl, isTrue);
      await _key(tester, LogicalKeyboardKey.escape);
      await _frames(tester);
      expect(tile(), const ValueKey('setting-flow'), reason: 'back on its line');
      await _key(tester, LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const ValueKey('reader-settings')), findsNothing);
      expect(focused(), 'reader');
      await _close(tester);
    });

    testWidgets('Enter on the settings button opens the settings, no menu: no Exit Reader, help or touch settings',
        (tester) async {
      await openTv(tester);
      await _key(tester, LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.byKey(const ValueKey('reader-settings')), findsOneWidget);
      expect(_settingsEntry(), findsNothing);
      expect(find.text(en.readerExit), findsNothing);
      expect(find.text(en.readerShowHelp), findsNothing);
      expect(find.text(en.readerTapTurn), findsNothing);
      await _close(tester);
    });
  });

  // Android's Back arrives as a system back too (the route's PopScope),
  // which a test can't send: Esc here.
  group("TV: the remote's Back (Esc)", () {
    for (final key in [LogicalKeyboardKey.escape]) {
      testWidgets('${key.debugName}: with the bars up, hides them and stays in the book', (tester) async {
        await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
        await _slid(tester);
        await _holdSelect(tester);
        await tester.sendKeyEvent(key, physicalKey: PhysicalKeyboardKey.escape);
        await _slid(tester);
        expect(find.byType(ReaderViewport), findsOneWidget, reason: 'still reading');
        expect(find.byType(ReaderHeader), findsNothing);
        await _close(tester);
      });

      testWidgets('${key.debugName}: with the next book offered, puts it away and stays in the book', (tester) async {
        await _openShelf(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
        await _key(tester, LogicalKeyboardKey.end);
        await _realTime(tester, rounds: 5);
        await _key(tester, LogicalKeyboardKey.arrowRight);
        expect(find.byType(AdjacentBookCard), findsOneWidget);
        await tester.sendKeyEvent(key, physicalKey: PhysicalKeyboardKey.escape);
        await _slid(tester);
        expect(find.byType(ReaderViewport), findsOneWidget, reason: 'still reading');
        expect(find.byType(AdjacentBookCard), findsNothing);
        await _close(tester);
      });
    }
  });

  testWidgets('TV: the bars up, settings opened from them and closed with Back: Back then hides the bars, '
      'staying in the book', (tester) async {
    await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
    await _slid(tester);
    await _holdSelect(tester); // the bars, the D-pad on the settings button
    await _key(tester, LogicalKeyboardKey.select);
    expect(find.byKey(const ValueKey('reader-settings')), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byKey(const ValueKey('reader-settings')), findsNothing);
    expect(find.byType(ReaderHeader), findsOneWidget, reason: 'the bars still up');
    await _key(tester, LogicalKeyboardKey.escape);
    await _slid(tester);
    expect(find.byType(ReaderViewport), findsOneWidget, reason: 'still reading');
    expect(find.byType(ReaderHeader), findsNothing, reason: 'Back put the bars away');
    await _close(tester);
  });

  testWidgets("TV: with the next book offered, the remote's Select opens it (not a zoom)", (tester) async {
    await _openShelf(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
    await _key(tester, LogicalKeyboardKey.end);
    await _realTime(tester, rounds: 5);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.byType(AdjacentBookCard), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.select);
    await _realTime(tester, rounds: 5);
    expect(find.byType(AdjacentBookCard), findsNothing);
    await _slid(tester);
    await _holdSelect(tester); // the bars, with the title
    expect(tester.widget<Text>(find.byKey(const ValueKey('reader-title'))).data, 'Book C');
    await _close(tester);
  });

  group('Show Page Number on Turn', () {
    Finder pill() => find.byKey(const ValueKey('reader-page-number'));
    double opacity(WidgetTester t) => t.widget<AnimatedOpacity>(pill()).opacity;
    String text(WidgetTester t) => t.widget<PositionPill>(find.descendant(of: pill(), matching: find.byType(PositionPill))).text;

    testWidgets('TV: on by default; a turn shows the page number, which fades a moment after the last turn',
        (tester) async {
      await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
      await _slid(tester);
      expect(opacity(tester), 0);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(opacity(tester), 1);
      expect(text(tester), '4 / 6');
      await tester.pump(kPageNumberLinger - const Duration(milliseconds: 100));
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(text(tester), '5 / 6');
      await tester.pump(kPageNumberLinger - const Duration(milliseconds: 100));
      expect(opacity(tester), 1, reason: 'each turn keeps it up');
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacity(tester), 0);
      await _close(tester);
    });

    testWidgets('not while the bars are up: the bar shows the page', (tester) async {
      await _open(tester, prefs: {kSettingAppMode: 'tv'}, overlays: false);
      await _slid(tester);
      await _holdSelect(tester); // the bars
      await _key(tester, LogicalKeyboardKey.arrowDown); // to the scrubber
      await _key(tester, LogicalKeyboardKey.arrowRight); // a page on
      expect(find.byType(ReaderHeader), findsOneWidget);
      expect(opacity(tester), 0);
      await _close(tester);
    });

    testWidgets('Desktop and Touch: off until switched on in Reader Settings, which is saved', (tester) async {
      final r = await _open(tester, prefs: {kSettingAppMode: 'desktop'});
      expect(pill(), findsNothing);
      await _setting(tester, en.readerPageNumber);
      expect(r.prefs.getBool(kSettingReaderPageNumber), isTrue);
      await _close(tester);

      await _open(tester, prefs: {kSettingAppMode: 'touch'}, overlays: false);
      expect(pill(), findsNothing);
      await _close(tester);
    });
  });
}

/// The comic's folder as the library.
LibraryStore _store(Comic comic) => DirectoryStore(p.dirname(comic.filePath));
