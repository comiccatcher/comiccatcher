// Saving a catalog's settings (the dialog's and the TV setup page's way
// in). Made-up catalogs and fake credentials.

import 'package:comiccatcher_flutter/data/feed/feed_save.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Looks for no icons.
class _NoIcons extends FeedIconStore {
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async {}
}

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('a new catalog: trimmed, blanks stored as none, its headers as JSON', () async {
    final id = await saveFeed(
      db,
      _NoIcons(),
      FeedDraft(
        name: '  Invented Comics ',
        url: ' http://catalog.example.test/opds ',
        authType: kAuthBasic,
        username: 'reader',
        password: 'not-a-real-password',
        bearerToken: '   ',
        customHeaders: {'X-Test': 'yes'},
        pagingMode: 'paged',
        skipDetailView: true,
      ),
    );
    final f = (await db.getFeedById(id))!;
    expect(f.name, 'Invented Comics');
    expect(f.url, 'http://catalog.example.test/opds');
    expect((f.authType, f.username, f.password), (kAuthBasic, 'reader', 'not-a-real-password'));
    expect(f.bearerToken, isNull, reason: 'blank');
    expect(customHeadersOf(f), {'X-Test': 'yes'});
    expect((f.pagingMode, f.skipDetailView), ('paged', true));
  });

  test('an existing catalog keeps its id and icon', () async {
    await db.upsertFeed(const FeedsCompanion(
      id: Value('f1'),
      name: Value('Old Name'),
      url: Value('http://old.example.test/opds'),
      iconUrl: Value('http://old.example.test/icon.png'),
    ));
    final old = (await db.getFeedById('f1'))!;
    final id = await saveFeed(
        db, _NoIcons(), FeedDraft(name: 'New Name', url: 'http://new.example.test/opds', pagingMode: 'scrolled'),
        existing: old);
    expect(id, 'f1');
    final f = (await db.getFeedById('f1'))!;
    expect((f.name, f.url, f.iconUrl), ('New Name', 'http://new.example.test/opds', 'http://old.example.test/icon.png'));
  });
}
