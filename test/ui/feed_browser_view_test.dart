// Widget tests for the v2 feed browser at phone, tablet and desktop sizes,
// against a fake OPDS server.

import 'dart:convert';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/ui/components/scale_stepper.dart';
import 'package:comiccatcher_flutter/l10n/l10n.dart' show AppLocalizations;
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/feed/feed_session.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_card.dart';
import 'package:comiccatcher_flutter/ui/feed/book_list_row.dart';
import 'package:comiccatcher_flutter/ui/feed/cover_image.dart';
import 'package:comiccatcher_flutter/ui/feed/nav_list_row.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_scrollbar.dart';
import 'package:comiccatcher_flutter/ui/components/card_ribbon.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/components/section_header.dart';
import 'package:comiccatcher_flutter/ui/components/see_all_button.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:comiccatcher_flutter/ui/feed/browse_trail.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:comiccatcher_flutter/ui/screens/comic_detail_view.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:comiccatcher_flutter/ui/screens/feed_browser_view.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/ui/feed/card_cursor_controller.dart';
import 'package:comiccatcher_flutter/ui/keys/app_keys.dart';
import 'package:comiccatcher_flutter/ui/keys/page_keys.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/data/api/download_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

const _root = 'http://s/opds';
const _books = 'http://s/opds/books';

/// A page of two books in a series: one with a story's title, one whose
/// title already names its series and number.
const _owls = 'http://s/opds/owls';
const _storyTitle = 'Dusk';
const _seriesTitle = 'Owl #08';
const _total = 500;
const _ipp = 50;

/// On page 2: other tests' last requests aren't its cover.
const _coveredBook = 52;

Map<String, dynamic> _pub(int i) => {
      'metadata': {
        'title': 'Book $i',
        'identifier': 'b$i',
        // Book 6 can be streamed.
        if (i == _divinaBook) 'conformsTo': 'https://readium.org/webpub-manifest/profiles/divina',
      },
      // Book 52 has a cover.
      if (i == _coveredBook) 'images': [
        {'href': '/cover/$i', 'type': 'image/jpeg'},
      ],
      'links': [
        {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/$i', 'type': 'application/vnd.comicbook+zip'},
        // Book 11 has a manifest, with more to say.
        if (i == _withManifest) {'rel': 'alternate', 'href': '/pub/$i', 'type': 'application/opds-publication+json'},
        // Book 7 streams by its Divina manifest, as OPDS 2 servers offer.
        if (i == _divinaLinkBook) {'href': '/divina/$i', 'type': kDivinaMime},
      ],
    };

const _withManifest = 11;
const _divinaBook = 6;
const _divinaLinkBook = 7;
const _manifestSummary = 'Told by the manifest.';

/// Navigation alone, OPDS 2: [_navCount] links in pages of [_ipp], the
/// first with a count.
const _nav = 'http://s/opds/nav';
const _navCount = 200;
const _navFirstCount = 12;

/// Navigation alone, OPDS 1.2 (Atom).
const _atomNav = 'http://s/opds/atom';
const _atomBody = '<?xml version="1.0" encoding="UTF-8"?>'
    '<feed xmlns="http://www.w3.org/2005/Atom"><id>atom</id><title>Atom</title>'
    '<entry><id>a1</id><title>Atom One</title>'
    '<link rel="subsection" href="/opds/a1" type="application/atom+xml;profile=opds-catalog;kind=navigation"/></entry>'
    '<entry><id>a2</id><title>Atom Two</title>'
    '<link rel="subsection" href="/opds/a2" type="application/atom+xml;profile=opds-catalog;kind=navigation"/></entry>'
    '</feed>';

/// A link and a book, OPDS 1.2 (Atom): two sections.
const _atomMixed = 'http://s/opds/atom-mixed';
const _atomMixedBody = '<?xml version="1.0" encoding="UTF-8"?>'
    '<feed xmlns="http://www.w3.org/2005/Atom"><id>mixed</id><title>Mixed</title>'
    '<entry><id>m1</id><title>More Shelves</title>'
    '<link rel="subsection" href="/opds/m1" type="application/atom+xml;profile=opds-catalog;kind=navigation"/></entry>'
    '<entry><id>m2</id><title>Atom Book</title>'
    '<link rel="http://opds-spec.org/acquisition" href="/dl/m2.cbz" type="application/vnd.comicbook+zip"/></entry>'
    '</feed>';

/// A dashboard (navigation + a ribbon group) and a 500-book paged catalog.
String _respond(Uri uri) {
  Map<String, Object> owl(String title, int number) => {
          'metadata': {
            'title': title,
            'identifier': 'owl-$number',
            'belongsTo': {
              'series': [
                {'name': 'Owl', 'position': number},
              ],
            },
          },
          'links': [
            {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/owl$number.cbz', 'type': 'application/vnd.comicbook+zip'},
            // Streams (its pages in a Divina manifest).
            {'href': '/opds/owl$number', 'type': 'application/divina+json'},
          ],
        };
  // Their manifests: the same books.
  if (uri.toString() == '$_root/owl7') return jsonEncode(owl(_storyTitle, 7));
  if (uri.toString() == '$_root/owl8') return jsonEncode(owl(_seriesTitle, 8));
  if (uri.toString() == _owls) {
    return jsonEncode({
      'metadata': {'title': 'Owls'},
      'links': [
        {'rel': 'self', 'href': _owls, 'type': 'application/opds+json'},
      ],
      'publications': [owl(_storyTitle, 7), owl(_seriesTitle, 8)],
    });
  }
  if (uri.path == Uri.parse(_nav).path) {
    final n = int.parse(uri.queryParameters['page'] ?? '1');
    final start = (n - 1) * _ipp;
    return jsonEncode({
      'metadata': {'title': 'Nav', 'numberOfItems': _navCount, 'itemsPerPage': _ipp, 'currentPage': n},
      'links': [
        {'rel': 'self', 'href': '$_nav?page=$n', 'type': 'application/opds+json'},
        if (start + _ipp < _navCount) {'rel': 'next', 'href': '$_nav?page=${n + 1}', 'type': 'application/opds+json'},
      ],
      'navigation': [
        for (var i = start; i < start + _ipp && i < _navCount; i++)
          {
            'href': '$_root/n$i',
            'title': 'Link $i',
            'type': 'application/opds+json',
            if (i == 0) 'properties': {'numberOfItems': _navFirstCount},
          },
      ],
    });
  }
  if (uri.toString() == _root) {
    return jsonEncode({
      'metadata': {'title': 'Home', 'subtitle': 'Everything'},
      'links': [
        {'rel': 'self', 'href': _root, 'type': 'application/opds+json'},
      ],
      'navigation': [
        {'href': _books, 'title': 'All Books', 'type': 'application/opds+json', 'rel': 'subsection'},
        {'href': '$_root/series', 'title': 'Series', 'type': 'application/opds+json', 'rel': 'subsection'},
      ],
      'groups': [
        {
          'metadata': {'title': 'Latest', 'numberOfItems': _total},
          'links': [
            {'rel': 'self', 'href': _books, 'type': 'application/opds+json'},
          ],
          'publications': [for (var i = 0; i < 8; i++) _pub(i)],
        },
      ],
    });
  }
  final n = int.parse(uri.queryParameters['page'] ?? '1');
  final start = (n - 1) * _ipp;
  return jsonEncode({
    'metadata': {'title': 'All Books', 'numberOfItems': _total, 'itemsPerPage': _ipp, 'currentPage': n},
    'links': [
      {'rel': 'self', 'href': '$_books?page=$n', 'type': 'application/opds+json'},
      {'rel': 'start', 'href': _root, 'type': 'application/opds+json'},
      if (start + _ipp < _total) {'rel': 'next', 'href': '$_books?page=${n + 1}', 'type': 'application/opds+json'},
      if (n > 1) {'rel': 'first', 'href': '$_books?page=1', 'type': 'application/opds+json'},
      if (n > 1) {'rel': 'previous', 'href': '$_books?page=${n - 1}', 'type': 'application/opds+json'},
      {'rel': 'last', 'href': '$_books?page=${_total ~/ _ipp}', 'type': 'application/opds+json'},
    ],
    'publications': [for (var i = start; i < start + _ipp && i < _total; i++) _pub(i)],
    'facets': [
      {
        'metadata': {'title': 'Sort'},
        'links': [
          {'href': '$_books?sort=title', 'title': 'Title', 'rel': uri.queryParameters['sort'] == 'date' ? 'x' : 'self'},
          {'href': '$_books?sort=date', 'title': 'Date', 'rel': uri.queryParameters['sort'] == 'date' ? 'self' : 'x',
           'properties': {'numberOfItems': _total}},
        ],
      },
    ],
  });
}

class FakeServer implements HttpClientAdapter {
  final List<String> requested = [];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requested.add(o.uri.toString());
    if (const {_atomNav: _atomBody, _atomMixed: _atomMixedBody}[o.uri.toString()] case final atom?) {
      return ResponseBody.fromString(atom, 200, headers: {
        Headers.contentTypeHeader: ['application/atom+xml;profile=opds-catalog'],
      });
    }
    if (o.uri.path.startsWith('/dl') || o.uri.path.startsWith('/cover')) return ResponseBody.fromString('', 404);
    if (o.uri.path.startsWith('/pub/')) {
      final manifest = _pub(_withManifest);
      (manifest['metadata'] as Map)['description'] = _manifestSummary;
      return ResponseBody.fromString(jsonEncode(manifest), 200, headers: {
        Headers.contentTypeHeader: ['application/opds-publication+json'],
      });
    }
    return ResponseBody.fromString(_respond(o.uri), 200, headers: {
      Headers.contentTypeHeader: ['application/opds+json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

Feed _feed(String url, String name,
        {String pagingMode = 'scrolled',
        bool skipDetail = false,
        String collapsedGroups = kEmptyJsonList,
        String labelFocus = kLabelFocusSent,
        String layout = kCatalogLayoutCards}) =>
    Feed(
      id: 'f1',
      searchHistory: kEmptyJsonList,
      pinnedSearches: kEmptyJsonList,
      customHeaders: kEmptyJsonObject,
      collapsedGroups: collapsedGroups,
      labelFocus: labelFocus,
      layout: layout,
      name: name,
      url: url,
      authType: 'none',
      verifySsl: true,
      pagingMode: pagingMode,
      skipDetailView: skipDetail,
    );

/// The header's text (catalog name and page title).
String _header(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('catalog-header')).last).textSpan!.toPlainText();

/// The breadcrumb row's texts, in order.
List<String> _crumbs(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: find.byKey(const Key('breadcrumbs')).last, matching: find.byType(Text)))
    .map((t) => t.data ?? '')
    .toList();

/// Records the icons a view asks to fetch; fetches nothing.
class _RecordingIcons extends FeedIconStore {
  final List<String> asked = [];
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async => asked.add(url);
}

/// The database used by the last [_pump] (in memory, holding [feed]).
late AppDatabase _db;

/// [appKeys]: with the app-wide keys (Esc, F5), as the app has them.
Future<FakeServer> _pump(WidgetTester tester, Size size, Feed feed, {WindowTitle? windowTitle, DownloadManager? downloads, bool appKeys = false, AppMode? mode, FeedIconStore? icons, bool debugBar = false, AppLocalizations? language, Map<String, Object> prefs = const {}}) async {
  final navigator = GlobalKey<NavigatorState>();
  SharedPreferences.setMockInitialValues(prefs);
  _db = AppDatabase(NativeDatabase.memory());
  addTearDown(_db.close);
  await tester.runAsync(() => _db.upsertFeed(feed.toCompanion(true)));
  final preferences = await SharedPreferences.getInstance();
  final server = FakeServer();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      launchedWithDebugProvider.overrideWithValue(debugBar),
      databaseProvider.overrideWithValue(_db),
      feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = server)),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = server)),
      if (windowTitle != null) windowTitleProvider.overrideWithValue(windowTitle),
      if (downloads != null) downloadManagerProvider.overrideWithValue(downloads),
      if (mode != null) appModeProvider.overrideWithValue(mode),
      if (icons != null) feedIconStoreProvider.overrideWithValue(icons),
    ],
    child: MaterialApp(
      navigatorKey: navigator,
      localizationsDelegates: [
        if (language != null) GivenLanguage(language),
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      builder: appKeys ? (context, child) => AppKeys(navigatorKey: navigator, child: child!) : null,
      // The catalog in a tab's navigator, as the shell has it.
      home: appKeys
          ? Navigator(onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => FeedBrowserView(feed: feed)))
          : FeedBrowserView(feed: feed),
    ),
  ));
  await tester.pumpAndSettle();
  return server;
}

/// Phone layout: open the top bar's More menu and pick [label].
Future<void> _headerAction(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip(en.headerMore));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a visit asks for the catalog icon if missing (Python load_url); a sub-folder does not', (tester) async {
    const iconUrl = 'http://s/icon.png';
    final icons = _RecordingIcons();
    await _pump(tester, const Size(1600, 1000), _feed(_root, 'Home').copyWith(iconUrl: const Value(iconUrl)), icons: icons);
    expect(icons.asked, [iconUrl]);
    await tester.tap(find.text('All Books').first);
    await tester.pumpAndSettle();
    expect(icons.asked, [iconUrl]);
  });

  testWidgets('refresh: a header button in desktop mode (not in the crumb row); none on touch', (tester) async {
    final server = await _pump(tester, const Size(1600, 1000), _feed(_root, 'Home'), mode: AppMode.desktop);
    final refresh = find.byTooltip(en.commonRefresh);
    expect(find.descendant(of: find.byType(AppBar), matching: refresh), findsOneWidget);
    expect(find.descendant(of: find.byType(BreadcrumbBar), matching: refresh), findsNothing);
    final before = server.requested.length;
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(server.requested.length, greaterThan(before));

    await _pump(tester, const Size(1600, 1000), _feed(_root, 'Home'), mode: AppMode.touch);
    expect(refresh, findsNothing, reason: 'touch pulls the page down instead');
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('refresh on a phone: in the More menu in desktop mode, not on touch', (tester) async {
    await _pump(tester, const Size(390, 844), _feed(_root, 'Home'), mode: AppMode.touch);
    await tester.tap(find.byTooltip(en.headerMore));
    await tester.pumpAndSettle();
    expect(find.text(en.commonRefresh), findsNothing);
  });

  testWidgets('View options: Show path bar hides the breadcrumb row, and is remembered', (tester) async {
    await _pump(tester, const Size(1600, 1000), _feed(_root, 'Home'));
    final band = tester.widget<Container>(
        find.ancestor(of: find.byKey(const Key('breadcrumbs')), matching: find.byType(Container)).first);
    expect((band.decoration as BoxDecoration).color, AppTheme.fromName(kDefaultTheme).colors['bg_header'],
        reason: 'a band of its own');
    await tester.tap(find.byTooltip('View Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.viewShowPathBar));
    await tester.pumpAndSettle();
    expect(find.byType(BreadcrumbBar), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kSettingShowPathBar), isFalse);
  });

  testWidgets('Touch mode: no path bar until switched on in View options (a phone too)', (tester) async {
    await _pump(tester, const Size(390, 844), _feed(_root, 'Home'), mode: AppMode.touch);
    expect(find.byType(BreadcrumbBar), findsNothing);
    await _headerAction(tester, 'View Options');
    final toggle = find.widgetWithText(SwitchListTile, en.viewShowPathBar);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await tester.tapAt(const Offset(5, 5)); // close the options
    await tester.pumpAndSettle();
    expect(find.byType(BreadcrumbBar), findsOneWidget);
  });

  testWidgets('Desktop mode: the path bar is on until switched off', (tester) async {
    await _pump(tester, const Size(390, 844), _feed(_root, 'Home'), mode: AppMode.desktop);
    expect(find.byType(BreadcrumbBar), findsOneWidget);
  });

  const sizes = {'phone': Size(390, 844), 'tablet': Size(1024, 768), 'desktop': Size(1600, 1000)};

  for (final entry in sizes.entries) {
    testWidgets('dashboard renders sections and ribbon (${entry.key})', (tester) async {
      await _pump(tester, entry.value, _feed(_root, 'Home'));
      expect(find.text('Browse'), findsOneWidget);
      expect(find.text('Latest'), findsOneWidget);
      expect(find.text('All Books'), findsOneWidget);
      expect(find.text('Book 0'), findsOneWidget);
      expect(find.byType(CardRibbon), findsOneWidget, reason: 'the shared ribbon, as in the library');
    });
  }

  testWidgets("a section the server leaves untitled is named in the app's language", (tester) async {
    await _pump(tester, const Size(1600, 1000), _feed(_root, 'Home'), language: _OtherLanguage());
    expect(find.text('Parcourir'), findsOneWidget);
    expect(find.text('Browse'), findsNothing);
  });

  testWidgets("section headers are the library's: shared header, chevron in the text colour", (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    final header = find.ancestor(of: find.text('Latest'), matching: find.byType(SectionHeaderRow));
    expect(header, findsOneWidget);
    final chevron = tester.widget<Icon>(find.descendant(of: header, matching: find.byType(Icon)).first);
    expect(chevron.color, AppTheme.fromName(kDefaultTheme).colors['content_primary']);
  });

  testWidgets('collapsing a section hides its cards and is remembered', (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    await tester.tap(find.text('Latest'));
    await tester.pumpAndSettle();
    expect(find.text('Book 0'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith(kCollapsedSectionsPrefKey)), isNotEmpty);
    await tester.tap(find.text('Latest'));
    await tester.pumpAndSettle();
    expect(prefs.getKeys().where((k) => k.startsWith(kCollapsedSectionsPrefKey)), isEmpty,
        reason: 'none collapsed: nothing kept');
    expect(prefs.getStringList(kCollapsedPagesPrefKey), isEmpty);
  });

  test('collapsed sections: the most recently changed pages kept, the oldest forgotten', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    for (var i = 0; i <= kCollapsedPagesKept; i++) {
      saveCollapsedSections(prefs, 'p$i', {'s'});
    }
    saveCollapsedSections(prefs, 'p1', {'s', 't'}); // changed again: the newest
    final pages = prefs.getStringList(kCollapsedPagesPrefKey)!;
    expect(pages.length, kCollapsedPagesKept);
    expect(pages.first, 'p1');
    expect(pages, isNot(contains('p0')), reason: 'the oldest');
    expect(prefs.getStringList('${kCollapsedSectionsPrefKey}p0'), isNull);
    expect(prefs.getStringList('${kCollapsedSectionsPrefKey}p2'), ['s']);
    expect(prefs.getStringList('${kCollapsedSectionsPrefKey}p1'), ['s', 't']);
    // A page kept only for a section expanded against the catalog's groups:
    // kept, and forgotten with the rest.
    saveCollapsedSections(prefs, 'p2', {}, expanded: {'e'});
    expect(prefs.getStringList(kCollapsedPagesPrefKey)!.first, 'p2');
    expect(prefs.getStringList('${kCollapsedSectionsPrefKey}p2'), isNull);
    expect(prefs.getStringList('${kExpandedSectionsPrefKey}p2'), ['e']);
    for (var i = 0; i < kCollapsedPagesKept; i++) {
      saveCollapsedSections(prefs, 'q$i', {'s'});
    }
    expect(prefs.getStringList('${kExpandedSectionsPrefKey}p2'), isNull);
  });

  testWidgets('the mouse wheel over a carousel scrolls the page (Python wheelEvent ignores it)', (tester) async {
    await _pump(tester, const Size(1024, 500), _feed(_root, 'Home'));
    final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    pos.jumpTo(pos.maxScrollExtent);
    await tester.pumpAndSettle();
    final ribbon = tester.state<ScrollableState>(
        find.descendant(of: find.byType(CardRibbon), matching: find.byType(Scrollable)).first).position;
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(tester.getCenter(find.text('Book 1'))));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -60)));
    await tester.pumpAndSettle();
    expect(pos.pixels, pos.maxScrollExtent - 60);
    expect(ribbon.pixels, 0, reason: 'the carousel stays');
  });

  testWidgets('plain arrows, Page Up / Down, Home / End scroll the catalog', (tester) async {
    await _pump(tester, const Size(1024, 768), _feed(_books, 'Books'));
    final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final page = pos.viewportDimension * kScrollPageShare;
    Future<void> key(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
    }

    await key(LogicalKeyboardKey.arrowDown);
    expect(pos.pixels, kScrollLineStep);
    await key(LogicalKeyboardKey.arrowUp);
    expect(pos.pixels, 0);
    await key(LogicalKeyboardKey.pageDown);
    expect(pos.pixels, page);
    await key(LogicalKeyboardKey.pageUp);
    expect(pos.pixels, 0);
    await key(LogicalKeyboardKey.end);
    expect(pos.pixels, greaterThan(page), reason: 'to the end so far (more loads as it goes)');
    await key(LogicalKeyboardKey.home);
    expect(pos.pixels, 0);
  });

  testWidgets("a section header's menu (right-click or long press): Collapse All, Expand All", (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    await tester.longPress(find.text('Latest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.commonCollapseAll));
    await tester.pumpAndSettle();
    expect(find.text('Book 0'), findsNothing);
    expect(find.text('All Books'), findsNothing, reason: 'every section');
    await tester.tap(find.text('Latest'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.commonExpandAll));
    await tester.pumpAndSettle();
    expect(find.text('Book 0'), findsOneWidget);
  });

  group('always collapse a group in this catalog (by name)', () {
    Future<void> menu(WidgetTester tester) async {
      await tester.tap(find.text('Latest'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }

    // Settings > Advanced offers the menu item.
    const offered = <String, Object>{kSettingAlwaysCollapseMenu: true};

    bool checked(WidgetTester tester) => tester
        .widget<CheckboxMenuButton>(find.ancestor(of: find.text(en.groupAlwaysCollapse), matching: find.byType(CheckboxMenuButton)))
        .value!;
    Future<Set<String>> rule() => _db.collapsedGroupsOf('f1');

    testWidgets("from the header's menu: on, the group collapses (the catalog's, not the page's memory); off, it "
        'opens again', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'), prefs: offered);
      await menu(tester);
      expect(checked(tester), isFalse);
      await tester.tap(find.text(en.groupAlwaysCollapse));
      await tester.pumpAndSettle();
      expect(find.text('Book 0'), findsNothing);
      expect(find.text('All Books'), findsOneWidget, reason: 'only that group');
      expect(await tester.runAsync(rule), {'Latest'});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => k.startsWith(kCollapsedSectionsPrefKey)), isEmpty, reason: "the catalog's rule");
      await menu(tester);
      expect(checked(tester), isTrue);
      await tester.tap(find.text(en.groupAlwaysCollapse));
      await tester.pumpAndSettle();
      expect(find.text('Book 0'), findsOneWidget);
      expect(await tester.runAsync(rule), isEmpty);
    });

    testWidgets('a page of the catalog starts with the group collapsed; expanded there, it stays so on that page',
        (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', collapsedGroups: '["Latest"]'));
      expect(find.text('Book 0'), findsNothing, reason: 'collapsed to start');
      await tester.tap(find.text('Latest'));
      await tester.pumpAndSettle();
      expect(find.text('Book 0'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      final saved = {for (final k in prefs.getKeys()) k: prefs.get(k)!};

      // The same page again: the page's choice wins.
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', collapsedGroups: '["Latest"]'), prefs: {...saved, ...offered});
      expect(find.text('Book 0'), findsOneWidget, reason: 'expanded on this page');
      // Collapsed again by hand: no longer kept as expanded.
      await tester.tap(find.text('Latest'));
      await tester.pumpAndSettle();
      expect(find.text('Book 0'), findsNothing);
      final now = await SharedPreferences.getInstance(); // the second pump's
      expect(now.getKeys().where((k) => k.startsWith(kExpandedSectionsPrefKey)), isEmpty);
    });

    testWidgets('not offered (Settings > Advanced off, the default): no menu item, yet a named group still collapses',
        (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', collapsedGroups: '["Latest"]'));
      expect(find.text('Book 0'), findsNothing, reason: 'the rule still applies');
      await menu(tester);
      expect(find.text(en.commonExpandAll), findsOneWidget, reason: 'the menu is open');
      expect(find.text(en.groupAlwaysCollapse), findsNothing);
    });

    testWidgets('Expand All opens it too (and is kept for the page); Collapse All closes it', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', collapsedGroups: '["Latest"]'));
      await menu(tester);
      await tester.tap(find.text(en.commonExpandAll));
      await tester.pumpAndSettle();
      expect(find.text('Book 0'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => k.startsWith(kExpandedSectionsPrefKey)), isNotEmpty);
      await menu(tester);
      await tester.tap(find.text(en.commonCollapseAll));
      await tester.pumpAndSettle();
      expect(find.text('Book 0'), findsNothing);
    });
  });

  testWidgets('More sits after the section title and opens its feed', (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    final seeAll = find.text('More ($_total)');
    expect(seeAll, findsOneWidget);
    // Right after the title, not pushed to the far edge.
    final title = find.text('Latest');
    final titleRight = tester.getTopLeft(title).dx + tester.renderObject<RenderParagraph>(title).getMaxIntrinsicWidth(double.infinity);
    final buttonLeft = tester.getTopLeft(seeAll).dx;
    expect(buttonLeft - titleRight, inInclusiveRange(0, UIConstants.s(kSeeAllGap) * 3));
    await tester.tap(seeAll);
    await tester.pumpAndSettle();
    expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));
    expect(find.text('Book 0'), findsOneWidget);
  });

  testWidgets('tapping a folder opens it in a new browser', (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    await tester.tap(find.text('All Books'));
    await tester.pumpAndSettle();
    expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));
    expect(find.text('Book 0'), findsOneWidget);
  });

  testWidgets('sparse grid: a far jump shows skeletons, then fetches that page', (tester) async {
    final server = await _pump(tester, sizes['phone']!, _feed('$_books?page=1', 'All Books'));
    expect(find.text('Book 0'), findsOneWidget);

    final metrics = CardMetrics.of(1.0, showLabels: true);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
    // Two columns on a phone: row 200 holds items 400-401 (page 9).
    scrollable.position.jumpTo(200 * metrics.height);
    await tester.pump();
    expect(find.text('Book 400'), findsNothing); // not loaded yet

    await tester.pump(kFetchDebounce + const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(server.requested, contains('$_books?page=9'));
    expect(find.text('Book 400'), findsOneWidget);
    // Pages far from the jump were never requested.
    expect(server.requested.where((u) => u.contains('page=5')), isEmpty);
  });
  testWidgets('dragging the scrollbar thumb fetches only where it is released', (tester) async {
    final server = await _pump(tester, sizes['desktop']!, _feed('$_books?page=1', 'All Books'));
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);

    // Show the thumb, then press it at the top right and drag to the bottom.
    scrollable.position.jumpTo(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300)); // thumb fades in
    await tester.pumpAndSettle(); // what the first screen needs is fetched
    final before = server.requested.length;
    final area = tester.getRect(find.byType(FeedScrollbar));
    final g = await tester.startGesture(Offset(area.right - 3, area.top + 20));
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(Offset(0, area.height / 12));
      await tester.pump(kFetchDebounce * 2); // pauses mid-drag
    }
    expect(server.requested.length, before, reason: 'nothing fetched while the thumb is held');
    expect(scrollable.position.pixels, greaterThan(scrollable.position.maxScrollExtent / 2));

    await g.up();
    await tester.pumpAndSettle();
    final fetched = server.requested.skip(before).toList();
    expect(fetched, isNotEmpty);
    expect(fetched.every((u) => int.parse(Uri.parse(u).queryParameters['page']!) >= 7), isTrue, reason: '$fetched');
  });

  testWidgets('facets: one group opens on its page, the active choice checked, counts shown; picking one opens it', (tester) async {
    final server = await _pump(tester, sizes['phone']!, _feed('$_books?page=1', 'All Books'));
    await _headerAction(tester, 'Filter and Sort');
    await tester.pumpAndSettle();
    // One group: straight to its page, under its name.
    expect(find.text('Sort'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('setting-option-Title')), matching: find.byIcon(Icons.check)), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('setting-option-Date')), matching: find.text('500')), findsOneWidget,
        reason: 'the count');
    await tester.tap(find.byKey(const ValueKey('setting-option-Date')));
    await tester.pumpAndSettle();
    expect(server.requested.last, '$_books?sort=date');
    expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));
  });

  testWidgets('no facets, no filter button', (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    expect(find.byTooltip('Filter and Sort'), findsNothing);
  });

  testWidgets('no facets, no filter entry in the phone menu', (tester) async {
    await _pump(tester, sizes['phone']!, _feed(_root, 'Home'));
    await tester.tap(find.byTooltip(en.headerMore));
    await tester.pumpAndSettle();
    expect(find.text('View Options'), findsOneWidget);
    expect(find.text('Filter and Sort'), findsNothing);
  });

  testWidgets('pinch out on the grid makes cards bigger, pinch in smaller', (tester) async {
    await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
    double cardWidth() => tester.getSize(find.byType(FeedCard).first).width;
    final medium = cardWidth();
    final c = tester.getCenter(find.byType(CustomScrollView));

    Future<void> pinch(double from, double to) async {
      final a = await tester.startGesture(c - Offset(from, 0), pointer: 1);
      final b = await tester.startGesture(c + Offset(from, 0), pointer: 2);
      for (var i = 1; i <= 5; i++) {
        final d = from + (to - from) * i / 5;
        await a.moveTo(c - Offset(d, 0));
        await b.moveTo(c + Offset(d, 0));
        await tester.pump();
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
    }

    await pinch(60, 90); // x1.5: one step
    expect(cardWidth(), greaterThan(medium));
    await pinch(90, 30); // x0.33: two steps
    expect(cardWidth(), lessThan(medium));
  });

  testWidgets("the debug bar, when on, shows the page's address", (tester) async {
    await _pump(tester, sizes['desktop']!, _feed('$_books?page=1', 'All Books'));
    expect(find.byKey(const ValueKey('debug-bar')), findsNothing);
    await _pump(tester, sizes['desktop']!, _feed('$_books?page=1', 'All Books'), debugBar: true);
    expect(find.text('$_books?page=1'), findsOneWidget);
  });

  testWidgets('Ctrl + mouse wheel changes card size without scrolling', (tester) async {
    await _pump(tester, sizes['desktop']!, _feed('$_books?page=1', 'All Books'));
    final before = tester.getSize(find.byType(FeedCard).first).width;
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(tester.getCenter(find.byType(CustomScrollView))));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(FeedCard).first).width, lessThan(before));
    expect(scrollable.position.pixels, 0);
  });

  testWidgets('paged mode: switch on, page through, title and mode saved', (tester) async {
    await _pump(tester, sizes['phone']!, _feed('$_books?page=1', 'All Books'));
    expect(find.text('Page 1 of 10'), findsNothing);
    await _headerAction(tester, 'View Options');
    await tester.pumpAndSettle();
    // Display opens its page; pick, and close the options.
    await tester.tap(find.text('Display'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('setting-option-Paged')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-close')));
    await tester.pumpAndSettle();

    expect(find.text('Page 1 of 10'), findsOneWidget);
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 of 10'), findsOneWidget);
    // As in Python the page number is in the breadcrumb, not the header.
    expect(_header(tester), 'All Books');
    expect(find.text('Book 50'), findsOneWidget);
    await tester.tap(find.byTooltip('Last page'));
    await tester.pumpAndSettle();
    expect(find.text('Page 10 of 10'), findsOneWidget);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right)).onPressed, isNull);

    final saved = await tester.runAsync(() => _db.select(_db.feeds).getSingle());
    expect(saved!.pagingMode, 'paged');
    expect(saved.url, '$_books?page=1', reason: 'only the mode is written');
  });

  group('header and breadcrumbs (Python update_header)', () {
    testWidgets('the header: catalog name, then the page title and subtitle', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'My Server'));
      expect(_header(tester), 'My Server : Home | Everything');
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      expect(_header(tester), 'My Server : All Books');
    });

    testWidgets('the header is just the name when the page title is the name', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      expect(_header(tester), 'All Books');
    });

    testWidgets('crumbs grow as pages open; earlier ones jump back', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'My Server'));
      expect(_crumbs(tester), ['Home']);

      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      expect(_crumbs(tester), ['>', 'All Books']);

      await tester.tap(find.byTooltip('Filter and Sort'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('setting-option-Date')));
      await tester.pumpAndSettle();
      expect(_crumbs(tester), ['>', 'All Books', '>', 'Sort:Date']);
      expect(
          find.descendant(
              of: find.byKey(const Key('breadcrumbs')),
              matching: find.byWidgetPredicate((w) => w is AppIcon && w.name == kCrumbIconFilter)),
          findsOneWidget);

      // A dim crumb pops back to its page, dropping the ones after it.
      await tester.tap(find.descendant(of: find.byKey(const Key('breadcrumbs')), matching: find.text('All Books')));
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));
      expect(_crumbs(tester), ['>', 'All Books']);

      await tester.tap(find.byTooltip('Jump back to Start'));
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsOneWidget);
      expect(_crumbs(tester), ['Home']);
    });

    testWidgets('tapping the header returns to the catalog home and reloads it', (tester) async {
      final server = await _pump(tester, sizes['phone']!, _feed(_root, 'My Server'));
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await _headerAction(tester, 'Filter and Sort');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('setting-option-Date')));
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(3));
      final before = server.requested.where((u) => u == _root).length;
      await tester.tap(find.byKey(const Key('catalog-header')).last);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsOneWidget);
      // Reloaded from the server, not the cache: resets server-side state
      // such as Codex's remembered search terms.
      expect(server.requested.where((u) => u == _root).length, before + 1);
    });

    testWidgets("the header opens the feed's start link when it is not the first page", (tester) async {
      final server = await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'My Server'));
      await tester.tap(find.byKey(const Key('catalog-header')).last);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));
      expect(server.requested.last, _root);
      expect(_crumbs(tester), ['>', kStartCrumbTitle]);

      // From deeper in the catalog: the path is dropped, not added to.
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(3));
      final before = server.requested.where((u) => u == _root).length;
      await tester.tap(find.byKey(const Key('catalog-header')).last);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: 'the first page, then start');
      expect(_crumbs(tester), ['>', kStartCrumbTitle]);
      expect(server.requested.where((u) => u == _root).length, before + 1, reason: 'reloaded');
    });

    testWidgets('paged mode: the crumb has the page number', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'My Server', pagingMode: 'paged'));
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();
      expect(_crumbs(tester), ['>', 'All Books (Page 2)']);
      expect(_header(tester), 'My Server : All Books');
    });

    testWidgets("the window title names the open catalog until it closes", (tester) async {
      final title = WindowTitle((_) {})..setSection(kCatalogsSection, en.navCatalogs);
      await _pump(tester, sizes['tablet']!, _feed(_root, 'My Server'), windowTitle: title);
      expect(title.text, 'ComicCatcher - Catalogs - My Server');
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      expect(title.text, 'ComicCatcher - Catalogs - My Server');
      // Back from a deeper page: the catalog is still open.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(title.text, 'ComicCatcher - Catalogs - My Server');
      await tester.pumpWidget(const SizedBox());
      expect(title.text, 'ComicCatcher - Catalogs');
    });

    testWidgets("a book's detail page keeps the header; its title is the last crumb", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'My Server'));
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book 0'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(ComicDetailView), findsOneWidget);
      expect(_header(tester), 'My Server : All Books');
      expect(_crumbs(tester), ['>', 'All Books', '>', 'Book 0']);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('skipping the detail page: a streamable book opens in the reader, reading on through its section', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', skipDetail: true));
      await tester.tap(find.text('Book $_divinaBook'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(ComicDetailView), findsNothing);
      final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
      expect((reader.book as StreamReaderBook).publication.metadata?.title, 'Book $_divinaBook');
      expect(reader.shelf!.length, 8, reason: "the ribbon's books");
      expect(reader.shelfIndex, _divinaBook);
      expect(reader.shelf!.bookAt(2).title, 'Book 2');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("skipping the detail page, Label Focus Series: the reader's book and its shelf are led by the series",
        (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_owls, 'Owls', skipDetail: true, labelFocus: kLabelFocusSeries));
      await tester.tap(find.text('Owl #7'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
      expect((reader.book as StreamReaderBook).seriesFirst, isTrue);
      expect(reader.shelf!.bookAt(0).title, 'Owl #7');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('skipping the detail page: a book linking its Divina manifest (OPDS 2) opens in the reader', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', skipDetail: true));
      await tester.ensureVisible(find.text('Book $_divinaLinkBook')); // the ribbon's last
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book $_divinaLinkBook'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(ComicDetailView), findsNothing);
      final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
      expect((reader.book as StreamReaderBook).manifestUrl, 'http://s/divina/$_divinaLinkBook', reason: 'by its manifest');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("skipping the detail page: a book that can't stream opens nothing", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', skipDetail: true));
      await tester.tap(find.text('Book 2'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(ComicDetailView), findsNothing);
      expect(find.byType(ReaderScreen), findsNothing);
    });

    testWidgets("Label Focus Series: a card leads with its series and number, unless its title names them; View "
        "Options' Server's Title: the titles as sent, saved for the catalog", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_owls, 'Owls', labelFocus: kLabelFocusSeries));
      expect(find.text('Owl #7'), findsOneWidget);
      expect(find.text(_storyTitle), findsNothing);
      expect(find.text(_seriesTitle), findsOneWidget, reason: 'its title names them');

      await tester.tap(find.byTooltip(en.browserViewOptions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.libraryLabelFocus));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('setting-option-${en.catalogLabelAsSent}')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text(_storyTitle), findsOneWidget);
      expect(find.text('Owl #7'), findsNothing);
      final saved = await tester.runAsync(() => _db.watchAllFeeds().first);
      expect(saved!.single.labelFocus, kLabelFocusSent);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("a page saves the catalog's kind of feed; on OPDS 1.2, View Options greys out what needs OPDS 2",
        (tester) async {
      for (final (url, kind) in [(_atomNav, kFeedKindOpds12), (_owls, kFeedKindOpds2)]) {
        await _pump(tester, sizes['tablet']!, _feed(url, 'Shelf'));
        final saved = await tester.runAsync(() => _db.watchAllFeeds().first);
        expect(saved!.single.feedKind, kind);
        await tester.tap(find.byTooltip(en.browserViewOptions));
        await tester.pumpAndSettle();
        final line = tester.widget<ListTile>(find.ancestor(of: find.text(en.libraryLabelFocus), matching: find.byType(ListTile)));
        expect(line.enabled, kind == kFeedKindOpds2, reason: 'Label Focus on $kind');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets("View Options' Skip Book Details: saved for the catalog, and the page follows it at once", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
      await tester.tap(find.byTooltip(en.browserViewOptions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.catalogSkipDetail));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings-close')));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final saved = await tester.runAsync(() => _db.watchAllFeeds().first);
      expect(saved!.single.skipDetailView, isTrue);

      await tester.tap(find.text('Book $_divinaBook'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(ComicDetailView), findsNothing, reason: "this page's copy of the catalog said not to skip");
      expect(find.byType(ReaderScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("a book's shelf is its section: the ribbon's books, or the grid's loaded ones", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'My Server'));
      await tester.tap(find.text('Book 2'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      var detail = tester.widget<ComicDetailView>(find.byType(ComicDetailView));
      expect(detail.catalogShelf!.map((i) => i.title), [for (var i = 0; i < 8; i++) 'Book $i']);
      Navigator.of(tester.element(find.byType(ComicDetailView))).pop();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book 3'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      detail = tester.widget<ComicDetailView>(find.byType(ComicDetailView));
      final shelf = detail.catalogShelf!.map((i) => i.title).toList();
      // The pages loaded so far, in order (not all 500).
      expect(shelf.take(4), ['Book 0', 'Book 1', 'Book 2', 'Book 3']);
      expect(shelf.length % _ipp, 0);
      expect(shelf.length, lessThan(_total));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('narrow layout: the actions fold into one More menu', (tester) async {
      final server = await _pump(tester, sizes['phone']!, _feed('$_books?page=1', 'All Books'));
      for (final label in ['Filter and Sort', 'View Options', 'Refresh']) {
        expect(find.byTooltip(label), findsNothing, reason: label);
      }
      final actions = find.descendant(of: find.byType(AppBar), matching: find.byType(IconButton));
      expect(tester.widgetList(actions).length, 1);
      final before = server.requested.length;
      await _headerAction(tester, 'Refresh');
      await tester.pumpAndSettle();
      expect(server.requested.length, greaterThan(before));
    });
  });

  testWidgets('view options: the card size steps by 10 %, with no reset', (tester) async {
    await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
    double scale() => ProviderScope.containerOf(tester.element(find.byType(FeedBrowserView).first)).read(settingsProvider).cardScale;
    double cardWidth() => tester.getSize(find.byType(FeedCard).first).width;
    final before = cardWidth();
    await tester.tap(find.byTooltip('View Options'));
    await tester.pumpAndSettle();
    expect(find.text('100 %'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('card-scale-up')));
    await tester.pumpAndSettle();
    expect(scale(), 1.1);
    expect(find.text('110 %'), findsOneWidget);
    expect(cardWidth(), greaterThan(before));
    expect(find.byKey(const ValueKey('card-scale-reset')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('card-scale-down')));
    await tester.pumpAndSettle();
    expect(scale(), 1.0);
    expect(cardWidth(), before);
  });

  testWidgets("view options: General, Cards and This catalog; the size's stepper on its line; Back from a page to the list",
      (tester) async {
    await _pump(tester, sizes['phone']!, _feed('$_books?page=1', 'All Books'));
    await _headerAction(tester, 'View Options');
    await tester.pumpAndSettle();
    final headings = [en.viewSectionGeneral, en.viewSectionCards, en.viewSectionCatalog]
        // The heading (Cards is also the Layout's choice, below it).
        .map((t) => tester.getTopLeft(find.text(t).first).dy)
        .toList();
    expect(headings, orderedEquals([...headings]..sort()));
    final sizeLine = find.ancestor(of: find.text(en.viewCardSize), matching: find.byType(Row)).first;
    expect(find.descendant(of: sizeLine, matching: find.byType(ScaleStepper)), findsOneWidget);

    await tester.tap(find.text(en.viewDisplay));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('setting-option-${en.viewPaged}')), findsOneWidget);
    expect(find.text(en.viewCardSize), findsNothing, reason: 'its page instead of the list');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(en.viewCardSize), findsOneWidget, reason: 'Back: the list, still open');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(en.viewCardSize), findsNothing, reason: 'Back again: closed');
  });

  testWidgets('paged to scrolled keeps the place', (tester) async {
    await _pump(tester, sizes['phone']!, _feed('$_books?page=4', 'All Books', pagingMode: 'paged'));
    expect(find.text('Page 4 of 10'), findsOneWidget);
    await _headerAction(tester, 'View Options');
    await tester.pumpAndSettle();
    // Display opens its page; pick, and close the options.
    await tester.tap(find.text('Display'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('setting-option-Scrolled')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-close')));
    await tester.pumpAndSettle();
    expect(find.text('Page 4 of 10'), findsNothing);
    expect(find.text('Book 150'), findsOneWidget); // first item of page 4
  });

  testWidgets('paged to scrolled keeps the place in a list of book rows (by their height)', (tester) async {
    await _pump(tester, sizes['phone']!,
        _feed('$_books?page=4', 'All Books', pagingMode: 'paged', layout: kCatalogLayoutLists));
    expect(find.text('Page 4 of 10'), findsOneWidget);
    await _headerAction(tester, 'View Options');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('setting-option-Scrolled')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-close')));
    await tester.pumpAndSettle();
    expect(find.text('Page 4 of 10'), findsNothing);
    expect(find.widgetWithText(BookListRow, 'Book 150'), findsOneWidget, reason: 'first item of page 4, at the top');
    expect(find.widgetWithText(BookListRow, 'Book 149'), findsNothing);
  });

  testWidgets('view options: bottom sheet on a phone', (tester) async {
    await _pump(tester, sizes['phone']!, _feed(_root, 'Home'));
    await _headerAction(tester, 'View Options');
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Card size'), findsOneWidget);
  });

  testWidgets('view options: popover under the button on wide screens', (tester) async {
    await _pump(tester, sizes['desktop']!, _feed(_root, 'Home'));
    final button = tester.getRect(find.byTooltip('View Options'));
    await tester.tap(find.byTooltip('View Options'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    final panel = tester.getRect(find.ancestor(of: find.text('Card size'), matching: find.byType(Material)).first);
    expect(panel.top, greaterThanOrEqualTo(button.bottom));
    expect(panel.right, lessThanOrEqualTo(sizes['desktop']!.width));
    expect(find.text('Collapse all'), findsNothing, reason: "the headers' menu has it, not the panel");
  });

  group('layout (View Options > This catalog)', () {
    Feed laid(String url, String name, String layout, {bool paged = false}) =>
        _feed(url, name, layout: layout, pagingMode: paged ? 'paged' : 'scrolled');

    testWidgets('Cards: navigation is cards', (tester) async {
      await _pump(tester, sizes['tablet']!, laid(_nav, 'Nav', kCatalogLayoutCards));
      expect(find.byType(NavListRow), findsNothing);
      expect(find.byType(FeedCard), findsWidgets);
    });

    testWidgets('Mixed: a navigation section is rows, a section of books stays cards', (tester) async {
      await _pump(tester, sizes['tablet']!, laid(_root, 'Home', kCatalogLayoutMixed));
      final rows = tester.widgetList<NavListRow>(find.byType(NavListRow)).toList();
      expect([for (final r in rows) r.item?.title], ['All Books', 'Series']);
      expect([for (final r in rows) (r.first, r.last)], [(true, false), (false, true)], reason: 'one joined card');
      expect(
          find.descendant(
              of: find.widgetWithText(NavListRow, 'All Books'),
              matching: find.byWidgetPredicate((w) => w is AppIcon && w.name == 'folder')),
          findsOneWidget,
          reason: "a link without an image: a folder, not the catalog's logo");
      expect(find.widgetWithText(FeedCard, 'Book 0'), findsOneWidget, reason: 'the Latest group: books');
      expect(find.byType(BookListRow), findsNothing);
    });

    testWidgets("Mixed on OPDS 1.2: as on OPDS 2 (its links and books are always separate sections)", (tester) async {
      await _pump(tester, sizes['tablet']!, laid(_atomMixed, 'Mixed', kCatalogLayoutMixed));
      expect(find.widgetWithText(NavListRow, 'More Shelves'), findsOneWidget);
      expect(find.widgetWithText(FeedCard, 'Atom Book'), findsOneWidget);
    });

    testWidgets("Lists: books are rows too, the carousel's as well; a list's rows one height: navigation's, or books'",
        (tester) async {
      await _pump(tester, sizes['tablet']!, laid(_root, 'Home', kCatalogLayoutLists));
      expect(find.byType(FeedCard), findsNothing);
      expect(find.byType(CardRibbon), findsNothing);
      expect(tester.getSize(find.widgetWithText(NavListRow, 'All Books')).height, UIConstants.s(kNavRowHeight));
      final book = find.widgetWithText(BookListRow, 'Book 0');
      expect(tester.getSize(book).height, UIConstants.s(kBookRowHeight));
      final rows = tester.widgetList<BookListRow>(find.byType(BookListRow)).toList();
      expect((rows.first.first, rows.first.last), (true, false), reason: 'one joined card');
    });

    testWidgets("Lists on OPDS 1.2: its links a list of link rows, its books one of book rows", (tester) async {
      await _pump(tester, sizes['tablet']!, laid(_atomMixed, 'Mixed', kCatalogLayoutLists));
      final link = find.widgetWithText(NavListRow, 'More Shelves');
      final book = find.widgetWithText(BookListRow, 'Atom Book');
      expect(tester.getSize(link).height, UIConstants.s(kNavRowHeight));
      expect(tester.getSize(book).height, UIConstants.s(kBookRowHeight));
      expect(find.byType(FeedCard), findsNothing);
    });

    testWidgets("Lists: a right-click shows a book row's quick details, whose Select checks the row; a tap (out of "
        "select mode) opens the book's page", (tester) async {
      await _pump(tester, sizes['tablet']!, laid('$_books?page=1', 'All Books', kCatalogLayoutLists));
      await tester.tap(find.text('Book 2'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.byType(MiniDetailPopover), findsOneWidget);
      await tester.tap(find.byTooltip('Select'));
      await tester.pumpAndSettle();
      expect(tester.widget<BookListRow>(find.widgetWithText(BookListRow, 'Book 2')).selected, isTrue);
      expect(find.descendant(of: find.widgetWithText(BookListRow, 'Book 2'), matching: find.byType(SelectionBadge)),
          findsOneWidget);
      expect(tester.widget<BookListRow>(find.widgetWithText(BookListRow, 'Book 1')).selected, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book 1'));
      await tester.pumpAndSettle();
      expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).catalogPublication?.metadata?.title, 'Book 1');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a main list: rows all one height, loaded or not; the count shown; a gap below; pages fetched on scrolling',
        (tester) async {
      final server = await _pump(tester, sizes['tablet']!, laid(_nav, 'Nav', kCatalogLayoutMixed));
      final first = find.widgetWithText(NavListRow, 'Link 0');
      expect(tester.getSize(first).height, UIConstants.s(kNavRowHeight));
      expect(find.descendant(of: first, matching: find.text('$_navFirstCount')), findsOneWidget);
      final padding = tester.widget<SliverPadding>(find.ancestor(of: first, matching: find.byType(SliverPadding)).first);
      expect((padding.padding as EdgeInsets).bottom, UIConstants.s(kNavListBottomGap));
      // Far down the list: its page is fetched (the rows' height in the sums).
      final page = 3;
      await tester.drag(find.byType(CustomScrollView), Offset(0, -UIConstants.s(kNavRowHeight) * _ipp * (page - 1)));
      await tester.pumpAndSettle();
      expect(server.requested, contains('$_nav?page=$page'));
      expect(find.widgetWithText(NavListRow, 'Link ${_ipp * (page - 1) + 1}'), findsOneWidget);
      // A row still loading: the full height, so the card stays joined.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(ProviderScope(
        overrides: [feedIconStoreProvider.overrideWithValue(_RecordingIcons())],
        child: MaterialApp(
          home: Column(children: [
            SizedBox(
              height: UIConstants.s(kNavRowHeight),
              child: NavListRow(
                  item: null, first: true, last: false, covers: CoverCache(Dio()), colors: AppTheme.fromName(kDefaultTheme).colors),
            ),
          ]),
        ),
      ));
      final card = find.descendant(of: find.byType(NavListRow), matching: find.byType(Material));
      expect(tester.getSize(card.first).height, UIConstants.s(kNavRowHeight));
    });

    testWidgets("a main list of books: pages fetched on scrolling, by the book rows' height", (tester) async {
      final server = await _pump(tester, sizes['tablet']!, laid('$_books?page=1', 'All Books', kCatalogLayoutLists));
      final page = 3;
      await tester.drag(find.byType(CustomScrollView), Offset(0, -UIConstants.s(kBookRowHeight) * _ipp * (page - 1)));
      await tester.pumpAndSettle();
      expect(server.requested, contains('$_books?page=$page'));
      expect(find.widgetWithText(BookListRow, 'Book ${_ipp * (page - 1) + 1}'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('the cursor: one column, Down goes to the next row; Enter opens it', (tester) async {
      final server = await _pump(tester, sizes['desktop']!, laid(_nav, 'Nav', kCatalogLayoutMixed), mode: AppMode.tv);
      await tester.pumpAndSettle();
      String? at() => tester.widgetList<NavListRow>(find.byType(NavListRow)).where((r) => r.atCursor).singleOrNull?.item?.title;
      expect(at(), 'Link 0');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(at(), 'Link 1');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(server.requested, contains('$_root/n1'));
    });

    testWidgets("a card's quick details: no cover (the card beside it shows it)", (tester) async {
      await _pump(tester, sizes['desktop']!, laid('$_books?page=2', 'All Books', kCatalogLayoutCards, paged: true));
      await tester.tap(find.text('Book $_coveredBook'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).showCover, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("a row right-clicked: its quick details beside the click, with the cover; the list fills a tablet",
        (tester) async {
      await _pump(tester, sizes['tablet']!, laid('$_books?page=2', 'All Books', kCatalogLayoutLists, paged: true));
      final card = find.descendant(of: find.widgetWithText(BookListRow, 'Book 51'), matching: find.byType(Material)).first;
      expect(tester.getSize(card).width, greaterThan(UIConstants.s(760)), reason: 'wider than the old cap: a tablet filled');
      final click = tester.getCenter(find.text('Book $_coveredBook'));
      await tester.tapAt(click, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      final popover = tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover));
      expect(popover.showCover, isTrue);
      expect(popover.coverWidget, isA<CoverImage>());
      expect(popover.arrowSide, 'left', reason: 'pointing back at the click');
      expect(tester.getRect(find.byType(MiniDetailPopover)).left, moreOrLessEquals(click.dx));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("a row's quick details on a portrait tablet: no cover (by the window's width, not where it goes)",
        (tester) async {
      await _pump(tester, const Size(820, 1180), laid('$_books?page=2', 'All Books', kCatalogLayoutLists, paged: true));
      await tester.tap(find.text('Book $_coveredBook'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).showCover, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("a row's quick details from the keyboard (or a TV remote): just right of its text", (tester) async {
      await _pump(tester, sizes['desktop']!, laid('$_books?page=2', 'All Books', kCatalogLayoutLists, paged: true),
          mode: AppMode.tv);
      await tester.pumpAndSettle();
      for (var i = 0; i < _coveredBook - _ipp; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
      }
      expect(tester.widget<BookListRow>(find.widgetWithText(BookListRow, 'Book $_coveredBook')).atCursor, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();
      final popover = tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover));
      expect((popover.arrowSide, popover.showCover), ('left', true));
      expect(tester.getRect(find.byType(MiniDetailPopover)).left,
          moreOrLessEquals(tester
              .getRect(find.descendant(of: find.byType(BookListRow), matching: find.text('Book $_coveredBook')))
              .right));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('book rows: the cursor moves down them', (tester) async {
      await _pump(tester, sizes['desktop']!, laid('$_books?page=1', 'All Books', kCatalogLayoutLists), mode: AppMode.tv);
      await tester.pumpAndSettle();
      String? at() => tester.widgetList<BookListRow>(find.byType(BookListRow)).where((r) => r.atCursor).singleOrNull?.item?.title;
      expect(at(), 'Book 0');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(at(), 'Book 1');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("View Options' Layout: saved for the catalog, the page follows it at once",
        (tester) async {
      await _pump(tester, sizes['tablet']!, laid(_root, 'Home', kCatalogLayoutMixed));
      await tester.tap(find.byTooltip(en.browserViewOptions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.viewLayout));
      await tester.pumpAndSettle();
      expect(find.text(en.viewLayoutMixedDetail), findsOneWidget, reason: 'what Mixed does, under it');
      await tester.tap(find.byKey(ValueKey('setting-option-${en.viewLayoutLists}')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.widgetWithText(BookListRow, 'Book 0'), findsOneWidget);
      final saved = await tester.runAsync(() => _db.watchAllFeeds().first);
      expect(saved!.single.layout, kCatalogLayoutLists);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('keyboard cursor', () {
    String? cursorTitle(WidgetTester tester) {
      final at = tester.widgetList<FeedCard>(find.byType(FeedCard)).where((c) => c.atCursor).toList();
      expect(at.length, lessThanOrEqualTo(1));
      return at.isEmpty ? null : at.single.item?.title;
    }

    Future<void> ctrl(WidgetTester tester, LogicalKeyboardKey arrow) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(arrow);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    /// Cards on the first grid row.
    int columns(WidgetTester tester) {
      final top = tester.getTopLeft(find.text('Book 0')).dy;
      return [for (var i = 0; i < 20; i++) find.text('Book $i')]
          .where((f) => f.evaluate().isNotEmpty && tester.getTopLeft(f).dy == top)
          .length;
    }

    testWidgets('Ctrl + arrows: starts at the first visible card, moves across and down a grid; Enter opens it', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      expect(cursorTitle(tester), isNull);
      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      expect(cursorTitle(tester), 'Book 0');
      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      expect(cursorTitle(tester), 'Book 1');
      final n = columns(tester);
      expect(n, greaterThan(1));
      await ctrl(tester, LogicalKeyboardKey.arrowDown);
      expect(cursorTitle(tester), 'Book ${1 + n}');
      await ctrl(tester, LogicalKeyboardKey.arrowLeft);
      expect(cursorTitle(tester), 'Book $n');
      await ctrl(tester, LogicalKeyboardKey.arrowLeft);
      expect(cursorTitle(tester), 'Book ${n - 1}', reason: "back across a row's start");

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      final detail = tester.widget<ComicDetailView>(find.byType(ComicDetailView));
      expect(detail.catalogPublication?.metadata?.title, 'Book ${n - 1}');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('TV: the cursor is on from the start, on the first card; plain arrows move it; Enter opens',
        (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'), mode: AppMode.tv);
      await tester.pumpAndSettle();
      expect(cursorTitle(tester), 'Book 0', reason: 'no key needed');
      Future<void> press(LogicalKeyboardKey k) async {
        await tester.sendKeyEvent(k);
        await tester.pumpAndSettle();
      }

      await press(LogicalKeyboardKey.arrowRight);
      expect(cursorTitle(tester), 'Book 1');
      final n = columns(tester);
      await press(LogicalKeyboardKey.arrowDown);
      expect(cursorTitle(tester), 'Book ${1 + n}');
      await press(LogicalKeyboardKey.arrowLeft);
      expect(cursorTitle(tester), 'Book $n');
      await press(LogicalKeyboardKey.enter);
      expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).catalogPublication?.metadata?.title, 'Book $n');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('TV: Esc goes straight back, the cursor staying on', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'), mode: AppMode.tv, appKeys: true);
      await tester.pumpAndSettle();
      expect(cursorTitle(tester), isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter); // the first card: All Books
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));
      expect(cursorTitle(tester), 'Book 0');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsOneWidget, reason: 'one Esc: back');
    });

    testWidgets("TV: a section's header is a stop between its cards and the section above; Right from it to See "
        'All, Left and Back to the header; Select on the header collapses it, on See All opens the section',
        (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'), mode: AppMode.tv);
      await tester.pumpAndSettle();
      Future<void> press(LogicalKeyboardKey k) async {
        await tester.sendKeyEvent(k);
        await tester.pumpAndSettle();
      }

      bool moreRinged() => tester.widget<SeeAllButton>(find.byType(SeeAllButton)).atCursor;
      String? header() =>
          tester.widgetList<SectionHeaderRow>(find.byType(SectionHeaderRow)).where((h) => h.atCursor).singleOrNull?.title;
      expect(cursorTitle(tester), 'All Books');
      await press(LogicalKeyboardKey.arrowDown);
      expect(header(), 'Latest', reason: "the next section's header first");
      expect(cursorTitle(tester), isNull, reason: 'one mark at a time');
      expect(moreRinged(), isFalse);
      await press(LogicalKeyboardKey.arrowDown);
      expect(cursorTitle(tester), 'Book 0');
      expect(header(), isNull);

      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.arrowUp);
      expect(header(), 'Latest', reason: 'from any card of a ribbon');
      await press(LogicalKeyboardKey.arrowRight);
      expect(moreRinged(), isTrue);
      expect(header(), isNull, reason: 'one mark at a time');
      await press(LogicalKeyboardKey.escape);
      expect(header(), 'Latest', reason: 'Back: to the header, not a page back');
      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.arrowLeft);
      expect(moreRinged(), isFalse, reason: 'Left: back to the header');
      expect(header(), 'Latest');
      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.arrowDown);
      expect(cursorTitle(tester), 'Book 0', reason: 'down from See All: as from the header');

      await press(LogicalKeyboardKey.arrowUp);
      await press(LogicalKeyboardKey.arrowUp);
      expect(cursorTitle(tester), anyOf('All Books', 'Series'), reason: 'on up to the section above');

      await press(LogicalKeyboardKey.arrowDown);
      await press(LogicalKeyboardKey.select);
      expect(find.text('Book 0'), findsNothing, reason: 'Select on the header: collapsed');
      expect(header(), 'Latest');
      await press(LogicalKeyboardKey.select);
      expect(find.text('Book 0'), findsOneWidget, reason: 'and expanded');

      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.enter);
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: "the section's own feed");
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('Ctrl + Left starts at the last visible card', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      await ctrl(tester, LogicalKeyboardKey.arrowLeft);
      final title = cursorTitle(tester)!;
      final rect = tester.getRect(find.text(title));
      expect(rect.bottom, lessThanOrEqualTo(sizes['tablet']!.height + kCursorSeedGrace));
      expect(int.parse(title.split(' ').last), greaterThan(columns(tester)), reason: 'not on the first row');
    });

    testWidgets('down from the navigation grid into the ribbon, then along it, scrolling it', (tester) async {
      await _pump(tester, sizes['phone']!, _feed(_root, 'Home'));
      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      expect(cursorTitle(tester), 'All Books');
      await ctrl(tester, LogicalKeyboardKey.arrowDown); // its header
      await ctrl(tester, LogicalKeyboardKey.arrowDown);
      expect(cursorTitle(tester), 'Book 0', reason: 'the ribbon card nearest across');
      for (var i = 1; i <= 6; i++) {
        await ctrl(tester, LogicalKeyboardKey.arrowRight);
        expect(cursorTitle(tester), 'Book $i');
      }
      final rect = tester.getRect(find.text('Book 6'));
      expect(rect.right, lessThanOrEqualTo(sizes['phone']!.width), reason: 'scrolled into view');
      await ctrl(tester, LogicalKeyboardKey.arrowUp); // its header
      await ctrl(tester, LogicalKeyboardKey.arrowUp);
      expect(cursorTitle(tester), anyOf('All Books', 'Series'));
    });

    testWidgets('Esc leaves cursor mode, then goes back; a click or another key leaves it too', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2));

      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      expect(cursorTitle(tester), 'Book 0');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.pumpAndSettle();
      expect(cursorTitle(tester), isNull, reason: 'another key');

      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      // A press in the cards (let go elsewhere: nothing opens).
      final press = await tester.startGesture(tester.getCenter(find.text('Book 5')));
      await press.cancel();
      await tester.pumpAndSettle();
      expect(cursorTitle(tester), isNull, reason: 'a click');

      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(cursorTitle(tester), isNull);
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: 'Esc only left cursor mode');
    });

    testWidgets('Esc with no cursor goes back (app keys)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      _db = AppDatabase(NativeDatabase.memory());
      addTearDown(_db.close);
      final feed = _feed(_root, 'Home');
      await tester.runAsync(() => _db.upsertFeed(feed.toCompanion(true)));
      final prefs = await SharedPreferences.getInstance();
      final server = FakeServer();
      tester.view.physicalSize = sizes['tablet']!;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(_db),
          feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = server)),
          coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = server)),
        ],
        child: MaterialApp(
          navigatorKey: navigator,
          builder: (context, child) => AppKeys(navigatorKey: navigator, child: child!),
          // The catalog in a tab's navigator, as the shell has it.
          home: Navigator(onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => FeedBrowserView(feed: feed))),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await ctrl(tester, LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: 'the first Esc leaves cursor mode');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsOneWidget, reason: 'the second goes back');
    });
  });

  group('quick details', () {
    MiniDetailPopover? popover(WidgetTester tester) {
      final f = find.byType(MiniDetailPopover);
      return f.evaluate().isEmpty ? null : tester.widget<MiniDetailPopover>(f);
    }

    Future<void> rightClick(WidgetTester tester, Finder target) async {
      await tester.tapAt(tester.getCenter(target), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }

    testWidgets("right-click a book: its details beside the card, no cover; Esc closes it and nothing else", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await rightClick(tester, find.text('Book 3'));
      final p = popover(tester)!;
      expect(p.title, 'Book 3');
      expect(p.showCover, isFalse);
      expect([for (final a in p.actions) a.tooltip], ['Details', 'Select', 'Download']);
      expect(p.actions.last.enabled, isTrue, reason: 'it has a download link');
      final card = tester.getRect(find.ancestor(of: find.text('Book 3').first, matching: find.byType(FeedCard)));
      expect(tester.getRect(find.byType(MiniDetailPopover)).left, moreOrLessEquals(card.right), reason: 'beside the card, on its right');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(popover(tester), isNull);
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: 'Esc only closed it');
    });

    testWidgets("Label Focus Series: the series and number as the title, the server's title under them, no series "
        'line', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_owls, 'Owls', labelFocus: kLabelFocusSeries));
      await rightClick(tester, find.text('Owl #7'));
      final p = popover(tester)!;
      expect(p.title, 'Owl #7');
      expect(p.subtitle, _storyTitle);
      expect(p.series, isNull);
    });

    testWidgets("skipping the detail page: Details is disabled for a book that can't stream", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home', skipDetail: true));
      bool details() => popover(tester)!.actions.firstWhere((a) => a.tooltip == 'Details').enabled;
      await rightClick(tester, find.text('Book 2'));
      expect(details(), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await rightClick(tester, find.text('Book $_divinaBook'));
      expect(details(), isTrue);
    });

    testWidgets('a folder has none; a long press shows a book\'s', (tester) async {
      await _pump(tester, sizes['phone']!, _feed(_root, 'Home'));
      await rightClick(tester, find.text('All Books'));
      expect(popover(tester), isNull);
      await tester.longPress(find.text('Book 0'));
      await tester.pumpAndSettle();
      expect(popover(tester)?.title, 'Book 0');
    });

    testWidgets("the manifest's fuller details fill it in", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      await rightClick(tester, find.text('Book $_withManifest'));
      await tester.pumpAndSettle();
      expect(popover(tester)?.description, _manifestSummary);
    });

    testWidgets('Details opens the book; Download starts its download', (tester) async {
      final downloads = _FakeDownloads();
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'), downloads: downloads);
      await rightClick(tester, find.text('Book 2'));
      await tester.tap(find.byTooltip('Download'));
      await tester.pumpAndSettle();
      expect(popover(tester), isNull);
      expect(downloads.started, [('b2', 'Book 2', 'http://s/dl/2')]);
      expect(find.text('Started download of "Book 2"'), findsOneWidget);

      await rightClick(tester, find.text('Book 2'));
      await tester.tap(find.byTooltip('Details'));
      await tester.pumpAndSettle();
      expect(tester.widget<ComicDetailView>(find.byType(ComicDetailView)).catalogPublication?.metadata?.title, 'Book 2');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("Menu or Shift+F10 shows the keyboard cursor's card's", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();
      expect(popover(tester)?.title, 'Book 1');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(popover(tester), isNull);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(popover(tester)?.title, 'Book 1');
    });
  });

  group('select mode', () {
    Finder badge(String title) => find.descendant(
        of: find.ancestor(of: find.text(title), matching: find.byType(FeedCard)),
        matching: find.byKey(const ValueKey('selection-badge')));
    Finder bar() => find.byKey(const ValueKey('selection-bar'));

    testWidgets('the Select Mode button: clicks select, the bar counts; Cancel ends it', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      expect(bar(), findsNothing);
      await tester.tap(find.byTooltip(en.selectMode));
      await tester.pumpAndSettle();
      expect(bar(), findsOneWidget);
      expect(find.text('0 items'), findsOneWidget);
      await tester.tap(find.text('Book 2'));
      await tester.tap(find.text('Book 3'));
      await tester.pumpAndSettle();
      expect(find.byType(ComicDetailView), findsNothing, reason: 'a click selects, not opens');
      expect(badge('Book 2'), findsOneWidget);
      expect(badge('Book 1'), findsNothing);
      expect(find.text('2 items'), findsOneWidget);
      await tester.tap(find.text('Book 2'));
      await tester.pumpAndSettle();
      expect(badge('Book 2'), findsNothing);
      expect(find.text('1 item'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(bar(), findsNothing);
      expect(badge('Book 3'), findsNothing, reason: 'leaving drops the selection');
    });

    testWidgets("on a phone it's in the More menu", (tester) async {
      await _pump(tester, sizes['phone']!, _feed('$_books?page=1', 'All Books'));
      await tester.tap(find.byTooltip(en.headerMore));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.selectMode));
      await tester.pumpAndSettle();
      expect(bar(), findsOneWidget);
    });

    testWidgets("keys: S toggles it, Space selects the cursor's card, Esc leaves it before going back", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'), appKeys: true);
      await tester.tap(find.text('All Books'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pumpAndSettle();
      expect(bar(), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pumpAndSettle();
      expect(bar(), findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(bar(), findsOneWidget, reason: 'Space turns select mode on');
      expect(badge('Book 0'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape); // the cursor
      await tester.sendKeyEvent(LogicalKeyboardKey.escape); // select mode
      await tester.pumpAndSettle();
      expect(bar(), findsNothing);
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: 'not back yet');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsOneWidget);
    });

    testWidgets("quick details' Select starts it with that book", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      await tester.tapAt(tester.getCenter(find.text('Book 4')), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Select'));
      await tester.pumpAndSettle();
      expect(bar(), findsOneWidget);
      expect(badge('Book 4'), findsOneWidget);
    });

    testWidgets('Download (or D) asks, downloads the selection, and ends select mode', (tester) async {
      final downloads = _FakeDownloads();
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'), downloads: downloads);
      await tester.tap(find.byTooltip(en.selectMode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book 1'));
      await tester.tap(find.text('Book 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: bar(), matching: find.text('Download')));
      await tester.pumpAndSettle();
      expect(find.text('Are you sure you want to download 2 items?'), findsOneWidget);
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(downloads.started, isEmpty);
      expect(bar(), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(downloads.started, [('b1', 'Book 1', 'http://s/dl/1'), ('b2', 'Book 2', 'http://s/dl/2')]);
      expect(bar(), findsNothing);
    });

    testWidgets('D does nothing outside select mode', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('a new page drops the selection', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'), appKeys: true);
      await tester.tap(find.byTooltip(en.selectMode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Book 1'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pumpAndSettle();
      expect(badge('Book 1'), findsNothing);
    });
  });

  group('view keys', () {
    Future<void> key(WidgetTester tester, LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
    }

    SettingsState settings(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(FeedBrowserView).first)).read(settingsProvider);

    testWidgets('P switches paging, T labels, Z card size up, Shift+Z down', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed('$_books?page=1', 'All Books'));
      await key(tester, LogicalKeyboardKey.keyP);
      expect(find.text('Page 1 of 10'), findsOneWidget);
      await key(tester, LogicalKeyboardKey.keyP);
      expect(find.text('Page 1 of 10'), findsNothing);

      final labels = settings(tester).showLabels;
      await key(tester, LogicalKeyboardKey.keyT);
      expect(settings(tester).showLabels, !labels);

      expect(settings(tester).cardScale, 1.0);
      await key(tester, LogicalKeyboardKey.keyZ);
      expect(settings(tester).cardScale, 1.1);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await key(tester, LogicalKeyboardKey.keyZ);
      await key(tester, LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(settings(tester).cardScale, 0.9);
    });

    testWidgets('\\ collapses all sections then expands them; [ the first on screen', (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
      await key(tester, LogicalKeyboardKey.backslash);
      expect(find.text('All Books'), findsNothing);
      expect(find.text('Book 0'), findsNothing);
      await key(tester, LogicalKeyboardKey.backslash);
      expect(find.text('All Books'), findsOneWidget);
      expect(find.text('Book 0'), findsOneWidget);

      await key(tester, LogicalKeyboardKey.bracketLeft);
      expect(find.text('All Books'), findsNothing, reason: 'the navigation, first on screen, collapsed');
      expect(find.text('Book 0'), findsOneWidget);
    });

    testWidgets("[ and ] act on the cursor's section: ] follows its See All", (tester) async {
      await _pump(tester, sizes['tablet']!, _feed(_root, 'Home'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await key(tester, LogicalKeyboardKey.bracketRight);
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsOneWidget, reason: 'the navigation has no See All');

      // ] left cursor mode: back in on the navigation, then down to Latest.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await key(tester, LogicalKeyboardKey.bracketRight);
      expect(find.byType(FeedBrowserView, skipOffstage: false), findsNWidgets(2), reason: "Latest's See All");
    });
  });
}

/// Records the downloads started.
class _FakeDownloads extends DownloadManager {
  final List<(String, String, String)> started = [];

  @override
  Future<void> startDownload(String bookId, String title, String url, [Map<String, String>? headers]) async =>
      started.add((bookId, title, url));
}

/// A stand-in language for the catalog.
class _OtherLanguage extends AppLocalizationsEn {
  _OtherLanguage() : super('fr');
  @override
  String get feedFallbackBrowse => 'Parcourir';
}
