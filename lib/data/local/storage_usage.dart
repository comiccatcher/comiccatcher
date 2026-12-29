// What the app keeps on the device, and room left where it keeps it:
// Settings > Maintenance's storage.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../images/image_providers.dart';
import '../platform/disk_space.dart';
import '../providers.dart';
import 'app_data.dart';

/// The app's space by kind, in bytes. [library]: comics in the app's own
/// storage (phones), else 0 (a folder of the user's isn't the app's).
class StorageUsage {
  final int covers;
  final int database;
  final int other;
  final int library;
  const StorageUsage({required this.covers, required this.database, required this.other, required this.library});

  int get total => covers + database + other + library;
}

/// A partition's space, and what of the app's is on it.
class StoragePartition {
  final DiskSpace space;
  final bool appData;
  final bool library;
  const StoragePartition(this.space, {required this.appData, required this.library});
}

class StorageSummary {
  final StorageUsage usage;
  final List<StoragePartition> partitions;
  const StorageSummary(this.usage, this.partitions);
}

/// The bytes of the files under [path] (0 if it isn't there); links not
/// followed.
Future<int> folderSize(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is File) total += await entity.length();
  }
  return total;
}

Future<int> _fileSize(String path) async {
  final file = File(path);
  return await file.exists() ? file.length() : 0;
}

/// The app's partitions: the app data's and the library's, one entry when
/// they share one.
List<StoragePartition> partitionsOf(DiskSpace? appData, DiskSpace? library) => [
      if (appData != null) StoragePartition(appData, appData: true, library: appData == library),
      if (library != null && library != appData) StoragePartition(library, appData: false, library: true),
    ];

/// The library folder's files (comics or not, hidden ones left out) and
/// their bytes, by the library store's own listing (an Android granted
/// folder too). Counted again after a scan.
final libraryFolderUsageProvider = FutureProvider.autoDispose<({int files, int bytes})>((ref) async {
  ref.watch(scanStateProvider.select((s) => s.isScanning));
  final entries = await ref.watch(libraryStoreProvider).list();
  final files = entries.where((e) => !e.isDir);
  return (files: files.length, bytes: files.fold(0, (sum, e) => sum + e.size));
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
  final usage = StorageUsage(
    covers: await folderSize(p.join(dataDir, kLocalCoversFolder)) + (coverCache == null ? 0 : await folderSize(coverCache)),
    database: database,
    other: await _fileSize(p.join(dataDir, kLogFile)) + (iconDir == null ? 0 : await folderSize(iconDir)),
    library: appStorage != null && libraryDir == appStorage ? await folderSize(appStorage) : 0,
  );
  // A granted folder (Android: content://…) has no partition to ask about.
  final onDisk = !libraryDir.contains('://');
  return StorageSummary(
    usage,
    partitionsOf(await diskSpaceOf(dataDir), onDisk && libraryDir.isNotEmpty ? await diskSpaceOf(libraryDir) : null),
  );
});
