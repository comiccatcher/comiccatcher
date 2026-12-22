// Fetches OPDS feeds (2.0 JSON or 1.2 Atom) into the core model.
//
// port: api/opds_v2.py (OPDS2Client.get_feed, _fetch_feed)
//
// Differences from Python, both deliberate:
// - The feed cache is bounded (least recently used is dropped), since a
//   sparse grid over a huge catalog visits hundreds of pages on a phone.
// - An in-flight request can be cancelled by URL (the fetch planner cancels
//   pages that scrolled out of range); every caller waiting on it gets
//   [FeedCancelled].

import 'dart:collection';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/opds/models.dart';
import '../../core/opds/opds12_parser.dart';
import '../../core/opds/opensearch.dart';
import 'opds_http.dart';

/// Python `OPDS_ACCEPT_HEADER`: prefer OPDS 2, accept 1.2.
const String kOpdsAccept = 'application/opds+json, application/atom+xml;q=0.9, */*;q=0.1';

/// Feeds kept in memory per server.
const int kFeedCacheCapacity = 256;

/// A feed request failed (Python `OPDSClientError`).
class OpdsClientError implements Exception {
  final String message;
  final int? statusCode;
  final String? serverMessage;

  const OpdsClientError(this.message, {this.statusCode, this.serverMessage});

  @override
  String toString() => message;
}

/// The request was cancelled before it finished.
class FeedCancelled implements Exception {
  final String url;
  const FeedCancelled(this.url);

  @override
  String toString() => 'Cancelled: $url';
}

class _InFlight {
  final Future<OPDSFeed> future;
  final CancelToken token;
  _InFlight(this.future, this.token);
}

class FeedLoader {
  final Dio _dio;
  final int cacheCapacity;
  final LinkedHashMap<String, OPDSFeed> _cache = LinkedHashMap();
  final Map<String, _InFlight> _inFlight = {};
  final LinkedHashMap<String, Publication> _pubCache = LinkedHashMap();
  final Map<String, Future<Publication>> _pubInFlight = {};

  FeedLoader(this._dio, {this.cacheCapacity = kFeedCacheCapacity});

  /// The feed at [url], from cache unless [forceRefresh]. Concurrent requests
  /// for one URL share a single fetch.
  Future<OPDSFeed> getFeed(String url, {bool forceRefresh = false}) {
    if (!forceRefresh) {
      final cached = _cache.remove(url);
      if (cached != null) {
        _cache[url] = cached; // most recently used
        return Future.value(cached);
      }
    }
    final pending = _inFlight[url];
    if (pending != null) return pending.future;

    final token = CancelToken();
    final future = _fetch(url, token).then((feed) {
      _remember(url, feed);
      return feed;
    }).whenComplete(() => _inFlight.remove(url));
    _inFlight[url] = _InFlight(future, token);
    return future;
  }

  /// The publication manifest at [url] (Python get_publication), cached and
  /// shared between concurrent requests like feeds.
  Future<Publication> getPublication(String url, {bool forceRefresh = false}) {
    if (!forceRefresh) {
      final cached = _pubCache.remove(url);
      if (cached != null) {
        _pubCache[url] = cached; // most recently used
        return Future.value(cached);
      }
    }
    final pending = _pubInFlight[url];
    if (pending != null) return pending;
    final future = _fetchPublication(url).then((pub) {
      _rememberIn(_pubCache, url, pub);
      return pub;
      // A block, not `=> remove(url)`: remove returns this future, and
      // whenComplete would wait for it, i.e. for itself.
    }).whenComplete(() {
      _pubInFlight.remove(url);
    });
    _pubInFlight[url] = future;
    return future;
  }

  // port: api/opds_v2.py _fetch_publication
  Future<Publication> _fetchPublication(String url) async {
    final Response<String> resp;
    try {
      resp = await _get(url, CancelToken(), accept: kOpdsAccept);
    } on DioException catch (e) {
      throw _httpError(e);
    }
    Object? data;
    try {
      data = jsonDecode(resp.data ?? '');
    } on FormatException {
      data = null;
    }
    final pub = Publication.fromJson(data);
    if (pub == null) {
      final serverMessage = data is Map && data['message'] is String ? data['message'] as String : null;
      throw OpdsClientError(
        serverMessage == null ? 'Invalid publication manifest' : 'Server Error: $serverMessage',
        serverMessage: serverMessage,
      );
    }
    return pub;
  }

  /// Whether [url] is cached (no request needed).
  bool isCached(String url) => _cache.containsKey(url);

  /// Cancels the in-flight request for [url], if any.
  void cancel(String url) => _inFlight[url]?.token.cancel();

  /// Cancels every in-flight request.
  void cancelAll() {
    for (final f in _inFlight.values) {
      f.token.cancel();
    }
  }

  void evict(String url) => _cache.remove(url);

  void clearCache() {
    _cache.clear();
    _pubCache.clear();
  }

  void _remember(String url, OPDSFeed feed) => _rememberIn(_cache, url, feed);

  /// Stores [value] as the most recent entry, dropping the oldest past
  /// [cacheCapacity].
  void _rememberIn<T>(LinkedHashMap<String, T> cache, String url, T value) {
    cache.remove(url);
    cache[url] = value;
    while (cache.length > cacheCapacity) {
      cache.remove(cache.keys.first);
    }
  }

  Future<Response<String>> _get(String url, CancelToken token, {String? accept}) async {
    try {
      return await _dio.get<String>(
        url,
        cancelToken: token,
        options: Options(responseType: ResponseType.plain, headers: {if (accept != null) 'Accept': accept}),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) throw FeedCancelled(url);
      rethrow;
    }
  }

  Future<OPDSFeed> _fetch(String url, CancelToken token) async {
    final Response<String> resp;
    try {
      resp = await _get(url, token, accept: kOpdsAccept);
    } on DioException catch (e) {
      throw _httpError(e);
    }
    final body = resp.data ?? '';
    final contentType = (resp.headers.value(Headers.contentTypeHeader) ?? '').toLowerCase();

    if (contentType.contains('xml') || contentType.contains('atom')) {
      return _parseAtom(body, url, token);
    }

    final Object? data;
    try {
      data = jsonDecode(body);
    } on FormatException {
      // Not JSON and not declared XML: try Atom anyway.
      try {
        return await _parseAtom(body, url, token);
      } on OpdsClientError {
        throw const OpdsClientError('Invalid feed format. Failed as JSON and XML.');
      }
    }
    if (data is! Map<String, dynamic>) {
      throw const OpdsClientError('Invalid OPDS feed format: not a JSON object');
    }
    final feed = OPDSFeed.fromJson(data);

    // Resolve OpenSearch description links into search templates.
    final osddUrls = opds2OsddUrls(feed, url);
    if (osddUrls.isEmpty) return feed;
    return withOpds2SearchTemplates(feed, await _fetchDocuments(osddUrls, token, accept: kOsddAccept));
  }

  Future<OPDSFeed> _parseAtom(String body, String url, CancelToken token) async {
    try {
      final docs = await _fetchDocuments(opds12OsddUrls(body, url), token);
      return parseOpds12(body, url, osdd: docs);
    } on FormatException catch (e) {
      throw OpdsClientError('Failed to parse OPDS 1.2 XML: ${e.message}');
    }
  }

  /// Fetches auxiliary documents; failures map to null (Python skips them).
  Future<Map<String, String?>> _fetchDocuments(List<String> urls, CancelToken token, {String? accept}) async {
    final docs = <String, String?>{};
    for (final u in urls) {
      try {
        final r = await _get(u, token, accept: accept);
        docs[u] = r.statusCode == 200 ? r.data : null;
      } on DioException {
        docs[u] = null;
      }
    }
    return docs;
  }

  OpdsClientError _httpError(DioException e) {
    final status = e.response?.statusCode;
    String? serverMessage;
    final raw = e.response?.data;
    try {
      final data = raw is String ? jsonDecode(raw) : raw;
      if (data is Map) {
        final m = data['message'] ?? data['error'];
        if (m is String && m.isNotEmpty) serverMessage = m;
      }
    } on FormatException {
      // Body is not JSON.
    }
    var msg = status != null ? 'HTTP Error $status' : (e.message ?? e.type.name);
    if (serverMessage != null) msg = '$msg: $serverMessage';
    if (isCloudflareChallenge(e.response?.headers)) msg = '$msg: $kCloudflareChallengeMessage';
    return OpdsClientError(msg, statusCode: status, serverMessage: serverMessage);
  }
}
