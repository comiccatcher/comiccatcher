// A catalog's row: one menu button holding Edit and Delete; and the Edit
// dialog (Python FeedEditDialog).

import 'package:comiccatcher_flutter/data/images/cover_cache.dart';
import 'package:comiccatcher_flutter/data/images/image_providers.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/opds/opds_http.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/confirm_dialog.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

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
      appDataDirProvider.overrideWith((ref) async => '/nonexistent'),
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
  await tester.tap(find.descendant(of: row, matching: find.byTooltip(en.catalogMenuTooltip)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each row has one menu button; Edit and Delete are in its menu', (tester) async {
    await _pump(tester);
    expect(find.byTooltip(en.catalogMenuTooltip), findsNWidgets(2));
    expect(find.text(en.commonEdit), findsNothing);
    expect(find.text(en.commonDelete), findsNothing);
    await _menu(tester, 'Feed 2');
    expect(find.text(en.commonEdit), findsOneWidget);
    expect(find.text(en.commonDelete), findsOneWidget);
    await _end(tester);
  });

  testWidgets("a row shows its catalog's server, not its whole address", (tester) async {
    await _pump(tester);
    expect(find.text('http://s1/…'), findsOneWidget);
    expect(find.text('http://s1/opds'), findsNothing);
    await _end(tester);
  });

  testWidgets('a long press on a row opens its menu on a touch screen', (tester) async {
    await _pump(tester);
    await tester.longPress(find.text('Feed 2'));
    await tester.pumpAndSettle();
    expect(find.text(en.commonEdit), findsOneWidget);
    expect(find.text(en.commonDelete), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a long press with a mouse opens no menu', (tester) async {
    await _pump(tester);
    final mouse = await tester.startGesture(tester.getCenter(find.text('Feed 2')), kind: PointerDeviceKind.mouse);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    expect(find.text(en.commonEdit), findsNothing);
    await mouse.up();
    await _end(tester);
  });

  testWidgets("Edit opens the row's catalog in the dialog", (tester) async {
    await _pump(tester);
    await _menu(tester, 'Feed 2');
    await tester.tap(find.text(en.commonEdit));
    await tester.pumpAndSettle();
    expect(find.text(en.catalogEditTitle), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'http://s2/opds'), findsOneWidget);
    await _end(tester);
  });

  testWidgets("Edit shows the catalog's custom headers; Save stores the edited lines", (tester) async {
    final db = await _pump(tester);
    await tester.runAsync(() => (db.update(db.feeds)..where((f) => f.id.equals('f2')))
        .write(const FeedsCompanion(customHeaders: Value('{"User-Agent": "Foliate/3.3.0"}'))));
    await _menu(tester, 'Feed 2');
    await tester.tap(find.text(en.commonEdit));
    await tester.pumpAndSettle();
    final headers = find.widgetWithText(TextFormField, 'Custom Headers');
    expect(find.descendant(of: headers, matching: find.text('User-Agent: Foliate/3.3.0')), findsOneWidget);

    await tester.enterText(headers, 'User-Agent: Foliate/3.3.0\nX-Extra: e');
    await tester.tap(find.text('Save Catalog'));
    await _settle(tester);
    expect(find.text(en.catalogEditTitle), findsNothing);
    final f = await tester.runAsync(() => db.getFeedById('f2'));
    expect(customHeadersOf(f!), {'User-Agent': 'Foliate/3.3.0', 'X-Extra': 'e'});
    await _end(tester);
  });

  testWidgets('the sign-in fields hide what is typed; the two groups are titled; Test Connection ends the first', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip(en.catalogMenuTooltip).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.commonEdit));
    await tester.pumpAndSettle();
    expect(find.text(en.catalogConnection), findsOneWidget);
    expect(find.text(en.catalogBrowsing), findsOneWidget);
    // Test Connection ends the Connection group (all it tests), not the
    // dialog's buttons.
    final test = tester.getRect(find.byKey(const ValueKey('test-connection')));
    expect(test.top, greaterThanOrEqualTo(tester.getRect(find.widgetWithText(TextFormField, 'Custom Headers')).bottom));
    expect(test.bottom, lessThan(tester.getRect(find.text(en.catalogBrowsing)).top));
    expect(test.bottom, lessThan(tester.getRect(find.text(en.commonCancel)).top));
    for (final (choice, label) in [('Username / Password', 'Password'), ('Bearer Token', 'Token'), ('API Key', 'API Key')]) {
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice).last);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.descendant(
          of: find.widgetWithText(TextFormField, label), matching: find.byType(TextField)));
      expect(field.obscureText, isTrue, reason: label);
    }
    await _end(tester);
  });

  testWidgets('Delete asks; Cancel keeps the catalog, Delete removes it', (tester) async {
    final db = await _pump(tester);
    await _menu(tester, 'Feed 1');
    await tester.tap(find.text(en.commonDelete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.commonCancel));
    await _settle(tester);
    expect(await tester.runAsync(() => db.select(db.feeds).get()), hasLength(2));

    await _menu(tester, 'Feed 1');
    await tester.tap(find.text(en.commonDelete));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, en.commonDelete));
    await _settle(tester);
    final left = await tester.runAsync(() => db.select(db.feeds).get());
    expect([for (final f in left!) f.name], ['Feed 2']);
    expect(find.text('Feed 1'), findsNothing);
    await _end(tester);
  });
}
