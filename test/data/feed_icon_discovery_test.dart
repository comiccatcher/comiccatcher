// Catalog icon discovery against fake sites, held to Python's choices
// (test/fixtures/golden/icons, from comiccatcher tests/golden/dump_golden.py
// --icon-sites test/fixtures/icon_sites).
//
// Plain tests (not widget tests): they need a real local HTTP server.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/feed/feed_icon_discovery.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_icon_site.dart';

const String _sites = 'test/fixtures/icon_sites';
const String _golden = 'test/fixtures/golden/icons';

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
      final site = await FakeIconSite.start(_json(f.path));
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
    final site = await FakeIconSite.start(_json('$_sites/opds2_login_manifest.json'));
    addTearDown(site.close);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final url = '${site.origin}${site.site['catalog']}';
    await db.upsertFeed(Feed(
      id: 'f1',
      searchHistory: kEmptyJsonList,
      pinnedSearches: kEmptyJsonList,
      customHeaders: kEmptyJsonObject,
      collapsedGroups: kEmptyJsonList,
      labelFocus: kLabelFocusSent,
      layout: kCatalogLayoutCards,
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
    final icons = FeedIconStore();

    final icon = await discoverAndSaveFeedIcon(feed: feed, dio: dio, db: db, icons: icons);
    final iconUrl = '${site.origin}/codex/static/icon-512.png';
    expect(icon?.url, iconUrl);
    expect((await db.getFeedById('f1'))!.iconUrl, iconUrl);

    // Shown later from the store: no second download.
    expect(await icons.read(iconUrl), icon!.bytes);
    await icons.fetchIfMissing(iconUrl, dio);
    expect(site.hits['/codex/static/icon-512.png'], 1);
  });

  test('a server that is down finds nothing and does not throw', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dio = createOpdsDio(const FeedAuth());
    addTearDown(dio.close);
    final feed = Feed(
      id: 'f2',
      searchHistory: kEmptyJsonList,
      pinnedSearches: kEmptyJsonList,
      customHeaders: kEmptyJsonObject,
      collapsedGroups: kEmptyJsonList,
      labelFocus: kLabelFocusSent,
      layout: kCatalogLayoutCards,
      name: 'Gone',
      url: 'http://127.0.0.1:9/opds',
      authType: kAuthNone,
      verifySsl: true,
      pagingMode: 'scrolled',
      skipDetailView: false,
    );
    expect(await discoverAndSaveFeedIcon(feed: feed, dio: dio, db: db, icons: FeedIconStore()), isNull);
  });
}
