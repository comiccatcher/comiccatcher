// Leaving the app's private folder: its comics moved, deleted or left;
// Settings' maintenance row; the empty Library's Choose Folder...

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/app_storage_comics.dart';
import 'package:comiccatcher_flutter/ui/components/library_folder_field.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/ui/components/page_address.dart' show kIconMark, kTvPageIcon;
import 'package:comiccatcher_flutter/ui/platform/pick_folder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';
import '../support/no_scan.dart';

final _colors = AppTheme.fromName('dark').colors;

class _Env {
  final Directory app, chosen;
  final AppDatabase db;
  final ProviderContainer container;
  _Env(this.app, this.chosen, this.db, this.container);
}

Future<_Env> _pump(WidgetTester tester, Widget child, {bool comics = true, bool inApp = true, AppMode? mode}) async {
  final app = Directory.systemTemp.createTempSync('cc_app');
  final chosen = Directory.systemTemp.createTempSync('cc_chosen');
  addTearDown(() {
    app.deleteSync(recursive: true);
    chosen.deleteSync(recursive: true);
  });
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  if (comics) {
    await tester.runAsync(() async {
      final f = File(p.join(app.path, 'A.cbz'))..writeAsBytesSync([1, 2, 3]);
      await db.into(db.comics).insert(ComicsCompanion.insert(filePath: f.path, fileMtime: 1, currentPage: const Value(5)));
    });
  }
  SharedPreferences.setMockInitialValues({kSettingLibraryDir: inApp ? app.path : chosen.path});
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    databaseProvider.overrideWithValue(db),
    appStorageLibraryDirProvider.overrideWithValue(app.path),
    appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
    appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
    noScan(db),
    if (mode != null) appModeProvider.overrideWithValue(mode),
  ]);
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(home: Scaffold(body: child)),
  ));
  await _settle(tester);
  return _Env(app, chosen, db, container);
}

/// Lets real file work finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _choose(WidgetTester tester, _Env env, String button) async {
  await tester.tap(find.text(en.folderChange));
  await _settle(tester);
  expect(find.text('Comics in App Storage'), findsOneWidget);
  expect(find.textContaining('1 comic (3.0 B) is in the app'), findsOneWidget);
  expect(find.textContaining('Move it to ${env.chosen.path}?'), findsOneWidget);
  await tester.tap(find.text(button));
  await _settle(tester);
}

void main() {
  Widget field(Directory Function() to) =>
      LibraryFolderField(colors: _colors, canPick: true, asLabel: true, pick: (_) async => to().path);

  late Directory chosen;
  testWidgets('leaving app storage, Move: the comic and its progress go to the chosen folder', (tester) async {
    final env = await _pump(tester, field(() => chosen));
    chosen = env.chosen;
    await _choose(tester, env, en.storageMove);
    expect(env.container.read(settingsProvider).libraryDir, env.chosen.path);
    expect(File(p.join(env.app.path, 'A.cbz')).existsSync(), isFalse);
    expect(File(p.join(env.chosen.path, 'A.cbz')).existsSync(), isTrue);
    final rows = await tester.runAsync(() => env.db.select(env.db.comics).get());
    expect([for (final c in rows!) (c.filePath, c.currentPage)], [(p.join(env.chosen.path, 'A.cbz'), 5)]);
  });

  testWidgets('Delete: the comic is gone; the folder changes', (tester) async {
    final env = await _pump(tester, field(() => chosen));
    chosen = env.chosen;
    await _choose(tester, env, en.commonDelete);
    expect(File(p.join(env.app.path, 'A.cbz')).existsSync(), isFalse);
    expect(env.container.read(settingsProvider).libraryDir, env.chosen.path);
  });

  testWidgets('Leave: the comic stays; the folder changes', (tester) async {
    final env = await _pump(tester, field(() => chosen));
    chosen = env.chosen;
    await _choose(tester, env, en.storageLeave);
    expect(File(p.join(env.app.path, 'A.cbz')).existsSync(), isTrue);
    expect(env.container.read(settingsProvider).libraryDir, env.chosen.path);
  });

  testWidgets('app storage shown by name; no comics there: no question', (tester) async {
    final env = await _pump(tester, field(() => chosen), comics: false);
    chosen = env.chosen;
    expect(find.text(appStorageName(en)), findsOneWidget);
    await tester.tap(find.text(en.folderChange));
    await _settle(tester);
    expect(find.text('Comics in App Storage'), findsNothing);
    expect(env.container.read(settingsProvider).libraryDir, env.chosen.path);
  });

  testWidgets('maintenance: comics left in app storage, moved on request; none left, no row', (tester) async {
    final env = await _pump(tester, AppStorageComicsRow(colors: _colors), inApp: false);
    expect(find.text('Comics left in app storage: 1 (3.0 B)'), findsOneWidget);
    await tester.tap(find.text('Move or Delete...'));
    await _settle(tester);
    await tester.tap(find.text(en.storageMove));
    await _settle(tester);
    expect(File(p.join(env.chosen.path, 'A.cbz')).existsSync(), isTrue);
    expect(find.textContaining('Comics left in app storage'), findsNothing);
  });

  testWidgets('maintenance: nothing while the library is app storage itself', (tester) async {
    await _pump(tester, AppStorageComicsRow(colors: _colors));
    expect(find.textContaining('Comics left in app storage'), findsNothing);
  });

  testWidgets('the empty Library in app storage offers Choose Folder...', (tester) async {
    await _pump(tester, const LibraryTab(), comics: false);
    expect(find.text(en.folderChoose), findsOneWidget);
    expect(find.text(en.folderChooseHint), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets("TV mode's empty Library: comics from the catalogs or from another device, by the header's button "
      '(its icon in the text); not the scan hint', (tester) async {
    await _pump(tester, const LibraryTab(), comics: false, inApp: false, mode: AppMode.tv);
    final hint = find.byKey(const ValueKey('library-empty-tv-hint'));
    expect(hint, findsOneWidget);
    final text = tester.widget<Text>(find.descendant(of: hint, matching: find.byType(Text))).textSpan!.toPlainText();
    for (final part in en.libraryEmptyTvHint(kIconMark).split(kIconMark)) {
      expect(text, contains(part));
    }
    expect(find.descendant(of: hint, matching: find.byIcon(kTvPageIcon)), findsOneWidget);
    expect(find.byTooltip(en.tvUploadTitle), findsOneWidget, reason: 'the button it points to');
    expect(find.text(en.libraryEmptyHint), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  test('the folder dialog: offered where the device has it, but not in TV mode on Android (a PC in TV mode keeps it)',
      () {
    expect(offersFolderPicker(device: true, mode: AppMode.desktop, android: true), isTrue);
    expect(offersFolderPicker(device: true, mode: AppMode.tv, android: true), isFalse);
    expect(offersFolderPicker(device: true, mode: AppMode.tv, android: false), isTrue);
    expect(offersFolderPicker(device: false, mode: AppMode.desktop, android: false), isFalse);
  });

  testWidgets('an empty Library elsewhere: no Choose Folder...', (tester) async {
    await _pump(tester, const LibraryTab(), comics: false, inApp: false);
    expect(find.text(en.folderChoose), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
