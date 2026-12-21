// Touch behaviour of the reader viewport, on a phone-sized screen.

import 'dart:convert';
import 'dart:typed_data';

import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A 1x1 PNG; the viewport lays pages out from PageImage's width/height.
final Uint8List _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');

class FakePages implements PageSource {
  final int count;
  FakePages(this.count);
  @override
  String get title => 'Fake';
  @override
  int get pageCount => count;
  @override
  PageImage? peek(int index) => PageImage(_png, 1000, 1500);
  @override
  Future<PageImage> page(int index, {bool prefetch = false}) async => peek(index)!;
  @override
  void prefetchAround(int index) {}
  @override
  Future<void> close() async {}
}

class Harness {
  int index;
  int chromeToggles = 0;
  final List<bool> boundaries = [];
  Harness(this.index);
}

const _phone = Size(400, 800);

Future<Harness> _pump(WidgetTester tester, {int start = 0, int pages = 5, bool rtl = false}) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = Harness(start);
  await tester.pumpWidget(MaterialApp(
    home: StatefulBuilder(
      builder: (context, setState) => ReaderViewport(
        source: FakePages(pages),
        index: h.index,
        rtl: rtl,
        onIndexChanged: (i) => setState(() => h.index = i),
        onToggleChrome: () => h.chromeToggles++,
        onBoundary: h.boundaries.add,
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return h;
}

ReaderViewportState _state(WidgetTester t) => t.state<ReaderViewportState>(find.byType(ReaderViewport));

/// A single tap, waiting out the double-tap window.
Future<void> _tap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _doubleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tap zones: right turns forward, left back, middle toggles chrome', (tester) async {
    final h = await _pump(tester, start: 1);
    await _tap(tester, const Offset(380, 400));
    expect(h.index, 2);
    await _tap(tester, const Offset(20, 400));
    expect(h.index, 1);
    await _tap(tester, const Offset(200, 400));
    expect(h.chromeToggles, 1);
    expect(h.index, 1);
  });

  testWidgets('right-to-left mirrors the tap zones', (tester) async {
    final h = await _pump(tester, start: 1, rtl: true);
    await _tap(tester, const Offset(20, 400));
    expect(h.index, 2);
  });

  testWidgets('drag on a fitting page: Python pull-to-turn, the page changes at once', (tester) async {
    final h = await _pump(tester, start: 1);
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
    final h = await _pump(tester, start: 1);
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
    final h = await _pump(tester, start: 1);
    await tester.fling(find.byType(ReaderViewport), const Offset(-150, 0), 3000);
    await tester.pumpAndSettle();
    expect(h.index, 1);
  });

  testWidgets('past the last page: boundary reported, page kept', (tester) async {
    final h = await _pump(tester, start: 4, pages: 5);
    await tester.drag(find.byType(ReaderViewport), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(h.index, 4);
    await _tap(tester, const Offset(380, 400));
    expect(h.boundaries, [true, true]);
  });

  testWidgets('a forward tap changes the page at once', (tester) async {
    final h = await _pump(tester, start: 1);
    await tester.tapAt(const Offset(390, 400));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 1));
    expect(h.index, 2);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('double tap zooms in on the point, again returns to fit', (tester) async {
    await _pump(tester, start: 0);
    await _doubleTap(tester, const Offset(100, 200));
    expect(_state(tester).zoomed, isTrue);
    await _doubleTap(tester, const Offset(100, 200));
    expect(_state(tester).zoomed, isFalse);
  });

  testWidgets('zoomed: a forward tap pans (typewriter) before it turns', (tester) async {
    final h = await _pump(tester, start: 0);
    await _doubleTap(tester, const Offset(10, 10)); // zoom on the top-left corner
    var taps = 0;
    while (h.index == 0 && taps < 60) {
      await _tap(tester, const Offset(390, 400));
      taps++;
    }
    expect(h.index, 1);
    expect(taps, greaterThan(3), reason: 'several pan steps before the turn');
  });

  testWidgets('zoomed: pulling past the edge turns; a pan from mid-page does not', (tester) async {
    final h = await _pump(tester, start: 0);
    await _doubleTap(tester, const Offset(390, 400)); // zoomed near the right edge
    final s = _state(tester);
    expect(s.zoomed, isTrue);

    // From mid-page: the pan runs into the edge and stops (pan lock).
    await _doubleTap(tester, const Offset(200, 400));
    await _doubleTap(tester, const Offset(200, 400));
    await tester.drag(find.byType(ReaderViewport), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(h.index, 0);

    // Now starting at the edge, a long pull turns.
    await tester.timedDrag(find.byType(ReaderViewport), const Offset(-700, 0), const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(h.index, 1);
  });

  testWidgets('zoomed: a mouse drag from mid-page can turn (no pan lock in the mouse path)', (tester) async {
    final h = await _pump(tester, start: 0);
    await _doubleTap(tester, const Offset(200, 400));
    expect(_state(tester).zoomed, isTrue);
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
    await _pump(tester, start: 0);
    final a = await tester.startGesture(const Offset(150, 400), pointer: 1);
    final b = await tester.startGesture(const Offset(250, 400), pointer: 2);
    await a.moveBy(const Offset(-60, 0));
    await b.moveBy(const Offset(60, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(_state(tester).zoomed, isTrue);

    final c = await tester.startGesture(const Offset(100, 400), pointer: 3);
    final d = await tester.startGesture(const Offset(300, 400), pointer: 4);
    await c.moveBy(const Offset(90, 0));
    await d.moveBy(const Offset(-90, 0));
    await tester.pump();
    await c.up();
    await d.up();
    await tester.pumpAndSettle();
    expect(_state(tester).zoomed, isFalse, reason: 'pinched below fit rubber-bands back to fit');
  });

  testWidgets('a jump from the parent (scrubber) shows that page', (tester) async {
    tester.view.physicalSize = _phone;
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
        ),
      ),
    ));
    await tester.pumpAndSettle();
    page.value = 3;
    await tester.pumpAndSettle();
    expect(_state(tester).index, 3);
    expect(find.byKey(const ValueKey(3)), findsOneWidget);
  });
}
