// Touch behaviour of the reader viewport, on a phone-sized screen.

import 'package:comiccatcher_flutter/core/reader/fit_zoom.dart';
import 'package:comiccatcher_flutter/core/reader/viewport_math.dart';
import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/ui/reader/page_sample.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_harness.dart';

/// A stand-in for the reader's background, showing which pages it is for.
class _Backdrop extends StatefulWidget {
  final List<int> pages;
  const _Backdrop(this.pages);
  @override
  State<_Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<_Backdrop> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

Widget _backdrop(List<int> pages) => _Backdrop(pages);

/// Touch with Tap Page-Turn: Slide.
final ReaderBehaviors _slideTaps = ReaderBehaviors.standard.copyWith(touch: ReaderBehaviors.standard.touch.copyWith(slideTaps: true));

/// The backgrounds on screen, bottom first, with their left edges.
List<({String pages, double left})> _backdrops(WidgetTester t) => [
      for (final e in find.byType(_Backdrop).evaluate())
        (pages: (e.widget as _Backdrop).pages.join(','), left: t.getTopLeft(find.byElementPredicate((x) => x == e)).dx),
    ];

_BackdropState _backdropOf(WidgetTester t, int page) =>
    t.state<_BackdropState>(find.byWidgetPredicate((w) => w is _Backdrop && w.pages.contains(page)));

void main() {
  testWidgets('a slide turn takes the page\'s background with it, uncovering the next page\'s', (tester) async {
    final h = await pumpReader(tester, start: 1, behaviors: _slideTaps, backgroundFor: _backdrop);
    expect(_backdrops(tester), [(pages: '1', left: 0.0)]);
    await tester.tapAt(const Offset(390, 400));
    // The turn starts once the tap is known not to be a double tap.
    for (var i = 0; i < 40 && readerState(tester).controller.slideOffset == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 40));
    final mid = _backdrops(tester);
    expect(mid.map((b) => b.pages), ['2', '1'], reason: 'the next page\'s background beneath, the current one\'s above it');
    expect(mid.first.left, 0, reason: 'the next page\'s background stays still');
    expect(mid.last.left, inExclusiveRange(-400, 0), reason: 'the current one slides off to the left');
    final beneath = _backdropOf(tester, 2);
    await tester.pumpAndSettle();
    expect(h.index, 2);
    expect(_backdrops(tester), [(pages: '2', left: 0.0)]);
    expect(_backdropOf(tester, 2), same(beneath), reason: 'the background beneath is kept as it lands: no new colour, no fade');
  });

  testWidgets('while the finger holds the page, its background stays and nothing lies beneath', (tester) async {
    await pumpReader(tester, start: 1, backgroundFor: _backdrop);
    final g = await tester.startGesture(const Offset(390, 400));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    expect(_backdrops(tester), [(pages: '1', left: 0.0)]);
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
  });

  testWidgets('a turn with no slide keeps the background, so the fading modes fade', (tester) async {
    final h = await pumpReader(tester, start: 1, behaviors: kPullOnTouch, backgroundFor: _backdrop);
    final before = _backdropOf(tester, 1);
    await singleTap(tester, const Offset(390, 400));
    expect(h.index, 2);
    expect(_backdrops(tester), [(pages: '2', left: 0.0)]);
    expect(_backdropOf(tester, 2), same(before), reason: 'the same background, told of the new page');
  });

  for (final sampled in [true, false]) {
    testWidgets('the pages either side are sampled ahead ${sampled ? 'for a sampled background' : 'only when the background needs it'}',
        (tester) async {
      final src = FakePages(5);
      await pumpReader(tester, start: 1, source: src, sampleNeighbours: sampled);
      // Decoding a sample is real work: let it finish.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      for (final n in [0, 2]) {
        expect(peekPageSample(src.peek(n)!), sampled ? isNotNull : isNull, reason: 'page $n');
      }
      expect(peekPageSample(src.peek(3)!), isNull, reason: 'only the neighbours');
    });
  }

  testWidgets('tap zones: right turns forward, left back, middle toggles chrome', (tester) async {
    final h = await pumpReader(tester, start: 1);
    await singleTap(tester, const Offset(380, 400));
    expect(h.index, 2);
    await singleTap(tester, const Offset(20, 400));
    expect(h.index, 1);
    await singleTap(tester, const Offset(200, 400));
    expect(h.chromeToggles, 1);
    expect(h.index, 1);
  });

  testWidgets('right-to-left mirrors the tap zones', (tester) async {
    final h = await pumpReader(tester, start: 1, rtl: true);
    await singleTap(tester, const Offset(20, 400));
    expect(h.index, 2);
  });

  testWidgets('drag on a fitting page: Python pull-to-turn, the page changes at once', (tester) async {
    final h = await pumpReader(tester, start: 1, behaviors: kPullOnTouch);
    await tester.timedDrag(find.byType(ReaderViewport), const Offset(-200, 0), const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(h.index, 1, reason: 'short of the pull threshold: snaps back');

    final g = await tester.startGesture(const Offset(390, 400));
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    // The page itself does not move or reveal its neighbour...
    expect(find.byKey(const ValueKey(2)), findsNothing);
    // ...a round arrow slides in from the right instead, not yet active.
    expect(tester.widget<NavIndicator>(find.byKey(const ValueKey('nav-right'))).active, isFalse);
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    expect(tester.widget<NavIndicator>(find.byKey(const ValueKey('nav-right'))).active, isTrue);
    await g.up();
    await tester.pump();
    expect(h.index, 2, reason: 'turned on release, with no slide animation');
    expect(find.byType(NavIndicator), findsNothing);
    await tester.pumpAndSettle(kDoubleTapTimeout); // let the double-tap timer lapse
  });

  testWidgets('pulling from the left shows the left arrow and turns back', (tester) async {
    final h = await pumpReader(tester, start: 1, behaviors: kPullOnTouch);
    final g = await tester.startGesture(const Offset(10, 400));
    for (var i = 0; i < 60; i++) {
      await g.moveBy(const Offset(10, 0));
    }
    await tester.pump();
    expect(find.byKey(const ValueKey('nav-left')), findsOneWidget);
    await g.up();
    await tester.pump();
    expect(h.index, 0);
    await tester.pumpAndSettle(kDoubleTapTimeout);
  });

  testWidgets('a quick short flick does not turn (distance only, as in Python)', (tester) async {
    final h = await pumpReader(tester, start: 1, behaviors: kPullOnTouch);
    await tester.fling(find.byType(ReaderViewport), const Offset(-150, 0), 3000);
    await tester.pumpAndSettle();
    expect(h.index, 1);
  });

  testWidgets('a sideways flick turns; a diagonal one (past 30 degrees) does not', (tester) async {
    final h = await pumpReader(tester, start: 1);
    await tester.fling(find.byType(ReaderViewport), const Offset(-150, -60), 3000);
    await tester.pumpAndSettle();
    expect(h.index, 2, reason: 'about 22 degrees: mostly sideways');
    await tester.pumpAndSettle(kDoubleTapTimeout);

    await tester.fling(find.byType(ReaderViewport), const Offset(-150, -150), 3000);
    await tester.pumpAndSettle();
    expect(h.index, 2, reason: '45 degrees: no turn');
    await tester.pumpAndSettle(kDoubleTapTimeout);

    await tester.fling(find.byType(ReaderViewport), const Offset(150, 150), 3000);
    await tester.pumpAndSettle();
    expect(h.index, 2, reason: 'nor back');
  });

  testWidgets('past the last page: boundary reported, page kept', (tester) async {
    final h = await pumpReader(tester, start: 4, pages: 5);
    await tester.fling(find.byType(ReaderViewport), const Offset(-100, 0), 1500);
    await tester.pumpAndSettle();
    expect(h.index, 4);
    await singleTap(tester, const Offset(380, 400));
    expect(h.boundaries, [true, true]);
  });

  testWidgets('Python pull profile: a forward tap changes the page at once', (tester) async {
    final h = await pumpReader(tester, start: 1, behaviors: kPullOnTouch);
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
    expect(h.index, 2);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('double tap zooms in on the point, again returns to fit', (tester) async {
    await pumpReader(tester, start: 0);
    await doubleTap(tester, const Offset(100, 200));
    expect(readerState(tester).zoomed, isTrue);
    await doubleTap(tester, const Offset(100, 200));
    expect(readerState(tester).zoomed, isFalse);
  });

  testWidgets('zoomed: a forward click pans (typewriter) before it turns', (tester) async {
    final h = await pumpReader(tester, start: 0);
    await zoomAt(tester, const Offset(10, 10)); // zoom on the top-left corner
    var taps = 0;
    while (h.index == 0 && taps < 60) {
      await tester.tapAt(const Offset(390, 400), kind: PointerDeviceKind.mouse);
      await tester.pump(kPythonClickGuard);
      await tester.pumpAndSettle();
      taps++;
    }
    expect(h.index, 1);
    expect(taps, greaterThan(3), reason: 'several pan steps before the turn');
  });

  testWidgets('zoomed: pulling past the edge turns; a pan from mid-page does not', (tester) async {
    final h = await pumpReader(tester, start: 0, behaviors: kPullOnTouch);
    await doubleTap(tester, const Offset(390, 400)); // zoomed near the right edge
    final s = readerState(tester);
    expect(s.zoomed, isTrue);

    // From mid-page: the pan runs into the edge and stops (pan lock).
    await doubleTap(tester, const Offset(200, 400));
    await doubleTap(tester, const Offset(200, 400));
    await tester.drag(find.byType(ReaderViewport), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(h.index, 0);

    // Now starting at the edge, a long pull turns.
    await tester.timedDrag(find.byType(ReaderViewport), const Offset(-700, 0), const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(h.index, 1);
  });

  testWidgets('zoomed: a mouse drag from mid-page can turn (no pan lock in the mouse path)', (tester) async {
    final h = await pumpReader(tester, start: 0);
    await doubleTap(tester, const Offset(200, 400));
    expect(readerState(tester).zoomed, isTrue);
    final m = await tester.startGesture(const Offset(200, 400), kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 120; i++) {
      await m.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await m.up();
    await tester.pumpAndSettle();
    expect(h.index, 1);
  });

  testWidgets('pinch zooms; letting go just above fit snaps back to fit', (tester) async {
    await pumpReader(tester, start: 0);
    final a = await tester.startGesture(const Offset(150, 400), pointer: 1);
    final b = await tester.startGesture(const Offset(250, 400), pointer: 2);
    await a.moveBy(const Offset(-60, 0));
    await b.moveBy(const Offset(60, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(readerState(tester).zoomed, isTrue);

    final c = await tester.startGesture(const Offset(100, 400), pointer: 3);
    final d = await tester.startGesture(const Offset(300, 400), pointer: 4);
    await c.moveBy(const Offset(90, 0));
    await d.moveBy(const Offset(-90, 0));
    await tester.pump();
    await c.up();
    await d.up();
    await tester.pumpAndSettle();
    expect(readerState(tester).zoomed, isFalse, reason: 'pinched below fit rubber-bands back to fit');
  });

  testWidgets('a pinch zooms from its first movement: no still start, then no leap', (tester) async {
    await pumpReader(tester, start: 0);
    final s = readerState(tester);
    final fit = s.controller.pageRect.width;
    // Fingers 100 apart, spread 2 px each a step: under Flutter's 18 px
    // scale slop, which used to hold the page still, then jump.
    final a = await tester.startGesture(const Offset(150, 400), pointer: 1);
    final b = await tester.startGesture(const Offset(250, 400), pointer: 2);
    for (var step = 1; step <= 3; step++) {
      await a.moveBy(const Offset(-2, 0));
      await b.moveBy(const Offset(2, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(s.controller.pageRect.width, moreOrLessEquals(fit * (100 + 4 * step) / 100, epsilon: 0.5),
          reason: 'step $step: the zoom follows the fingers\' spread');
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
  });

  testWidgets('pinched below fit, lifting one finger then the other still springs back to fit', (tester) async {
    await pumpReader(tester, start: 0);
    final s = readerState(tester);
    final fit = s.controller.pageRect.width;
    // Zoom in a bit first.
    final a = await tester.startGesture(const Offset(150, 400), pointer: 1);
    final b = await tester.startGesture(const Offset(250, 400), pointer: 2);
    await a.moveBy(const Offset(-30, 0));
    await b.moveBy(const Offset(30, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(s.zoomed, isTrue);

    // Pinch well below fit, then lift the fingers one at a time; the last
    // one moves a little before it lifts.
    final c = await tester.startGesture(const Offset(60, 400), pointer: 3);
    final d = await tester.startGesture(const Offset(340, 400), pointer: 4);
    for (var i = 0; i < 10; i++) {
      await c.moveBy(const Offset(12, 0));
      await d.moveBy(const Offset(-12, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(s.controller.pageRect.width, lessThan(fit), reason: 'the pinch rubber-bands below fit');
    expect(s.controller.pageRect.width, greaterThanOrEqualTo(fit * kMinPinchShrink - 0.01), reason: 'but no further');
    await c.up();
    await tester.pump(const Duration(milliseconds: 50));
    await d.moveBy(const Offset(5, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await d.up();
    await tester.pumpAndSettle();
    expect(s.controller.pageRect.width, closeTo(fit, 0.01), reason: 'back to fit');
    expect(s.zoomed, isFalse);
  });

  for (final reset in [false, true]) {
    testWidgets('Reset Zoom on Page Turn ${reset ? 'on: back to fit' : 'off: the zoom carries over'}',
        (tester) async {
      final h = await pumpReader(tester, start: 1, resetZoomOnTurn: reset);
      final s = readerState(tester);
      await doubleTap(tester, const Offset(200, 400));
      final zoomedWidth = s.controller.pageRect.width;
      expect(s.zoomed, isTrue);
      await tester.tapAt(const Offset(390, 400));
      await tester.pumpAndSettle();
      expect(h.index, 2);
      expect(s.zoomed, !reset);
      if (!reset) expect(s.controller.pageRect.width, closeTo(zoomedWidth, 0.01));
    });
  }

  test("the zoom level reads as Python's zoom_label", () {
    expect(zoomLevelLabel(1.25), '125%');
    expect(zoomLevelLabel(0.4), '40%');
    expect(zoomLevelLabel(0.999), '99%', reason: 'int() truncates');
  });

  testWidgets('Debug zoom level: a badge with the current zoom, which follows a zoom; none when off', (tester) async {
    await pumpReader(tester, start: 1);
    expect(find.byKey(const ValueKey('zoom-level')), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await pumpReader(tester, start: 1, showZoomLevel: true);
    final c = readerState(tester).controller;
    final badge = find.byKey(const ValueKey('zoom-level'));
    expect(find.descendant(of: badge, matching: find.text(zoomLevelLabel(c.scale))), findsOneWidget);
    final fit = c.scale;
    await doubleTap(tester, const Offset(200, 400));
    expect(c.scale, greaterThan(fit));
    expect(find.descendant(of: badge, matching: find.text(zoomLevelLabel(c.scale))), findsOneWidget);
  });

  testWidgets('a jump from the parent (scrubber) shows that page', (tester) async {
    tester.view.physicalSize = kPhone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final page = ValueNotifier(0);
    await tester.pumpWidget(MaterialApp(
      home: ValueListenableBuilder<int>(
        valueListenable: page,
        builder: (context, i, _) => ReaderViewport(
          source: FakePages(5),
          index: i,
          onIndexChanged: (v) => page.value = v,
          onToggleChrome: () {},
          colors: kTestColors,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    page.value = 3;
    await tester.pumpAndSettle();
    expect(readerState(tester).index, 3);
    expect(find.byKey(const ValueKey(3)), findsOneWidget);
  });

  testWidgets('momentum on a page taller than the screen, despite a little sideways drift', (tester) async {
    await pumpReader(tester, start: 1);
    tester.view.physicalSize = const Size(800, 600); // landscape
    await tester.pumpAndSettle();
    final c = readerState(tester).controller;
    c.setFit(FitMode.fitWidth); // 1000x1500 page at 800 wide: 1200 tall in a 600 high screen
    await tester.pumpAndSettle();
    expect(c.pageRect.width, 800);
    final before = c.pageRect.top;
    // 150 px up with 10 px of sideways drift, released at speed.
    await tester.flingFrom(const Offset(400, 500), const Offset(-10, -150), 1500);
    await tester.pumpAndSettle();
    expect(c.pageRect.top, lessThan(before - 150 - 50), reason: 'kept moving after release');
    expect(c.pullIndicator, isNull, reason: 'the sideways pull springs back');
  });

  testWidgets('turning shows the next page in the first frame (pre-decoded)', (tester) async {
    final h = await pumpReader(tester, start: 1);
    // Let the neighbour pre-decode run (real image decoding).
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
    // The page it reveals as the current one slides off (touch), from the
    // slide's first moving frame.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final raw = tester.widget<RawImage>(find.descendant(of: find.byKey(const ValueKey(2)), matching: find.byType(RawImage)));
    expect(raw.image, isNotNull, reason: 'no empty frame while the new page decodes');
    await tester.pumpAndSettle();
    expect(h.index, 2);
  });
}
