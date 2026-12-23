// Reading progress, Mark Read and Mark Unread as Python's local_db:
// last_read in seconds.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.into(db.comics).insert(ComicsCompanion.insert(filePath: '/a.cbz', fileMtime: 0, pageCount: const Value(10)));
  });
  tearDown(() => db.close());

  Future<Comic> comic() => db.select(db.comics).getSingle();
  double now() => DateTime.now().millisecondsSinceEpoch / 1000;

  test('progress and Mark Read: the page, and now in seconds', () async {
    await db.updateComicProgress((await comic()).id, 4);
    var c = await comic();
    expect(c.currentPage, 4);
    expect(c.lastRead, closeTo(now(), 5));

    await db.markRead(c);
    c = await comic();
    expect(c.currentPage, 10);
    expect(c.lastRead, closeTo(now(), 5));
  });

  test('Mark Unread: back to the start; when it was read stays', () async {
    await db.markRead(await comic());
    final read = (await comic()).lastRead;
    await db.markUnread(await comic());
    final c = await comic();
    expect(c.currentPage, 0);
    expect(c.lastRead, read);
  });

  test('Mark Read with no page count: page 9999, as Python', () async {
    await (db.update(db.comics)).write(const ComicsCompanion(pageCount: Value(null)));
    await db.markRead(await comic());
    expect((await comic()).currentPage, kUnknownPageCount);
  });
}
