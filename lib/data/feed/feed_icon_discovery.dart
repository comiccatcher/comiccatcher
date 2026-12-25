// Finds a catalog's icon on its server and remembers it: the URL in the
// catalog's settings, the image in the cover cache.
//
// port: ui/views/feed_management.py (_discover_icon: fetching and checking
//       candidates; _discover_and_save_icon)
//
// Requests use the catalog's own client (its credentials and TLS policy),
// as Python's APIClient does. The candidate that passes the check is kept
// in the icon store, so it is not downloaded a second time to be shown
// (Python checks with one download and caches with another).

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/feed/icon_candidates.dart';
import '../images/cover_cache.dart' show decodeDataUri;
import '../images/feed_icon_store.dart';
import '../local/database.dart';

/// Python: web pages and candidate images get 5 s, manifests 3 s.
const Duration kIconPageTimeout = Duration(seconds: 5);
const Duration kIconCheckTimeout = Duration(seconds: 5);
const Duration kIconManifestTimeout = Duration(seconds: 3);

const int _httpOk = 200;
const int _httpUnauthorized = 401;

/// The icon found for a catalog.
class DiscoveredIcon {
  final String url;
  final Uint8List bytes;

  /// Where it was found (Python's "Icon found via").
  final String source;

  const DiscoveredIcon(this.url, this.bytes, this.source);
}

Options _options(Duration? timeout, {ResponseType type = ResponseType.plain}) => Options(
      responseType: type,
      receiveTimeout: timeout,
      sendTimeout: timeout,
      validateStatus: (_) => true,
    );

String _contentType(Response<dynamic> r) => r.headers.value(Headers.contentTypeHeader) ?? '';

/// GET [url]; null on any network error (Python's bare except).
Future<Response<T>?> _get<T>(Dio dio, String url, Options options) async {
  try {
    return await dio.get<T>(url, options: options);
  } on DioException {
    return null;
  }
}

Object? _json(String? body) {
  if (body == null) return null;
  try {
    return jsonDecode(body);
  } on FormatException {
    return null;
  }
}

/// Python is_valid_icon, keeping the bytes it fetched.
Future<Uint8List?> _fetchIcon(Dio dio, String url) async {
  if (url.startsWith('data:')) return decodeDataUri(url);
  final r = await _get<List<int>>(dio, url, _options(kIconCheckTimeout, type: ResponseType.bytes));
  if (r == null || r.statusCode != _httpOk || r.data == null || r.data!.isEmpty) return null;
  return looksLikeIcon(_contentType(r), url) ? Uint8List.fromList(r.data!) : null;
}

/// Looks for the icon of the catalog at [url], using [dio] (the catalog's
/// client). Null when none of the candidates can be fetched.
Future<DiscoveredIcon?> discoverFeedIcon(Dio dio, String url) async {
  final candidates = <IconCandidate>[];
  String? authDoc;

  // The catalog's feed, and through it the authentication document.
  final feed = await _get<String>(dio, url, _options(null));
  if (feed != null && feed.statusCode == _httpOk) {
    final info = feedIconCandidates(feed.data ?? '', _contentType(feed), url);
    candidates.addAll(info.candidates);
    authDoc = info.authDocUrl;
  } else if (feed != null && feed.statusCode == _httpUnauthorized) {
    authDoc = authDocUrlFromLinkHeader(feed.headers.value('link') ?? '', url);
  }
  if (authDoc != null) {
    final r = await _get<String>(dio, authDoc, _options(null));
    if (r != null && r.statusCode == _httpOk) candidates.addAll(authDocIconCandidates(_json(r.data), authDoc));
  }

  // The server's web pages.
  for (final root in siteSearchRoots(url)) {
    final r = await _get<String>(dio, root, _options(kIconPageTimeout));
    if (r == null || r.statusCode != _httpOk) continue;
    final ct = _contentType(r).toLowerCase();
    final html = r.data ?? '';
    if (!ct.contains('text/html') && !ct.contains('text/plain')) continue;
    if (ct.contains('text/plain') && !html.contains('<link')) continue;
    candidates.addAll(htmlIconCandidates(html, root));
  }

  candidates.addAll(probeCandidates(url, candidates));

  for (final c in rankCandidates(candidates)) {
    if (c.isManifest) {
      final r = await _get<String>(dio, c.url, _options(kIconManifestTimeout));
      if (r == null || r.statusCode != _httpOk) continue;
      for (final icon in manifestIconUrls(_json(r.data), c.url)) {
        final bytes = await _fetchIcon(dio, icon);
        if (bytes != null) return DiscoveredIcon(icon, bytes, 'Manifest Icon via ${c.url}');
      }
    } else {
      final bytes = await _fetchIcon(dio, c.url);
      if (bytes != null) return DiscoveredIcon(c.url, bytes, c.source);
    }
  }
  return null;
}

/// Python _discover_and_save_icon: finds [feed]'s icon and, if there is
/// one, saves its URL to the catalog and its image to [icons]. Returns the
/// icon found, or null. Never throws (it runs in the background).
Future<DiscoveredIcon?> discoverAndSaveFeedIcon({
  required Feed feed,
  required Dio dio,
  required AppDatabase db,
  required FeedIconStore icons,
}) async {
  try {
    final icon = await discoverFeedIcon(dio, feed.url);
    developer.log('icon for ${feed.id}: ${icon?.source ?? 'none'}', name: 'feed_icon');
    if (icon == null) return null;
    await icons.store(icon.url, icon.bytes);
    await db.setFeedIconUrl(feed.id, icon.url);
    return icon;
  } catch (e) {
    developer.log('icon discovery failed for ${feed.id}: $e', name: 'feed_icon');
    return null;
  }
}
