// A catalog's custom headers (Python FeedProfile.custom_headers): the
// dialog's "Name: Value" lines, stored as JSON, sent with every request.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/util/header_lines.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('header lines (Python FeedEditDialog)', () {
    test('split at the first colon, trimmed; lines without one skipped; the last name wins', () {
      expect(
        parseHeaderLines(' User-Agent: Foliate/3.3.0 \nnot a header\nX-Time: 12:30\n\nX-A:1\nX-A: 2\n'),
        {'User-Agent': 'Foliate/3.3.0', 'X-Time': '12:30', 'X-A': '2'},
      );
      expect(parseHeaderLines(''), isEmpty);
    });

    test('written back one per line, and read again the same', () {
      const h = {'User-Agent': 'Foliate/3.3.0', 'X-Time': '12:30'};
      expect(formatHeaderLines(h), 'User-Agent: Foliate/3.3.0\nX-Time: 12:30');
      expect(parseHeaderLines(formatHeaderLines(h)), h);
    });
  });

  group('sent headers (Python APIClient)', () {
    test('custom headers replace the defaults; the sign-in replaces them', () {
      const auth = FeedAuth(
        authType: kAuthBearer,
        bearerToken: 'Not real credentials: a test value',
        customHeaders: {kHeaderUserAgent: 'Foliate/3.3.0', kHeaderAuthorization: 'custom', 'X-Extra': 'e'},
      );
      final h = feedHeaders(auth);
      expect(h[kHeaderUserAgent], 'Foliate/3.3.0');
      expect(h[kHeaderAuthorization], 'Bearer Not real credentials: a test value');
      expect(h['X-Extra'], 'e');
      expect(h[kHeaderAcceptLanguage], defaultHeaders()[kHeaderAcceptLanguage]);
    });

    test('the Dio client sends them', () {
      const auth = FeedAuth(customHeaders: {'X-Extra': 'e'});
      expect(createOpdsDio(auth).options.headers['X-Extra'], 'e');
    });

    test('feeds with other custom headers get other clients', () {
      expect(const FeedAuth(customHeaders: {'a': '1', 'b': '2'}), const FeedAuth(customHeaders: {'b': '2', 'a': '1'}));
      expect(const FeedAuth(customHeaders: {'a': '1'}).hashCode, const FeedAuth(customHeaders: {'a': '1'}).hashCode);
      expect(const FeedAuth(customHeaders: {'a': '1'}), isNot(const FeedAuth(customHeaders: {'a': '2'})));
      expect(const FeedAuth(customHeaders: {'a': '1'}), isNot(const FeedAuth()));
    });
  });

  group('stored', () {
    Future<Feed> stored(AppDatabase db, String json) async {
      await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'N', url: 'http://h/opds'));
      await (db.update(db.feeds)..where((f) => f.id.equals('f1'))).write(FeedsCompanion(customHeaders: Value(json)));
      return (await db.getFeedById('f1'))!;
    }

    test('a feed has none until set; FeedAuth.fromFeed reads them', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.upsertFeed(FeedsCompanion.insert(id: 'f0', name: 'N', url: 'http://h/opds'));
      expect(customHeadersOf((await db.getFeedById('f0'))!), isEmpty);
      final f = await stored(db, jsonEncode({'X-Extra': 'e'}));
      expect(FeedAuth.fromFeed(f).customHeaders, {'X-Extra': 'e'});
    });

    test('unreadable JSON, or not an object, means none; non-string values are skipped', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      expect(customHeadersOf(await stored(db, '{oops')), isEmpty);
      expect(customHeadersOf(await stored(db, '["a"]')), isEmpty);
      expect(customHeadersOf(await stored(db, '{"a": "1", "b": 2}')), {'a': '1'});
    });

    test('a schema 2 database gains custom headers; its feeds stay', () async {
      final dir = Directory.systemTemp.createTempSync('cc_migrate');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File(p.join(dir.path, 'db.sqlite'));
      // A schema 2 database: today's, less the new column.
      var db = AppDatabase(NativeDatabase(file));
      await db.upsertFeed(FeedsCompanion.insert(id: 'f1', name: 'Codex', url: 'http://h/opds'));
      await db.customStatement('ALTER TABLE feeds DROP COLUMN custom_headers');
      await db.customStatement('ALTER TABLE feeds DROP COLUMN label_focus');
      await db.customStatement('ALTER TABLE feeds DROP COLUMN feed_kind');
      await db.customStatement('ALTER TABLE feeds DROP COLUMN layout');
      await db.customStatement('ALTER TABLE feeds DROP COLUMN collapsed_groups');
      await db.customStatement('PRAGMA user_version = 2');
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final f = (await db.getFeedById('f1'))!;
      expect(f.name, 'Codex');
      expect(f.customHeaders, kEmptyJsonObject);
    });
  });
}
