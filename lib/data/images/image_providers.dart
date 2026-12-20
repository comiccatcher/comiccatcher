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

/// One cover cache (and download queue) per set of credentials.
final coverCacheProvider = Provider.family<CoverCache, FeedAuth>((ref, auth) {
  return CoverCache(createOpdsDio(auth), diskDir: ref.watch(coverDiskDirProvider));
});
