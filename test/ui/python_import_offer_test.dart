// The empty catalog list offers the Python app's catalogs (when it left
// some): Import adds them, then its library folder is offered when it was
// another. Made-up catalogs; the address is a local port where nothing
// listens (saving looks for the icon, refused at once).
import 'dart:io';

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/feed/feed_save.dart';
import 'package:comiccatcher_flutter/data/feed/python_import.dart';
import 'package:comiccatcher_flutter/data/images/feed_icon_store.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:dio/dio.dart' show Dio;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/ui/components/page_address.dart' show kIconMark, kTvPageIcon;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

class _NoIcons extends FeedIconStore {
  @override
  Future<void> fetchIfMissing(String url, Dio dio) async {}
}

const _url = 'http://127.0.0.1:9/opds';

PythonImport _import(String? libraryDir) => PythonImport([
      PythonFeed('1700000000001', FeedDraft(name: 'Invented Comics', url: _url, pagingMode: 'scrolled'),
          searchHistory: ['lantern']),
    ], libraryDir);

late AppDatabase _db;
late ProviderContainer _container;

Future<void> _pump(WidgetTester tester, PythonImport? import, {AppMode mode = AppMode.desktop}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  _db = AppDatabase(NativeDatabase.memory());
  _container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    appModeProvider.overrideWithValue(mode),
    databaseProvider.overrideWithValue(_db),
    feedIconStoreProvider.overrideWithValue(_NoIcons()),
    pythonImportProvider.overrideWith((ref) async => import),
    // A fixed empty list: the database's live one never settles in a test.
    feedsStreamProvider.overrideWith((ref) => Stream.value(const <Feed>[])),
    appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
    appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
  ]);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: _container,
    child: const MaterialApp(home: FeedsListScreen()),
  ));
  await _settle(tester);
}

/// Lets the database and the dialogs run.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Takes the screen down, then the database.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  _container.dispose();
  await tester.runAsync(_db.close);
}

void main() {
  testWidgets('no Python catalogs: no offer', (tester) async {
    await _pump(tester, null);
    expect(find.text(en.catalogsEmpty), findsOneWidget);
    expect(find.byKey(const Key('catalogs-import-python')), findsNothing);
    await _end(tester);
  });

  testWidgets("TV mode (no + button): catalogs come from another device, by the header's QR button (its icon in the "
      'text)', (tester) async {
    await _pump(tester, null, mode: AppMode.tv);
    expect(find.text(en.catalogsEmpty), findsOneWidget);
    final hint = find.byKey(const ValueKey('catalogs-empty-tv-hint'));
    final text = tester.widget<Text>(find.descendant(of: hint, matching: find.byType(Text))).textSpan!.toPlainText();
    for (final part in en.catalogsEmptyTvHint(kIconMark).split(kIconMark)) {
      expect(text, contains(part));
    }
    expect(find.descendant(of: hint, matching: find.byIcon(kTvPageIcon)), findsOneWidget);
    expect(find.text(en.catalogsEmptyHint), findsNothing);
    await _end(tester);
  });

  testWidgets('Import adds them, with their searches; then its other library folder is offered, and taken', (tester) async {
    final folder = Directory.systemTemp.createTempSync('cc_python_library');
    addTearDown(() => folder.deleteSync(recursive: true));
    await _pump(tester, _import(folder.path));
    await tester.tap(find.byKey(const Key('catalogs-import-python')));
    await _settle(tester);
    expect(find.text(en.catalogsImportCount(1)), findsOneWidget);
    await tester.tap(find.text(en.catalogsImportAction));
    await _settle(tester);

    final feeds = (await tester.runAsync(() => _db.watchAllFeeds().first))!;
    expect(feeds.single.name, 'Invented Comics');
    expect(feeds.single.id, '1700000000001');
    expect((await tester.runAsync(() => _db.searchListsOf('1700000000001')))!.history, ['lantern']);

    expect(find.text(en.catalogsImportLibrary), findsOneWidget);
    expect(find.text(folder.path), findsOneWidget);
    await tester.tap(find.text(en.commonYes));
    await _settle(tester);
    expect(_container.read(settingsProvider).libraryDir, folder.path);
    await _end(tester);
  });

  testWidgets("no folder question when it's the library already, or gone", (tester) async {
    await _pump(tester, _import('/no/such/folder'));
    await tester.tap(find.byKey(const Key('catalogs-import-python')));
    await _settle(tester);
    await tester.tap(find.text(en.catalogsImportAction));
    await _settle(tester);
    expect(find.text(en.catalogsImportLibrary), findsNothing);
    await _end(tester);
  });

  testWidgets('Cancel imports nothing', (tester) async {
    await _pump(tester, _import(null));
    await tester.tap(find.byKey(const Key('catalogs-import-python')));
    await _settle(tester);
    await tester.tap(find.text(en.commonCancel));
    await _settle(tester);
    expect(await tester.runAsync(() => _db.watchAllFeeds().first), isEmpty);
    await _end(tester);
  });
}
