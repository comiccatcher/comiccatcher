// The catalog side of the detail page on the v2 data layer (Python
// feed_detail.py): the full manifest, the server's progress, carousels.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart' as core;
import 'package:comiccatcher_flutter/data/api/download_manager.dart';
import 'package:comiccatcher_flutter/data/api/progression_sync.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/book_card.dart';
import 'package:comiccatcher_flutter/ui/feed/feed_card.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:comiccatcher_flutter/ui/components/card_ribbon.dart';
import 'package:comiccatcher_flutter/ui/keys/page_keys.dart';
import 'package:comiccatcher_flutter/ui/keys/view_help.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:comiccatcher_flutter/ui/components/description_view.dart';
import 'package:comiccatcher_flutter/ui/screens/comic_detail_view.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

const _feedPage = 'http://s/opds/books';
const _manifest = 'http://s/opds/pubs/1';

/// Relative to the manifest; against the feed page it would be
/// http://s/opds/series/9.
const _series = 'http://s/opds/pubs/series/9';
const _seriesSize = 20;
const _divina = 'application/divina+json';

/// The series' book that streams.
const _streamingSagaBook = 1;

/// What the fake server reports as read (PUTs are ignored).
double _serverProgress = 0.5;

Map<String, dynamic> _feedCopy({bool withReadingOrder = false}) => {
      'metadata': {'title': 'Book 1', 'description': 'From the feed'},
      'links': [
        {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/1.cbz', 'type': 'application/vnd.comicbook+zip'},
        {'href': 'pubs/1', 'type': _divina},
      ],
      if (withReadingOrder) 'readingOrder': [{'href': '/p/1.jpg', 'type': 'image/jpeg'}],
    };

String _respond(Uri uri) => switch (uri.toString()) {
      _manifest => jsonEncode({
          'metadata': {
            'title': 'Book 1 Full',
            'belongsTo': {
              'series': [
                {'name': 'Saga', 'links': [{'href': 'series/9', 'type': 'application/opds+json'}]},
              ],
            },
          },
          'links': [
            {'rel': 'self', 'href': _manifest, 'type': _divina},
            {'rel': 'http://readium.org/rel/progression', 'href': 'prog'},
          ],
          'readingOrder': [
            for (var i = 0; i < 4; i++) {'href': '/p/$i.jpg', 'type': 'image/jpeg'},
          ],
        }),
      'http://s/opds/pubs/prog' => jsonEncode({'progression': _serverProgress}),
      // Readino: the description only in the manifest, as HTML.
      'http://s/opds/pubs/r1' => jsonEncode({
          'metadata': {
            'title': 'Constitution',
            'description': '<h4>Review</h4><p>From the <a href="/books/2">manifest</a>.</p>',
            'published': '2010-07-23T00:00:00+00:00',
          },
        }),
      _series => jsonEncode({
          'metadata': {'title': 'Saga'},
          'publications': [
            for (var i = 0; i < _seriesSize; i++)
              {
                'metadata': {
                  'title': 'Saga $i',
                  'identifier': 'saga-$i',
                  // A series whose name the title doesn't hold.
                  'belongsTo': {
                    'series': [
                      {'name': 'Tale', 'position': i},
                    ],
                  },
                },
                // Saga 0 has a cover (its quick details don't show it).
                if (i == 0) 'images': [
                  {'href': '/cover/s0.jpg', 'type': 'image/jpeg'},
                ],
                'links': [
                  {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/s$i.cbz', 'type': 'application/vnd.comicbook+zip'},
                  // One book of the series streams.
                  if (i == _streamingSagaBook) {'href': '/opds/pubs/s$i', 'type': _divina},
                ],
              },
          ],
        }),
      _ => '',
    };

class _Server implements HttpClientAdapter {
  final List<String> requested = [];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    if (o.method == 'PUT') return ResponseBody.fromString('', 204);
    requested.add(o.uri.toString());
    final text = _respond(o.uri);
    if (text.isEmpty) return ResponseBody.fromString('', 404);
    return ResponseBody.fromString(text, 200, headers: {
      Headers.contentTypeHeader: ['application/opds+json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

final _feed = Feed(
  id: 'f1',
  searchHistory: kEmptyJsonList,
  pinnedSearches: kEmptyJsonList,
  customHeaders: kEmptyJsonObject,
  collapsedGroups: kEmptyJsonList,
  labelFocus: kLabelFocusSent,
  layout: kCatalogLayoutCards,
  name: 'My Server',
  url: _feedPage,
  authType: 'none',
  verifySsl: true,
  pagingMode: 'scrolled',
  skipDetailView: false,
);

Future<_Server> _pump(
  WidgetTester tester,
  core.Publication? pub, {
  AppDatabase? database,
  Comic? local,
  List<FeedItem>? catalogShelf,
  List<Comic>? localShelf,
  double width = 1200,
  double height = 2400,
  DownloadManager? downloads,
  Feed? feed,
  Map<String, Object> prefs = const {},
}) async {
  _serverProgress = 0.5;
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await SharedPreferences.getInstance();
  final db = database ?? AppDatabase(NativeDatabase.memory());
  if (database == null) addTearDown(db.close);
  final server = _Server();
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      databaseProvider.overrideWithValue(db),
      // No platform folders in tests (no covers there).
      appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
      appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
      feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = server)),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = server)),
      progressionSyncForProvider.overrideWith((ref, auth) => ProgressionSync(Dio()..httpClientAdapter = server, 'test')),
      if (downloads != null) downloadManagerProvider.overrideWithValue(downloads),
    ],
    child: MaterialApp(
      home: local != null
          ? ComicDetailView(localComic: local, localShelf: localShelf)
          : ComicDetailView(catalogPublication: pub, baseUrl: _feedPage, feed: feed ?? _feed, catalogShelf: catalogShelf),
    ),
  ));
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  return server;
}

/// Leaves the page so its timers and requests end.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// A book with a download link and no manifest to replace it.
core.Publication _plainBook() => core.Publication.fromJson({
      'metadata': {'title': 'Plain', 'identifier': 'plain-1'},
      'links': [
        {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/plain.cbz', 'type': 'application/vnd.comicbook+zip'},
      ],
    })!;

/// Settles a few frames (the page loads over a fake network).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The detail page's scroll offset.
double _scrolled(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;

Future<Comic> _libraryComic(WidgetTester tester, AppDatabase db) async => (await tester.runAsync(() async {
      final id = await db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: '/books/a.cbz',
            fileMtime: 0,
            title: const Value('A'),
            pageCount: const Value(10),
          ));
      return (db.select(db.comics)..where((c) => c.id.equals(id))).getSingle();
    }))!;

void main() {
  group('keys', () {
    for (final key in [LogicalKeyboardKey.keyR, LogicalKeyboardKey.enter]) {
      testWidgets('${key.keyLabel} reads a catalog book that streams', (tester) async {
        await _pump(tester, core.Publication.fromJson(_feedCopy())!);
        await tester.sendKeyEvent(key);
        await _settle(tester);
        expect(find.byType(ReaderScreen), findsOneWidget);
        Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
        await _leave(tester);
      });
    }

    testWidgets("Label Focus Series: the reader's book (its top bar) is led by the series", (tester) async {
      await _pump(tester, core.Publication.fromJson(_feedCopy())!, feed: _feed.copyWith(labelFocus: kLabelFocusSeries));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await _settle(tester);
      final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
      expect((reader.book as StreamReaderBook).seriesFirst, isTrue);
      Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
      await _leave(tester);
    });

    testWidgets("the cover reads as Read does: a book whose pages are listed, with no manifest (OPDS 1.2's)", (tester) async {
      final pub = _feedCopy(withReadingOrder: true);
      (pub['links'] as List).removeWhere((l) => (l as Map)['type'] == _divina);
      await _pump(tester, core.Publication.fromJson(pub)!);
      await tester.tap(find.byKey(const Key('detail-cover')));
      await _settle(tester);
      expect(find.byType(ReaderScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
      await _leave(tester);
    });

    testWidgets('D downloads a catalog book, once', (tester) async {
      final dir = Directory.systemTemp.createTempSync('cc_detail_dl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final dio = Dio()..httpClientAdapter = _Server();
      final downloads = DownloadManager(dio: dio, downloadDirectory: dir.path);
      await _pump(tester, _plainBook(), downloads: downloads);
      expect(find.text('Download'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(downloads.tasks.values.single.url, 'http://s/dl/plain.cbz');
      // D again: still the one download (a book is downloaded once).
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(downloads.tasks, hasLength(1));
      await _leave(tester);
    });

    testWidgets("Download sends the feed's auth headers, as its other requests (stored credentials on a no-auth feed too)", (tester) async {
      final dir = Directory.systemTemp.createTempSync('cc_detail_dl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final downloads = DownloadManager(dio: Dio()..httpClientAdapter = _Server(), downloadDirectory: dir.path);
      // Not real credentials: a test value.
      final feed = _feed.copyWith(username: const Value('reader'), password: const Value('test-pass'));
      await _pump(tester, _plainBook(), downloads: downloads, feed: feed);
      await tester.tap(find.text('Download'));
      await _settle(tester);
      final task = downloads.tasks.values.single;
      expect(task.headers, feedHeaders(FeedAuth.fromFeed(feed)));
      expect(task.headers?[kHeaderAuthorization], startsWith('Basic '));
      await _leave(tester);
    });

    // Python feed_detail: FeedReconciler._find_acquisition_link, the
    // catalog's rule.
    testWidgets('a book that can only be bought or borrowed: Read and Download greyed out, and a note says why', (tester) async {
      final downloads = DownloadManager(dio: Dio()..httpClientAdapter = _Server(), downloadDirectory: '/nonexistent');
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'For sale', 'identifier': 'sale-1'},
        'links': [
          {'rel': 'http://opds-spec.org/acquisition/buy', 'href': '/buy/1', 'type': 'application/vnd.comicbook+zip'},
          {'rel': 'http://opds-spec.org/acquisition/borrow', 'href': '/borrow/1', 'type': 'application/vnd.comicbook+zip'},
        ],
      })!, downloads: downloads);
      // Python feed_detail: the buttons stay, disabled, with the reasons.
      for (final label in ['Read Now', 'Download']) {
        final button = tester.widget<ButtonStyleButton>(
            find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
        expect(button.onPressed, isNull, reason: label);
      }
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('acquisition-note'))).data,
        'Note: Page streaming not available • Borrowing not supported by app • Purchasing not supported by app',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(downloads.tasks, isEmpty);
      await _leave(tester);
    });

    testWidgets('only a format the app does not read: Download greyed out, the format named', (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'A novel', 'identifier': 'epub-1'},
        'links': [
          {'rel': 'http://opds-spec.org/acquisition/open-access', 'href': '/dl/1.epub', 'type': 'application/epub+zip'},
        ],
      })!);
      final download = tester.widget<ButtonStyleButton>(
          find.ancestor(of: find.text('Download'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
      expect(download.onPressed, isNull);
      expect(tester.widget<Text>(find.byKey(const ValueKey('acquisition-note'))).data,
          'Note: Page streaming not available • Format not supported by app: EPUB');
      await _leave(tester);
    });

    testWidgets("a description and date only in the manifest (Readino's feeds have none) are shown", (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'Constitution', 'identifier': 'r1'},
        'links': [
          {'rel': 'self', 'href': 'http://s/opds/pubs/r1', 'type': 'application/opds-publication+json'},
        ],
      })!);
      await _settle(tester);
      final shown = tester
          .widget<RichText>(find.descendant(of: find.byKey(const ValueKey('detail-description')), matching: find.byType(RichText)))
          .text
          .toPlainText();
      expect(shown, 'Review\n\nFrom the manifest.');
      // A relative link: against the manifest it came from.
      final runs = tester.widget<DescriptionView>(find.byKey(const ValueKey('detail-description'))).runs;
      expect(runs.where((r) => r.link != null).map((r) => r.link), ['http://s/books/2']);
      // The date too, month and year, though the feed gave none.
      expect(find.textContaining('July 2010', findRichText: true), findsOneWidget);
      await _leave(tester);
    });

    testWidgets('an HTML description (Readino) is shown formatted, cut with Show More', (tester) async {
      final para = 'The political book of the year, from the acclaimed founder of a center for politics. ' * 6;
      await _pump(tester, core.Publication.fromJson({
        'metadata': {
          'title': 'Constitution',
          'identifier': 'html-1',
          'description': '<h4>Review</h4>\n<p>A &amp; B.</p>\n<p>$para</p>',
        },
      })!);
      String shown() => tester
          .widget<RichText>(find.descendant(of: find.byKey(const ValueKey('detail-description')), matching: find.byType(RichText)))
          .text
          .toPlainText();
      expect(shown(), startsWith('Review\n\nA & B.\n\nThe political'));
      expect(shown(), isNot(contains('<')));
      expect(shown(), endsWith('...'));
      await tester.tap(find.text('Show More'));
      await tester.pump();
      expect(shown(), isNot(endsWith('...')));
      await _leave(tester);
    });

    testWidgets('only EPUB, with Allow non-comic downloads on: Download is offered (Python)', (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'A novel', 'identifier': 'epub-2'},
        'links': [
          {'rel': 'http://opds-spec.org/acquisition/open-access', 'href': '/dl/2.epub', 'type': 'application/epub+zip'},
        ],
      })!, prefs: {kSettingAllowNonComics: true});
      final download = tester.widget<ButtonStyleButton>(
          find.ancestor(of: find.text('Download'), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
      expect(download.onPressed, isNotNull);
      await _leave(tester);
    });

    testWidgets("Download takes the direct link of the preferred format, and shows that link's size", (tester) async {
      final dir = Directory.systemTemp.createTempSync('cc_detail_dl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final downloads = DownloadManager(dio: Dio()..httpClientAdapter = _Server(), downloadDirectory: dir.path);
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'Formats', 'identifier': 'formats-1'},
        'links': [
          {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/1.epub', 'type': 'application/epub+zip'},
          {'rel': 'http://opds-spec.org/acquisition/buy', 'href': '/buy/1.cbz', 'type': 'application/vnd.comicbook+zip'},
          {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/1.cbz', 'type': 'application/vnd.comicbook+zip', 'size': 2048},
        ],
      })!, downloads: downloads);
      expect(find.text('2.0 KB', findRichText: true), findsOneWidget, reason: 'Python format_file_size');
      await tester.tap(find.text('Download'));
      await _settle(tester);
      expect(downloads.tasks.values.single.url, 'http://s/dl/1.cbz');
      await _leave(tester);
    });

    testWidgets("a web address identifier is the Links row's first link (Python feed_detail)", (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'Identified', 'identifier': 'https://www.example.org/book/7'},
        'links': [
          {'rel': 'alternate', 'href': 'https://other.example.net/7', 'type': 'text/html'},
        ],
      })!);
      final labels = [
        for (final t in tester.widgetList<Text>(find.textContaining('example'))) t.data,
      ];
      expect(labels, ['example.org', 'other.example.net']);
      await _leave(tester);
    });

    testWidgets('an identifier that is not a web address is no link', (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'Plain id', 'identifier': 'urn:isbn:9780000000000'},
      })!);
      expect(find.text('Links:'), findsNothing);
      await _leave(tester);
    });

    testWidgets("an identifier that is the book's self link (Ubooquity's bare id, resolved) is no link", (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'Capes #014', 'identifier': 'http://u.local/opds/12985'},
        'links': [
          {'rel': 'self', 'href': 'http://u.local/opds/12985', 'type': 'application/atom+xml;type=entry'},
        ],
      })!);
      expect(find.text('Links:'), findsNothing);
      await _leave(tester);
    });

    testWidgets("a book's web link is resolved against the page, as Python's urljoin", (tester) async {
      await _pump(tester, core.Publication.fromJson({
        'metadata': {'title': 'Linked', 'identifier': 'linked-1'},
        'links': [
          {'rel': 'alternate', 'href': '/about/1', 'type': 'text/html'},
        ],
      })!);
      // Untitled, the pill is labelled with the link's host: the catalog's.
      expect(find.text(Uri.parse(_feedPage).host), findsOneWidget);
      await _leave(tester);
    });

    // Python _check_for_local_copy: get_comic_by_url.
    testWidgets('a comic with the same title is not its library copy: it is found by its download link', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() => db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: '/books/other.cbz',
            fileMtime: 0,
            title: const Value('Plain'),
            sourceUrl: const Value('http://s/dl/other.cbz'),
          )));
      await _pump(tester, _plainBook(), database: db);
      await _settle(tester);
      expect(find.text('Download'), findsOneWidget);
      await _leave(tester);
    });

    testWidgets("found by the feed copy's link when the loaded manifest has none; the page stays the catalog's", (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() => db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: '/books/1.cbz',
            fileMtime: 0,
            title: const Value('Book 1, the downloaded copy'),
            sourceUrl: const Value('http://s/dl/1.cbz'),
          )));
      await _pump(tester, core.Publication.fromJson(_feedCopy())!, database: db);
      await _settle(tester);
      // Still the catalog's page: its Read streams; the copy has a button
      // in Download's place.
      expect(find.text('File Path:'), findsNothing);
      expect(find.text('Download'), findsNothing);
      expect(find.text(en.detailReadLibraryCopy), findsOneWidget);

      await tester.tap(find.text(en.detailReadLibraryCopy));
      await _settle(tester);
      final local = tester.widget<ReaderScreen>(find.byType(ReaderScreen)).book;
      expect(local, isA<LocalReaderBook>().having((b) => b.comic.filePath, 'file', '/books/1.cbz'));
      Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
      await _settle(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await _settle(tester);
      expect(tester.widget<ReaderScreen>(find.byType(ReaderScreen)).book, isA<StreamReaderBook>(), reason: 'R streams, as the Read button');
      Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
      await _leave(tester);
    });

    testWidgets('D does nothing for a catalog book already in the library', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      // Downloaded from its link, under another title.
      await tester.runAsync(() => db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: '/books/plain.cbz',
            fileMtime: 0,
            title: const Value('Plain, the downloaded copy'),
            sourceUrl: const Value('http://s/dl/plain.cbz'),
          )));
      final dir = Directory.systemTemp.createTempSync('cc_detail_dl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final downloads = DownloadManager(dio: Dio()..httpClientAdapter = _Server(), downloadDirectory: dir.path);
      await _pump(tester, _plainBook(), database: db, downloads: downloads);
      await _settle(tester);
      expect(find.text('Download'), findsNothing, reason: 'Read Library Copy in its place');
      expect(find.text(en.detailReadLibraryCopy), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(downloads.tasks, isEmpty);
      await _leave(tester);
    });

    testWidgets('a library book: R reads it, D does nothing; the help says so', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final dir = Directory.systemTemp.createTempSync('cc_detail_dl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final downloads = DownloadManager(dio: Dio()..httpClientAdapter = _Server(), downloadDirectory: dir.path);
      await _pump(tester, null, database: db, local: await _libraryComic(tester, db), downloads: downloads);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
      await _settle(tester);
      expect(downloads.tasks, isEmpty);
      final help = tester.widget<ViewHelp>(find.byType(ViewHelp).first);
      expect(help.sections.single.$2.map((r) => r.$1), isNot(contains('D')));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await _settle(tester);
      expect(find.byType(ReaderScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
      await _leave(tester);
    });

    testWidgets('arrows, Page Down, End and Home scroll the page', (tester) async {
      await _pump(tester, core.Publication.fromJson(_feedCopy())!, height: 300);
      final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      final page = pos.viewportDimension * kScrollPageShare;
      expect(pos.maxScrollExtent, greaterThan(page + kScrollLineStep), reason: 'room for each key to show');
      Future<void> key(LogicalKeyboardKey k) async {
        await tester.sendKeyEvent(k);
        await tester.pumpAndSettle();
      }

      await key(LogicalKeyboardKey.arrowDown);
      expect(_scrolled(tester), kScrollLineStep);
      await key(LogicalKeyboardKey.arrowUp);
      expect(_scrolled(tester), 0);
      await key(LogicalKeyboardKey.pageDown);
      expect(_scrolled(tester), page);
      await key(LogicalKeyboardKey.end);
      expect(_scrolled(tester), pos.maxScrollExtent);
      await key(LogicalKeyboardKey.pageUp);
      expect(_scrolled(tester), pos.maxScrollExtent - page);
      await key(LogicalKeyboardKey.home);
      expect(_scrolled(tester), 0);
      await _leave(tester);
    });
  });

  group("a carousel card's quick details", () {
    Future<void> openFor(WidgetTester tester, String title, {bool longPress = false}) async {
      if (longPress) {
        await tester.longPress(find.text(title));
      } else {
        await tester.tap(find.text(title), buttons: kSecondaryButton);
      }
      await _settle(tester);
    }

    testWidgets('right-click: Details and Download, no Select; Read only for a book that streams', (tester) async {
      await _pump(tester, core.Publication.fromJson(_feedCopy())!);
      await openFor(tester, 'Saga 0');
      expect(tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover)).showCover, isFalse,
          reason: 'the card beside it shows the cover');
      expect(find.byTooltip('Details'), findsOneWidget);
      expect(find.byTooltip('Download'), findsOneWidget);
      expect(find.byTooltip('Select'), findsNothing);
      expect(find.byTooltip('Read'), findsNothing);
      await tester.tapAt(Offset.zero);
      await _settle(tester);
      await openFor(tester, 'Saga $_streamingSagaBook', longPress: true);
      expect(find.byTooltip('Read'), findsOneWidget, reason: 'a long press opens it too');
      await tester.tap(find.byTooltip('Read'));
      await _settle(tester);
      expect(find.byType(ReaderScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
      await _leave(tester);
    });
  });

  testWidgets("the series line: not when the title already says it; under a story's title", (tester) async {
    core.Publication book(String title) => core.Publication.fromJson({
          'metadata': {
            'title': title,
            'identifier': title,
            'belongsTo': {
              'series': [
                {'name': 'Night Owl', 'position': 7},
              ],
            },
          },
          'links': [
            {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/owl.cbz', 'type': 'application/vnd.comicbook+zip'},
          ],
        })!;
    await _pump(tester, book('Night Owl (2031) #007'));
    expect(find.text('Night Owl (2031) #007'), findsOneWidget);
    expect(find.text('Night Owl #7', findRichText: true), findsNothing, reason: 'the title says it');
    await _leave(tester);

    await _pump(tester, book('The Long Night'));
    expect(find.text('Night Owl #7', findRichText: true), findsOneWidget);
    await _leave(tester);
  });

  testWidgets("Label Focus Series: the series and number lead, the server's title under them; no series line",
      (tester) async {
    await _pump(
        tester,
        core.Publication.fromJson({
          'metadata': {
            'title': 'The Long Night',
            'identifier': 'owl-7',
            'belongsTo': {
              'series': [
                {'name': 'Night Owl', 'position': 7},
              ],
            },
          },
          'links': [
            {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/owl.cbz', 'type': 'application/vnd.comicbook+zip'},
          ],
        })!,
        feed: _feed.copyWith(labelFocus: kLabelFocusSeries));
    expect(find.text('Night Owl #7'), findsOneWidget, reason: 'the title');
    expect(find.text('The Long Night'), findsOneWidget, reason: 'under it');
    expect(find.text('Night Owl #7', findRichText: true), findsOneWidget, reason: 'no series line as well');
    await _leave(tester);
  });

  testWidgets("loads the full manifest, keeping the feed's description", (tester) async {
    final server = await _pump(tester, core.Publication.fromJson(_feedCopy())!);
    expect(server.requested, contains(_manifest));
    expect(find.text('Book 1 Full'), findsOneWidget);
    expect(find.textContaining('From the feed'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets("the manifest's links resolve against the manifest", (tester) async {
    final server = await _pump(tester, core.Publication.fromJson(_feedCopy())!);
    expect(server.requested, contains(_series));
    expect(server.requested, isNot(contains('http://s/opds/series/9')));
    await _leave(tester);
  });

  testWidgets("the server's progress shows as Resume", (tester) async {
    final server = await _pump(tester, core.Publication.fromJson(_feedCopy())!);
    expect(server.requested, contains('http://s/opds/pubs/prog'));
    expect(find.text('Resume'), findsOneWidget);
    await _leave(tester);
  });

  for (final width in [1200.0, 400.0]) {
    testWidgets('the progress bar runs under the cover, as wide as it (page $width wide)', (tester) async {
      await _pump(tester, core.Publication.fromJson(_feedCopy())!, width: width);
      final cover = tester.getRect(find.byKey(const ValueKey('detail-cover')));
      final bar = tester.getRect(find.byType(LinearProgressIndicator));
      expect(bar.width, closeTo(kDetailCoverWidth, 0.01));
      expect(bar.left, closeTo(cover.left, 0.01));
      expect(bar.bottom, closeTo(cover.bottom, 0.01));
      await _leave(tester);
    });
  }

  testWidgets('a publication with a reading order is not fetched again', (tester) async {
    final server = await _pump(tester, core.Publication.fromJson(_feedCopy(withReadingOrder: true))!);
    expect(server.requested, isNot(contains(_manifest)));
    expect(find.text('Book 1'), findsWidgets);
    await _leave(tester);
  });

  testWidgets("Label Focus Series: a carousel's cards and their quick details lead with the series", (tester) async {
    await _pump(tester, core.Publication.fromJson(_feedCopy())!, feed: _feed.copyWith(labelFocus: kLabelFocusSeries));
    expect(find.text('Tale #0', skipOffstage: false), findsOneWidget);
    expect(find.text('Saga 0', skipOffstage: false), findsNothing);
    await tester.tap(find.text('Tale #0'), buttons: kSecondaryButton);
    await _settle(tester);
    final popover = tester.widget<MiniDetailPopover>(find.byType(MiniDetailPopover));
    expect((popover.title, popover.subtitle), ('Tale #0', 'Saga 0'));
    await tester.tapAt(Offset.zero);
    await _leave(tester);
  });

  testWidgets("Show Labels: a carousel's cards carry labels as the catalog's do, their size fixed", (tester) async {
    Future<CardMetrics> cards(bool show) async {
      await _pump(tester, core.Publication.fromJson(_feedCopy())!, prefs: {kSettingShowLabels: show});
      final card = tester.widget<FeedCard>(find.byType(FeedCard, skipOffstage: false).first);
      await _leave(tester);
      return card.metrics;
    }

    final on = await cards(true);
    final off = await cards(false);
    expect((on.showLabels, off.showLabels), (true, false));
    expect(off.width, on.width, reason: 'the size fixed');
  });

  testWidgets("View Options on a book's page: only what changes it (labels, Label Focus), live", (tester) async {
    await _pump(tester, core.Publication.fromJson(_feedCopy())!);
    await tester.tap(find.byTooltip(en.browserViewOptions));
    await tester.pumpAndSettle();
    for (final shown in [en.viewShowLabels, en.libraryLabelFocus]) {
      expect(find.text(shown), findsOneWidget, reason: shown);
    }
    for (final gone in [en.viewCardSize, en.viewDisplay, en.viewLayout, en.catalogSkipDetail, en.viewShowPathBar]) {
      expect(find.text(gone), findsNothing, reason: '$gone (no path bar: this page has no trail)');
    }

    await tester.tap(find.text(en.viewShowLabels));
    await tester.pumpAndSettle();
    expect(tester.widget<FeedCard>(find.byType(FeedCard, skipOffstage: false).first).metrics.showLabels, isFalse);

    await tester.tap(find.text(en.libraryLabelFocus));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('setting-option-${en.librarySeries}')));
    await tester.pumpAndSettle();
    expect(tester.widget<FeedCard>(find.byType(FeedCard, skipOffstage: false).first).seriesFirst, isTrue,
        reason: 'the carousel follows at once');
    await _leave(tester);
  });

  testWidgets("View Options on a book's page: Label Focus greyed on an OPDS 1.2 catalog", (tester) async {
    await _pump(tester, core.Publication.fromJson(_feedCopy())!, feed: _feed.copyWith(feedKind: const Value(kFeedKindOpds12)));
    await tester.tap(find.byTooltip(en.browserViewOptions));
    await tester.pumpAndSettle();
    final line = tester.widget<ListTile>(find.ancestor(of: find.text(en.libraryLabelFocus), matching: find.byType(ListTile)));
    expect(line.enabled, isFalse);
    await _leave(tester);
  });

  testWidgets("a carousel shows the series' first 15 books; one opens its page", (tester) async {
    await _pump(tester, core.Publication.fromJson(_feedCopy())!);
    expect(find.text('Saga 0', skipOffstage: false), findsOneWidget);
    // Cards are built as they scroll into view: count the ribbon's items.
    expect(tester.widget<CardRibbon>(find.byType(CardRibbon)).itemCount, kDetailRibbonMaxItems);
    await tester.tap(find.text('Saga 0'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(ComicDetailView, skipOffstage: false), findsNWidgets(2));
    // The carousel's books are its shelf: the reader reads on through them.
    final opened = tester.widget<ComicDetailView>(find.byType(ComicDetailView, skipOffstage: false).last);
    expect(opened.catalogShelf!.map((it) => it.title), [for (var i = 0; i < kDetailRibbonMaxItems; i++) 'Saga $i']);
    await _leave(tester);
  });

  testWidgets("after reading, the server's progress is read again", (tester) async {
    await _pump(tester, core.Publication.fromJson(_feedCopy())!);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(ReaderScreen), findsOneWidget);
    _serverProgress = 1.0; // finished meanwhile (here, or on another device)
    Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Read Again'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets("a library comic shows the reader's saved progress on return", (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final comic = (await tester.runAsync(() async {
      final id = await db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: '/books/a.cbz',
            fileMtime: 0,
            title: const Value('A'),
            pageCount: const Value(10),
          ));
      return (db.select(db.comics)..where((c) => c.id.equals(id))).getSingle();
    }))!;
    await _pump(tester, null, database: db, local: comic);
    expect(find.text('Read Now'), findsOneWidget);
    // What the reader saves when it closes.
    await tester.runAsync(() => (db.update(db.comics)..where((c) => c.id.equals(comic.id)))
        .write(const ComicsCompanion(currentPage: Value(5))));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Resume'), findsOneWidget);
    await _leave(tester);
  });

  testWidgets('the reader gets the section as its shelf; the page follows it to another book', (tester) async {
    core.Publication other(int n) => core.Publication.fromJson({
          'metadata': {'title': 'Book $n', 'description': 'About $n'},
          'links': [
            {'href': 'pubs/$n', 'type': _divina},
          ],
        })!;
    final opened = core.Publication.fromJson(_feedCopy())!;
    FeedItem item(String title, core.Publication pub) =>
        FeedItem(type: ItemType.book, title: title, identifier: title, rawPub: pub, coverUrl: 'http://s/c/$title.jpg');
    await _pump(tester, opened, catalogShelf: [item('Book 0', other(0)), item('Book 1', opened), item('Book 2', other(2))]);

    await tester.tap(find.text('Resume'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
    expect(reader.shelfIndex, 1);
    expect(reader.shelf!.length, 3);
    final next = reader.shelf!.bookAt(2);
    expect(next.title, 'Book 2');
    expect(next.cover, isA<RemoteBookCover>().having((c) => c.url, 'url', 'http://s/c/Book 2.jpg'));
    final book = next.book() as StreamReaderBook;
    expect(book.manifestUrl, 'http://s/opds/pubs/2');
    expect(book.info.data['summary'], 'About 2');
    // Its info upgrades from the manifest as it opens.
    expect(book.feedCopy?.metadata?.title, 'Book 2');
    // The open book's info is the loaded manifest's.
    expect(reader.book.info.data['title'], 'Book 1 Full');

    // The reader moves on to Book 2; back on the page, it is Book 2's.
    reader.onShelfMove!(2, book);
    Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Book 2'), findsWidgets);
    expect(find.text('Book 1 Full'), findsNothing);
    await _leave(tester);
  });

  testWidgets('a library comic: the shelf is its list; the page follows the reader', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final comics = (await tester.runAsync(() async {
      for (final (path, series) in [('test/fixtures/reader_book.cbz', 'Alpha'), ('/books/b.cbz', 'Beta')]) {
        await db.into(db.comics).insert(ComicsCompanion.insert(
              filePath: path,
              fileMtime: 0,
              series: Value(series),
              issue: const Value('1'),
              pageCount: const Value(6),
            ));
      }
      return db.select(db.comics).get();
    }))!;
    await _pump(tester, null, database: db, local: comics[0], localShelf: comics);
    expect(find.text('Alpha #1'), findsWidgets);
    await tester.tap(find.text('Read Now'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final reader = tester.widget<ReaderScreen>(find.byType(ReaderScreen));
    expect(reader.shelfIndex, 0);
    expect(reader.shelf!.bookAt(1).title, 'Beta #1');
    expect(reader.shelf!.bookAt(1).cover, isA<LocalBookCover>());

    reader.onShelfMove!(1, reader.shelf!.bookAt(1).book());
    Navigator.of(tester.element(find.byType(ReaderScreen))).pop();
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Beta #1'), findsWidgets);
    expect(find.text('Alpha #1'), findsNothing);
    await _leave(tester);
  });
}
