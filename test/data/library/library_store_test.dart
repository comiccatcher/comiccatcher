import 'dart:io';

import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late DirectoryStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('cc_store');
    store = DirectoryStore(root.path);
  });
  tearDown(() => root.deleteSync(recursive: true));

  File write(String rel, [List<int> bytes = const [1, 2, 3]]) =>
      File(p.joinAll([root.path, ...rel.split('/')]))
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);

  test('list: files and folders, nested, by relative path; hidden ones and their contents left out', () async {
    write('A.cbz');
    write('Sub/B.cbz', List.filled(10, 0));
    write('.hidden/C.cbz');
    write('Sub/.D.cbz');
    final entries = {for (final e in await store.list()) e.relPath: e};
    expect(entries.keys.toSet(), {'A.cbz', 'Sub', 'Sub/B.cbz'});
    expect(entries['Sub']!.isDir, isTrue);
    expect(entries['Sub/B.cbz']!.size, 10);
    expect(entries['Sub/B.cbz']!.id, p.join(root.path, 'Sub', 'B.cbz'));
    expect(entries['Sub/B.cbz']!.name, 'B.cbz');
    expect(entries['A.cbz']!.modifiedMs, File(p.join(root.path, 'A.cbz')).statSync().modified.millisecondsSinceEpoch);
  });

  test('a missing root: not available, and lists nothing', () async {
    final gone = DirectoryStore(p.join(root.path, 'gone'));
    expect(await gone.isAvailable(), isFalse);
    expect(await gone.list(), isEmpty);
    expect(await store.isAvailable(), isTrue);
  });

  test('relative and display paths', () {
    expect(store.relPathOf(p.join(root.path, 'Sub', 'B.cbz')), 'Sub/B.cbz');
    expect(store.displayPathOf('', appStorage: 'App storage'), root.path);
    expect(store.displayPathOf('Sub/Deeper', appStorage: 'App storage'), p.join(root.path, 'Sub', 'Deeper'));
    expect(store.displayPathOfComic(p.join(root.path, 'Sub', 'B.cbz'), appStorage: 'App storage'), p.join(root.path, 'Sub', 'B.cbz'));
    final outside = p.join(p.dirname(root.path), 'Other', 'C.cbz');
    expect(store.displayPathOfComic(outside, appStorage: 'App storage'), outside, reason: 'a comic from another library: its own path');
    expect(parentOf('Sub/Deeper/B.cbz'), 'Sub/Deeper');
    expect(parentOf('B.cbz'), '');
  });

  test('size and delete', () async {
    final f = write('A.cbz', List.filled(7, 0));
    expect(await store.sizeOf(f.path), 7);
    await store.delete(f.path);
    expect(f.existsSync(), isFalse);
    expect(await store.sizeOf(f.path), isNull);
    await store.delete(f.path); // already gone: nothing
  });

  test('open: the comic reached by its path', () async {
    final f = write('A.cbz', [9, 8, 7]);
    final opened = await store.open(f.path);
    expect(opened.ref.name, 'A.cbz');
    final source = await opened.ref.open();
    expect(await source.read(0, source.length), [9, 8, 7]);
    await source.close();
    await opened.release();
  });

  test('add: moved in under a free name; downloadTarget: a free name in the root', () async {
    write('A.cbz');
    final elsewhere = Directory.systemTemp.createTempSync('cc_store_dl');
    addTearDown(() => elsewhere.deleteSync(recursive: true));
    final download = File(p.join(elsewhere.path, 'x.part'))..writeAsBytesSync([5]);
    final id = await store.add(download, 'A.cbz');
    expect(id, p.join(root.path, 'A (2).cbz'));
    expect(File(id).readAsBytesSync(), [5]);
    expect(download.existsSync(), isFalse);
    expect(store.downloadTarget('A.cbz')!.path, p.join(root.path, 'A (3).cbz'));
    expect(store.downloadTarget('New.cbz')!.path, p.join(root.path, 'New.cbz'));
  });
}
