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
  ref.onDispose(loader.cancelAll);
  return loader;
});

/// Reading progression for a catalog's books, through a client with the
/// catalog's credentials and TLS policy.
final progressionSyncForProvider = Provider.family<ProgressionSync, FeedAuth>((ref, auth) {
  final dio = createOpdsDio(auth);
  ref.onDispose(dio.close);
  return ProgressionSync(dio, ref.watch(settingsProvider).deviceId);
});
