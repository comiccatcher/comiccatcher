// Where a popover goes beside what it's about (Python position_popover):
// beside it, right or left; a list row too wide for either side keeps its
// start (its cover and title) in view.

import 'package:comiccatcher_flutter/ui/components/mini_detail_popover.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _screen = Size(1000, 800);
const _width = 335.0;
const _height = 340.0;
const _popover = ValueKey('popover');

/// Shows a popover beside [target]; returns its rect and its arrow's side.
Future<(Rect, String)> _show(WidgetTester tester, Rect target) async {
  tester.view.physicalSize = _screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late String side;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => showAnchoredPopover(
          context: context,
          target: target,
          width: _width,
          height: _height,
          builder: (context, arrowSide, arrowPos, close) {
            side = arrowSide;
            return const SizedBox(key: _popover, width: _width, height: _height);
          },
        ),
        child: const Text('go'),
      ),
    ),
  ));
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
  return (tester.getRect(find.byKey(_popover)), side);
}

void main() {
  testWidgets("a card: on its right, or on its left where the right has no room", (tester) async {
    final (right, rightSide) = await _show(tester, const Rect.fromLTWH(100, 300, 150, 220));
    expect((right.left, rightSide), (250, 'left'));
    await tester.tapAt(const Offset(990, 790)); // outside: closes it
    await tester.pumpAndSettle();
    final (left, leftSide) = await _show(tester, const Rect.fromLTWH(800, 300, 150, 220));
    expect((left.right, leftSide), (800, 'right'));
  });

  testWidgets("a list row with room on neither side: at the window's right, over the row's end, no arrow",
      (tester) async {
    const row = Rect.fromLTWH(100, 300, 760, 80);
    final (rect, side) = await _show(tester, row);
    expect(rect.right, _screen.width);
    expect(side, kPopoverNoArrow);
    expect(rect.center.dy, row.center.dy, reason: 'level with the row');
  });

  test('room for a cover: by the window alone, an expanded one (840 and wider)', () {
    expect(coverPopoverFits(840), isTrue);
    expect(coverPopoverFits(839), isFalse, reason: 'a portrait tablet');
    expect(coverPopoverFits(390), isFalse, reason: 'a phone');
  });
}
