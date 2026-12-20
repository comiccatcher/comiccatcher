// Riverpod access to the v2 OPDS data layer.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'feed_loader.dart';
import 'opds_http.dart';

/// One feed loader (HTTP client + feed cache) per set of credentials, kept
/// for the app's lifetime, like the PyQt app's per-profile client.
final feedLoaderProvider = Provider.family<FeedLoader, FeedAuth>((ref, auth) {
  final loader = FeedLoader(createOpdsDio(auth));
  ref.onDispose(loader.cancelAll);
  return loader;
});
