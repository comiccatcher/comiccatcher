import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import '../library/library_store.dart';
import 'comicbox.dart';
import 'database.dart';

// Named constants to avoid hardcoded string/integer literals
const Set<String> kComicExtensions = {'.cbz', '.pdf', '.cbt', '.cbr', '.cb7'};
const String kUnknownComic = 'Unknown Comic';
const String kStatusError = 'error';
const String kDiscoveringFilesMessage = 'Discovering files...';

class LibraryScanner {
  final AppDatabase db;
  String libraryDir;
  bool _isScanning = false;
  bool _cancelFlag = false;

  void Function(int current, int total, String message) onProgress = (c, t, m) {};
  void Function(bool changed) onFinished = (c) {};
  void Function(String filePath, Uint8List coverBytes) onCover = (f, b) {};

  /// The library's folders as the scan found them (relative paths).
  void Function(List<String> folders) onFolders = (f) {};

  LibraryScanner({required this.db, required this.libraryDir});

  bool get isScanning => _isScanning;

  void cancel() {
    _cancelFlag = true;
  }

  /// Scans the library directory. Returns true if changes were made.
  Future<bool> scan() async {
    if (_isScanning) return false;
    _isScanning = true;
    _cancelFlag = false;
    var hasChanges = false;

    try {
      onProgress(0, 0, kDiscoveringFilesMessage);
      final store = libraryStoreFor(libraryDir);
      if (!await store.isAvailable()) {
        _isScanning = false;
        onFinished(false);
        return false;
      }

      final entries = await store.list();
      onFolders([for (final e in entries) if (e.isDir) e.relPath]);
      final files = [
        for (final e in entries)
          if (!e.isDir && kComicExtensions.contains(p.extension(e.name).toLowerCase())) e,
      ];
      if (_cancelFlag) {
        onFinished(false);
        return false;
      }

      final totalFiles = files.length;
      var processed = 0;

      // Get all existing comics from database to map filePath -> mtime
      final dbComics = await db.getAllComics();
      final dbState = {
        for (final c in dbComics) c.filePath: c.fileMtime
      };

      final toUpdate = <StoreEntry>[];
      final currentPaths = <String>{};

      for (final file in files) {
        final pathStr = file.id;
        currentPaths.add(pathStr);

        final mtime = file.modifiedMs.toDouble();

        final dbMtime = dbState[pathStr];
        if (dbMtime == null || dbMtime < mtime) {
          toUpdate.add(file);
        }
      }

      if (toUpdate.isNotEmpty) {
        hasChanges = true;

        for (final file in toUpdate) {
          if (_cancelFlag) break;

          final pathStr = file.id;
          final mtime = file.modifiedMs.toDouble();

          try {
            final opened = await store.open(file.id);
            final readout = await readComic(opened.ref, release: opened.release);
            final rawMeta = Comicbox(file.name).dictFrom(readout);
            final flat = Comicbox.flatten(rawMeta);

            final cover = readout.cover;
            if (cover != null) onCover(pathStr, cover);

            // Build ComicsCompanion for database insert
            final companion = ComicsCompanion(
              filePath: Value(pathStr),
              fileMtime: Value(mtime),
              title: Value(flat['title']?.toString()),
              series: Value(flat['series']?.toString()),
              issue: Value(flat['issue']?.toString()),
              volume: Value(flat['volume']?.toString()),
              year: Value(flat['year']?.toString()),
              month: Value(flat['month']?.toString()),
              publisher: Value(flat['publisher']?.toString()),
              summary: Value(flat['summary']?.toString()),
              pageCount: Value(readout.pageCount),
              writer: Value(flat['writer']?.toString()),
              penciller: Value(flat['penciller']?.toString()),
              inker: Value(flat['inker']?.toString()),
              colorist: Value(flat['colorist']?.toString()),
              letterer: Value(flat['letterer']?.toString()),
              editor: Value(flat['editor']?.toString()),
              coverArtist: Value(flat['cover_artist']?.toString() ?? flat['coverArtist']?.toString()),
              manga: Value(flat['manga']?.toString()),
              notes: Value(flat['notes']?.toString()),
              imprint: Value(flat['imprint']?.toString()),
              genre: Value(flat['genre']?.toString()),
              web: Value(flat['web']?.toString()),
              status: const Value(null),
            );

            await db.upsertComic(companion);
          } catch (_) {
            // Set error state in DB if insert fails
            final companion = ComicsCompanion(
              filePath: Value(pathStr),
              fileMtime: Value(mtime),
              status: const Value(kStatusError),
            );
            await db.upsertComic(companion);
          }

          processed++;
          onProgress(processed, totalFiles, 'Updated $processed/$totalFiles...');
        }
      }

      if (!_cancelFlag) {
        onProgress(totalFiles, totalFiles, '');
        final removedCount = await db.removeMissingComics(currentPaths.toList());
        if (removedCount > 0) {
          hasChanges = true;
        }
      }

      onFinished(hasChanges);
      return hasChanges;
    } catch (_) {
      onFinished(false);
      return false;
    } finally {
      _isScanning = false;
    }
  }


}
