// Tests for data/feed/feed_session.dart against a fake paged OPDS server.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/core/paging/page_fetch.dart';
import 'package:comiccatcher_flutter/core/feed/scroll_mode.dart';
import 'package:comiccatcher_flutter/data/feed/feed_session.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const _base = 'http://s/books';
const _total = 100;
const _ipp = 20;

Map<String, dynamic> _pub(int i) => {
      'metadata': {'title': 'Book $i', 'identifier': 'b$i'},
      'links': [
        {'rel': 'http://opds-spec.org/acquisition', 'href': '/dl/$i', 'type': 'application/vnd.comicbook+zip'},
      ],
    };

/// A catalog of [_total] books, [_ipp] per page, at `$_base?page=N`.
/// [withTotals] = false gives an infinite (next-link only) feed.
String _page(int n, {bool withTotals = true, bool withCurrentPage = true}) {
  final start = (n - 1) * _ipp;
  final end = (start + _ipp).clamp(0, _total);
  return jsonEncode({
    'metadata': {
      'title': 'All Books',
      if (withTotals) 'numberOfItems': _total,
      'itemsPerPage': _ipp,
      if (withCurrentPage) 'currentPage': n,
    },
    'links': [
      {'rel': 'self', 'href': '$_base?page=$n', 'type': 'application/opds+json'},
      if (n > 1) {'rel': 'first', 'href': '$_base?page=1', 'type': 'application/opds+json'},
      if (end < _total) {'rel': 'next', 'href': '$_base?page=${n + 1}', 'type': 'application/opds+json'},
      if (n > 1) {'rel': 'previous', 'href': '$_base?page=${n - 1}', 'type': 'application/opds+json'},
      if (withTotals) {'rel': 'last', 'href': '$_base?page=${(_total / _ipp).ceil()}', 'type': 'application/opds+json'},
    ],
    'publications': [for (var i = start; i < end; i++) _pub(i)],
  });
}

class FakeServer implements HttpClientAdapter {
  final bool withTotals;
  bool omitCurrentPage = false;
  final List<String> requested = [];
  final Map<String, Completer<void>> gates = {};
  FakeServer({this.withTotals = true});

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    final url = o.uri.toString();
    requested.add(url);
    final gate = gates[url];
    if (gate != null) await Future.any([gate.future, if (cancelFuture != null) cancelFuture]);
    final n = int.parse(o.uri.queryParameters['page'] ?? '1');
    return ResponseBody.fromString(_page(n, withTotals: withTotals, withCurrentPage: !omitCurrentPage), 200, headers: {
      Headers.contentTypeHeader: ['application/opds+json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

FeedSession _session(FakeServer server, {String url = '$_base?page=1'}) {
  final loader = FeedLoader(Dio()..httpClientAdapter = server);
  return FeedSession(loader: loader, url: url);
}

Future<void> _settle() => Future<void>.delayed(kFetchDebounce + const Duration(milliseconds: 50));

void main() {
  test('virtualized feed: full-size grid seeded with the first page', () async {
    final s = _session(FakeServer());
    await s.load();
    expect(s.status, FeedSessionStatus.ready);
    expect(s.mode, FeedScrollMode.virtualizedGrid);
    expect(s.grid!.total, _total);
    expect(s.mainItem(0)!.title, 'Book 0');
    expect(s.mainItem(19)!.title, 'Book 19');
    s.dispose();
  });

  test('visible pages are fetched after the debounce and fill the grid', () async {
    final server = FakeServer();
    final s = _session(server);
    await s.load();
    s.reportVisibleRange(60, 75); // page 4
    expect(server.requested, hasLength(1)); // not yet: debounced
    await _settle();
    expect(server.requested.last, '$_base?page=4');
    expect(s.mainItem(65)!.title, 'Book 65');
    s.dispose();
  });

  test('scrollbar hold: nothing fetched while held, release fetches where it ended', () async {
    final server = FakeServer();
    final s = _session(server);
    await s.load();
    s.fetchHeld = true;
    s.reportVisibleRange(20, 30); // page 2, passed over
    s.reportVisibleRange(40, 50); // page 3, passed over
    s.reportVisibleRange(80, 95); // page 5, released here
    await _settle();
    expect(server.requested, hasLength(1)); // only the initial load
    s.fetchHeld = false;
    await _settle();
    expect(server.requested.skip(1), ['$_base?page=5']);
    expect(s.mainItem(85)!.title, 'Book 85');
    s.dispose();
  });

  group('paged mode', () {
    test('shows one page as served, with its paging links', () async {
      final s = FeedSession(loader: FeedLoader(Dio()..httpClientAdapter = FakeServer()), url: '$_base?page=1', paged: true);
      await s.load();
      expect(s.mode, FeedScrollMode.static);
      expect(s.isSparse, isFalse);
      expect(s.grid!.total, _ipp);
      // Page 1 of the fake server offers next and last only.
      expect(s.pagingUrls.keys.toSet(), {PageNavRel.next, PageNavRel.last});
      expect(s.pagingUrls[PageNavRel.last], '$_base?page=5');
      s.dispose();
    });

    test('next / last / previous move in place', () async {
      final server = FakeServer();
      final s = FeedSession(loader: FeedLoader(Dio()..httpClientAdapter = server), url: '$_base?page=1', paged: true);
      await s.load();
      await s.goTo(PageNavRel.next);
      expect(s.url, '$_base?page=2');
      expect(s.page!.currentPage, 2);
      expect(s.mainItem(0)!.title, 'Book 20');
      await s.goTo(PageNavRel.last);
      expect(s.page!.currentPage, 5);
      await s.goTo(PageNavRel.previous);
      expect(s.page!.currentPage, 4);
      expect(s.loadingPage, isNull);
      s.dispose();
    });

    test('scrolled to paged opens the page that was on screen', () async {
      final server = FakeServer();
      final s = _session(server);
      await s.load();
      s.reportVisibleRange(62, 70); // page 4
      await s.setPaged(true);
      expect(s.url, '$_base?page=4');
      expect(s.page!.currentPage, 4);
      expect(s.mode, FeedScrollMode.static);
      expect(s.mainItem(0)!.title, 'Book 60');
      s.dispose();
    });

    test('paged to scrolled brings the page\'s first item into view', () async {
      final s = FeedSession(loader: FeedLoader(Dio()..httpClientAdapter = FakeServer()), url: '$_base?page=3', paged: true);
      await s.load();
      await s.setPaged(false);
      expect(s.isSparse, isTrue);
      expect(s.takeJumpIndex(), 40);
      expect(s.takeJumpIndex(), isNull); // consumed
      expect(s.mainItem(40)!.title, 'Book 40');
      s.dispose();
    });
  });

  test('missing currentPage: the page asked for is trusted', () async {
    final server = FakeServer()..omitCurrentPage = true;
    final s = FeedSession(loader: FeedLoader(Dio()..httpClientAdapter = server), url: '$_base?page=1', paged: true);
    await s.load();
    await s.goTo(PageNavRel.next);
    expect(s.page!.currentPage, 2);
    s.dispose();
  });

  test('unloaded items read as null and queue their page', () async {
    final server = FakeServer();
    final s = _session(server);
    await s.load();
    s.reportVisibleRange(80, 99);
    expect(s.mainItem(85), isNull);
    await _settle();
    expect(s.mainItem(85)!.title, 'Book 85');
    s.dispose();
  });

  test('pages that scroll out of range are cancelled', () async {
    final server = FakeServer()..gates['$_base?page=3'] = Completer();
    final s = _session(server);
    await s.load();
    s.reportVisibleRange(40, 59); // page 3, held open
    await _settle();
    expect(s.fetchingPages, 1);
    s.reportVisibleRange(95, 99); // page 5; keep window 4..6
    await _settle();
    expect(server.requested, contains('$_base?page=5'));
    expect(s.grid!.isPageLoaded(3), isFalse);
    s.dispose();
  });

  test('infinite feed appends pages on loadMore until there is no next', () async {
    final s = _session(FakeServer(withTotals: false));
    await s.load();
    expect(s.mode, FeedScrollMode.infiniteGrid);
    expect(s.grid!.total, _ipp);
    while (s.canLoadMore) {
      await s.loadMore();
    }
    expect(s.grid!.total, _total);
    expect(s.mainItem(_total - 1)!.title, 'Book ${_total - 1}');
    s.dispose();
  });

  test('a reload drops results from the previous load', () async {
    final server = FakeServer()..gates['$_base?page=2'] = Completer();
    final s = _session(server);
    await s.load();
    s.reportVisibleRange(20, 39);
    await _settle();
    await s.load(refresh: true);
    server.gates['$_base?page=2']!.complete();
    await _settle();
    // The old load's page 2 must not land in the new grid.
    expect(s.grid!.isPageLoaded(2), isFalse);
    expect(s.grid!.isPageLoaded(1), isTrue);
    s.dispose();
  });

  test('errors are reported, not thrown', () async {
    final s = FeedSession(loader: FeedLoader(Dio()..httpClientAdapter = _Failing()), url: 'http://s/x');
    await s.load();
    expect(s.status, FeedSessionStatus.error);
    expect(s.errorMessage, contains('HTTP Error 500'));
    s.dispose();
  });

  test('page size falls back to the default stride', () {
    expect(kDefaultPagingStride, 50);
    expect(kSparseFetchBuffer, 1);
  });
}

class _Failing implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancelFuture) async =>
      ResponseBody.fromString('boom', 500);

  @override
  void close({bool force = false}) {}
}
