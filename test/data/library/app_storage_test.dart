import 'dart:io';

import 'package:comiccatcher_flutter/data/library/app_storage.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory app, chosen;
  late AppDatabase db;

  setUp(() {
    app = Directory.systemTemp.createTempSync('cc_app');
    chosen = Directory.systemTemp.createTempSync('cc_chosen');
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await db.close();
    app.deleteSync(recursive: true);
    chosen.deleteSync(recursive: true);
  });

  Future<String> comic(String rel, {int page = 0}) async {
    final f = File(p.joinAll([app.path, ...rel.split('/')]))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1, 2, 3]);
    await db.into(db.comics).insert(ComicsCompanion.insert(filePath: f.path, fileMtime: 1, currentPage: Value(page)));
    return f.path;
  }

  test('comicsIn: comics only, sub-folders too; none for a missing folder', () async {
    await comic('A.cbz');
    await comic('Sub/B.cbr');
    File(p.join(app.path, 'notes.txt')).writeAsStringSync('x');
    expect({for (final e in await comicsIn(app.path)) e.relPath}, {'A.cbz', 'Sub/B.cbr'});
    expect(await comicsIn(p.join(app.path, 'gone')), isEmpty);
  });

  test('moveComics: into the chosen folder, the library rows (progress) following', () async {
    final a = await comic('A.cbz', page: 7);
    await comic('Sub/B.cbz');
    final moved = <int>[];
    await moveComics(await comicsIn(app.path), DirectoryStore(chosen.path), db, onMoved: moved.add);
    expect(moved, [1, 2]);
    expect(File(a).existsSync(), isFalse);
    expect(File(p.join(chosen.path, 'A.cbz')).readAsBytesSync(), [1, 2, 3]);
    expect(File(p.join(chosen.path, 'B.cbz')).existsSync(), isTrue);
    final rows = {for (final c in await db.select(db.comics).get()) c.filePath: c.currentPage};
    expect(rows, {p.join(chosen.path, 'A.cbz'): 7, p.join(chosen.path, 'B.cbz'): 0});
  });

  test('deleteComicFiles: files and rows gone', () async {
    final a = await comic('A.cbz');
    await deleteComicFiles(await comicsIn(app.path), db);
    expect(File(a).existsSync(), isFalse);
    expect(await db.select(db.comics).get(), isEmpty);
  });

  test('the app folder is shown as private storage; others by their path', () {
    final store = libraryStoreFor(app.path, appStorageDir: app.path);
    expect(store.displayRoot, kAppStorageLabel);
    expect(store.displayPathOf('Sub'), '$kAppStorageLabel/Sub');
    expect(libraryStoreFor(chosen.path, appStorageDir: app.path).displayRoot, chosen.path);
    expect(appStorageLibraryDir('/docs', flat: false), p.join('/docs', kAppLibraryFolder));
    expect(appStorageLibraryDir('/docs', flat: true), '/docs', reason: "iOS: Documents itself");
  });

  group('flattenAppLibrary (iOS: the library moves up into Documents)', () {
    late Directory docs;
    setUp(() => docs = Directory.systemTemp.createTempSync('cc_flatten'));
    tearDown(() => docs.deleteSync(recursive: true));

    File put(String rel) => File(p.join(docs.path, rel))
      ..createSync(recursive: true)
      ..writeAsStringSync(rel);

    test('comics and folders move up; the old folder goes', () async {
      put('$kAppLibraryFolder/A.cbz');
      put('$kAppLibraryFolder/Series/B.cbr');
      await flattenAppLibrary(docs.path);
      expect(File(p.join(docs.path, 'A.cbz')).readAsStringSync(), '$kAppLibraryFolder/A.cbz');
      expect(File(p.join(docs.path, 'Series', 'B.cbr')).existsSync(), isTrue);
      expect(Directory(p.join(docs.path, kAppLibraryFolder)).existsSync(), isFalse);
    });

    test('a name already in Documents is left where it was, not overwritten', () async {
      put('A.cbz');
      put('$kAppLibraryFolder/A.cbz');
      put('$kAppLibraryFolder/C.cbz');
      await flattenAppLibrary(docs.path);
      expect(File(p.join(docs.path, 'A.cbz')).readAsStringSync(), 'A.cbz');
      expect(File(p.join(docs.path, kAppLibraryFolder, 'A.cbz')).existsSync(), isTrue);
      expect(File(p.join(docs.path, 'C.cbz')).existsSync(), isTrue);
    });

    test('nothing to do without the old folder', () async {
      put('A.cbz');
      await flattenAppLibrary(docs.path);
      expect(docs.listSync().map((e) => p.basename(e.path)), ['A.cbz']);
    });
  });
}
