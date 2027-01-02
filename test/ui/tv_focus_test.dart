// TV mode's D-pad between the pages, the side rail and a page's header,
// in the whole app (made-up library files and catalog).

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:comiccatcher_flutter/core/platform/ui_scale.dart';
import 'package:comiccatcher_flutter/l10n/l10n.dart' show navSectionLabels;
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:comiccatcher_flutter/data/platform/ui_sounds.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/components/meta_badge.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/ui/components/section_header.dart';
import 'package:comiccatcher_flutter/ui/components/selection_bar.dart';
import 'package:comiccatcher_flutter/ui/feed/card_keyboard.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_card.dart';
import 'package:comiccatcher_flutter/ui/keys/tv_focus.dart';
import 'package:comiccatcher_flutter/ui/keys/tv_text_input.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_chrome.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart' show kTvFocusRingWidth;
import 'package:comiccatcher_flutter/ui/screens/comic_detail_view.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_space.dart';
import 'package:comiccatcher_flutter/ui/screens/feed_browser_view.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart';
import 'package:comiccatcher_flutter/ui/screens/tv_setup_screen.dart';
import 'package:comiccatcher_flutter/ui/splash_screen.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:comiccatcher_flutter/ui/components/library_folder_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/ui/keys/menu_back.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

const _root = 'http://catalog.example.test/opds';
const _books = 30;

/// A catalog home: one navigation card, then made-up books; any page of
/// it is the same feed.
class _Server implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    if (!o.uri.path.startsWith('/opds')) return ResponseBody.fromString('', 404);
    // The second book's full record (as Komga's): only it says the book
    // streams.
    if (o.uri.path == '/opds/pub/2') {
      return ResponseBody.fromString(
          jsonEncode({
            'metadata': {'title': 'Lantern Bay #2', 'identifier': 'lb2'},
            'links': [
              {'rel': 'self', 'href': '/opds/pub/2', 'type': 'application/opds-publication+json'},
              {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/2', 'type': 'application/vnd.comicbook+zip'},
              {'href': '/divina/2', 'type': 'application/divina+json'},
            ],
            'readingOrder': [
              for (var p = 1; p <= 3; p++) {'href': '/page/2/$p', 'type': 'image/jpeg'},
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/opds-publication+json'],
          });
    }
    return ResponseBody.fromString(
        jsonEncode({
          'metadata': {'title': 'Home'},
          'links': [
            {'rel': 'self', 'href': _root, 'type': 'application/opds+json'},
          ],
          'navigation': [
            {'href': '$_root/new', 'title': 'New Arrivals', 'type': 'application/opds+json', 'rel': 'subsection'},
          ],
          'publications': [
            for (var i = 1; i <= _books; i++)
              {
                'metadata': {
                  'title': 'Lantern Bay #$i',
                  'identifier': 'lb$i',
                  // The first book's details: credit and subject pills that
                  // lead to catalog pages (two on one row).
                  if (i == 1) ...{
                    // A publisher link: above the buttons, yet the focus
                    // starts on Read.
                    'publisher': [
                      {
                        'name': 'Invented Press',
                        'links': [
                          {'href': '$_root/publisher', 'type': 'application/opds+json'},
                        ],
                      },
                    ],
                    'author': [
                      {
                        'name': 'Invented Writer',
                        'links': [
                          {'href': '$_root/writer', 'type': 'application/opds+json'},
                        ],
                      },
                    ],
                    'subject': [
                      for (final g in ['Mystery', 'Harbor Tales'])
                        {
                          'name': g,
                          'links': [
                            {'href': '$_root/subject/$g', 'type': 'application/opds+json'},
                          ],
                        },
                    ],
                  },
                  // The first book's details: a series carousel (of this feed's books).
                  if (i == 1)
                    'belongsTo': {
                      'series': [
                        {
                          'name': 'Lantern Bay',
                          'links': [
                            {'href': '$_root/series', 'type': 'application/opds+json'},
                          ],
                        },
                      ],
                    },
                },
                'links': [
                  {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/$i', 'type': 'application/vnd.comicbook+zip'},
                  // The first book streams: its details' Read Now is on.
                  if (i == 1) {'href': '/divina/$i', 'type': 'application/divina+json'},
                  // The second's feed entry has only its full record's link.
                  if (i == 2) {'rel': 'self', 'href': '/opds/pub/2', 'type': 'application/opds-publication+json'},
                ],
              },
          ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/opds+json'],
        });
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _settle(WidgetTester tester, [int frames = 4]) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// The app in TV mode at 1080p, on section [tab]; [reopen]: with the
/// catalog open at start (the one last open); [splash]: after the start-up
/// animation, as the app starts.
/// The interface clicks asked for (their volumes), since the last _pump.
final List<double> _clicks = [];

Future<void> _pump(WidgetTester tester, int tab,
    {bool reopen = false,
    bool splash = false,
    String mode = 'tv',
    Map<String, Object> settings = const {},
    List<String> searchHistory = const [],
    List<String> pinnedSearches = const [],
    List<String> library = const ['Starfall Rangers #1.cbz', 'Starfall Rangers #2.cbz'],
    Map<String, String> series = const {}}) async {
  _clicks.clear();
  final dir = (await tester.runAsync(() => Directory.systemTemp.createTemp('cc_tv_focus')))!;
  addTearDown(() => dir.deleteSync(recursive: true));
  for (final name in library) {
    File('test/fixtures/reader_book.cbz').copySync('${dir.path}/$name');
  }
  // Books in a series (a ComicInfo.xml naming it), for grouping.
  for (final MapEntry(key: name, value: title) in series.entries) {
    final book = ZipDecoder().decodeBytes(File('test/fixtures/reader_book.cbz').readAsBytesSync());
    final xml = utf8.encode('<ComicInfo><Series>$title</Series></ComicInfo>');
    book.addFile(ArchiveFile('ComicInfo.xml', xml.length, xml));
    File('${dir.path}/$name').writeAsBytesSync(ZipEncoder().encode(book));
  }
  SharedPreferences.setMockInitialValues({
    kSettingAppMode: mode,
    ...settings,
    kSettingLibraryDir: dir.path,
    kSettingLastNavIndex: tab,
    if (reopen) kSettingLastFeedId: 'f1',
  });
  final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.runAsync(() => db.into(db.feeds).insert(Feed(
        id: 'f1',
        searchHistory: jsonEncode(searchHistory),
        pinnedSearches: jsonEncode(pinnedSearches),
        customHeaders: kEmptyJsonObject,
        collapsedGroups: kEmptyJsonList,
        labelFocus: kLabelFocusSent,
        layout: kCatalogLayoutCards,
        name: 'Invented Comics',
        url: _root,
        authType: 'none',
        verifySsl: true,
        pagingMode: 'scrolled',
        skipDetailView: false,
      )));
  final server = _Server();
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      appDataDirProvider.overrideWith((ref) async => dir.path),
      feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = server)),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = server)),
      uiClickProvider.overrideWithValue((volume) async => _clicks.add(volume)),
      // Started in [tab] (Settings is never a start of its own).
      navIndexProvider.overrideWith((ref) => tab),
    ],
    child: ComicCatcherApp(splash: splash),
  ));
  await _settle(tester, 30);
  if (splash) {
    await tester.pump(kSplashGiveUp + kSplashFade); // the GIF doesn't play here
    await _settle(tester, 10);
  }
}

/// Takes the app down before the test's end (its database streams close).
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

const _left = LogicalKeyboardKey.arrowLeft;
const _right = LogicalKeyboardKey.arrowRight;
const _up = LogicalKeyboardKey.arrowUp;
const _down = LogicalKeyboardKey.arrowDown;
const _enter = LogicalKeyboardKey.enter;
const _esc = LogicalKeyboardKey.escape;

/// The focused widget is inside a [T].
bool _focusIn<T extends Widget>() =>
    FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<T>() != null;

/// The focus is on the rail's destination labelled [label].
bool _railOn(WidgetTester tester, String label) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null || focused.findAncestorWidgetOfExactType<TvRail>() == null) return false;
  return find.descendant(of: find.byElementPredicate((e) => e == focused), matching: find.text(label)).evaluate().isNotEmpty;
}

/// The ring drawn round the rail's focused section.
Finder _railRing() => find.descendant(
    of: find.byType(TvRail),
    matching: find.byWidgetPredicate((w) => w is DecoratedBox && (w.decoration as BoxDecoration).border != null));

/// The catalog list marks its current row (the accent outline).
bool _listMarked(WidgetTester tester) => find
    .descendant(
        of: find.byType(FeedsListScreen),
        matching: find.byWidgetPredicate((w) =>
            w is Card && (w.shape as RoundedRectangleBorder?)?.side.color == Theme.of(tester.element(find.byType(FeedsListScreen))).colorScheme.primary))
    .evaluate()
    .isNotEmpty;

int _section(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppShell))).read(navIndexProvider);

String? _catalogCursor(WidgetTester tester) =>
    tester.widgetList<FeedCard>(find.byType(FeedCard)).where((c) => c.atCursor).singleOrNull?.item?.title;

/// The section header the cursor is on (a stop between sections), if any.
String? _headerCursor(WidgetTester tester) =>
    tester.widgetList<SectionHeaderRow>(find.byType(SectionHeaderRow)).where((h) => h.atCursor).singleOrNull?.title;

/// Down from a section's last row: its next section's header, then into
/// its cards.
Future<void> _downPastHeader(WidgetTester tester) async {
  await _key(tester, _down);
  expect(_headerCursor(tester), isNotNull, reason: "the next section's header first");
  await _key(tester, _down);
}

void main() {
  // As main.dart: before the test app's own Back handler.
  setUpAll(() => WidgetsBinding.instance.addObserver(MenuBack.instance));
  tearDownAll(() => WidgetsBinding.instance.removeObserver(MenuBack.instance));

  testWidgets("the rail: Left from a row's first card; Up / Down along it; Enter opens a section and goes in; "
      'Right and Esc go back into the page', (tester) async {
    await _pump(tester, kLibrarySection);
    expect(_focusIn<LibraryScreen>(), isTrue, reason: 'the D-pad starts in the page shown');
    await _key(tester, _left);
    expect(_railOn(tester, 'Library'), isTrue);
    await _key(tester, _down);
    expect(_railOn(tester, 'Catalogs'), isTrue);
    expect(_section(tester), kLibrarySection, reason: 'moving along the rail opens nothing');
    await _key(tester, _enter);
    expect(_section(tester), kCatalogsSection);
    expect(_focusIn<FeedsListScreen>(), isTrue, reason: 'never focused before: it starts in the page, not its header');

    expect(_listMarked(tester), isTrue);
    await _key(tester, _left);
    expect(_railOn(tester, 'Catalogs'), isTrue, reason: 'Left from the catalog list');
    expect(_listMarked(tester), isFalse, reason: 'its current row is marked only while the D-pad is on it');
    await _key(tester, _right);
    expect(_focusIn<FeedsListScreen>(), isTrue);
    await _key(tester, _left);
    await _key(tester, _esc);
    expect(_focusIn<FeedsListScreen>(), isTrue, reason: 'Back on the rail goes back into the page');
    await _key(tester, _up);
    expect(_focusIn<FeedsListScreen>(), isTrue, reason: 'Up stays in the list');
    await _end(tester);
  });

  testWidgets('in the cards Left only leaves from a row\'s first card; back from the rail, the cursor is where it was',
      (tester) async {
    await _pump(tester, kCatalogsSection);
    await _key(tester, _enter);
    expect(_catalogCursor(tester), 'New Arrivals');
    await _downPastHeader(tester);
    await _key(tester, _right);
    expect(_catalogCursor(tester), 'Lantern Bay #2');
    await _key(tester, _left);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    expect(_focusIn<FeedBrowserView>(), isTrue);
    await _key(tester, _down);
    final second = _catalogCursor(tester);
    expect(second, isNot('Lantern Bay #1'), reason: 'a second row');
    await _key(tester, _left);
    expect(_railOn(tester, 'Catalogs'), isTrue, reason: "from a row's first card, not on to the row above");
    expect(_catalogCursor(tester), isNull, reason: 'the cursor hides while the D-pad is on the rail');
    expect(_railRing(), findsOneWidget);
    await _key(tester, _right);
    expect(_focusIn<FeedBrowserView>(), isTrue);
    expect(_catalogCursor(tester), second, reason: 'the cursor stayed');
    expect(_railRing(), findsNothing);
    await _end(tester);
  });

  testWidgets("a section header: Select held opens its menu (Expand All, Collapse All), the first item focused once "
      'let go; Select on Collapse All collapses; a tap expands (on release)', (tester) async {
    await _pump(tester, kCatalogsSection);
    await _key(tester, _enter);
    await _key(tester, _up);
    expect(_headerCursor(tester), isNotNull);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text(en.commonCollapseAll), findsOneWidget, reason: 'its menu, while Select is held');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text('New Arrivals'), findsOneWidget, reason: 'the hold did not collapse it');
    final item = FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<MenuItemButton>();
    expect((item?.child as Text?)?.data, en.commonExpandAll, reason: 'the first item');
    await _key(tester, _down);
    await _key(tester, LogicalKeyboardKey.select);
    expect(find.text(en.commonCollapseAll), findsNothing, reason: 'the menu closed');
    expect(find.text('New Arrivals'), findsNothing, reason: 'collapsed');
    await _key(tester, LogicalKeyboardKey.select);
    expect(find.text('New Arrivals'), findsOneWidget, reason: 'a tap expands it');
    await _end(tester);
  });

  testWidgets('the header: Up from the top row; along it; Left from its first button to the rail; Down and Esc back '
      'to the cards; Enter presses the button, not the card', (tester) async {
    await _pump(tester, kCatalogsSection);
    await _key(tester, _enter);
    expect(_catalogCursor(tester), 'New Arrivals');
    await _key(tester, _up);
    final section = _headerCursor(tester);
    expect(section, isNotNull, reason: "the section's header first");
    await _key(tester, _up);
    expect(_focusIn<TvHeader>(), isTrue);
    expect(_catalogCursor(tester), isNull, reason: 'one thing marked at a time');
    expect(_headerCursor(tester), isNull);
    final first = FocusManager.instance.primaryFocus;
    await _key(tester, _down);
    expect(_focusIn<TvHeader>(), isFalse);
    expect(_headerCursor(tester), section, reason: 'back where it was');
    await _key(tester, _up);
    await _key(tester, _esc);
    expect(_focusIn<TvHeader>(), isFalse);
    expect(find.byType(FeedBrowserView), findsOneWidget, reason: 'Back in the header only left it');

    await _key(tester, _up);
    await _key(tester, _right);
    expect(_focusIn<TvHeader>(), isTrue);
    expect(FocusManager.instance.primaryFocus, isNot(first));
    await _key(tester, _left);
    expect(FocusManager.instance.primaryFocus, first);
    await _key(tester, _left);
    expect(_railOn(tester, 'Catalogs'), isTrue);

    // Select mode's button, the first after the back button: Enter presses it.
    await _key(tester, _right);
    await _key(tester, _right);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<IconButton>()?.tooltip,
        en.selectMode);
    await _key(tester, _enter);
    expect(find.byType(SelectionBar), findsOneWidget);
    expect(find.byType(ComicDetailView), findsNothing);
    expect(find.byType(FeedBrowserView), findsOneWidget, reason: 'no card opened');
    await _end(tester);
  });

  testWidgets("a section never shown starts on its page's own keys; in the library's header (inside the cards' keys) "
      'Enter presses the button, not the card', (tester) async {
    await _pump(tester, kCatalogsSection);
    await _key(tester, _left);
    await _key(tester, _up);
    await _key(tester, _enter);
    expect(_section(tester), kLibrarySection);
    final cards = tester.widget<CardKeyboard>(find.descendant(of: find.byType(LibraryScreen), matching: find.byType(CardKeyboard)));
    expect(FocusManager.instance.primaryFocus, cards.focusNode, reason: 'not a card inside it');

    await _key(tester, _up);
    expect(_headerCursor(tester), isNotNull, reason: "the group's header first");
    await _key(tester, _up);
    expect(_focusIn<TvHeader>(), isTrue);
    for (var i = 0; i < 6; i++) {
      if (FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<IconButton>()?.tooltip == en.selectMode) break;
      await _key(tester, _right);
    }
    await _key(tester, _enter);
    expect(find.byType(SelectionBar), findsOneWidget);
    expect(find.byType(ComicDetailView), findsNothing, reason: "the cursor's card didn't open");
    await _end(tester);
  });

  for (final splash in [false, true])
  testWidgets('a catalog reopened at start: the D-pad starts on its cards${splash ? ' (after the splash)' : ''}', (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true, splash: splash);
    expect(find.byType(FeedBrowserView), findsOneWidget);
    expect(_focusIn<FeedBrowserView>(), isTrue);
    expect(_catalogCursor(tester), 'New Arrivals');
    await _downPastHeader(tester);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    await _end(tester);
  });

  testWidgets('the window losing focus and getting it back: the D-pad is back where it was, not on the first control',
      (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    final view = tester.view.viewId;
    tester.binding.handleViewFocusChanged(
        ViewFocusEvent(viewId: view, state: ViewFocusState.unfocused, direction: ViewFocusDirection.undefined));
    await _settle(tester);
    tester.binding.handleViewFocusChanged(
        ViewFocusEvent(viewId: view, state: ViewFocusState.focused, direction: ViewFocusDirection.forward));
    await _settle(tester);
    expect(_focusIn<TvRail>(), isFalse);
    expect(_focusIn<FeedBrowserView>(), isTrue);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    await _end(tester);
  });

  testWidgets("the app's scale follows the window's height (540 tall: as set), resizing included", (tester) async {
    addTearDown(() => UIConstants.setScaleFactor(kUiScaleDefault));
    await _pump(tester, kCatalogsSection);
    double rail() => tester.getSize(find.byType(NavigationRail)).width;
    expect(UIConstants.s(1), 2, reason: '1080 tall');
    final at1080 = rail();
    tester.view.physicalSize = const Size(1280, 720);
    await _settle(tester);
    expect(UIConstants.s(1), closeTo(720 / kTvReferenceHeight, 1e-9));
    expect(rail(), lessThan(at1080), reason: 'drawn at the new scale');
    await _end(tester);
  });

  testWidgets("the catalog list: Up from the first catalog to its header, whose QR button opens the setup screen",
      (tester) async {
    await _pump(tester, kCatalogsSection);
    expect(_focusIn<FeedsListScreen>(), isTrue);
    await _key(tester, _up);
    expect(_focusIn<TvHeader>(), isTrue);
    for (var i = 0; i < 4; i++) {
      if (FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<IconButton>()?.tooltip == en.tvSetupTitle) break;
      await _key(tester, _right);
    }
    await _key(tester, _enter);
    expect(find.byType(TvSetupScreen), findsOneWidget);
    await _key(tester, _esc);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TvSetupScreen), findsNothing);
    await _end(tester);
  });

  testWidgets("a game controller's A opens the cursor's card, as Select does", (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    await _key(tester, LogicalKeyboardKey.gameButtonA);
    await _settle(tester, 20);
    expect(find.byType(ComicDetailView), findsOneWidget);
    await _end(tester);
  });

  testWidgets("the catalog list: a held Select opens the catalog's menu, the remote on Delete (Edit greyed); Back "
      'closes it, back on the list', (tester) async {
    await _pump(tester, kCatalogsSection);
    expect(_focusIn<FeedsListScreen>(), isTrue);
    // A keyboard's held Enter: many repeats, a frame or so apart.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 33));
    }
    await _settle(tester);
    expect(find.text(en.commonDelete), findsOneWidget, reason: 'the menu, while Select is still held');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.byType(FeedBrowserView), findsNothing, reason: 'the hold opened nothing');
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'catalog menu delete');
    final edit = tester.widget<MenuItemButton>(find.ancestor(of: find.text(en.commonEdit), matching: find.byType(MenuItemButton)));
    expect(edit.onPressed, isNull, reason: 'Edit greyed');
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text(en.commonDelete), findsNothing);
    expect(_focusIn<FeedsListScreen>(), isTrue);

    // Again, and Select on Delete: its confirmation (the list's own Select
    // doesn't take the key on its way up from the menu).
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'catalog menu delete');
    await _key(tester, LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.byType(FeedBrowserView), findsNothing, reason: 'not the catalog');
    expect(find.byType(AlertDialog), findsOneWidget, reason: "Delete's confirmation");
    await _end(tester);
  });

  testWidgets("the catalog list: the system Back (a remote's Back on Android) closes a catalog's menu, the list "
      'keeping the focus (not the rail)', (tester) async {
    await _pump(tester, kCatalogsSection);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text(en.commonDelete), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await _settle(tester);
    expect(find.text(en.commonDelete), findsNothing);
    expect(_railRing(), findsNothing, reason: 'not to the rail');
    await _end(tester);
  });

  testWidgets("the catalog list: a remote's Select opens the catalog", (tester) async {
    await _pump(tester, kCatalogsSection);
    expect(_focusIn<FeedsListScreen>(), isTrue);
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 20);
    expect(find.byType(FeedBrowserView), findsOneWidget);
    await _end(tester);
  });

  testWidgets("the remote's Back on a section's first page goes to the rail (Settings: Esc too); from the rail it "
      'leaves the app; on a page with one before it, it goes back there', (tester) async {
    final left = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      left.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _pump(tester, kSettingsSection);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(_railOn(tester, navSectionLabels(en)[kSettingsSection]), isTrue);
    expect(left, isNot(contains('SystemNavigator.pop')));

    await _key(tester, _right); // back in Settings
    expect(_railOn(tester, navSectionLabels(en)[kSettingsSection]), isFalse);
    await _key(tester, _esc);
    expect(_railOn(tester, navSectionLabels(en)[kSettingsSection]), isTrue);

    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(left, contains('SystemNavigator.pop'), reason: 'from the rail: leaves');

    // Catalogs: Back from the list to the rail; from an open catalog to the list.
    await _key(tester, _up);
    await _key(tester, _enter);
    await _settle(tester, 10);
    expect(_section(tester), kCatalogsSection);
    expect(_focusIn<FeedsListScreen>(), isTrue);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(_railOn(tester, navSectionLabels(en)[kCatalogsSection]), isTrue);
    await _key(tester, _right);
    await _key(tester, _enter);
    await _settle(tester, 20);
    expect(find.byType(FeedBrowserView), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.byType(FeedBrowserView), findsNothing);
    expect(_focusIn<TvRail>(), isFalse, reason: 'back on the list, not the rail');
    await _end(tester);
  });

  testWidgets('the reader: Esc with the bars up hides them, staying in the book; again leaves it', (tester) async {
    await _pump(tester, kLibrarySection);
    await _key(tester, LogicalKeyboardKey.select); // the card: its details
    expect(find.byType(ComicDetailView), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.select); // Read
    for (var i = 0; i < 20 && find.byType(ReaderViewport).evaluate().isEmpty; i++) {
      await _settle(tester, 1);
    }
    expect(find.byType(ReaderViewport), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.byType(ReaderHeader), findsOneWidget, reason: 'held Select: the bars');
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(ReaderHeader), findsNothing, reason: 'Esc: the bars put away');
    expect(find.byType(ReaderViewport), findsOneWidget, reason: 'still reading');
    await _key(tester, LogicalKeyboardKey.escape);
    await _settle(tester); // the page's way out
    expect(find.byType(ReaderViewport), findsNothing, reason: 'Esc again: out of the book');
    await _end(tester);
  });

  testWidgets("a remote's Select opens the cursor's card: a book (its details)", (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 20);
    expect(find.byType(ComicDetailView), findsOneWidget);
    await _end(tester);
  });

  group('interface clicks', () {
    testWidgets('loaded silently at the start; a press clicks (Quiet by default); a held key clicks once; Select '
        "and the remote's Back key click", (tester) async {
      await _pump(tester, kCatalogsSection, reopen: true);
      expect(_clicks, [0], reason: 'loaded');
      _clicks.clear();
      await _key(tester, _down);
      expect(_clicks, [UiSoundLevel.quiet.volume]);
      await tester.sendKeyDownEvent(_right);
      await tester.sendKeyRepeatEvent(_right);
      await tester.sendKeyRepeatEvent(_right);
      await tester.sendKeyUpEvent(_right);
      expect(_clicks, hasLength(2), reason: 'once for the hold');
      await _key(tester, LogicalKeyboardKey.select);
      await _settle(tester, 20);
      expect(_clicks, hasLength(3));
      // The physical key: any the simulator knows (Back has no Android scan code here).
      await tester.sendKeyEvent(LogicalKeyboardKey.goBack, physicalKey: PhysicalKeyboardKey.escape);
      await _settle(tester);
      expect(_clicks, hasLength(4));
      await _end(tester);
    });

    testWidgets('the level set is the volume; Off: none (not even the silent load)', (tester) async {
      await _pump(tester, kCatalogsSection, settings: {kSettingUiSounds: UiSoundLevel.imperceptible.value});
      await _key(tester, _down);
      expect(_clicks.last, UiSoundLevel.imperceptible.volume);
      await _end(tester);

      await _pump(tester, kCatalogsSection, settings: {kSettingUiSounds: UiSoundLevel.off.value});
      await _key(tester, _down);
      await _key(tester, _esc);
      expect(_clicks, isEmpty);
      await _end(tester);
    });

    testWidgets('only in TV mode; Settings offers the levels only there, and saves the one chosen', (tester) async {
      await _pump(tester, kSettingsSection, mode: 'desktop');
      expect(find.byKey(const ValueKey('setting-ui-sounds')), findsNothing);
      await _key(tester, _down);
      expect(_clicks, isEmpty);
      await _end(tester);

      await _pump(tester, kSettingsSection);
      final field = find.byKey(const ValueKey('setting-ui-sounds'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text(uiSoundLabel(en, UiSoundLevel.normal)).last);
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
      expect(container.read(settingsProvider).uiSounds, UiSoundLevel.normal);
      expect(container.read(sharedPreferencesProvider).getString(kSettingUiSounds), UiSoundLevel.normal.value);
      await _end(tester);
    });
  });

  testWidgets('Settings: Down runs through every control to the last, through the folder row; Up back to the first',
      (tester) async {
    await _pump(tester, kSettingsSection);
    expect(find.byType(TvTextInput), findsOneWidget, reason: "text fields are told to Android (the Chromecast's keyboard)");
    final scope = FocusManager.instance.primaryFocus!.nearestScope!;
    final first = FocusManager.instance.primaryFocus;
    final last = scope.traversalDescendants.reduce((a, b) => b.rect.top > a.rect.top ? b : a);
    var passedField = false;
    for (var i = 0; i < 40 && FocusManager.instance.primaryFocus!.rect.top < last.rect.top; i++) {
      await _key(tester, _down);
      // The field, or its button beside it (Down from a control at the
      // right lands there).
      if (_focusIn<LibraryFolderField>()) passedField = true;
    }
    expect(passedField, isTrue, reason: 'the library folder row was on the way');
    expect(FocusManager.instance.primaryFocus!.rect.top, last.rect.top, reason: 'the last row');
    for (var i = 0; i < 40 && FocusManager.instance.primaryFocus != first; i++) {
      await _key(tester, _up);
    }
    expect(FocusManager.instance.primaryFocus, first);
    await _end(tester);
  });

  testWidgets("Settings > Theme: a pick leaves the remote on the picked theme (not on the row before it)", (tester) async {
    await _pump(tester, kSettingsSection);
    await _key(tester, LogicalKeyboardKey.select); // Theme, the first line
    await _settle(tester, 6);
    await _key(tester, _down);
    await _key(tester, _down);
    final picked = FocusManager.instance.primaryFocus!.rect;
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 10);
    expect(FocusManager.instance.primaryFocus!.rect, picked, reason: 'still on the picked row');
    final chosen = tester.widgetList<ListTile>(find.byType(ListTile)).where((t) => t.trailing != null).toList();
    expect(chosen, hasLength(1));
    expect(tester.getRect(find.byWidget(chosen.single)).contains(picked.center), isTrue, reason: 'the picked row is the chosen one');
    await _end(tester);
  });

  testWidgets("Settings: back from About (the list's last line) the remote is on its line, shown on screen", (tester) async {
    await _pump(tester, kSettingsSection);
    final about = find.byKey(const ValueKey('setting-about'));
    bool onAbout() => tester.getRect(about).contains(FocusManager.instance.primaryFocus!.rect.center);
    for (var i = 0; i < 60 && !onAbout(); i++) {
      await _key(tester, _down);
    }
    expect(onAbout(), isTrue, reason: 'the remote reached About');
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 10);
    expect(find.byKey(const ValueKey('about-icon')), findsOneWidget, reason: 'its page');
    await _key(tester, LogicalKeyboardKey.escape);
    await _settle(tester, 10);
    final line = FocusManager.instance.primaryFocus!.rect;
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(line.top, greaterThanOrEqualTo(0));
    expect(line.bottom, lessThanOrEqualTo(screen.height), reason: 'not left below the screen');
    expect(tester.getRect(about).contains(line.center), isTrue, reason: 'on About');
    await _end(tester);
  });

  testWidgets('Settings > About: the remote reaches Open-Source Licences; Select opens the licence page, Back returns',
      (tester) async {
    await _pump(tester, kSettingsSection);
    final about = find.byKey(const ValueKey('setting-about'));
    bool on(Finder f) => tester.getRect(f).contains(FocusManager.instance.primaryFocus!.rect.center);
    for (var i = 0; i < 60 && !on(about); i++) {
      await _key(tester, _down);
    }
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 10);
    final licenses = find.byKey(const ValueKey('setting-licenses'));
    for (var i = 0; i < 5 && !on(licenses); i++) {
      await _key(tester, _down);
    }
    expect(on(licenses), isTrue, reason: 'the remote reached it');
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 10);
    expect(find.byType(LicensePage), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    await _settle(tester, 10);
    expect(find.byType(LicensePage), findsNothing);
    expect(on(licenses), isTrue, reason: 'back on its row');
    await _end(tester);
  });

  testWidgets("the detail page: starts on Read when only the book's full record (loaded after) says it streams",
      (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    await _key(tester, _right);
    expect(_catalogCursor(tester), 'Lantern Bay #2');
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 20);
    final button = FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ElevatedButton>();
    expect(button?.onPressed, isNotNull, reason: 'a live button');
    expect(find.descendant(of: find.byWidget(button!), matching: find.text(en.detailReadNow)), findsOneWidget,
        reason: 'Read, not Download');
    await _end(tester);
  });

  testWidgets("the detail page: starts on its main button (not the publisher's link above it); Down to the carousel's "
      "card below, Right along it (ringed); Up to the button, the publisher, then the header; Down from the header to "
      "the button; Select on a card opens it",
      (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 20);
    bool onButton() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ElevatedButton>() != null;
    bool inHeader() => _focusIn<AppBar>();
    List<String?> ringed() =>
        tester.widgetList<FeedCard>(find.byType(FeedCard)).where((c) => c.atCursor).map((c) => c.item?.title).toList();
    Future<void> press(LogicalKeyboardKey key) async {
      await _key(tester, key);
      await _settle(tester, 6);
    }

    expect(onButton(), isTrue, reason: 'the main button, not the header');
    final read = FocusManager.instance.primaryFocus!;
    final button = find.byWidget(read.context!.findAncestorWidgetOfExactType<ElevatedButton>()!);
    final shape = tester.widget<Material>(find.descendant(of: button, matching: find.byType(Material)).first).shape as OutlinedBorder;
    expect(shape.side.width, greaterThan(0), reason: 'ringed');
    expect(shape.side.color, Theme.of(tester.element(button)).colorScheme.onSurface,
        reason: "in the text colour (the brand's would vanish against the button)");

    // The page itself takes no Select (only while it loads has it focus).
    final page = FocusManager.instance.primaryFocus!.ancestors.firstWhere((n) => n.debugLabel == 'page keys');
    page.requestFocus();
    await tester.pump();
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 6);
    expect(find.byType(ReaderScreen), findsNothing, reason: "Read is Read's alone");
    read.requestFocus();
    await tester.pump();
    expect(FocusManager.instance.primaryFocus!.nearestScope!.traversalDescendants.where((n) => n.debugLabel == 'page keys'),
        isEmpty,
        reason: 'the page itself (it spans the page) is no stop for the arrows');
    // Down past the link pills' rows (and See All) to the carousel.
    Future<void> downToCarousel() async {
      for (var i = 0; i < 6 && ringed().isEmpty; i++) {
        await press(_down);
      }
    }

    await downToCarousel();
    final below = ringed();
    expect(below, hasLength(1));
    await press(_down);
    expect(ringed(), below, reason: 'nothing below the carousel: it stays (the page scrolls)');
    await press(_right);
    expect(ringed(), hasLength(1));
    expect(ringed(), isNot(below), reason: 'along the carousel');
    await press(_up);
    expect(ringed(), isEmpty);
    for (var i = 0; i < 6 && !onButton(); i++) {
      await press(_up); // up past the pills (and See All)
    }
    expect(onButton(), isTrue);
    await press(_up);
    expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<MetaBadge>()?.label, 'Invented Press',
        reason: "the publisher's link, above the buttons");
    await press(_up);
    expect(inHeader(), isTrue);
    // Right along the header to View Options, last; Select opens it, Back
    // closes it.
    String? focusedTip() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<IconButton>()?.tooltip;
    for (var i = 0; i < 6 && focusedTip() != en.browserViewOptions; i++) {
      await press(_right);
    }
    expect(focusedTip(), en.browserViewOptions);
    await press(LogicalKeyboardKey.select);
    expect(find.text(en.viewShowLabels), findsOneWidget, reason: 'its panel open');
    await tester.binding.handlePopRoute();
    await _settle(tester, 6);
    expect(find.text(en.viewShowLabels), findsNothing);
    await press(_down);
    expect(onButton(), isTrue, reason: 'from the header: the main button');
    await press(_down);
    expect(onButton(), isFalse, reason: 'and Down from it moves on (not undoing the Up before)');
    await downToCarousel();
    expect(ringed(), hasLength(1), reason: 'then on down, as before');
    final opening = ringed().single;
    await press(LogicalKeyboardKey.select);
    await _settle(tester, 20);
    expect(find.byType(ReaderScreen), findsNothing, reason: "the card's Select, not the page's Read");
    expect(find.byType(ComicDetailView, skipOffstage: false), findsNWidgets(2), reason: 'its details opened, over these');
    expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).catalogPublication?.metadata?.title, opening);
    expect(onButton(), isTrue, reason: 'the new page starts on its main button');
    await _end(tester);
  });

  group('search', () {
    Future<void> open(WidgetTester tester) async {
      await _pump(tester, kCatalogsSection,
          reopen: true, searchHistory: ['lantern', 'harbor'], pinnedSearches: ['bay']);
      FeedSpaceScope.read(tester.element(find.byType(FeedBrowserView)))!.select(FeedTab.search);
      await _settle(tester, 20);
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await _key(tester, key);
      await _settle(tester, 6);
    }

    String? on() => FocusManager.instance.primaryFocus?.debugLabel;

    /// The tooltip of the row button ringed, if one is.
    String? ringed(WidgetTester tester) =>
        tester.widgetList<IconButton>(find.byType(IconButton)).where((b) => b.style != null).singleOrNull?.tooltip;

    testWidgets('the box: Right to the search button and Left back; Left to the rail', (tester) async {
      await open(tester);
      expect(on(), 'search box');
      await press(tester, _right);
      expect(on(), 'search button');
      await press(tester, _left);
      expect(on(), 'search box');
      await press(tester, _left);
      expect(_focusIn<NavigationRail>(), isTrue);
      await _end(tester);
    });

    testWidgets('Up from the box to the header, and Down from it back to the box', (tester) async {
      await open(tester);
      await press(tester, _up);
      expect(_focusIn<AppBar>(), isTrue);
      await press(tester, _down);
      expect(on(), 'search box', reason: 'not stuck in the header');
      await _end(tester);
    });

    testWidgets("a row: Right onto its star, then its x; Select presses the one ringed; on over to Favorites, "
        'Left back, and from the query out to the rail', (tester) async {
      await open(tester);
      await press(tester, _down);
      expect(on(), 'search lists');
      expect(ringed(tester), isNull, reason: 'on the query');
      await press(tester, _right);
      expect(ringed(tester), en.searchPin);
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text('lantern'), findsNWidgets(2), reason: 'pinned: in Favorites too');
      await press(tester, _right);
      expect(ringed(tester), en.commonRemove);
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text('lantern'), findsOneWidget, reason: 'out of History (still a favourite)');
      expect(find.text('harbor'), findsOneWidget);

      await press(tester, _right);
      expect(on(), 'search lists');
      expect(ringed(tester), isNull, reason: "over to Favorites' query");
      await press(tester, _left);
      expect(ringed(tester), en.commonRemove, reason: "back to History's x");
      await press(tester, _left);
      await press(tester, _left);
      expect(ringed(tester), isNull);
      await press(tester, _left);
      expect(_focusIn<NavigationRail>(), isTrue);
      await _end(tester);
    });

    testWidgets("Down past History's last row: Clear History; Up back to the row; Select clears", (tester) async {
      await open(tester);
      await press(tester, _down);
      await press(tester, _down);
      await press(tester, _down);
      expect(on(), 'clear history');
      await press(tester, _up);
      expect(on(), 'search lists');
      await press(tester, LogicalKeyboardKey.select);
      await _settle(tester, 10);
      expect(find.text(en.searchUnsupported), findsOneWidget, reason: 'the last row (harbor) searched');
      await _end(tester);
    });

    testWidgets('Clear History, pressed', (tester) async {
      await open(tester);
      for (var i = 0; i < 3; i++) {
        await press(tester, _down);
      }
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text('harbor'), findsNothing);
      expect(find.text('bay'), findsOneWidget);
      await _end(tester);
    });
  });

  /// Holds Select (down, repeats, up), as a remote's long press.
  Future<void> holdSelect(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await _settle(tester, 6);
  }

  String? focusLabel() => FocusManager.instance.primaryFocus?.debugLabel;

  testWidgets("a book's held Select: its quick details (not opened), the remote on its first action once let go; "
      'Right along them, Up onto the text, Down back; Back closes it, the cursor where it was', (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    await holdSelect(tester);
    expect(find.byType(MiniDetailPopover), findsOneWidget);
    expect(find.byType(ComicDetailView), findsNothing, reason: 'the hold opened nothing');
    expect(focusLabel(), 'popover first action');
    await _key(tester, _right);
    expect(focusLabel(), isNot('popover first action'), reason: 'along the actions');
    await _key(tester, _up);
    expect(focusLabel(), 'popover text');
    await _key(tester, _down); // a short text: at its end at once
    expect(focusLabel(), 'popover first action', reason: 'down at the end of the text: the actions');
    await _key(tester, _esc);
    expect(find.byType(MiniDetailPopover), findsNothing);
    expect(_catalogCursor(tester), 'Lantern Bay #1');
    await _end(tester);
  });

  group('select mode', () {
    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await _key(tester, key);
      await _settle(tester, 6);
    }

    /// By D-pad: up to the header, along it to the select button, Select.
    Future<void> selectMode(WidgetTester tester) async {
      for (var i = 0; i < 4 && !_focusIn<AppBar>(); i++) {
        await press(tester, _up);
      }
      bool onSelectButton() =>
          FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<IconButton>()?.isSelected != null;
      for (var i = 0; i < 10 && !onSelectButton(); i++) {
        await press(tester, _right);
      }
      expect(onSelectButton(), isTrue);
      await press(tester, LogicalKeyboardKey.select);
      expect(find.byType(SelectionBar), findsOneWidget);
    }

    bool onCards() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<SelectionBar>() == null &&
        !_focusIn<AppBar>();

    /// From select mode's header button to the cards (past the bar).
    Future<void> toCards(WidgetTester tester) async {
      for (var i = 0; i < 4 && !onCards(); i++) {
        await press(tester, _down);
      }
      expect(onCards(), isTrue);
    }

    testWidgets("the catalog: a held Select on a book marked with others: its actions are the selection's (a note "
        'says so; Select greyed); Download asks about them all', (tester) async {
      await _pump(tester, kCatalogsSection, reopen: true);
      await selectMode(tester);
      await toCards(tester);
      while (_catalogCursor(tester) != 'Lantern Bay #1') {
        await press(tester, _down);
      }
      await press(tester, LogicalKeyboardKey.select);
      await press(tester, _right);
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text(en.itemCount(2)), findsOneWidget);
      await holdSelect(tester);
      expect(find.text(en.popoverAppliesToSelected(2)), findsOneWidget);
      final download = find.byWidgetPredicate((w) => w is Tooltip && w.message == en.detailDownload);
      final select = find.byWidgetPredicate((w) => w is Tooltip && w.message == en.commonSelect);
      expect(tester.widget<InkWell>(find.descendant(of: select, matching: find.byType(InkWell))).onTap, isNull,
          reason: 'already selected: greyed');
      await tester.tap(download);
      await _settle(tester, 6);
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'the bulk download: asks first');
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.textContaining(en.itemCount(2))), findsOneWidget,
          reason: 'about them all');
      await _end(tester);
    });

    testWidgets('the library: a held Select on a comic marked with others: Delete asks about them all, from No',
        (tester) async {
      await _pump(tester, kLibrarySection);
      await selectMode(tester);
      await toCards(tester);
      while (_headerCursor(tester) != null) {
        await press(tester, _down);
      }
      await press(tester, LogicalKeyboardKey.select);
      await press(tester, _right);
      await press(tester, LogicalKeyboardKey.select);
      expect(find.text(en.itemCount(2)), findsOneWidget);
      await holdSelect(tester);
      expect(find.text(en.popoverAppliesToSelected(2)), findsOneWidget);
      await tester.tap(find.byWidgetPredicate((w) => w is Tooltip && w.message == en.commonDelete));
      await _settle(tester, 6);
      expect(find.text(en.libraryBulkDeleteMessage(2)), findsOneWidget, reason: 'the bulk delete: about them all');
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(en.itemCount(2)), findsOneWidget, reason: 'No: nothing deleted, still selected');
      await _end(tester);
    });

    for (final (name, section, reopen) in [('the catalog browser', kCatalogsSection, true), ('the library', kLibrarySection, false)]) {
      testWidgets('$name: Down from the header to the selection bar, then the cards; Select marks a card (opens '
          "nothing); Up from the top row to the section's header, the bar, then the page header", (tester) async {
        await _pump(tester, section, reopen: reopen);
        await selectMode(tester);
        // (The library puts the focus on its cards as select mode starts.)
        for (var i = 0; i < 3 && !_focusIn<AppBar>(); i++) {
          await press(tester, _up);
        }
        await press(tester, _down);
        expect(_focusIn<SelectionBar>(), isTrue, reason: 'the bar, between the header and the cards');
        await press(tester, _down);
        expect(onCards(), isTrue);
        expect(_headerCursor(tester), isNotNull, reason: "back where it was: the section's header, passed going up");
        await press(tester, _down);
        await press(tester, LogicalKeyboardKey.select);
        expect(find.text(en.itemCount(1)), findsOneWidget, reason: 'marked');
        expect(find.byType(ComicDetailView), findsNothing, reason: 'not opened');
        expect(find.byType(ReaderScreen), findsNothing);
        await press(tester, LogicalKeyboardKey.select);
        expect(find.text(en.itemCount(0)), findsOneWidget, reason: 'and unmarked');
        await press(tester, LogicalKeyboardKey.select);
        expect(find.text(en.itemCount(1)), findsOneWidget, reason: 'marked again');

        await press(tester, _up);
        expect(_headerCursor(tester), isNotNull, reason: "up from the top row: the section's header");
        await press(tester, _up);
        expect(_focusIn<SelectionBar>(), isTrue, reason: 'then the bar');
        final first = FocusManager.instance.primaryFocus;
        await press(tester, _right);
        expect(FocusManager.instance.primaryFocus, isNot(first), reason: 'along the bar (an action, with one marked)');
        await press(tester, _up);
        expect(_focusIn<AppBar>(), isTrue);
        await _end(tester);
      });
    }
  });

  testWidgets("the detail page's link pills: Down a row at a time (the buttons, a credit, the subjects, the "
      'carousel), Right and Left along a row (ringed), Up back; Select opens the pill\'s catalog page', (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    await _downPastHeader(tester);
    await _key(tester, LogicalKeyboardKey.select);
    await _settle(tester, 20);
    Future<void> press(LogicalKeyboardKey key) async {
      await _key(tester, key);
      await _settle(tester, 6);
    }

    String? pill() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<MetaBadge>()?.label;
    await press(_down);
    expect(pill(), 'Invented Writer');
    final ring = tester.widget<Container>(find.descendant(of: find.widgetWithText(MetaBadge, 'Invented Writer'), matching: find.byType(Container)).first);
    expect(((ring.decoration as BoxDecoration).border as Border).top.width, UIConstants.s(kTvFocusRingWidth), reason: 'ringed');
    await press(_down);
    expect(pill(), 'Mystery', reason: 'the next row, not the next pill');
    await press(_right);
    expect(pill(), 'Harbor Tales');
    await press(_left);
    expect(pill(), 'Mystery');
    await press(_down);
    expect(pill(), isNull);
    expect(tester.widgetList<FeedCard>(find.byType(FeedCard)).where((c) => c.atCursor), hasLength(1), reason: 'the carousel');
    await press(_up);
    expect(pill(), 'Mystery');
    await press(_up);
    expect(pill(), 'Invented Writer');
    await press(LogicalKeyboardKey.select);
    await _settle(tester, 20);
    expect(find.byType(ComicDetailView), findsNothing, reason: "the writer's catalog page, over the details");
    expect(find.byType(FeedBrowserView), findsOneWidget);
    await _end(tester);
  });

  for (final mode in ['tv', 'desktop']) {
    testWidgets('the catalog list ($mode): Add, and each catalog\'s menu, ${mode == 'tv' ? 'hidden (the QR setup does both)' : 'shown'}',
        (tester) async {
      await _pump(tester, kCatalogsSection, mode: mode);
      final shown = mode == 'tv' ? findsNothing : findsOneWidget;
      expect(find.byTooltip('Add Catalog'), shown);
      expect(find.byTooltip(en.catalogMenuTooltip), shown);
      await _end(tester);
    });
  }

  testWidgets("scrolled down and back up, a section's header shows with its top row (not left just off screen)",
      (tester) async {
    await _pump(tester, kCatalogsSection, reopen: true);
    // The catalog's headers (not the grouped library's, offstage).
    final headers = find.descendant(
        of: find.byType(FeedBrowserView, skipOffstage: false),
        matching: find.byType(SectionHeaderRow, skipOffstage: false),
        skipOffstage: false);
    double top(int i) => (headers.evaluate().elementAt(i).renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
    final listTop = top(0); // at the start, the first header is at the list's top
    for (var i = 0; i < 4; i++) {
      await _key(tester, _down);
      await _settle(tester, 8);
    }
    expect(top(1), lessThan(listTop), reason: 'both headers scrolled off');
    // Up until the second section's top row: its header shows; on up to
    // the first's, its header.
    for (var i = 0; i < 3; i++) {
      await _key(tester, _up);
      await _settle(tester, 8);
    }
    expect(top(1), greaterThanOrEqualTo(listTop - 0.5), reason: "the second section's header");
    await _key(tester, _up);
    await _settle(tester, 8);
    expect(top(0), greaterThanOrEqualTo(listTop - 0.5), reason: "the first section's header");
    await _end(tester);
  });

  testWidgets("the library grouped: Right along a carousel till it scrolls, then Left back to its first card and on to the rail",
      (tester) async {
    await _pump(tester, kLibrarySection,
        settings: {kSettingViewMode: kViewModeGroup, kSettingGroupBy: kGroupBySeries},
        library: const [],
        series: {for (var n = 1; n <= 16; n++) 'Amber Coast $n.cbz': 'Amber Coast'});
    await _key(tester, _left);
    expect(_railOn(tester, 'Library'), isTrue);
    await _key(tester, _right);
    expect(_focusIn<LibraryScreen>(), isTrue);
    const steps = 8;
    for (var i = 0; i < steps; i++) {
      await _key(tester, _right);
      await _settle(tester, 8);
    }
    for (var i = 0; i < steps; i++) {
      await _key(tester, _left);
      await _settle(tester, 8);
    }
    expect(_focusIn<LibraryScreen>(), isTrue, reason: 'on the first card');
    await _key(tester, _left);
    await _settle(tester, 8);
    expect(_railOn(tester, 'Library'), isTrue, reason: 'Left from the first card: the rail');
    await _end(tester);
  });

  testWidgets("the library grouped: scrolled down and back up, a group's header shows with its cards", (tester) async {
    await _pump(tester, kLibrarySection,
        settings: {kSettingViewMode: kViewModeGroup, kSettingGroupBy: kGroupBySeries},
        library: const [],
        series: {
          for (final title in ['Amber Coast', 'Brass Harbor', 'Cinder Vale', 'Dusk Meadow', 'Ember Reach'])
            for (final n in [1, 2]) '$title $n.cbz': title,
        });
    double topOf(String title) => tester.getTopLeft(find.widgetWithText(SectionHeaderRow, title)).dy;
    final listTop = tester.getTopLeft(find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.vertical)).dy;
    // To the last group's cards: each group past the first is its header,
    // then its cards.
    for (var i = 0; i < 8; i++) {
      await _key(tester, _down);
      await _settle(tester, 8);
    }
    expect(topOf('Dusk Meadow'), lessThan(listTop), reason: "the next-to-last group's header scrolled off");
    await _key(tester, _up);
    await _settle(tester, 8);
    expect(_headerCursor(tester), 'Ember Reach', reason: 'up from its cards: its own header');
    await _key(tester, _up);
    await _settle(tester, 8);
    expect(topOf('Dusk Meadow'), greaterThanOrEqualTo(listTop - 0.5), reason: "Up onto its cards: its header shows");
    await _end(tester);
  });

  for (final mode in ['tv', 'desktop']) {
    testWidgets('the rail ($mode): its icons at the UI scale, as its labels; the selection pill ${mode == 'tv' ? 'off (a fixed size)' : 'on'}',
        (tester) async {
      await _pump(tester, kLibrarySection, mode: mode);
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.useIndicator, mode != 'tv');
      final icon = find.descendant(of: find.byType(NavigationRail), matching: find.byType(AppIcon)).first;
      expect(tester.getSize(icon).width, closeTo(UIConstants.s(kDefaultAppIconSize), 0.01));
      await _end(tester);
    });
  }

}
