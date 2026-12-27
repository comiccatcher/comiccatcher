import 'dart:convert';

import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/components/selection_bar.dart' show kSelectModeLabel;
import 'package:comiccatcher_flutter/ui/components/tab_navigator.dart';
import 'package:comiccatcher_flutter/ui/feed/browse_trail.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_space.dart';
import 'package:comiccatcher_flutter/ui/keys/app_keys.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart' show navIndexProvider;
import 'package:comiccatcher_flutter/ui/screens/search_root_view.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _root = 'http://s/opds';
const _sub = 'http://s/opds/sub';
const _search = 'http://s/opds/search';
const _feedsTitle = 'The feeds';
const _query = 'batman';

/// A catalog: its first page links to Sub, and (with [searchable]) gives a
/// search template; a search's page lists what it was asked.
class _Server implements HttpClientAdapter {
  final bool searchable;
  final List<String> requested = [];
  _Server({this.searchable = true});

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    final url = o.uri.toString();
    requested.add(url);
    if (o.uri.path.startsWith('/cover')) return ResponseBody.fromString('', 404);
    final Map<String, dynamic> page;
    if (url.startsWith(_search)) {
      page = {
        'metadata': {'title': 'Results'},
        'publications': [
          {
            'metadata': {'title': 'Found ${o.uri.queryParameters['query']}', 'identifier': 'r1'},
            'links': [],
          },
        ],
      };
    } else if (url == _sub) {
      page = {
        'metadata': {'title': 'Sub page'},
        'navigation': [
          {'href': _root, 'title': 'Back home', 'type': 'application/opds+json'},
        ],
      };
    } else {
      page = {
        'metadata': {'title': 'Home'},
        'links': [
          if (searchable) {'rel': 'search', 'href': '/opds/search{?query}', 'type': 'application/opds+json', 'templated': true},
        ],
        'navigation': [
          {'href': _sub, 'title': 'Go to Sub', 'type': 'application/opds+json'},
        ],
      };
    }
    return ResponseBody.fromString(jsonEncode(page), 200, headers: {
      Headers.contentTypeHeader: ['application/opds+json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

final Feed _feed = Feed(
  id: 'f1',
  name: 'Codex',
  url: _root,
  authType: 'none',
  verifySsl: true,
  pagingMode: 'scrolled',
  skipDetailView: false,
  searchHistory: kEmptyJsonList,
  pinnedSearches: kEmptyJsonList,
  customHeaders: kEmptyJsonObject,
);

late AppDatabase _db;

/// The feed list, with the catalog [FeedSpace] opened over it, in a tab's
/// navigator as the shell has it (with the app's keys).
Future<_Server> _pump(WidgetTester tester, {Size size = const Size(1600, 1000), bool searchable = true}) async {
  final navigator = GlobalKey<NavigatorState>();
  SharedPreferences.setMockInitialValues({});
  _db = AppDatabase(NativeDatabase.memory());
  addTearDown(_db.close);
  await tester.runAsync(() => _db.upsertFeed(_feed.toCompanion(true)));
  final prefs = await SharedPreferences.getInstance();
  final server = _Server(searchable: searchable);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(_db),
      feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = server)),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = server)),
      navIndexProvider.overrideWith((ref) => kCatalogsSection),
    ],
    child: MaterialApp(
      navigatorKey: navigator,
      builder: (context, child) => AppKeys(navigatorKey: navigator, child: child!),
      home: TabNavigator(
        section: kCatalogsSection,
        navigatorKey: GlobalKey<NavigatorState>(),
        first: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FeedSpace(feed: _feed))),
            child: const Text(_feedsTitle),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text(_feedsTitle));
  await tester.pumpAndSettle();
  return server;
}

/// The catalog's own PopScope (around its tabs' pages).
PopScope _spacePopScope(WidgetTester tester) => tester.widget<PopScope>(find.byWidgetPredicate(
    (w) => w is PopScope && w.child is IndexedStack));

/// The tab button labelled [label].
Finder _tab(String label) => find.descendant(of: find.byType(FeedTabs), matching: find.text(label));

/// The header's search icon, on the page shown.
Finder get _searchIcon =>
    find.descendant(of: find.byType(AppBar), matching: find.byTooltip(kSearchActionTooltip)).hitTestable();

/// To Search: its tab, or (before the tabs show) the header's search icon,
/// else /.
Future<void> _toSearch(WidgetTester tester) async {
  if (_tab(kSearchTabLabel).evaluate().isNotEmpty) return _tap(tester, _tab(kSearchTabLabel));
  final icon = _searchIcon;
  if (icon.evaluate().isNotEmpty) return _tap(tester, icon.first);
  return _key(tester, LogicalKeyboardKey.slash);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key, {bool control = false}) async {
  if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

/// Searches for [q] from the search page: typed, then Enter.
Future<void> _searchFor(WidgetTester tester, String q) async {
  await tester.enterText(find.byType(TextField), q);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  // The history is stored (real IO) before the results open.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pumpAndSettle();
}

/// The focus node's label (the search page's are its box and its lists).
String? _focused() => FocusManager.instance.primaryFocus?.debugLabel;
const _searchBox = 'search box';

/// The breadcrumb row shown (the hidden tab's takes no taps): its icons'
/// names, and its texts.
Finder _inCrumbs(Type t) => find.descendant(of: find.byType(BreadcrumbBar), matching: find.byType(t)).hitTestable();
List<String> _crumbIcons(WidgetTester tester) => tester.widgetList<AppIcon>(_inCrumbs(AppIcon)).map((i) => i.name).toList();
List<String> _crumbTexts(WidgetTester tester) => tester.widgetList<Text>(_inCrumbs(Text)).map((t) => t.data ?? '').toList();

Future<List<String>> _history() async => (await _db.searchListsOf(_feed.id)).history;

void main() {
  const sizes = {'phone': Size(390, 844), 'desktop': Size(1600, 1000)};

  for (final e in sizes.entries) {
    testWidgets("a catalog's search icon shows the Browse and Search tabs, on Search (${e.key})", (tester) async {
      await _pump(tester, size: e.value);
      expect(find.byType(FeedTabs), findsNothing, reason: 'no tabs until Search is opened');
      expect(find.text('Go to Sub'), findsOneWidget);
      await _tap(tester, find.byTooltip(kSearchActionTooltip));
      expect(_tab(kBrowseTabLabel), findsOneWidget);
      expect(_tab(kSearchTabLabel), findsOneWidget);
      expect(find.text(kSearchPageTitle), findsOneWidget);
      expect(find.text(kHistoryTitle), findsOneWidget);
      expect(find.text(kFavoritesTitle), findsOneWidget);
      // The search button: its icon alone, named by its tooltip.
      expect(find.descendant(of: find.byType(ElevatedButton), matching: find.byType(Text)), findsNothing);
      expect(find.byTooltip(kSearchButtonLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(_searchIcon, findsNothing, reason: "not on Search's pages");
      // The tabs stay, back on Browse, and so does Browse's icon.
      await _tap(tester, _tab(kBrowseTabLabel));
      expect(_tab(kBrowseTabLabel).hitTestable(), findsOneWidget);
      expect(_searchIcon, findsOneWidget);
    });
  }

  testWidgets("closing the tabs hides them, on Browse; the search icon brings Search back as it was", (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Go to Sub'));
    await _toSearch(tester);
    await _searchFor(tester, _query);
    await _tap(tester, find.byTooltip(kCloseTabsTooltip));
    expect(find.byType(FeedTabs), findsNothing);
    expect(find.text('Back home'), findsOneWidget, reason: 'Browse, as it was');
    await _tap(tester, _searchIcon);
    expect(_tab(kSearchTabLabel), findsOneWidget);
    expect(find.text('Found $_query'), findsOneWidget, reason: 'Search kept its results');
  });

  testWidgets('the tabs go when the catalog is left', (tester) async {
    await _pump(tester);
    await _toSearch(tester);
    await _key(tester, LogicalKeyboardKey.escape);
    FocusManager.instance.primaryFocus?.unfocus();
    await _key(tester, LogicalKeyboardKey.escape);
    await _key(tester, LogicalKeyboardKey.escape);
    await _tap(tester, find.text(_feedsTitle));
    expect(find.byType(FeedTabs), findsNothing);
    expect(find.byTooltip(kSearchActionTooltip), findsOneWidget);
  });

  testWidgets('a catalog without search has no search icon', (tester) async {
    await _pump(tester, searchable: false);
    expect(find.text('Go to Sub'), findsOneWidget);
    expect(find.byTooltip(kSearchActionTooltip), findsNothing);
  });

  testWidgets('a search opens its results in Search, and goes into the history first', (tester) async {
    final server = await _pump(tester);
    await _toSearch(tester);
    await _searchFor(tester, 'old');
    expect(server.requested, contains('$_search?query=old'));
    await _key(tester, LogicalKeyboardKey.escape);
    await _searchFor(tester, _query);
    expect(find.text('Found $_query'), findsOneWidget);
    expect(find.text("'$_query'"), findsWidgets, reason: 'the results crumb');
    expect(await tester.runAsync(_history), [_query, 'old']);
    // Back on the search page, the history lists both (a star each).
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byTooltip(kPinTooltip), findsNWidgets(2));
    expect(find.text(kClearHistoryLabel), findsOneWidget);
  });

  testWidgets('each tab keeps its pages while the other is shown', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Go to Sub'));
    expect(find.text('Back home'), findsOneWidget);
    await _toSearch(tester);
    await _searchFor(tester, _query);
    await _tap(tester, _tab(kBrowseTabLabel));
    expect(find.text('Back home'), findsOneWidget, reason: 'Browse is still on Sub');
    await _toSearch(tester);
    expect(find.text('Found $_query'), findsOneWidget, reason: 'Search is still on the results');
  });

  testWidgets("each tree's crumbs start at its own root: Home in Browse, Search in Search", (tester) async {
    await _pump(tester);
    expect(_crumbIcons(tester).first, kCrumbHomeIcon);
    expect(_crumbTexts(tester), [kCrumbHomeLabel]);
    await _toSearch(tester);
    expect(_crumbIcons(tester), [kSearchTabIcon]);
    expect(_crumbTexts(tester), [kSearchTabLabel]);
    await _searchFor(tester, _query);
    expect(_crumbIcons(tester), [kSearchTabIcon, kSearchTabIcon], reason: 'the root, then the results');
    expect(_crumbTexts(tester), [">", "'$_query'"], reason: 'the search icon, then the query');
    await _tap(tester, find.byTooltip('Jump back to Start'));
    expect(find.text(kSearchPageTitle), findsOneWidget, reason: 'the root crumb goes to Search, not Browse');
  });

  testWidgets('tapping the tab shown returns it to its start', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Go to Sub'));
    await _toSearch(tester);
    await _tap(tester, _tab(kBrowseTabLabel));
    expect(find.text('Back home'), findsOneWidget, reason: 'switching keeps the page');
    await _tap(tester, _tab(kBrowseTabLabel));
    expect(find.text('Go to Sub'), findsOneWidget);
    expect(find.text('Back home'), findsNothing);
  });

  testWidgets('Esc: back within the tab, then from Search to Browse, then out of the catalog', (tester) async {
    await _pump(tester);
    await _toSearch(tester);
    await _searchFor(tester, _query);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text(kSearchPageTitle), findsOneWidget);
    // The box has focus: Esc from the page, as the app routes it.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.text('Go to Sub'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(FeedSpace), findsNothing);
    expect(find.text(_feedsTitle), findsOneWidget);
  });

  testWidgets("the system back (Android's gesture) goes back the same way", (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Go to Sub'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Go to Sub'), findsOneWidget, reason: 'back to the first page, still in the catalog');
    await _toSearch(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Go to Sub'), findsOneWidget, reason: 'from Search to Browse');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FeedSpace), findsNothing);
  });

  testWidgets("the system back, as Esc, leaves select mode first", (tester) async {
    await _pump(tester);
    await _tap(tester, find.byTooltip(kSelectModeLabel));
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('selection-bar')), findsNothing);
    expect(find.text('Go to Sub'), findsOneWidget, reason: 'still in the catalog');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FeedSpace), findsNothing);
  });

  testWidgets("iOS: the edge swipe leaves the catalog from its first page, not in select mode", (tester) async {
    await _pump(tester);
    Future<void> swipe() async {
      await tester.dragFrom(const Offset(5, 500), const Offset(1200, 0));
      await tester.pumpAndSettle();
    }

    await _tap(tester, find.text('Go to Sub'));
    expect(find.text('Back home'), findsOneWidget);
    await swipe();
    expect(find.text('Back home'), findsNothing, reason: 'a page in: back to the first page');
    await _tap(tester, find.byTooltip(kSelectModeLabel));
    await swipe();
    expect(find.byKey(const ValueKey('selection-bar')), findsOneWidget, reason: 'select mode: no swipe');
    await _tap(tester, find.byTooltip(kSelectModeLabel));
    expect(_spacePopScope(tester).canPop, isTrue);
    await swipe();
    expect(find.byType(FeedSpace), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets("elsewhere the catalog's first page holds back for itself", (tester) async {
    await _pump(tester);
    expect(_spacePopScope(tester).canPop, isFalse);
  });

  testWidgets("the first page's back arrow leaves the catalog; Search's goes to Browse", (tester) async {
    await _pump(tester);
    await _toSearch(tester);
    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Go to Sub'), findsOneWidget);
    await _tap(tester, find.byTooltip('Back'));
    expect(find.byType(FeedSpace), findsNothing);
  });

  testWidgets('/ switches to Search; Ctrl+B to Browse', (tester) async {
    await _pump(tester);
    await _key(tester, LogicalKeyboardKey.slash);
    expect(find.text(kSearchPageTitle), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.keyB, control: true);
    expect(find.text('Go to Sub'), findsOneWidget);
  });

  testWidgets("the header from Search: Browse's first page, Search back to its start", (tester) async {
    final server = await _pump(tester);
    await _tap(tester, find.text('Go to Sub'));
    await _toSearch(tester);
    await _searchFor(tester, _query);
    final before = server.requested.where((u) => u == _root).length;
    await _tap(tester, find.byKey(const Key('catalog-header')).hitTestable().first);
    expect(find.text('Go to Sub'), findsOneWidget);
    expect(server.requested.where((u) => u == _root).length, before + 1, reason: 'reloaded, as Python');
    await _toSearch(tester);
    expect(find.text(kSearchPageTitle), findsOneWidget);
  });

  testWidgets('a catalog without search says so; the query is still kept', (tester) async {
    await _pump(tester, searchable: false);
    await _toSearch(tester);
    await _searchFor(tester, _query);
    expect(find.text(kSearchUnsupported), findsOneWidget);
    expect(await tester.runAsync(_history), [_query]);
  });

  testWidgets('History: pin, remove, clear; the lists are the feed\'s', (tester) async {
    await _pump(tester);
    await tester.runAsync(() => _db.setSearchLists(_feed.id, history: ['a', 'b'], pinned: ['p']));
    await _toSearch(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
    expect(find.text('p'), findsOneWidget);
    // Pin b, then remove a, then clear the history.
    await _tap(tester, find.byTooltip(kPinTooltip).at(1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect((await tester.runAsync(() => _db.searchListsOf(_feed.id)))!.pinned, ['p', 'b']);
    await _tap(tester, find.byTooltip(kRemoveTooltip).first);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(await tester.runAsync(_history), ['b']);
    await _tap(tester, find.text(kClearHistoryLabel));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(await tester.runAsync(_history), isEmpty);
    expect(find.text(kClearHistoryLabel), findsNothing);
    expect((await tester.runAsync(() => _db.searchListsOf(_feed.id)))!.pinned, ['p', 'b']);
  });

  // Python on_manual_refresh: the search root's lists read again.
  testWidgets('F5 reads the lists again', (tester) async {
    await _pump(tester);
    await tester.runAsync(() => _db.setSearchLists(_feed.id, history: ['a']));
    await _toSearch(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
    // Changed elsewhere (another window, another device's sync).
    await tester.runAsync(() => _db.setSearchLists(_feed.id, history: ['c'], pinned: ['p']));
    await tester.pumpAndSettle();
    expect(find.text('c'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('c'), findsOneWidget);
    expect(find.text('p'), findsOneWidget);
    expect(find.text('a'), findsNothing);
  });

  testWidgets('keys: Down into History, P pins, Right to Favorites, D removes, Up to the box', (tester) async {
    await _pump(tester);
    await tester.runAsync(() => _db.setSearchLists(_feed.id, history: ['a', 'b']));
    await _toSearch(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    await _tap(tester, find.byType(TextField));
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    await _key(tester, LogicalKeyboardKey.keyP);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect((await tester.runAsync(() => _db.searchListsOf(_feed.id)))!.pinned, ['b']);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.keyD);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect((await tester.runAsync(() => _db.searchListsOf(_feed.id)))!.pinned, isEmpty);
    // Favorites is empty now: back in the box.
    expect(_focused(), _searchBox);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(_focused(), isNot(_searchBox));
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(_focused(), _searchBox);
  });
}
