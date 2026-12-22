// Riverpod access to the v2 OPDS data layer.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/progression_sync.dart';
import '../providers.dart';
import 'feed_loader.dart';
import 'opds_http.dart';

/// One feed loader (HTTP client + feed cache) per set of credentials, kept
/// for the app's lifetime, like the PyQt app's per-profile client.
final feedLoaderProvider = Provider.family<FeedLoader, FeedAuth>((ref, auth) {
  final loader = FeedLoader(createOpdsDio(auth));
  final live = ref.read(liveFeedLoadersProvider)..add(loader);
  ref.onDispose(() {
    live.remove(loader);
    loader.cancelAll();
  });
  return loader;
});

/// Every feed loader in use, so Settings can empty them all.
final liveFeedLoadersProvider = Provider<Set<FeedLoader>>((ref) => <FeedLoader>{});

/// Python _on_clear_metadata_clicked (opds_client.clear_cache): every cached
/// feed and manifest; pages are fetched again when next opened.
void clearFeedCaches(Iterable<FeedLoader> loaders) {
  for (final l in loaders) {
    l.clearCache();
  }
}

/// Reading progression for a catalog's books, through a client with the
/// catalog's credentials and TLS policy.
final progressionSyncForProvider = Provider.family<ProgressionSync, FeedAuth>((ref, auth) {
  final dio = createOpdsDio(auth);
  ref.onDispose(dio.close);
  return ProgressionSync(dio, ref.watch(settingsProvider).deviceId);
});
