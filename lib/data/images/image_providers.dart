// Riverpod access to cover images.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../opds/opds_http.dart';
import 'cover_cache.dart';

/// Folder (under the app cache directory) for cached cover originals.
const String kCoverCacheFolder = 'covers';

/// Folder for cached cover originals. Resolved at startup (main.dart);
/// null disables the disk cache (tests).
final coverDiskDirProvider = Provider<Directory?>((ref) => null);

/// Every cover cache in use, so Settings can empty them all.
final liveCoverCachesProvider = Provider<Set<CoverCache>>((ref) => <CoverCache>{});

/// One cover cache (and download queue) per set of credentials.
final coverCacheProvider = Provider.family<CoverCache, FeedAuth>((ref, auth) {
  final cache = CoverCache(createOpdsDio(auth), diskDir: ref.watch(coverDiskDirProvider));
  final live = ref.read(liveCoverCachesProvider)..add(cache);
  ref.onDispose(() => live.remove(cache));
  return cache;
});

/// Python _on_clear_thumbnails_clicked (image_manager.clear_disk_cache and
/// clear_memory_cache): every catalog cover, in memory and on disk. Covers
/// are downloaded again as they come into view.
Future<void> clearCoverCaches(Iterable<CoverCache> caches, Directory? diskDir) async {
  for (final c in caches) {
    c.clearMemory();
  }
  if (diskDir != null && await diskDir.exists()) await diskDir.delete(recursive: true);
}
