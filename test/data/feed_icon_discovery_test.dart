// Catalog icon discovery against fake sites, held to Python's choices
// (test/fixtures/golden/icons, from comiccatcher tests/golden/dump_golden.py
// --icon-sites test/fixtures/icon_sites).
//
// Plain tests (not widget tests): they need a real local HTTP server.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/feed/feed_icon_discovery.dart';
import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const String _sites = 'test/fixtures/icon_sites';
const String _golden = 'test/fixtures/golden/icons';

/// Serves [site] as Python's serve_icon_site does; counts requests by path.
class _FakeSite {
  final Map<String, dynamic> site;
  final HttpServer server;
  final Map<String, int> hits = {};

  _FakeSite._(this.site, this.server);

  static Future<_FakeSite> start(Map<String, dynamic> site) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final s = _FakeSite._(site, server);
    server.listen(s._answer);
    return s;
  }

  String get origin => 'http://127.0.0.1:${server.port}';

  String? get _expectedAuth {
    final c = site['credentials'];
    if (c == null) return null;
    return 'Basic ${base64.encode(utf8.encode('${c['username']}:${c['password']}'))}';
  }

  Future<void> _answer(HttpRequest req) async {
    final path = req.uri.path;
    hits[path] = (hits[path] ?? 0) + 1;
    final route = (site['routes'] as Map<String, dynamic>)[path] as Map<String, dynamic>?;
    final res = req.response;
    if (route == null) {
      res.statusCode = 404;
      res.write('not found');
    } else if (route['auth'] == true &&
        (_expectedAuth == null || req.headers.value(HttpHeaders.authorizationHeader) != _expectedAuth)) {
      res.statusCode = 401;
      if (route['deny_link'] != null) res.headers.set('Link', route['deny_link']);
      res.write('unauthorized');
    } else {
      res.statusCode = route['status'] as int;
      res.headers.set(HttpHeaders.contentTypeHeader, route['type'] as String);
      res.add(route.containsKey('body_b64')
          ? base64.decode(route['body_b64'] as String)
          : utf8.encode(route['body'] as String));
    }
    await res.close();
  }

  FeedAuth get auth {
    final c = site['credentials'];
    return c == null
        ? const FeedAuth()
        : FeedAuth(authType: kAuthBasic, username: c['username'] as String, password: c['password'] as String);
  }

  Future<void> close() => server.close(force: true);
}

Map<String, dynamic> _json(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final cases = Directory(_sites).listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  test('every fake site has a Python golden', () {
    expect(cases, isNotEmpty);
    for (final f in cases) {
      expect(File('$_golden/${f.uri.pathSegments.last}').existsSync(), isTrue, reason: f.path);
    }
  });

  for (final f in cases) {
    final name = f.uri.pathSegments.last.replaceAll('.json', '');
    test('picks the icon Python picks: $name', () async {
      final site = await _FakeSite.start(_json(f.path));
      addTearDown(site.close);
      final golden = _json('$_golden/$name.json');
      final dio = createOpdsDio(site.auth);
      addTearDown(dio.close);

      final icon = await discoverFeedIcon(dio, '${site.origin}${site.site['catalog']}');
      final picked = icon?.url.startsWith(site.origin) ?? false ? icon!.url.substring(site.origin.length) : icon?.url;
      expect(picked, golden['icon'], reason: 'Python: ${golden['source']}; Dart: ${icon?.source}');
      if (icon != null) expect(icon.bytes, isNotEmpty);
    });
  }

  test('saving: the URL goes to the catalog, the image to the cache, downloaded once', () async {
    final site = await _FakeSite.start(_json('$_sites/opds2_login_manifest.json'));
    addTearDown(site.close);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final url = '${site.origin}${site.site['catalog']}';
    await db.upsertFeed(Feed(
      id: 'f1',
      name: 'Codex',
      url: url,
      authType: kAuthBasic,
      username: 'reader',
      password: 'secret',
      verifySsl: true,
      pagingMode: 'scrolled',
      skipDetailView: false,
    ).toCompanion(true));
    final feed = (await db.getFeedById('f1'))!;
    final dio = createOpdsDio(site.auth);
    addTearDown(dio.close);
    final cache = CoverCache(dio);

    final icon = await discoverAndSaveFeedIcon(feed: feed, dio: dio, db: db, cache: cache);
    final iconUrl = '${site.origin}/codex/static/icon-512.png';
    expect(icon?.url, iconUrl);
    expect((await db.getFeedById('f1'))!.iconUrl, iconUrl);

    // Shown later through the cache: no second download.
    final req = cache.request(iconUrl);
    expect(await req.bytes, icon!.bytes);
    req.release();
    expect(site.hits['/codex/static/icon-512.png'], 1);
  });

  test('a server that is down finds nothing and does not throw', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dio = createOpdsDio(const FeedAuth());
    addTearDown(dio.close);
    final feed = Feed(
      id: 'f2',
      name: 'Gone',
      url: 'http://127.0.0.1:9/opds',
      authType: kAuthNone,
      verifySsl: true,
      pagingMode: 'scrolled',
      skipDetailView: false,
    );
    expect(await discoverAndSaveFeedIcon(feed: feed, dio: dio, db: db, cache: CoverCache(dio)), isNull);
  });
}
