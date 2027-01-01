// A catalog's layout (Cards, Mixed, Lists): per catalog, Mixed by
// default; kept when the catalog is edited; older databases gain it.

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<void> _addFeed(AppDatabase db) =>
    db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Komga', url: 'http://h/opds'));

Future<String?> _layout(AppDatabase db) async => (await db.getFeedById('f1'))?.layout;

void main() {
  test('a feed starts Mixed; Lists is kept, and kept when the feed is edited', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _addFeed(db);
    expect(await _layout(db), kCatalogLayoutMixed);
    await db.setFeedLayout('f1', kCatalogLayoutLists);
    expect(await _layout(db), kCatalogLayoutLists);
    await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Renamed', url: 'http://h/opds'));
    expect(await _layout(db), kCatalogLayoutLists);
  });

  test('a schema 6 database gains the column (Mixed); its feeds stay', () async {
    final dir = Directory.systemTemp.createTempSync('cc_migrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'db.sqlite'));
    // A schema 6 database: today's, less the new column.
    var db = AppDatabase(NativeDatabase(file));
    await _addFeed(db);
    await db.customStatement('ALTER TABLE feeds DROP COLUMN layout');
    await db.customStatement('PRAGMA user_version = 6');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.getFeedById('f1'))!.name, 'Komga');
    expect(await _layout(db), kCatalogLayoutMixed);
  });
}
