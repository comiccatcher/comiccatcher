// The PyQt app's catalog profiles, for the live tests (CC_LIVE=1). Read at
// runtime from ~/.config/comiccatcher/feeds.json; credentials are never
// printed or stored.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/opds/opds_http.dart';

/// Whether live tests run: CC_LIVE=1 and the Python config is there.
bool get liveTestsOn => Platform.environment['CC_LIVE'] == '1' && _configFile.existsSync();

/// Why live tests are skipped.
const String kLiveSkipReason = 'set CC_LIVE=1 (needs ~/.config/comiccatcher/feeds.json)';

File get _configFile => File('${Platform.environment['HOME']}/.config/comiccatcher/feeds.json');

/// The profiles, by name.
Map<String, Map<String, dynamic>> liveProfiles() => {
      for (final p in (jsonDecode(_configFile.readAsStringSync()) as List).cast<Map<String, dynamic>>())
        p['name'] as String: p,
    };

/// The names CC_LIVE_FEEDS lists (comma separated), else [defaults].
List<String> liveFeedNames(List<String> defaults) =>
    (Platform.environment['CC_LIVE_FEEDS']?.split(',') ?? defaults).map((s) => s.trim()).toList();

/// A profile's sign-in, TLS policy and custom headers.
FeedAuth liveAuth(Map<String, dynamic> p) => FeedAuth(
      authType: p['auth_type'] as String? ?? kAuthNone,
      username: p['username'] as String?,
      password: p['password'] as String?,
      bearerToken: p['bearer_token'] as String?,
      apiKey: p['api_key'] as String?,
      verifySsl: p['verify_ssl'] as bool? ?? true,
      customHeaders: {
        for (final e in ((p['custom_headers'] as Map?) ?? const {}).entries)
          if (e.value is String) '${e.key}': e.value as String,
      },
    );
