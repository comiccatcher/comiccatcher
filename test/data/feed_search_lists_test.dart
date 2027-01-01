import 'dart:io';

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<void> _addFeed(AppDatabase db) =>
    db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Codex', url: 'http://h/opds'));

/// [history, pinned] of feed f1.
Future<List<List<String>>> _lists(AppDatabase db) async {
  final l = await db.searchListsOf('f1');
  return [l.history, l.pinned];
}

void main() {
  test('a feed starts with no searches; its lists are kept and read back', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _addFeed(db);
    expect(await _lists(db), [<String>[], <String>[]]);
    await db.setSearchLists('f1', history: ['b', 'a']);
    await db.setSearchLists('f1', pinned: ['p']);
    expect(await _lists(db), [['b', 'a'], ['p']]);
  });

  test('editing a feed keeps its searches', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _addFeed(db);
    await db.setSearchLists('f1', history: ['a'], pinned: ['p']);
    await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Renamed', url: 'http://h/opds'));
    expect(await _lists(db), [['a'], ['p']]);
  });

  test('a schema 1 database gains the search lists; its feeds stay', () async {
    final dir = Directory.systemTemp.createTempSync('cc_migrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'db.sqlite'));
    // A schema 1 database: today's, less the new columns.
    var db = AppDatabase(NativeDatabase(file));
    await _addFeed(db);
    await db.customStatement('ALTER TABLE feeds DROP COLUMN search_history');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN pinned_searches');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN custom_headers');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN label_focus');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN feed_kind');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN layout');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN collapsed_groups');
    await db.customStatement('PRAGMA user_version = 1');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.getFeedById('f1'))!.name, 'Codex');
    expect(await _lists(db), [<String>[], <String>[]]);
    await db.setSearchLists('f1', history: ['x']);
    expect((await db.searchListsOf('f1')).history, ['x']);
  });
}
