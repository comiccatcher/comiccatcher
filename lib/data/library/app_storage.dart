// The app's own library folder: the default on phones until a folder is
// chosen. On Android it is private (no file manager or other app can reach
// it); on iOS it is the app's Documents folder itself, which the Files app
// shows as On My iPad > ComicCatcher (it was a ComicCatcher folder inside
// that, moved up once by flattenAppLibrary). On both
// it goes when the app is uninstalled, so it is shown as such, and comics
// left in it when another folder is chosen can be moved into that folder or
// deleted.

import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

import '../local/database.dart';
import '../local/library_scanner.dart';
import 'library_store.dart';

final _log = Logger('comiccatcher.lib.app_storage');

/// The app's library folder, inside its documents folder (Android; iOS's
/// old place).
const String kAppLibraryFolder = 'ComicCatcher';

/// iOS: the library is the documents folder itself, which holds nothing
/// else since the app's data moved to its support folder (app_data.dart).
bool get appStorageFlat => Platform.isIOS;

/// Folders iOS itself makes in the documents folder, left out of the
/// library: Inbox holds files opened in the app from another app.
const Set<String> kIosDocumentsSystemFolders = {'Inbox'};

/// How the app's own library folder is shown: Android's is private, iOS's
/// is in the Files app.
const String kAppStorageLabel = 'App storage (private)';
const String kAppStorageFilesLabel = 'App storage (in Files)';
String get appStorageLabel => Platform.isIOS ? kAppStorageFilesLabel : kAppStorageLabel;

/// The app's library folder under the documents folder [docsDir]: that
/// folder itself when [flat] (iOS).
String appStorageLibraryDir(String docsDir, {bool? flat}) =>
    (flat ?? appStorageFlat) ? docsDir : p.join(docsDir, kAppLibraryFolder);

/// iOS, once: the comics in the old library folder in [docsDir] moved up
/// into [docsDir] itself, the old folder deleted once empty. A name already
/// there is left where it was (and logged). The library rows need no
/// renaming: iOS's container path changes with each install, so the next
/// scan finds them anew either way.
Future<void> flattenAppLibrary(String docsDir) async {
  final old = Directory(p.join(docsDir, kAppLibraryFolder));
  if (!await old.exists()) return;
  for (final e in await old.list().toList()) {
    final to = p.join(docsDir, p.basename(e.path));
    if (await FileSystemEntity.type(to, followLinks: false) != FileSystemEntityType.notFound) {
      _log.warning('Library flatten: ${p.basename(e.path)} is already in Documents; left in $kAppLibraryFolder');
      continue;
    }
    await e.rename(to);
  }
  if (await old.list().isEmpty) await old.delete();
}

/// Whether the app's own folder moves: iOS gives the app a new container
/// (a new id in its path) on each install or update, so a saved path to
/// it goes stale. The library there is always the app's folder (no folder
/// chooser yet), so it is worked out again at each launch.
bool get appStorageMoves => Platform.isIOS;

/// Whether the app's own folder is the app's (phones): the default, and it
/// goes when the app is uninstalled (on iOS, visible in Files).
bool get appStorageIsPrivate => Platform.isAndroid || Platform.isIOS;

/// The comics in the folder [dir] (sub-folders too); none when it is
/// missing.
Future<List<StoreEntry>> comicsIn(String dir) async => [
      for (final e in await DirectoryStore(dir).list())
        if (!e.isDir && kComicExtensions.contains(p.extension(e.name).toLowerCase())) e,
    ];

/// Moves [comics] into the library [to], keeping their library rows
/// (reading progress) under their new ids. [onMoved] after each.
Future<void> moveComics(List<StoreEntry> comics, LibraryStore to, AppDatabase db, {void Function(int done)? onMoved}) async {
  var done = 0;
  for (final e in comics) {
    final id = await to.add(File(e.id), e.name);
    await db.renameComicPath(e.id, id);
    onMoved?.call(++done);
  }
}

/// Deletes [comics] and their library rows.
Future<void> deleteComicFiles(List<StoreEntry> comics, AppDatabase db) async {
  for (final e in comics) {
    final f = File(e.id);
    if (await f.exists()) await f.delete();
    await db.deleteComic(e.id);
  }
}
