// A catalog's row: one menu button holding Edit and Delete.

import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/confirm_dialog.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppDatabase> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  // One write per runAsync (two in one hang in a widget test).
  for (final i in [1, 2]) {
    await tester.runAsync(() => db.upsertFeed(FeedsCompanion.insert(id: 'f$i', name: 'Feed $i', url: 'http://s$i/opds')));
  }
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      appDocumentsDirProvider.overrideWith((ref) async => '/nonexistent'),
      coverCacheProvider.overrideWith((ref, auth) => CoverCache(Dio())),
    ],
    child: const MaterialApp(home: FeedsListScreen()),
  ));
  await _settle(tester);
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pumpAndSettle();
}

/// Takes the list down, letting the database's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Opens the menu of the row of [name].
Future<void> _menu(WidgetTester tester, String name) async {
  final row = find.ancestor(of: find.text(name), matching: find.byType(ListTile));
  await tester.tap(find.descendant(of: row, matching: find.byTooltip(kFeedMenuTooltip)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each row has one menu button; Edit and Delete are in its menu', (tester) async {
    await _pump(tester);
    expect(find.byTooltip(kFeedMenuTooltip), findsNWidgets(2));
    expect(find.text(kEditFeedLabel), findsNothing);
    expect(find.text(kDeleteFeedLabel), findsNothing);
    await _menu(tester, 'Feed 2');
    expect(find.text(kEditFeedLabel), findsOneWidget);
    expect(find.text(kDeleteFeedLabel), findsOneWidget);
    await _end(tester);
  });

  testWidgets("Edit opens the row's catalog in the dialog", (tester) async {
    await _pump(tester);
    await _menu(tester, 'Feed 2');
    await tester.tap(find.text(kEditFeedLabel));
    await tester.pumpAndSettle();
    expect(find.text('Edit OPDS Feed'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'http://s2/opds'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('Delete asks; Cancel keeps the catalog, Delete removes it', (tester) async {
    final db = await _pump(tester);
    await _menu(tester, 'Feed 1');
    await tester.tap(find.text(kDeleteFeedLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(kCancelLabel));
    await _settle(tester);
    expect(await tester.runAsync(() => db.select(db.feeds).get()), hasLength(2));

    await _menu(tester, 'Feed 1');
    await tester.tap(find.text(kDeleteFeedLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, kDeleteFeedLabel));
    await _settle(tester);
    final left = await tester.runAsync(() => db.select(db.feeds).get());
    expect([for (final f in left!) f.name], ['Feed 2']);
    expect(find.text('Feed 1'), findsNothing);
    await _end(tester);
  });
}
