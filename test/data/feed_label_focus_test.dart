// A catalog's Label Focus: its books' titles as the server sends them, or
// led by their series and number; per catalog.

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<void> _addFeed(AppDatabase db) =>
    db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Komga', url: 'http://h/opds'));

Future<String?> _focus(AppDatabase db) async => (await db.getFeedById('f1'))?.labelFocus;

void main() {
  test("a feed starts with the server's titles; Series is kept, and kept when the feed is edited", () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _addFeed(db);
    expect(await _focus(db), kLabelFocusSent);
    await db.setFeedLabelFocus('f1', kLabelFocusSeries);
    expect(await _focus(db), kLabelFocusSeries);
    await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Renamed', url: 'http://h/opds'));
    expect(await _focus(db), kLabelFocusSeries);
  });

  test("a schema 4 database gains the column (the server's titles); its feeds stay", () async {
    final dir = Directory.systemTemp.createTempSync('cc_migrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'db.sqlite'));
    // A schema 4 database: today's, less the new column.
    var db = AppDatabase(NativeDatabase(file));
    await _addFeed(db);
    await db.customStatement('ALTER TABLE feeds DROP COLUMN label_focus');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN feed_kind');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN layout');
    await db.customStatement('PRAGMA user_version = 4');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.getFeedById('f1'))!.name, 'Komga');
    expect(await _focus(db), kLabelFocusSent);
  });
}
