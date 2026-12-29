// What the app keeps on the device, and room left where it keeps it
// (Settings > Maintenance's storage); and what the library folder holds,
// and room left on its partition (Settings > Library).

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../images/image_providers.dart';
import '../library/app_storage.dart' show appStorageFlat;
import '../platform/disk_space.dart';
import '../providers.dart';
import 'app_data.dart';

/// iOS: the Files app's Recently Deleted for the app's own folder, hidden
/// in it (the library's folder, on iOS: the app's Documents).
const String kIosTrashFolder = '.Trash';

/// The app's space by kind, in bytes. [library]: comics in the app's own
/// storage (phones), else 0 (a folder of the user's isn't the app's).
/// [trash]: iOS's Recently Deleted there (still taking the space).
class StorageUsage {
  final int covers;
  final int database;
  final int other;
  final int library;
  final int trash;
  const StorageUsage({
    required this.covers,
    required this.database,
    required this.other,
    required this.library,
    this.trash = 0,
  });

  int get total => covers + database + other + library + trash;
}

/// The app's space, and its data's partition's (null if it can't be told).
class StorageSummary {
  final StorageUsage usage;
  final DiskSpace? space;
  const StorageSummary(this.usage, this.space);
}

/// The library folder's files and their bytes, and its partition's space:
/// null when the library is the app's own storage (Maintenance's already)
/// or a granted folder (Android: content://…, none to ask about).
typedef LibraryFolderUsage = ({int files, int bytes, DiskSpace? space});

/// The bytes of the files under [path] (0 if it isn't there); links not
/// followed; hidden files and folders left out (as the library's listing
/// does: iOS's Recently Deleted is one).
Future<int> folderSize(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    if (p.split(p.relative(entity.path, from: path)).any((part) => part.startsWith('.'))) continue;
    total += await entity.length();
  }
  return total;
}

Future<int> _fileSize(String path) async {
  final file = File(path);
  return await file.exists() ? file.length() : 0;
}

/// The library folder's files (comics or not, hidden ones left out) and
/// their bytes, by the library store's own listing (an Android granted
/// folder too); its partition's space. Counted again after a scan.
final libraryFolderUsageProvider = FutureProvider.autoDispose<LibraryFolderUsage>((ref) async {
  ref.watch(scanStateProvider.select((s) => s.isScanning));
  final libraryDir = ref.watch(settingsProvider.select((s) => s.libraryDir));
  final appStorage = ref.watch(appStorageLibraryDirProvider);
  final entries = await ref.watch(libraryStoreProvider).list();
  final files = entries.where((e) => !e.isDir);
  final ownDisk = libraryDir.isNotEmpty && libraryDir != appStorage && !libraryDir.contains('://');
  return (
    files: files.length,
    bytes: files.fold(0, (sum, e) => sum + e.size),
    space: ownDisk ? await diskSpaceOf(libraryDir) : null,
  );
});

/// Looked up when Settings shows it; refreshed (invalidated) after a cache
/// is cleared.
final storageSummaryProvider = FutureProvider.autoDispose<StorageSummary>((ref) async {
  final dataDir = await ref.watch(appDataDirProvider.future);
  final libraryDir = ref.watch(settingsProvider.select((s) => s.libraryDir));
  final appStorage = ref.watch(appStorageLibraryDirProvider);
  final coverCache = ref.watch(coverDiskDirProvider)?.path;
  final iconDir = ref.watch(feedIconDirProvider)?.path;
  final database = [
    for (final name in [kDatabaseFile, for (final suffix in kDatabaseCompanions) '$kDatabaseFile$suffix'])
      await _fileSize(p.join(dataDir, name)),
  ].fold(0, (a, b) => a + b);
  final inAppStorage = appStorage != null && libraryDir == appStorage;
  final usage = StorageUsage(
    covers: await folderSize(p.join(dataDir, kLocalCoversFolder)) + (coverCache == null ? 0 : await folderSize(coverCache)),
    database: database,
    other: await _fileSize(p.join(dataDir, kLogFile)) + (iconDir == null ? 0 : await folderSize(iconDir)),
    library: inAppStorage ? await folderSize(appStorage) : 0,
    trash: inAppStorage && appStorageFlat ? await folderSize(p.join(appStorage, kIosTrashFolder)) : 0,
  );
  return StorageSummary(usage, await diskSpaceOf(dataDir));
});
