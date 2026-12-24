// Live check of catalog icon discovery against the PyQt app's catalogs:
// each one with an icon_url (the icon Python's _discover_icon found when
// the catalog was last saved) should get an icon from Flutter's
// discoverFeedIcon. Where it differs from Python's, both are printed:
// Python's may be stale (its servers and code change), so a difference is
// for a person to judge. Skipped unless CC_LIVE=1; see live_profiles.dart.
// Only each icon's host and path are printed (a query could hold a key).
//
//   CC_LIVE=1 flutter test test/live/live_icons_test.dart
//   CC_LIVE=1 CC_LIVE_FEEDS="Codex,Komga 1" flutter test test/live/live_icons_test.dart

import 'package:comiccatcher_flutter/data/feed/feed_icon_discovery.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_profiles.dart';

/// An icon URL without its query or fragment; a data: URL cut short.
String _shown(String url) {
  if (url.startsWith('data:')) return '${url.substring(0, url.indexOf(',') + 1)} …';
  final u = Uri.parse(url);
  return '${u.host}${u.path}';
}

void main() {
  if (!liveTestsOn) {
    test('live icons', () {}, skip: kLiveSkipReason);
    return;
  }

  final profiles = liveProfiles();
  final withIcon = [for (final e in profiles.entries) if (e.value['icon_url'] is String) e.key];
  for (final name in liveFeedNames(withIcon)) {
    test(name, () async {
      final p = profiles[name];
      if (p == null) fail('no feed profile named "$name"');
      final python = p['icon_url'] as String?;
      if (python == null) fail('"$name" has no icon_url');
      final dio = createOpdsDio(liveAuth(p));
      addTearDown(dio.close);
      final icon = await discoverFeedIcon(dio, p['url'] as String);
      // ignore: avoid_print
      print('$name: ${icon == null ? 'none found' : '${icon.source}: ${_shown(icon.url)}'}'
          '${icon?.url == python ? '' : ' (Python: ${_shown(python)})'}');
      expect(icon, isNotNull, reason: 'Python found ${_shown(python)}');
    }, timeout: const Timeout(Duration(seconds: 90)));
  }
}
