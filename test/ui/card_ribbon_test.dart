// The shared card ribbon: Python BaseCardRibbon sizing and mouse handling.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/card_ribbon.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const double _cardW = 100, _cardH = 150;

/// A ribbon of 30 cards in a vertical page; returns the tapped card indexes.
Future<List<int>> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(600, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final taps = <int>[];
  await tester.pumpWidget(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: MaterialApp(
      home: Scaffold(
        body: ListView(
          key: const ValueKey('page'),
          children: [
            CardRibbon(
              itemCount: 30,
              itemExtent: _cardW,
              cardHeight: _cardH,
              padding: EdgeInsets.zero,
              itemBuilder: (context, i) => GestureDetector(
                onTap: () => taps.add(i),
                child: SizedBox(width: _cardW, height: _cardH, child: Text('card $i')),
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ),
  ));
  return taps;
}

ScrollPosition _ribbon(WidgetTester tester) => tester
    .state<ScrollableState>(find.descendant(of: find.byType(CardRibbon), matching: find.byType(Scrollable)))
    .position;

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

void main() {
  testWidgets('height: card, gutter, scrollbar (Python update_ribbon_height)', (tester) async {
    await _pump(tester);
    expect(tester.getSize(find.byType(CardRibbon)).height,
        _cardH + UIConstants.ribbonScrollbarGutter + UIConstants.ribbonScrollbarHeight);
  });

  testWidgets('a mouse drag pans by the pointer travel and does not click', (tester) async {
    final taps = await _pump(tester);
    final g = await tester.startGesture(const Offset(300, 75), kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-20, 0), timeStamp: Duration(seconds: 1 + i));
      await tester.pump();
    }
    expect(_ribbon(tester).pixels, 200);
    await g.up(timeStamp: const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(_ribbon(tester).pixels, 200, reason: 'slow drag: no coasting');
    expect(taps, isEmpty);
  });

  testWidgets('a short drag (past 10 px, inside the tap slop) pans and does not click', (tester) async {
    final taps = await _pump(tester);
    final g = await tester.startGesture(const Offset(150, 75), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(-(kRibbonDragStartDistance + 4), 0));
    await g.up();
    await tester.pump();
    expect(kRibbonDragStartDistance + 4, lessThan(kTouchSlop), reason: 'inside the tap slop');
    expect(_ribbon(tester).pixels, kRibbonDragStartDistance + 4);
    expect(taps, isEmpty);
  });

  testWidgets('a press that moves less than the drag distance is a click', (tester) async {
    final taps = await _pump(tester);
    final g = await tester.startGesture(const Offset(150, 75), kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(-kRibbonDragStartDistance + 1, 0));
    await g.up();
    await tester.pump();
    expect(_ribbon(tester).pixels, 0);
    expect(taps, [1]);
  });

  testWidgets('a fast drag coasts after release, slowing to a stop', (tester) async {
    await _pump(tester);
    final g = await tester.startGesture(const Offset(500, 75), kind: PointerDeviceKind.mouse);
    for (var i = 1; i <= 10; i++) {
      await g.moveBy(const Offset(-20, 0), timeStamp: Duration(milliseconds: 10 * i));
      await tester.pump();
    }
    await g.up();
    final released = _ribbon(tester).pixels;
    await tester.pump(); // the coast's first frame (no time has passed yet)
    await tester.pump(const Duration(milliseconds: 100));
    final early = _ribbon(tester).pixels;
    expect(early, greaterThan(released));
    await tester.pumpAndSettle();
    final end = _ribbon(tester).pixels;
    expect(end, greaterThan(early));
    // 2000 px/s with friction 0.92 per 16 ms travels about 2000 * 0.016 / 0.08.
    expect(end - released, lessThan(500));
  });

  testWidgets('the vertical wheel scrolls the page, not the ribbon', (tester) async {
    await _pump(tester);
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(300, 75)));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
    await tester.pump();
    expect(_ribbon(tester).pixels, 0);
    expect(_page(tester).pixels, greaterThan(0));
  });
}
