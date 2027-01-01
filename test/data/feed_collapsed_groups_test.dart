// A catalog's always-collapsed groups (a group it repeats on every page,
// such as Codex's Top Collections): their names, per catalog.

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<void> _addFeed(AppDatabase db) =>
    db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Codex', url: 'http://h/opds'));

void main() {
  test('a feed starts with none; its groups are kept and read back, editing the feed keeps them', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _addFeed(db);
    expect(await db.collapsedGroupsOf('f1'), isEmpty);
    await db.setCollapsedGroups('f1', {'Top Collections', 'Featured'});
    expect(await db.collapsedGroupsOf('f1'), {'Top Collections', 'Featured'});
    await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Renamed', url: 'http://h/opds'));
    expect(await db.collapsedGroupsOf('f1'), {'Top Collections', 'Featured'});
    await db.setCollapsedGroups('f1', {});
    expect(await db.collapsedGroupsOf('f1'), isEmpty);
  });

  test('a schema 3 database gains the column; its feeds stay', () async {
    final dir = Directory.systemTemp.createTempSync('cc_migrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'db.sqlite'));
    // A schema 3 database: today's, less the new column.
    var db = AppDatabase(NativeDatabase(file));
    await _addFeed(db);
    await db.customStatement('ALTER TABLE feeds DROP COLUMN label_focus');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN feed_kind');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN layout');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN collapsed_groups');
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.getFeedById('f1'))!.name, 'Codex');
    expect(await db.collapsedGroupsOf('f1'), isEmpty);
  });
}
