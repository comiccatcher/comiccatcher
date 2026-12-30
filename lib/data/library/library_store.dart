// Where the library's comics are: a folder on disk, or (on Android) a
// folder the user granted the app. The scanner lists it, the reader and
// scanner read comics from it, downloads go into it, and the library
// deletes from it, all through a LibraryStore.
//
// A comic is known by its id: on disk its absolute path, in a granted
// folder Android's reference to it. Its place in the library (for the
// Folders view) is its relative path.
//
// port: api/library_scanner.py (the walk), ui/views/local_library.py
//       (folders, deletes); Android's granted folders are new
//       (granted_folder_store.dart).

import 'dart:io';

import 'package:koni_archive/io.dart' as koni;
import 'package:path/path.dart' as p;

import 'app_storage.dart';
import 'fd_byte_source.dart';
import 'granted_folder_store.dart';

/// One file or folder of the library.
class StoreEntry {
  /// How the store knows it (a path, or Android's reference).
  final String id;

  /// Its place in the library, '/'-separated ('Sub/A.cbz').
  final String relPath;
  final bool isDir;
  final int size;

  /// Last modified, milliseconds since the epoch.
  final int modifiedMs;

  const StoreEntry({required this.id, required this.relPath, required this.isDir, this.size = 0, this.modifiedMs = 0});

  String get name => p.posix.basename(relPath);
}

/// A comic opened for reading: how a worker isolate reaches its bytes
/// ([ref] can be sent to one), and what to do when done.
class OpenedComic {
  final ComicSourceRef ref;
  final Future<void> Function() release;
  const OpenedComic(this.ref, this.release);
}

/// What a worker isolate opens a comic's bytes from: sendable between
/// isolates.
sealed class ComicSourceRef {
  const ComicSourceRef();

  /// The comic's name with its extension (formats are told by it).
  String get name;

  /// Its bytes, positionally (in whichever isolate calls this).
  Future<koni.ByteSource> open();
}

/// A file on disk.
final class PathSourceRef extends ComicSourceRef {
  final String path;
  const PathSourceRef(this.path);

  @override
  String get name => p.basename(path);

  @override
  Future<koni.ByteSource> open() => koni.FileByteSource.open(path);
}

abstract interface class LibraryStore {
  /// The library's root, as the setting holds it.
  String get root;

  /// The root for people to read; the app's own folder (see
  /// libraryStoreFor) as [appStorage], its name in the app's language.
  String displayRoot({required String appStorage});

  /// Whether the root is there to be read (a missing folder, a withdrawn
  /// grant: the library is then left as it is, not emptied).
  Future<bool> isAvailable();

  /// Everything under the root, folders included, recursively; hidden
  /// entries (a leading '.') and what they hold are left out. Empty when
  /// the root can't be read.
  Future<List<StoreEntry>> list();

  /// The relative path of the comic [id].
  String relPathOf(String id);

  /// The library folder [relPath] ('' the root) for people to read
  /// ([appStorage] as in displayRoot).
  String displayPathOf(String relPath, {required String appStorage});

  /// Opens the comic [id] for reading.
  Future<OpenedComic> open(String id);

  /// The comic [id]'s size in bytes, or null when it can't be told.
  Future<int?> sizeOf(String id);

  /// Deletes the comic [id]; nothing when it is already gone.
  Future<void> delete(String id);

  /// Puts [file] (a finished download) into the root as [name], or a
  /// free variant of it ('name (2).cbz'); the file is moved or copied and
  /// removed. Returns the comic's id.
  Future<String> add(File file, String name);

  /// Where a download is written: a free [name] in the root when the root
  /// is a plain folder (made if missing), so it is already in place; else
  /// null (download elsewhere and [add] it).
  File? downloadTarget(String name);
}

extension LibraryStoreNames on LibraryStore {
  /// The comic [id]'s file name ('A.cbz').
  String fileNameOf(String id) => p.posix.basename(relPathOf(id));

  /// The comic [id]'s file name without its extension ('A').
  String stemOf(String id) => p.posix.basenameWithoutExtension(relPathOf(id));

  /// Where the comic [id] is, for people to read ('/home/me/Comics/Sub/A.cbz';
  /// 'Comics/Sub/A.cbz' in a granted folder).
  String displayPathOfComic(String id, {required String appStorage}) =>
      displayPathOf(relPathOf(id), appStorage: appStorage);
}

/// A folder on disk.
class DirectoryStore implements LibraryStore {
  @override
  final String root;

  /// The app's own folder: shown by name (in the app's language), not by
  /// its path.
  final bool isAppStorage;

  DirectoryStore(this.root, {this.isAppStorage = false});

  @override
  String displayRoot({required String appStorage}) => isAppStorage ? appStorage : root;

  @override
  Future<bool> isAvailable() => Directory(root).exists();

  @override
  Future<List<StoreEntry>> list() async {
    final out = <StoreEntry>[];
    final dir = Directory(root);
    if (!await dir.exists()) return out;
    Future<void> walk(Directory d) async {
      final List<FileSystemEntity> children;
      try {
        children = await d.list(followLinks: true).toList();
      } catch (_) {
        return; // A folder that can't be read is skipped.
      }
      for (final e in children) {
        if (p.basename(e.path).startsWith('.')) continue;
        // iOS's own folders in the documents folder (the library there).
        if (Platform.isIOS && d.path == root && kIosDocumentsSystemFolders.contains(p.basename(e.path))) continue;
        final rel = p.relative(e.path, from: root).replaceAll(r'\', '/');
        if (e is Directory) {
          out.add(StoreEntry(id: e.absolute.path, relPath: rel, isDir: true));
          await walk(e);
        } else if (e is File) {
          try {
            final stat = await e.stat();
            out.add(StoreEntry(
              id: e.absolute.path,
              relPath: rel,
              isDir: false,
              size: stat.size,
              modifiedMs: stat.modified.millisecondsSinceEpoch,
            ));
          } catch (_) {}
        }
      }
    }

    await walk(dir);
    return out;
  }

  @override
  String relPathOf(String id) => p.relative(id, from: root).replaceAll(r'\', '/');

  @override
  String displayPathOf(String relPath, {required String appStorage}) {
    if (relPath.isEmpty) return displayRoot(appStorage: appStorage);
    if (isAppStorage) return '$appStorage/$relPath';
    return p.normalize(p.joinAll([root, ...relPath.split('/')]));
  }

  @override
  Future<OpenedComic> open(String id) async => OpenedComic(PathSourceRef(id), () async {});

  @override
  Future<int?> sizeOf(String id) async {
    try {
      return await File(id).length();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String id) async {
    final f = File(id);
    if (await f.exists()) await f.delete();
  }

  @override
  Future<String> add(File file, String name) async {
    final target = freeFileIn(Directory(root), name);
    if (p.equals(file.path, target.path)) return target.path;
    await target.parent.create(recursive: true);
    try {
      await file.rename(target.path);
    } on FileSystemException {
      // Another file system: copy, then remove.
      await file.copy(target.path);
      await file.delete();
    }
    return target.path;
  }

  @override
  File? downloadTarget(String name) {
    final dir = Directory(root);
    dir.createSync(recursive: true);
    return freeFileIn(dir, name);
  }
}

/// Characters a file name can't hold on some system.
final RegExp kUnsafeFileNameChars = RegExp(r'[\\/:*?"<>|\x00-\x1f]');

/// [name] safe as a file's name on any system (each unsafe character an
/// underscore, trimmed).
String safeFileName(String name) => name.replaceAll(kUnsafeFileNameChars, '_').trim();

/// The first number given to a name already taken ('name (2).cbz').
const int kFirstFreeNameNumber = 2;

/// [name] in [dir], or the first of 'stem (2).ext', 'stem (3).ext' ...
/// not taken.
File freeFileIn(Directory dir, String name) {
  final stem = p.basenameWithoutExtension(name);
  final ext = p.extension(name);
  var candidate = File(p.join(dir.path, name));
  for (var i = kFirstFreeNameNumber; candidate.existsSync(); i++) {
    candidate = File(p.join(dir.path, '$stem ($i)$ext'));
  }
  return candidate;
}

/// The folder holding [relPath] ('Sub/A.cbz' -> 'Sub'; '' the root).
String parentOf(String relPath) {
  final i = relPath.lastIndexOf('/');
  return i < 0 ? '' : relPath.substring(0, i);
}

/// A document open as a file handle (Android's granted folders).
final class FdSourceRef extends ComicSourceRef {
  final int fd;
  @override
  final String name;
  const FdSourceRef(this.fd, this.name);

  @override
  Future<koni.ByteSource> open() async => FdByteSource(fd, name: name);
}

/// The store for the library setting [root]; [appStorageDir], the app's
/// own folder, is shown by name (displayRoot's appStorage).
LibraryStore libraryStoreFor(String root, {String? appStorageDir}) {
  if (isGrantedFolder(root)) return GrantedFolderStore(root);
  return DirectoryStore(root, isAppStorage: root == appStorageDir);
}
