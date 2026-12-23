// The library book's info and saved page, and the shelf of books around it.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _fixture = 'test/fixtures/reader_book.cbz';

Future<(AppDatabase, Comic)> _comic() async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final id = await db.into(db.comics).insert(ComicsCompanion.insert(
        filePath: _fixture,
        fileMtime: 0,
        series: const Value('Saga'),
        issue: const Value('3'),
        title: const Value('The Book'),
        pageCount: const Value(6),
        writer: const Value('W. Riter'),
        penciller: const Value('Ann Artist'),
        inker: const Value('Ann Artist'),
        publisher: const Value('Pub Co'),
        month: const Value('5'),
        year: const Value('2020'),
        summary: const Value('What happens.'),
      ));
  return (db, await (db.select(db.comics)..where((c) => c.id.equals(id))).getSingle());
}

void main() {
  test("a library book's info: the library fields, not what the header shows", () async {
    final (db, comic) = await _comic();
    final info = LocalReaderBook(comic, db, _store(comic)).info;
    expect(info.data['credits'], 'Writer: W. Riter\nPenciller: Ann Artist\nInker: Ann Artist');
    expect(info.data['publisher'], 'Pub Co');
    expect(info.data['published'], 'May 2020');
    expect(info.data['summary'], 'What happens.');
    expect(info.data.containsKey('title'), isFalse);
    expect(info.data.containsKey('series'), isFalse);
    expect(info.data.containsKey('pages'), isFalse);
    expect(info.cover, isA<LocalBookCover>().having((c) => c.filePath, 'filePath', _fixture));
  });

  test('a library book opens at the page saved now, not when it was made', () async {
    final (db, comic) = await _comic();
    final book = LocalReaderBook(comic, db, _store(comic)); // currentPage 0
    await (db.update(db.comics)..where((c) => c.id.equals(comic.id))).write(const ComicsCompanion(currentPage: Value(4)));
    final opened = await book.open();
    addTearDown(opened.source.close);
    expect(opened.startIndex, 4);
  });

  test("the shelf's neighbours stop at either end", () {
    final shelf = ReaderShelf(length: 3, bookAt: (i) => throw UnimplementedError());
    expect(shelf.neighbour(1, 1), 2);
    expect(shelf.neighbour(1, -1), 0);
    expect(shelf.neighbour(2, 1), isNull);
    expect(shelf.neighbour(0, -1), isNull);
  });
}

/// The comic's folder as the library.
LibraryStore _store(Comic comic) => DirectoryStore(p.dirname(comic.filePath));
