// Tests for data/opds: auth headers, feed loading (OPDS 2 + 1.2), caching,
// request sharing, cancellation and errors. Network is faked.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Reply {
  final int status;
  final String body;
  final String contentType;
  final Completer<void>? gate;
  final Map<String, String> headers;
  _Reply(this.body, {this.status = 200, this.contentType = 'application/opds+json', this.gate, this.headers = const {}});
}

/// Serves canned replies by URL and records every request.
class FakeAdapter implements HttpClientAdapter {
  final Map<String, _Reply> replies;
  final List<RequestOptions> requests = [];
  FakeAdapter(this.replies);

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final r = replies[options.uri.toString()];
    if (r == null) return ResponseBody.fromString('not found', 404);
    if (r.gate != null) {
      await Future.any([r.gate!.future, if (cancelFuture != null) cancelFuture]);
    }
    return ResponseBody.fromString(r.body, r.status, headers: {
      Headers.contentTypeHeader: [r.contentType],
      for (final h in r.headers.entries) h.key: [h.value],
    });
  }

  @override
  void close({bool force = false}) {}
}

FeedLoader _loader(FakeAdapter adapter, {int capacity = kFeedCacheCapacity}) {
  final dio = Dio(BaseOptions(responseType: ResponseType.plain))..httpClientAdapter = adapter;
  return FeedLoader(dio, cacheCapacity: capacity);
}

String _opds2({String title = 'T', List<Map<String, dynamic>> links = const []}) => jsonEncode({
      'metadata': {'title': title},
      'links': links,
      'publications': [],
    });

const _atom = '''<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Atom</title>
  <link rel="search" href="/osdd" type="application/opensearchdescription+xml"/>
</feed>''';

const _osdd = '''<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml" template="/search?q={searchTerms}"/>
</OpenSearchDescription>''';

void main() {
  group('authHeaders', () {
    test('api key, bearer, basic', () {
      expect(authHeaders(const FeedAuth(authType: kAuthApiKey, apiKey: 'k')), {kHeaderApiKey: 'k'});
      expect(authHeaders(const FeedAuth(authType: kAuthBearer, bearerToken: 't')), {kHeaderAuthorization: 'Bearer t'});
      expect(authHeaders(const FeedAuth(authType: kAuthBasic, username: 'u', password: 'p')),
          {kHeaderAuthorization: 'Basic dTpw'});
    });

    test('incomplete credentials send nothing', () {
      expect(authHeaders(const FeedAuth(authType: kAuthBasic, username: 'u')), isEmpty);
      expect(authHeaders(const FeedAuth(authType: kAuthBearer, bearerToken: '')), isEmpty);
      expect(authHeaders(const FeedAuth(authType: kAuthApiKey, bearerToken: 't')), isEmpty);
    });

    test('auth type "none" with stored credentials still sends them (older configs)', () {
      expect(authHeaders(const FeedAuth(bearerToken: 't', username: 'u', password: 'p')),
          {kHeaderAuthorization: 'Bearer t'});
      expect(authHeaders(const FeedAuth(username: 'u', password: 'p')), {kHeaderAuthorization: 'Basic dTpw'});
    });

    test('FeedAuth never prints secrets', () {
      expect(const FeedAuth(authType: kAuthBearer, bearerToken: 'secret').toString(), isNot(contains('secret')));
    });
  });

  test('defaultHeaders: user agent and language', () {
    final h = defaultHeaders(localeName: 'en_US.UTF-8', operatingSystem: 'linux');
    expect(h[kHeaderUserAgent], '$kUserAgentProduct/$kAppVersion (Linux; Desktop)');
    expect(h[kHeaderAcceptLanguage], 'en-US, *;q=0.5');
    expect(defaultHeaders(localeName: 'fr', operatingSystem: 'android')[kHeaderUserAgent], contains('(Android; Mobile)'));
  });

  group('FeedLoader', () {
    test('loads OPDS 2 with the OPDS Accept header', () async {
      final a = FakeAdapter({'http://s/feed': _Reply(_opds2(title: 'Hello'))});
      final feed = await _loader(a).getFeed('http://s/feed');
      expect(feed.metadata?.title, 'Hello');
      expect(a.requests.single.headers['Accept'], kOpdsAccept);
    });

    test('loads OPDS 1.2, fetching its OpenSearch document', () async {
      final a = FakeAdapter({
        'http://s/atom': _Reply(_atom, contentType: 'application/atom+xml;profile=opds-catalog'),
        'http://s/osdd': _Reply(_osdd, contentType: 'application/opensearchdescription+xml'),
      });
      final feed = await _loader(a).getFeed('http://s/atom');
      expect(feed.metadata?.title, 'Atom');
      final search = feed.links.where((l) => l.hasRel('search')).single;
      expect(search.href, 'http://s/search?q={searchTerms}');
      expect(search.templated, isTrue);
    });

    test('undeclared XML falls back to the Atom parser', () async {
      final a = FakeAdapter({'http://s/atom': _Reply(_atom, contentType: 'text/plain')});
      expect((await _loader(a).getFeed('http://s/atom')).metadata?.title, 'Atom');
    });

    test('OPDS 2 OpenSearch templates resolve against the document URL', () async {
      final a = FakeAdapter({
        'http://s/feed': _Reply(_opds2(links: [
          {'rel': 'search', 'href': '/os/desc.xml', 'type': 'application/opensearchdescription+xml'},
        ])),
        'http://s/os/desc.xml': _Reply(_osdd.replaceAll('/search', 'search'), contentType: 'application/xml'),
      });
      final feed = await _loader(a).getFeed('http://s/feed');
      final templates = feed.links.where((l) => l.templated == true).map((l) => l.href).toList();
      expect(templates, ['http://s/os/search?q={searchTerms}']);
      expect(a.requests.last.headers['Accept'], contains('application/xml'));
    });

    test('a failed OpenSearch fetch is skipped', () async {
      final a = FakeAdapter({'http://s/atom': _Reply(_atom, contentType: 'application/atom+xml')});
      final feed = await _loader(a).getFeed('http://s/atom');
      expect(feed.links.where((l) => l.hasRel('search')), isEmpty);
    });

    test('caches feeds; forceRefresh refetches', () async {
      final a = FakeAdapter({'http://s/feed': _Reply(_opds2())});
      final l = _loader(a);
      await l.getFeed('http://s/feed');
      await l.getFeed('http://s/feed');
      expect(a.requests, hasLength(1));
      expect(l.isCached('http://s/feed'), isTrue);
      await l.getFeed('http://s/feed', forceRefresh: true);
      expect(a.requests, hasLength(2));
    });

    test('cache drops the least recently used feed', () async {
      final a = FakeAdapter({for (final n in ['a', 'b', 'c']) 'http://s/$n': _Reply(_opds2(title: n))});
      final l = _loader(a, capacity: 2);
      await l.getFeed('http://s/a');
      await l.getFeed('http://s/b');
      await l.getFeed('http://s/a'); // a is now most recent
      await l.getFeed('http://s/c');
      expect(l.isCached('http://s/a'), isTrue);
      expect(l.isCached('http://s/b'), isFalse);
    });

    test('concurrent requests for one URL share a fetch', () async {
      final gate = Completer<void>();
      final a = FakeAdapter({'http://s/feed': _Reply(_opds2(), gate: gate)});
      final l = _loader(a);
      final f1 = l.getFeed('http://s/feed');
      final f2 = l.getFeed('http://s/feed');
      gate.complete();
      expect(identical(await f1, await f2), isTrue);
      expect(a.requests, hasLength(1));
    });

    test('cancel() fails waiting callers with FeedCancelled and caches nothing', () async {
      final a = FakeAdapter({'http://s/feed': _Reply(_opds2(), gate: Completer<void>())});
      final l = _loader(a);
      final f = l.getFeed('http://s/feed');
      await Future<void>.delayed(Duration.zero);
      l.cancel('http://s/feed');
      await expectLater(f, throwsA(isA<FeedCancelled>()));
      expect(l.isCached('http://s/feed'), isFalse);
    });

    test('HTTP errors carry status and server message', () async {
      final a = FakeAdapter({
        'http://s/feed': _Reply(jsonEncode({'message': 'Bad token'}), status: 401),
      });
      await expectLater(
        _loader(a).getFeed('http://s/feed'),
        throwsA(isA<OpdsClientError>()
            .having((e) => e.statusCode, 'status', 401)
            .having((e) => e.message, 'message', 'HTTP Error 401: Bad token')),
      );
    });

    test('getPublication: one fetch for concurrent callers, then cached', () async {
      final a = FakeAdapter({'http://s/pub': _Reply(jsonEncode({'metadata': {'title': 'Full'}}))});
      final l = _loader(a);
      final both = await Future.wait([l.getPublication('http://s/pub'), l.getPublication('http://s/pub')])
          .timeout(const Duration(seconds: 5));
      expect(both.map((p) => p.metadata?.title), ['Full', 'Full']);
      await l.getPublication('http://s/pub');
      expect(a.requests, hasLength(1));
      await l.getPublication('http://s/pub', forceRefresh: true);
      expect(a.requests, hasLength(2));
    });

    test('getPublication: errors carry the status; non-manifests are refused', () async {
      final a = FakeAdapter({
        'http://s/denied': _Reply(jsonEncode({'message': 'Bad token'}), status: 401),
        'http://s/list': _Reply('[1, 2]'),
      });
      final l = _loader(a);
      await expectLater(l.getPublication('http://s/denied'),
          throwsA(isA<OpdsClientError>().having((e) => e.message, 'message', 'HTTP Error 401: Bad token')));
      await expectLater(l.getPublication('http://s/list'),
          throwsA(isA<OpdsClientError>().having((e) => e.message, 'message', 'Invalid publication manifest')));
    });

    test("Cloudflare's browser check is named in the error", () async {
      final a = FakeAdapter({
        'http://s/feed': _Reply('<html>Just a moment...</html>',
            status: 403, contentType: 'text/html', headers: {'cf-mitigated': 'challenge', 'server': 'cloudflare'}),
      });
      await expectLater(
        _loader(a).getFeed('http://s/feed'),
        throwsA(isA<OpdsClientError>()
            .having((e) => e.message, 'message', 'HTTP Error 403: $kCloudflareChallengeMessage')),
      );
    });

    test('a plain 403 from Cloudflare is not called a browser check', () async {
      final a = FakeAdapter({
        'http://s/feed': _Reply('denied', status: 403, contentType: 'text/plain', headers: {'server': 'cloudflare'}),
      });
      await expectLater(_loader(a).getFeed('http://s/feed'),
          throwsA(isA<OpdsClientError>().having((e) => e.message, 'message', 'HTTP Error 403')));
    });

    test('garbage bodies report an invalid feed', () async {
      final a = FakeAdapter({'http://s/feed': _Reply('<<<not a feed', contentType: 'text/html')});
      await expectLater(_loader(a).getFeed('http://s/feed'),
          throwsA(isA<OpdsClientError>().having((e) => e.message, 'message', contains('Failed as JSON and XML'))));
      final b = FakeAdapter({'http://s/feed': _Reply('[1, 2]')});
      await expectLater(_loader(b).getFeed('http://s/feed'), throwsA(isA<OpdsClientError>()));
    });
  });
}
