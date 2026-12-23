// The catalog side of the detail page on the v2 data layer (Python
// feed_detail.py): the full manifest, the server's progress, carousels.

import 'dart:convert';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart' as core;
import 'package:comiccatcher_flutter/data/api/progression_sync.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_providers.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:comiccatcher_flutter/ui/components/card_ribbon.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:comiccatcher_flutter/ui/screens/comic_detail_view.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _feedPage = 'http://s/opds/books';
const _manifest = 'http://s/opds/pubs/1';

/// Relative to the manifest; against the feed page it would be
/// http://s/opds/series/9.
const _series = 'http://s/opds/pubs/series/9';
const _seriesSize = 20;
const _divina = 'application/divina+json';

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
      _series => jsonEncode({
          'metadata': {'title': 'Saga'},
          'publications': [
            for (var i = 0; i < _seriesSize; i++)
              {
                'metadata': {'title': 'Saga $i', 'identifier': 'saga-$i'},
                'links': [
                  {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/s$i.cbz', 'type': 'application/vnd.comicbook+zip'},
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
}) async {
  _serverProgress = 0.5;
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = database ?? AppDatabase(NativeDatabase.memory());
  if (database == null) addTearDown(db.close);
  final server = _Server();
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      // No platform folders in tests (no covers there).
      appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
      feedLoaderProvider.overrideWith((ref, auth) => FeedLoader(Dio()..httpClientAdapter = server)),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio()..httpClientAdapter = server)),
      progressionSyncForProvider.overrideWith((ref, auth) => ProgressionSync(Dio()..httpClientAdapter = server, 'test')),
    ],
    child: MaterialApp(
      home: local != null
          ? ComicDetailView(localComic: local, localShelf: localShelf)
          : ComicDetailView(catalogPublication: pub, baseUrl: _feedPage, feed: _feed, catalogShelf: catalogShelf),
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

void main() {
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
