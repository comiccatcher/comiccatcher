// Where the app keeps its own data: the library's database and cover
// thumbnails, and the log. That's the system's hidden folder for app data
// (Linux ~/.local/share/<app id>, Windows AppData, iOS Library/Application
// Support), so it stays out of the user's files. They were once under
// Documents (on iOS shown in the Files app; on Linux, where Documents can
// be the home folder, in ~/comiccatcher): moveOldAppData brings them over.

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

final _log = Logger('comiccatcher.app_data');

/// The app's folder inside the system's folder for app data.
const String kAppDataFolder = 'comiccatcher';

/// The library's database, in the app's folder.
const String kDatabaseFile = 'comiccatcher.sqlite';

/// The app's log, in the app's folder.
const String kLogFile = 'comiccatcher.log';

/// The library's cover thumbnails, in the app's folder.
const String kLocalCoversFolder = 'covers';

/// SQLite's companions of a database file, moved with it.
const List<String> kDatabaseCompanions = ['-wal', '-shm', '-journal'];

/// The app's folder in [base] (the system's folder for app data, or the
/// Documents folder for the old place).
String appDataDirIn(String base) => p.join(base, kAppDataFolder);

/// The app's folder.
Future<String> appDataDir() async => appDataDirIn((await getApplicationSupportDirectory()).path);

/// Moves the database and covers from [from] (their old folder) to [to],
/// each only where [to] has none yet (so nothing there is overwritten);
/// then removes [from] if nothing is left in it.
Future<void> moveOldAppData({required String from, required String to}) async {
  if (p.equals(from, to) || !await Directory(from).exists()) return;
  final names = [
    kDatabaseFile,
    for (final suffix in kDatabaseCompanions) '$kDatabaseFile$suffix',
    kLocalCoversFolder,
  ];
  // The database and its companions go together or not at all.
  final hasDatabase = await File(p.join(to, kDatabaseFile)).exists();
  for (final name in names) {
    if (name != kLocalCoversFolder && hasDatabase) continue;
    final source = p.join(from, name);
    final target = p.join(to, name);
    final type = await FileSystemEntity.type(source);
    if (type == FileSystemEntityType.notFound) continue;
    if (await FileSystemEntity.type(target) != FileSystemEntityType.notFound) continue;
    try {
      await Directory(to).create(recursive: true);
      await _move(source, target, type);
      _log.info('Moved $source to $target');
    } on FileSystemException catch (e) {
      _log.warning('Could not move $source to $target: $e');
    }
  }
  final left = await Directory(from).list().isEmpty;
  if (left) await Directory(from).delete();
}

/// Renames, or (across drives, where a rename can't) copies then deletes.
Future<void> _move(String source, String target, FileSystemEntityType type) async {
  try {
    if (type == FileSystemEntityType.directory) {
      await Directory(source).rename(target);
    } else {
      await File(source).rename(target);
    }
    return;
  } on FileSystemException {
    // Fall through to copying.
  }
  if (type == FileSystemEntityType.directory) {
    await _copyDir(Directory(source), Directory(target));
    await Directory(source).delete(recursive: true);
  } else {
    await File(source).copy(target);
    await File(source).delete();
  }
}

Future<void> _copyDir(Directory source, Directory target) async {
  await target.create(recursive: true);
  await for (final entity in source.list()) {
    final dest = p.join(target.path, p.basename(entity.path));
    if (entity is Directory) {
      await _copyDir(entity, Directory(dest));
    } else if (entity is File) {
      await entity.copy(dest);
    }
  }
}
