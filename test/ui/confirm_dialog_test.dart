// The app's questions and notices (Python QMessageBox).

import 'package:comiccatcher_flutter/ui/components/confirm_dialog.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/l10n.dart';

void main() {
  final colors = AppTheme.fromName('dark').colors;

  Future<Future<bool>> ask(WidgetTester tester, {bool destructive = false}) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    final answer = confirmDialog(ctx,
        colors: colors, title: 'Delete Thing', message: 'Sure?', confirmLabel: 'Delete', destructive: destructive);
    await tester.pumpAndSettle();
    return answer;
  }

  Color? colorOf(WidgetTester tester, String label) => tester.widget<Text>(find.text(label)).style?.color;

  testWidgets('true when confirmed', (tester) async {
    final answer = await ask(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await answer, isTrue);
  });

  testWidgets('false when cancelled or dismissed', (tester) async {
    var answer = await ask(tester);
    await tester.tap(find.text(en.commonCancel));
    await tester.pumpAndSettle();
    expect(await answer, isFalse);

    answer = await ask(tester);
    await tester.tapAt(const Offset(5, 5)); // the barrier
    await tester.pumpAndSettle();
    expect(await answer, isFalse);
  });

  testWidgets('No has the focus to start: Enter (a remote\'s Select) answers No', (tester) async {
    final answer = await ask(tester, destructive: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(await answer, isFalse);
  });

  testWidgets("the theme's colours: danger for a destructive confirm, else the accent", (tester) async {
    await ask(tester, destructive: true);
    expect(colorOf(tester, 'Delete'), colors['status_danger']);
    expect(colorOf(tester, en.commonCancel), colors['content_secondary']);
    await tester.tap(find.text(en.commonCancel));
    await tester.pumpAndSettle();
    await ask(tester);
    expect(colorOf(tester, 'Delete'), colors['brand_primary']);
  });

  testWidgets('a notice closes with OK', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    var closed = false;
    messageDialog(ctx, colors: colors, title: 'Note', message: 'Told').then((_) => closed = true);
    await tester.pumpAndSettle();
    expect(find.text('Told'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
  });
}
