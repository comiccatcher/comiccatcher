// Live smoke test against the PyQt app's configured feeds. Skipped unless
// CC_LIVE=1. Credentials are read from ~/.config/comiccatcher/feeds.json at
// runtime and never printed or stored.
//
//   CC_LIVE=1 flutter test test/live/live_feeds_test.dart
//   CC_LIVE=1 CC_LIVE_FEEDS="Codex,Komga 1" flutter test test/live/...

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/feed/feed_reconciler.dart';
import 'package:comiccatcher_flutter/core/feed/scroll_mode.dart';
import 'package:comiccatcher_flutter/data/opds/feed_loader.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:flutter_test/flutter_test.dart';

const List<String> _defaultFeeds = ['Codex', 'Komga', 'Stump', 'Codex 1', 'Komga 1', 'Stump 1'];

void main() {
  final live = Platform.environment['CC_LIVE'] == '1';
  final configFile = File('${Platform.environment['HOME']}/.config/comiccatcher/feeds.json');
  if (!live || !configFile.existsSync()) {
    test('live feeds', () {}, skip: 'set CC_LIVE=1 (needs ~/.config/comiccatcher/feeds.json)');
    return;
  }

  final wanted = (Platform.environment['CC_LIVE_FEEDS']?.split(',') ?? _defaultFeeds).map((s) => s.trim()).toList();
  final profiles = {
    for (final p in (jsonDecode(configFile.readAsStringSync()) as List).cast<Map<String, dynamic>>()) p['name']: p,
  };

  for (final name in wanted) {
    final p = profiles[name];
    test(name, () async {
      if (p == null) fail('no feed profile named "$name"');
      final auth = FeedAuth(
        authType: p['auth_type'] as String? ?? kAuthNone,
        username: p['username'] as String?,
        password: p['password'] as String?,
        bearerToken: p['bearer_token'] as String?,
        apiKey: p['api_key'] as String?,
        verifySsl: p['verify_ssl'] as bool? ?? true,
      );
      final loader = FeedLoader(createOpdsDio(auth));
      final url = p['url'] as String;
      final sw = Stopwatch()..start();
      final feed = await loader.getFeed(url);
      final page = FeedReconciler.reconcile(feed, url);
      // ignore: avoid_print
      print('$name: "${page.title}" in ${sw.elapsedMilliseconds} ms, '
          '${page.sections.length} sections, ${page.sections.fold<int>(0, (n, s) => n + s.items.length)} items, '
          'mode ${scrollModeFor(page).name}, search ${page.searchTemplate != null}');
      expect(page.sections, isNotEmpty);
    }, timeout: const Timeout(Duration(seconds: 60)));
  }
}
