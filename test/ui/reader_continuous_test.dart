// Continuous vertical mode in the viewport: the book as one strip of pages
// (Python Continuous Vertical), on a 400 x 800 phone screen. Fake pages are
// 1000 x 1500: at Fit to Window the strip is 800 / (1.5 x 1.5) = 355.6 wide
// and each page 533.3 tall.

import 'dart:async';

import 'package:comiccatcher_flutter/core/reader/continuous_strip.dart';
import 'package:comiccatcher_flutter/core/reader/fit_zoom.dart';
import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/core/reader/spreads.dart';
import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_controller.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_harness.dart';

const double _stripWidth = 800 / (kDefaultPageAspect * kContinuousViewPages);
const double _pageHeight = _stripWidth * 1.5;

Future<Harness> _pump(WidgetTester tester, {int start = 0, int pages = 5, PageSource? source}) =>
    pumpReader(tester, start: start, pages: pages, layout: PageLayout.continuous, source: source);

ReaderController _c(WidgetTester t) => readerState(t).controller;
Rect _rect(WidgetTester t, int page) => _c(t).pageRects.firstWhere((r) => r.$1 == page).$2;

/// Pages whose sizes are unknown until each is loaded (a real book), with
/// page 0 square and narrower than the placeholder: until it loads, its
/// placeholder is taller, and the strip's natural width (page 0's) differs.
class _LatePages implements PageSource {
  final int count;
  final Map<int, PageImage> _loaded = {};
  _LatePages(this.count);
  @override
  String get title => 'Late';
  @override
  int get pageCount => count;
  @override
  PageImage? peek(int index) => _loaded[index];
  @override
  Future<PageImage> page(int index, {bool prefetch = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return _loaded.putIfAbsent(index, () => index == 0 ? PageImage(kFakePng, 800, 800) : PageImage(kFakePng, 1000, 1500));
  }

  @override
  void prefetchAround(int index) {}
  @override
  Future<void> close() async {}
}

void main() {
  testWidgets('pages stack top to bottom with no gaps; Fit to Window shows 1.5 page heights', (tester) async {
    await _pump(tester);
    final p0 = _rect(tester, 0), p1 = _rect(tester, 1);
    expect(p0.top, 0);
    expect(p0.width, closeTo(_stripWidth, 0.01));
    expect(p0.height, closeTo(_pageHeight, 0.01));
    expect(p1.top, closeTo(p0.bottom, 0.01));
    expect(p1.left, p0.left);
    expect(p0.center.dx, closeTo(200, 0.01), reason: 'centred');
    expect(find.byKey(const ValueKey(1)), findsOneWidget);
  });

  testWidgets('opens with the start page at the top; Full Width fills the screen', (tester) async {
    await _pump(tester, start: 2);
    expect(_rect(tester, 2).top, closeTo(0, 0.01));
    _c(tester).setFit(FitMode.fitWidth);
    await tester.pump();
    expect(_rect(tester, 2).width, closeTo(400, 0.01));
    expect(_rect(tester, 2).top, lessThanOrEqualTo(0), reason: 'zoomed about the centre');
  });

  testWidgets('dragging scrolls the strip; the current page is the one under the centre', (tester) async {
    final h = await _pump(tester);
    await tester.timedDrag(find.byType(ReaderViewport), const Offset(0, -500), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final top = _rect(tester, 0).top;
    expect(top, lessThan(-400));
    // The page under the screen's centre (400), momentum included.
    expect(h.index, ((400 - top) / _pageHeight).floor());
    expect(h.index, greaterThan(0));
  });

  testWidgets('no sideways pull or slide', (tester) async {
    final h = await _pump(tester, start: 1);
    final before = _rect(tester, 1);
    final g = await tester.startGesture(const Offset(300, 400));
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(-10, 0));
    }
    await tester.pump();
    expect(_rect(tester, 1).left, before.left);
    expect(find.byType(NavIndicator), findsNothing);
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(h.index, 1);
  });

  testWidgets('zoomed in, a sideways drag past the edge and back moves the strip at once', (tester) async {
    await _pump(tester);
    _c(tester).setFit(FitMode.original); // 1000 wide on a 400 wide screen
    await tester.pump();
    expect(_rect(tester, 0).width, 1000);
    // One gesture: right, well past the strip's left edge...
    final g = await tester.startGesture(const Offset(100, 400));
    for (var i = 0; i < 60; i++) {
      await g.moveBy(const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(_rect(tester, 0).left, closeTo(0, 0.01), reason: 'held at the left edge');
    // ...then back: no slack to take up first.
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(_rect(tester, 0).left, closeTo(-100, 0.01));
    await g.up();
    await tester.pumpAndSettle(kDoubleTapTimeout);
  });

  testWidgets('a touch side tap scrolls most of a screen; at the end it offers the next book', (tester) async {
    final h = await _pump(tester, pages: 3);
    await singleTap(tester, const Offset(390, 400));
    expect(_rect(tester, 0).top, closeTo(-800 * kContinuousStepFraction, 0.01));
    await singleTap(tester, const Offset(390, 400)); // to the bottom
    expect(h.boundaries, isEmpty);
    await singleTap(tester, const Offset(390, 400));
    expect(h.boundaries, [true]);
    await singleTap(tester, const Offset(10, 400));
    expect(h.boundaries, [true], reason: 'back up: not at the top yet');
  });

  testWidgets("a mouse click goes to the next page's top (Python)", (tester) async {
    final h = await _pump(tester);
    _c(tester).tap(const Offset(390, 400), InputDevice.mouse);
    await tester.pumpAndSettle();
    expect(_rect(tester, 1).top, closeTo(0, 0.01));
    expect(h.index, 1);
  });

  testWidgets('a wheel notch scrolls a little', (tester) async {
    await _pump(tester);
    _c(tester).wheelStep(true);
    await tester.pumpAndSettle();
    expect(_rect(tester, 0).top, closeTo(-800 * kContinuousWheelFraction, 0.01));
  });

  testWidgets('pulling past the end of the strip offers the next book', (tester) async {
    final h = await _pump(tester, start: 4);
    await tester.drag(find.byType(ReaderViewport), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(h.boundaries, [true]);
    expect(h.index, 4);
  });

  testWidgets('a scrubber jump puts that page at the top', (tester) async {
    final h = await _pump(tester);
    _c(tester).showFromParent(2);
    await tester.pump();
    expect(_rect(tester, 2).top, closeTo(0, 0.01));
    expect(h.index, 0, reason: 'a jump from the parent is not reported back');
  });

  testWidgets('a page above loading at its real size does not move what is on screen', (tester) async {
    final source = _LatePages(5);
    await _pump(tester, start: 2, source: source);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    expect(source.peek(0), isNotNull, reason: 'page 0 is within the lookahead');
    expect(_rect(tester, 0).height, closeTo(_stripWidth, 0.01), reason: 'square once loaded');
    expect(_rect(tester, 2).top, closeTo(0, 0.01));
  });
}
