// A catalog's kind of feed (OPDS 2 or 1.2): found by a connection test or
// by browsing it, saved with it, shown on the catalog list. Made-up
// catalogs.

import 'dart:io';

import 'package:comiccatcher_flutter/data/feed/connection_test.dart';
import 'package:comiccatcher_flutter/data/feed/feed_save.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Looks for no icons.
class _NoIcons extends FeedIconStore {
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async {}
}

const _url = 'http://catalog.example.test/opds';

Future<String?> _kind(AppDatabase db, String id) async => (await db.getFeedById(id))?.feedKind;

void main() {
  group('feedKindOf', () {
    test('a JSON object is OPDS 2; an Atom feed (prefixed or not) OPDS 1.2', () {
      expect(feedKindOf('{"metadata": {"title": "Shelf"}}'), kFeedKindOpds2);
      expect(feedKindOf('<?xml version="1.0"?>\n<feed xmlns="http://www.w3.org/2005/Atom"><title>Shelf</title></feed>'),
          kFeedKindOpds12);
      expect(feedKindOf('<atom:feed xmlns:atom="http://www.w3.org/2005/Atom"></atom:feed>'), kFeedKindOpds12);
    });
    test('anything else is unknown', () {
      expect(feedKindOf(null), isNull);
      expect(feedKindOf('<html><body>Sign in</body></html>'), isNull);
      expect(feedKindOf('[1, 2]'), isNull);
    });
  });

  group('saved', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    FeedDraft draft({String url = _url, String? kind}) =>
        FeedDraft(name: 'Invented Comics', url: url, pagingMode: 'scrolled', feedKind: kind);

    test('unknown until tested or browsed; browsing saves it', () async {
      final id = await saveFeed(db, _NoIcons(), draft());
      expect(await _kind(db, id), isNull);
      await db.setFeedKind(id, kFeedKindOpds12);
      expect(await _kind(db, id), kFeedKindOpds12);
    });

    test('a test saves its kind; untested, the same address keeps it, another forgets it', () async {
      final id = await saveFeed(db, _NoIcons(), draft(kind: kFeedKindOpds12));
      expect(await _kind(db, id), kFeedKindOpds12);
      await saveFeed(db, _NoIcons(), draft(), existing: await db.getFeedById(id));
      expect(await _kind(db, id), kFeedKindOpds12, reason: 'same address');
      await saveFeed(db, _NoIcons(), draft(kind: kFeedKindOpds2), existing: await db.getFeedById(id));
      expect(await _kind(db, id), kFeedKindOpds2, reason: 'tested again');
      await saveFeed(db, _NoIcons(), draft(url: '$_url/v2'), existing: await db.getFeedById(id));
      expect(await _kind(db, id), isNull, reason: 'another address, untested');
    });
  });

  test('a schema 5 database gains the column (unknown); its feeds stay', () async {
    final dir = Directory.systemTemp.createTempSync('cc_migrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'db.sqlite'));
    // A schema 5 database: today's, less the new column.
    var db = AppDatabase(NativeDatabase(file));
    await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Komga', url: _url));
    await db.customStatement('ALTER TABLE feeds DROP COLUMN feed_kind');
    await db.customStatement('ALTER TABLE feeds DROP COLUMN layout');
    await db.customStatement('PRAGMA user_version = 5');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.getFeedById('f1'))!.name, 'Komga');
    expect(await _kind(db, 'f1'), isNull);
  });
}
