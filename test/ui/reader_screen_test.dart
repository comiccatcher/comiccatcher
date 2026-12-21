// The reader screen on a real (tiny) archive: open, counter, turn, save.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/data/reader/reader_book.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_screen.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets real time pass (the archive isolate) between frames. pumpAndSettle
/// cannot be used while a page spinner is animating.
Future<void> _realTime(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('opens at the saved page, turns, and saves progress', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final comic = await tester.runAsync(() async {
      final id = await db.into(db.comics).insert(ComicsCompanion.insert(
            filePath: 'test/fixtures/reader_book.cbz',
            fileMtime: 0,
            title: const Value('Test Book'),
            currentPage: const Value(2),
          ));
      return (db.select(db.comics)..where((c) => c.id.equals(id))).getSingle();
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(home: ReaderScreen(book: LocalReaderBook(comic!, db))),
    ));
    // Opening runs in an isolate: let real time pass.
    for (var i = 0; i < 50 && find.byType(ReaderViewport).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(find.byType(ReaderViewport), findsOneWidget);

    // Chrome is hidden at first; the middle tap shows it.
    await _realTime(tester);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await _realTime(tester);
    expect(find.text('Test Book'), findsOneWidget);
    expect(find.text('3 / 6'), findsWidgets); // resumed at the saved page

    // Forward tap; wait for the page to load and the slide to finish.
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await _realTime(tester);
    expect(find.text('4 / 6'), findsWidgets);

    // Progress is written a second later.
    await tester.pump(kProgressSaveDelay + const Duration(milliseconds: 100));
    final saved = await tester.runAsync(() => db.select(db.comics).getSingle());
    expect(saved!.currentPage, 3);
    expect(saved.lastRead, isNotNull);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  });
}
