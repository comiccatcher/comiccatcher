// Touch slide turns: the page follows the finger and slides away to reveal
// the next one beneath (no pull indicator). Mouse and trackpad keep the
// Python pull (reader_viewport_test, kPullOnTouch).

import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/core/reader/viewport_math.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_harness.dart';

/// Left edge of the current page (index [i]) on screen.
double _left(WidgetTester t, int i) => t.getTopLeft(find.byKey(ValueKey(i))).dx;

void main() {
  testWidgets('past the edge the page gives with resistance, nothing beneath; a long slow pull springs back',
      (tester) async {
    final h = await pumpReader(tester, start: 1);
    final start = _left(tester, 1);
    final g = await tester.startGesture(const Offset(350, 400));
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 50)); // slowly: no flick
    }
    // 300 px of finger: the page moved, but far less (the platform's
    // resistance); nothing beneath, no arrow.
    final moved = start - _left(tester, 1);
    expect(moved, greaterThan(10));
    expect(moved, lessThan(300 / 2));
    expect(moved, greaterThan(kMaxLogicalStretch * kVisualDamping),
        reason: "the platform's resistance, not the Python pull's damped cap");
    expect(find.byKey(const ValueKey(2)), findsNothing);
    expect(find.byType(NavIndicator), findsNothing);
    await tester.pump(const Duration(milliseconds: 300)); // a stop before letting go
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(h.index, 1, reason: 'no flick: no turn');
    expect(_left(tester, 1), closeTo(start, 0.5));
  });

  testWidgets('a short slow drag slides back', (tester) async {
    final h = await pumpReader(tester, start: 1);
    final start = _left(tester, 1);
    final g = await tester.startGesture(const Offset(300, 400));
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(h.index, 1);
    expect(_left(tester, 1), closeTo(start, 0.5));
    expect(find.byKey(const ValueKey(2)), findsNothing);
  });

  testWidgets('a quick short flick slides the page off, revealing the next', (tester) async {
    final h = await pumpReader(tester, start: 1);
    await tester.fling(find.byType(ReaderViewport), const Offset(-60, 0), 1500);
    await tester.pump();
    await tester.pump(kSlideTurnDuration ~/ 2);
    expect(find.byKey(const ValueKey(1)), findsOneWidget, reason: 'mid-slide: both pages show');
    expect(find.byKey(const ValueKey(2)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(h.index, 2);
  });

  testWidgets('right-to-left: dragging to the right reveals the next page', (tester) async {
    final h = await pumpReader(tester, start: 1, rtl: true);
    await tester.fling(find.byType(ReaderViewport), const Offset(100, 0), 1500);
    await tester.pumpAndSettle();
    expect(h.index, 2);
  });

  testWidgets('past the last page nothing lies beneath: it stretches, springs back and offers the next book',
      (tester) async {
    final h = await pumpReader(tester, start: 4, pages: 5);
    final g = await tester.startGesture(const Offset(300, 400));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(find.byKey(const ValueKey(3)), findsNothing);
    expect(find.byType(NavIndicator), findsNothing);
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(h.boundaries, isEmpty, reason: 'a slow pull: no next book');
    await tester.fling(find.byType(ReaderViewport), const Offset(-100, 0), 1500);
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(h.index, 4);
    expect(h.boundaries, [true], reason: 'a flick offers the next book');
  });

  testWidgets('a side tap turns at once (no slide)', (tester) async {
    final h = await pumpReader(tester, start: 1);
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
    expect(h.index, 2);
    await tester.pump();
    expect(find.byKey(const ValueKey(1)), findsNothing, reason: 'the old page is gone at once');
    expect(find.byKey(const ValueKey(2)), findsOneWidget);
  });

  group("Touch mode's page-turn settings", () {
    testWidgets('Tap Page-Turn Slide: a side tap slides the page away', (tester) async {
      final h = await pumpReader(tester,
          start: 1, behaviors: touchModeBehaviors(tap: TapTurn.slide, swipe: SwipeTurn.initial));
      await tester.tapAt(const Offset(390, 400));
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
      await tester.pump(kSlideTurnDuration ~/ 2);
      // Mid-slide: both pages on screen, the old one partly off.
      expect(find.byKey(const ValueKey(1)), findsOneWidget);
      expect(find.byKey(const ValueKey(2)), findsOneWidget);
      expect(_left(tester, 1), lessThan(0));
      await tester.pumpAndSettle();
      expect(h.index, 2);
    });

    testWidgets('the defaults: taps Immediate, swipes Slide', (tester) async {
      expect(TapTurn.initial, TapTurn.immediate);
      expect(SwipeTurn.initial, SwipeTurn.slide);
      final t = touchModeBehaviors(tap: TapTurn.initial, swipe: SwipeTurn.initial).touch;
      expect(t.slideTaps, isFalse);
      expect(t.slideTurn && t.swipeTurns, isTrue);
    });

    testWidgets('Tap Page-Turn Disabled: a side tap does nothing; the middle still toggles the overlays',
        (tester) async {
      final h = await pumpReader(tester,
          start: 1, behaviors: touchModeBehaviors(tap: TapTurn.disabled, swipe: SwipeTurn.initial));
      await singleTap(tester, const Offset(390, 400));
      await singleTap(tester, const Offset(10, 400));
      expect(h.index, 1);
      await singleTap(tester, const Offset(200, 400));
      expect(h.chromeToggles, 1);
    });

    testWidgets('Swipe Page-Turn Disabled: a drag past the edge neither moves the page nor turns', (tester) async {
      final h = await pumpReader(tester,
          start: 1, behaviors: touchModeBehaviors(tap: TapTurn.initial, swipe: SwipeTurn.disabled));
      final start = _left(tester, 1);
      final g = await tester.startGesture(const Offset(300, 400));
      for (var i = 0; i < 20; i++) {
        await g.moveBy(const Offset(-15, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_left(tester, 1), start, reason: 'a page that fits stays put');
      await g.up();
      await tester.pumpAndSettle();
      expect(h.index, 1);
      await singleTap(tester, const Offset(390, 400));
      expect(h.index, 2, reason: 'taps still turn');
    });

    test('Tap Zone Width: offered 5-35 % in 5 % steps, 15 % unless saved', () {
      expect(kTouchTapZones.first, 0.05);
      expect(kTouchTapZones.last, 0.35);
      expect(parseTouchTapZone(null), kTouchTapZone);
      expect(parseTouchTapZone(0.42), kTouchTapZone, reason: 'not offered');
      expect(parseTouchTapZone(0.25), 0.25);
      final b = touchModeBehaviors(tap: TapTurn.initial, swipe: SwipeTurn.initial, tapZone: 0.3);
      expect(b.touch.tapSideFraction, 0.3);
      expect(b.mouse.tapSideFraction, kPythonClickZone, reason: 'the mouse keeps Python');
    });

    testWidgets('only the touch profile changes', (tester) async {
      final b = touchModeBehaviors(tap: TapTurn.disabled, swipe: SwipeTurn.disabled);
      expect(b.touch.tapTurns, isFalse);
      expect(b.touch.swipeTurns, isFalse);
      for (final other in [b.mouse, b.trackpad, b.keyboard]) {
        expect(other.tapTurns, isTrue);
        expect(other.swipeTurns, isTrue);
      }
    });
  });

  testWidgets('two quick side taps turn twice', (tester) async {
    final h = await pumpReader(tester, start: 1);
    final c = readerState(tester).controller;
    c.tap(const Offset(390, 400), InputDevice.touch);
    await tester.pump(const Duration(milliseconds: 40));
    c.tap(const Offset(390, 400), InputDevice.touch);
    await tester.pumpAndSettle();
    expect(h.index, 3);
  });

  testWidgets('zoomed: a pan from mid-page runs into the edge and does not slide', (tester) async {
    final h = await pumpReader(tester, start: 0);
    await doubleTap(tester, const Offset(200, 400));
    expect(readerState(tester).zoomed, isTrue);
    await tester.timedDrag(find.byType(ReaderViewport), const Offset(-1500, 0), const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byKey(const ValueKey(1)), findsNothing, reason: 'nothing revealed');
    await tester.pumpAndSettle();
    expect(h.index, 0);
    // From the edge, a flick turns.
    await tester.fling(find.byType(ReaderViewport), const Offset(-100, 0), 1500);
    await tester.pumpAndSettle();
    expect(h.index, 1);
  });

  testWidgets('the mouse keeps the Python pull (no slide)', (tester) async {
    final h = await pumpReader(tester, start: 1);
    final g = await tester.startGesture(const Offset(390, 400), kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    expect(find.byKey(const ValueKey(2)), findsNothing);
    expect(find.byKey(const ValueKey('nav-right')), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(h.index, 1);
  });
}
