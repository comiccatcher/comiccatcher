// Streamed books open through the same ReaderBook interface as local ones.
// A small local HTTP server stands in for an OPDS server. Plain tests, not
// widget tests: the widget-test binding answers every HTTP request with 400.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/opds/models.dart' as core;
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/feed/feed_reconciler.dart';
import 'package:comiccatcher_flutter/data/reader/catalog_books.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:comiccatcher_flutter/data/reader/stream_page_source.dart';
import 'package:flutter_test/flutter_test.dart';

/// 1×1 PNG.
final List<int> kPng = base64.decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');

const String kProgRel = 'http://www.cantook.com/api/progression';

class FakeServer {
  late HttpServer server;
  final requests = <String>[];
  final puts = <Map<String, dynamic>>[];
  Map<String, dynamic>? progression;
  int pages = 3;

  String get base => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      requests.add('${req.method} ${req.uri.path}');
      final res = req.response;
      switch (req.uri.path) {
        case '/opds/manifest.json':
          res.headers.contentType = ContentType('application', 'divina+json');
          res.write(jsonEncode({
            'metadata': {'title': 'Streamed', 'description': 'The full summary', 'publisher': 'Full Pub'},
            'links': [
              {'rel': kProgRel, 'href': '/opds/progress'},
            ],
            'readingOrder': [
              for (var i = 0; i < pages; i++) {'href': '/opds/page/$i', 'type': 'image/png'},
            ],
          }));
        case '/opds/progress' when req.method == 'GET':
          if (progression == null) {
            res.statusCode = 404;
          } else {
            res.headers.contentType = ContentType.json;
            res.write(jsonEncode(progression));
          }
        case '/opds/progress' when req.method == 'PUT':
          puts.add(jsonDecode(await utf8.decodeStream(req)) as Map<String, dynamic>);
          res.statusCode = 204;
        default:
          if (req.uri.path.startsWith('/opds/page/')) {
            res.headers.contentType = ContentType('image', 'png');
            res.add(kPng);
          } else {
            res.statusCode = 404;
          }
      }
      await res.close();
    });
  }

  Future<void> stop() => server.close(force: true);
}

void main() {
  late FakeServer s;
  setUp(() async {
    s = FakeServer();
    await s.start();
  });
  tearDown(() => s.stop());

  StreamReaderBook book({core.Publication? pub, String? manifest, BookInfo info = const BookInfo({}), core.Publication? feedCopy}) =>
      StreamReaderBook(
        publication: pub ?? const core.Publication(metadata: core.Metadata(title: 'Streamed')),
        manifestUrl: manifest ?? '${s.base}/opds/manifest.json',
        feedUrl: '${s.base}/opds/catalog/',
        auth: const FeedAuth(),
        deviceId: '0123456789abcdef',
        info: info,
        feedCopy: feedCopy,
      );

  group("the catalog's Label Focus is Series", () {
    final pub = core.Publication.fromJson({
      'metadata': {
        'title': 'The Long Night',
        'subtitle': 'Part One',
        'belongsTo': {
          'series': [
            {'name': 'Night Owl', 'position': 7},
          ],
        },
      },
    })!;
    final item = FeedItem(type: ItemType.book, title: 'The Long Night', identifier: 'owl-7', rawPub: pub);
    const base = 'http://s/opds/';
    test("a streamed book: the series and number as its title, the server's title and subtitle under them", () {
      final b = catalogStreamBook(item, base, auth: const FeedAuth(), deviceId: 'd', seriesFirst: true);
      expect(b.title, 'Night Owl #7');
      expect(b.subtitle, 'The Long Night · Part One', reason: 'one line');
    });
    test("Server's Title: the server's title; under it its subtitle, then the series and number", () {
      final sent = catalogStreamBook(item, base, auth: const FeedAuth(), deviceId: 'd');
      expect(sent.title, 'The Long Night');
      expect(sent.subtitle, 'Part One · Night Owl #7');
    });
    test("a shelf book's name, and the book it opens", () {
      final shelf = catalogReaderShelf([item], base, auth: const FeedAuth(), deviceId: 'd', seriesFirst: true);
      expect(shelf.bookAt(0).title, 'Night Owl #7');
      expect(shelf.bookAt(0).book().title, 'Night Owl #7');
    });
  });

  group("a list row's two lines (catalogBookLines)", () {
    // As the catalog makes them (its card line, "#7", is no subtitle).
    FeedItem item({String? subtitle}) => FeedReconciler.pubToItem(
        core.Publication.fromJson({
          'metadata': {
            'title': 'The Long Night',
            'identifier': 'owl-7',
            'subtitle': ?subtitle,
            'belongsTo': {
              'series': [
                {'name': 'Night Owl', 'position': 7},
              ],
            },
          },
        })!,
        'http://s/opds/');
    test("Series: the series and number, the server's title (and subtitle) under them", () {
      expect(catalogBookLines(item(), seriesFirst: true), (title: 'Night Owl #7', line: 'The Long Night'));
      expect(catalogBookLines(item(subtitle: 'Part One'), seriesFirst: true),
          (title: 'Night Owl #7', line: 'The Long Night · Part One'));
    });
    test("Server's Title: the title, then its subtitle and series under it (the number once)", () {
      expect(catalogBookLines(item(), seriesFirst: false), (title: 'The Long Night', line: 'Night Owl #7'));
      expect(catalogBookLines(item(subtitle: 'Part One'), seriesFirst: false),
          (title: 'The Long Night', line: 'Part One · Night Owl #7'));
    });
    test('no subtitle or series: no line', () {
      expect(catalogBookLines(FeedItem(type: ItemType.book, title: 'Dusk', identifier: 'd'), seriesFirst: true),
          (title: 'Dusk', line: null));
    });
  });

  group("Server's Title: a streamed book's subtitle", () {
    StreamReaderBook sent(Map<String, Object> metadata) => catalogStreamBook(
        FeedItem(
            type: ItemType.book,
            title: '${metadata['title']}',
            identifier: 'x',
            rawPub: core.Publication.fromJson({'metadata': metadata})!),
        'http://s/opds/',
        auth: const FeedAuth(),
        deviceId: 'd');
    const owl = {
      'series': [
        {'name': 'Night Owl', 'position': 7},
      ],
    };
    test('the series and number alone, without a subtitle', () {
      expect(sent({'title': 'The Long Night', 'belongsTo': owl}).subtitle, 'Night Owl #7');
    });
    test('the subtitle alone when the title names the series', () {
      expect(sent({'title': 'Night Owl (2031) #007', 'subtitle': 'The Long Night', 'belongsTo': owl}).subtitle,
          'The Long Night');
    });
    test('none without a series or a subtitle', () {
      expect(sent({'title': 'The Long Night'}).subtitle, isNull);
    });
  });

  test("opening upgrades the feed copy's info from the manifest; the cover stays", () async {
    final copy = core.Publication.fromJson({
      'metadata': {'title': 'Streamed', 'description': 'A short blurb'},
    })!;
    const cover = RemoteBookCover('http://s/c.jpg', FeedAuth());
    final b = book(info: const BookInfo({'summary': 'A short blurb'}, cover), feedCopy: copy);
    expect(b.info.data['summary'], 'A short blurb');
    await b.open();
    expect(b.info.data['summary'], 'The full summary');
    expect(b.info.data['publisher'], 'Full Pub');
    expect(b.info.cover, same(cover));
  });

  test('without the feed copy the info is left as given', () async {
    final b = book(info: const BookInfo({'summary': 'As given'}));
    await b.open();
    expect(b.info.data['summary'], 'As given');
  });

  test('opens from the manifest, resumes at the server position, streams pages', () async {
    s.progression = {
      'locator': {
        'locations': {'position': 2, 'progression': 0.5},
      },
    };
    final b = book();
    final opened = await b.open();
    expect(opened.source, isA<StreamPageSource>());
    expect(opened.source.pageCount, 3);
    expect(opened.startIndex, 1, reason: 'position 2 is page index 1');
    expect(b.title, 'Streamed');

    final p = await opened.source.page(2);
    expect((p.width, p.height), (1, 1));
    expect(s.requests, contains('GET /opds/page/2'));

    // Progress goes back to the server (after the sync debounce).
    b.savePosition(2, 3);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    expect(s.puts, hasLength(1));
    final loc = s.puts.single['locator']['locations'] as Map<String, dynamic>;
    expect(loc['position'], 3);
    expect(loc['progression'], 1.0);
  });

  test('falls back to the progression fraction without a position', () async {
    s.pages = 10;
    s.progression = {'progression': 0.55};
    final opened = await book().open();
    expect(opened.startIndex, 5); // int(0.55 * 10)
  });

  test('a reading order in the publication (OPDS 1.2 / PSE) is used as is', () async {
    final pub = core.Publication(
      metadata: const core.Metadata(title: 'PSE'),
      readingOrder: [
        for (var i = 0; i < 4; i++) core.Link(href: '${s.base}/opds/page/$i', type: 'image/png'),
      ],
    );
    final opened = await book(pub: pub).open();
    expect(opened.source.pageCount, 4);
    expect(opened.startIndex, 0);
    expect(s.requests.where((r) => r.contains('manifest')), isEmpty);
  });

  test('no pages is a readable error', () async {
    s.pages = 0;
    await expectLater(book().open(), throwsA(isA<ReaderBookException>()));
  });
}
