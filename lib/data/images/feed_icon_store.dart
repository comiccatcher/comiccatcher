// Catalog icons, kept for good in the app's own storage: showing one never
// goes to the network.
//
// port: Python keeps icons in its image cache under the config folder
//       (config.CACHE_DIR), which the system never empties; its catalog
//       list shows only an icon already on disk (feed_list.py: "We no
//       longer trigger a background fetch for every feed here") and a
//       visit fetches a missing one for next time (feed_browser.py
//       load_url).
//
// Unlike Python, icons are not in the cover cache: Android may empty an
// app's cache folder, and Clear Image Cache empties the covers, and
// neither should take the catalogs' icons (which then came back only by
// fetching from each server, so away from a local server it showed the
// generic icon). An icon is fetched only when it is missing: on a visit,
// by Test Connection, or when a saved catalog's icon is found.

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'cover_cache.dart' show decodeDataUri, diskFileFor, kImageTimeout, writeFileAtomically;

const int _httpOk = 200;

/// Icons by URL, in memory and in [dir] (null: memory only, for tests).
/// Notifies when an icon is stored, so the icons on screen pick it up.
class FeedIconStore extends ChangeNotifier {
  final Directory? dir;

  /// Where earlier versions kept icons (the cover cache folder): an icon
  /// found there is copied over instead of fetched again.
  final Directory? legacyDir;

  final Map<String, Uint8List> _memory = {};
  final Set<String> _fetching = {};

  FeedIconStore({this.dir, this.legacyDir});

  /// The icon at [url] if already in memory, without any I/O.
  Uint8List? peek(String url) => _memory[url];

  /// The icon at [url] from memory or disk; null when not stored. Never
  /// goes to the network.
  Future<Uint8List?> read(String url) async {
    final hit = _memory[url] ?? decodeDataUri(url);
    if (hit != null) return hit;
    final bytes = await _readFile(dir, url);
    if (bytes != null) return _memory[url] = bytes;
    final old = await _readFile(legacyDir, url);
    if (old != null) await _keep(url, old);
    return old;
  }

  /// Keeps [bytes] as the icon at [url], and tells the icons on screen.
  Future<void> store(String url, Uint8List bytes) async {
    await _keep(url, bytes);
    notifyListeners();
  }

  /// Fetches the icon at [url] with [dio] (the catalog's client) only if
  /// it is not stored yet. Never throws.
  Future<void> fetchIfMissing(String url, Dio dio) async {
    if (url.isEmpty || await read(url) != null || !_fetching.add(url)) return;
    try {
      final r = await dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes, receiveTimeout: kImageTimeout, sendTimeout: kImageTimeout),
      );
      final data = r.data;
      if (r.statusCode == _httpOk && data != null && data.isNotEmpty) await store(url, Uint8List.fromList(data));
    } on DioException {
      // Not reachable now: the next visit tries again.
    } finally {
      _fetching.remove(url);
    }
  }

  Future<void> _keep(String url, Uint8List bytes) async {
    _memory[url] = bytes;
    final d = dir;
    if (d != null && decodeDataUri(url) == null) await writeFileAtomically(diskFileFor(d, url), bytes);
  }

  static Future<Uint8List?> _readFile(Directory? d, String url) async {
    if (d == null) return null;
    final file = diskFileFor(d, url);
    try {
      return await file.exists() ? await file.readAsBytes() : null;
    } on FileSystemException {
      return null;
    }
  }
}
