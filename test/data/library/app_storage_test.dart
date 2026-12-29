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
    expect(store.displayRoot(appStorage: 'Mine'), 'Mine');
    expect(store.displayPathOf('Sub', appStorage: 'Mine'), 'Mine/Sub');
    expect(libraryStoreFor(chosen.path, appStorageDir: app.path).displayRoot(appStorage: 'Mine'), chosen.path);
    expect(appStorageLibraryDir('/docs', flat: false), p.join('/docs', kAppLibraryFolder));
    expect(appStorageLibraryDir('/docs', flat: true), '/docs', reason: "iOS: Documents itself");
  });
}
