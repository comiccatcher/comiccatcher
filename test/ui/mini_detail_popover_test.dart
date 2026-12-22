// The book details popover: its credits grid and text scale.

import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_harness.dart';

Future<void> _show(WidgetTester tester, {double textScale = 1.0}) async {
  tester.view.physicalSize = const Size(800, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Center(
      child: MiniDetailPopover(
        showCover: false,
        title: 'Book',
        credits: const ['Writer: Ann Author', 'Cover Artist: Someone With A Rather Long Name And More'],
        colors: kTestColors,
        textScale: textScale,
      ),
    ),
  ));
}

void main() {
  testWidgets('credit roles sit in one column as wide as the widest role, never wrapping', (tester) async {
    await _show(tester);
    final writer = tester.getRect(find.text('Writer:'));
    final cover = tester.getRect(find.text('Cover Artist:'));
    final line = tester.getSize(find.text('Ann Author')).height;
    expect(cover.height, closeTo(line, 0.5), reason: 'one line');
    // The names line up after the widest role.
    final a = tester.getRect(find.text('Ann Author'));
    final b = tester.getRect(find.text('Someone With A Rather Long Name And More'));
    expect(a.left, b.left);
    expect(a.left, greaterThanOrEqualTo(cover.right));
    expect(writer.left, cover.left);
    expect(b.height, greaterThan(line * 1.5), reason: 'a long name wraps beside its role');
  });

  testWidgets('textScale grows the text, not the box', (tester) async {
    await _show(tester);
    final size = tester.getSize(find.byType(MiniDetailPopover));
    final text = tester.getSize(find.text('Writer:')).height;
    await _show(tester, textScale: kTouchPopoverTextScale);
    expect(tester.getSize(find.byType(MiniDetailPopover)), size);
    expect(tester.getSize(find.text('Writer:')).height, closeTo(text * kTouchPopoverTextScale, 1));
  });
}
