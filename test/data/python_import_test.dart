// The Python app's catalogs (ComicCatcher 0.7), imported: its settings
// folder on each desktop, its feeds.json and settings.json read, and the
// catalogs added. Made-up catalogs and fake credentials, written here; the
// addresses are a local port where nothing listens (saving one looks for
// its icon, refused at once).
import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/feed/python_import.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:dio/dio.dart' show Dio;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _NoIcons extends FeedIconStore {
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async {}
}

const _base = 'http://127.0.0.1:9/opds';
const _secret = 'not-a-real-password';

/// A FeedProfile as the Python app saves it (model_dump).
Map<String, Object?> _profile(String id, String name, String url, {Map<String, Object?> more = const {}}) => {
      'id': id,
      'name': name,
      'url': url,
      'auth_type': 'none',
      'username': null,
      'password': null,
      'bearer_token': null,
      'api_key': null,
      'icon_url': null,
      'custom_headers': <String, String>{},
      'verify_ssl': true,
      'search_history': <String>[],
      'pinned_searches': <String>[],
      'paging_mode': 'scrolled',
      'skip_detail_view': false,
      ...more,
    };

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('cc_python_import'));
  tearDown(() => dir.deleteSync(recursive: true));

  void write(String name, Object json) => File(p.join(dir.path, name)).writeAsStringSync(jsonEncode(json));

  group('its settings folder', () {
    test('Windows: %APPDATA%\\comiccatcher', () {
      expect(pythonConfigDirs({'APPDATA': r'C:\Users\a\AppData\Roaming', 'USERPROFILE': r'C:\Users\a'}, windows: true, macos: false),
          [p.join(r'C:\Users\a\AppData\Roaming', 'comiccatcher')]);
    });
    test('macOS: Application Support', () {
      expect(pythonConfigDirs({'HOME': '/Users/a'}, windows: false, macos: true), ['/Users/a/Library/Application Support/comiccatcher']);
    });
    test("Linux: XDG_CONFIG_HOME, then ~/.config (a Flatpak's XDG_CONFIG_HOME is its own)", () {
      expect(pythonConfigDirs({'HOME': '/home/a', 'XDG_CONFIG_HOME': '/home/a/.var/app/x/config'}, windows: false, macos: false),
          ['/home/a/.var/app/x/config/comiccatcher', '/home/a/.config/comiccatcher']);
      expect(pythonConfigDirs({'HOME': '/home/a'}, windows: false, macos: false), ['/home/a/.config/comiccatcher']);
    });
  });

  group('reading', () {
    test('every field of a catalog; its library folder', () async {
      write(kPythonFeedsFile, [
        _profile('1700000000001', 'Invented Comics', '$_base/a', more: {
          'auth_type': 'basic',
          'username': 'reader',
          'password': _secret,
          'custom_headers': {'X-Made-Up': 'yes'},
          'verify_ssl': false,
          'search_history': ['lantern', 'harbor'],
          'pinned_searches': ['bay'],
          'paging_mode': 'paged',
          'skip_detail_view': true,
        }),
        _profile('1700000000002', 'Token Shelf', '$_base/b', more: {'auth_type': 'bearer', 'bearer_token': 'fake-token'}),
      ]);
      write(kPythonSettingsFile, {'library_dir': '/somewhere/Comics', 'theme': 'dark'});
      final import = (await readPythonImport([dir.path]))!;
      expect(import.libraryDir, '/somewhere/Comics');
      expect(import.feeds, hasLength(2));
      final first = import.feeds.first;
      expect(first.id, '1700000000001');
      expect(first.draft.name, 'Invented Comics');
      expect(first.draft.url, '$_base/a');
      expect(first.draft.authType, kAuthBasic);
      expect(first.draft.username, 'reader');
      expect(first.draft.password, _secret);
      expect(first.draft.customHeaders, {'X-Made-Up': 'yes'});
      expect(first.draft.verifySsl, isFalse);
      expect(first.draft.pagingMode, 'paged');
      expect(first.draft.skipDetailView, isTrue);
      expect(first.searchHistory, ['lantern', 'harbor']);
      expect(first.pinnedSearches, ['bay']);
      expect(import.feeds.last.draft.authType, kAuthBearer);
      expect(import.feeds.last.draft.bearerToken, 'fake-token');
    });

    test("an entry with no address is left out; an unknown sign-in is none; no settings: no folder", () async {
      write(kPythonFeedsFile, [
        _profile('1', 'No Address', ''),
        _profile('2', 'Odd Sign-in', '$_base/c', more: {'auth_type': 'oauth'}),
      ]);
      final import = (await readPythonImport([dir.path]))!;
      expect(import.feeds.map((f) => f.draft.name), ['Odd Sign-in']);
      expect(import.feeds.single.draft.authType, kAuthNone);
      expect(import.libraryDir, isNull);
    });

    test('nothing to import: no folder, no file, no catalogs, or not JSON', () async {
      expect(await readPythonImport([p.join(dir.path, 'missing')]), isNull);
      expect(await readPythonImport([dir.path]), isNull);
      write(kPythonFeedsFile, []);
      expect(await readPythonImport([dir.path]), isNull);
      File(p.join(dir.path, kPythonFeedsFile)).writeAsStringSync('{not json');
      expect(await readPythonImport([dir.path]), isNull);
    });

    test('the first folder holding feeds.json is read', () async {
      final other = Directory(p.join(dir.path, 'other'))..createSync();
      write(kPythonFeedsFile, [_profile('1', 'Here', '$_base/d')]);
      final import = (await readPythonImport([other.path, dir.path]))!;
      expect(import.feeds.single.draft.name, 'Here');
    });
  });

  group('importing', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test("adds each catalog with its id and searches; one already here (its address, normalised) is left out", () async {
      write(kPythonFeedsFile, [
        _profile('1700000000001', 'Invented Comics', '$_base/a', more: {'search_history': ['lantern'], 'pinned_searches': ['bay']}),
        _profile('1700000000002', 'Already Here', '$_base/b/'),
        _profile('1700000000003', 'Twice', '$_base/a'),
      ]);
      final import = (await readPythonImport([dir.path]))!;
      await db.upsertFeedDraftForTest('$_base/b');
      final existing = await db.watchAllFeeds().first;
      final added = await importPythonFeeds(db, _NoIcons(), import, existing);
      expect(added, 1);
      final feeds = await db.watchAllFeeds().first;
      expect(feeds.map((f) => f.name), containsAll(['Invented Comics', 'Mine']));
      expect(feeds, hasLength(2));
      final invented = feeds.firstWhere((f) => f.name == 'Invented Comics');
      expect(invented.id, '1700000000001', reason: "the Python app's id kept");
      final lists = await db.searchListsOf(invented.id);
      expect(lists.history, ['lantern']);
      expect(lists.pinned, ['bay']);
    });
  });
}

extension on AppDatabase {
  /// A catalog of the user's own, at [url].
  Future<void> upsertFeedDraftForTest(String url) => upsertFeed(FeedsCompanion.insert(
        id: 'mine',
        name: 'Mine',
        url: url,
      ));
}
