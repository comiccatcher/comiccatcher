// Hand-written tests for core/reader spreads, smart pan, bumper, fit/zoom.

import 'dart:math' as math;

import 'package:comiccatcher_flutter/core/reader/fit_zoom.dart';
import 'package:comiccatcher_flutter/core/reader/smart_pan.dart';
import 'package:comiccatcher_flutter/core/reader/spreads.dart';
import 'package:comiccatcher_flutter/core/reader/viewport_math.dart';
import 'package:flutter_test/flutter_test.dart';

List<Spread> _walk(SpreadPairing p) {
  final out = <Spread>[];
  int? i = 0;
  while (i != null) {
    out.add(p.spreadAt(i));
    i = p.next(i);
  }
  return out;
}

void main() {
  group('effectiveLayout', () {
    test('auto picks spreads only in landscape', () {
      expect(effectiveLayout(PageLayout.auto, 1200, 800), PageLayout.spread);
      expect(effectiveLayout(PageLayout.auto, 800, 1200), PageLayout.single);
      expect(effectiveLayout(PageLayout.auto, 800, 800), PageLayout.single);
      expect(effectiveLayout(PageLayout.continuous, 1200, 800), PageLayout.continuous);
    });
  });

  group('SpreadPairing', () {
    test('cover alone: 0 | 1-2 | 3-4 | 5', () {
      final p = SpreadPairing(total: 6, paired: true);
      expect(_walk(p), [Spread(0), Spread(1, 2), Spread(3, 4), Spread(5)]);
    });

    test('offset swap: 0-1 | 2-3 | 4-5', () {
      final p = SpreadPairing(total: 6, paired: true, offsetSwapped: true);
      expect(_walk(p), [Spread(0, 1), Spread(2, 3), Spread(4, 5)]);
    });

    test('no cover preference, swapped back to cover alone', () {
      expect(SpreadPairing(total: 4, paired: true, firstPageIsCover: false).coverAlone, isFalse);
      expect(SpreadPairing(total: 4, paired: true, firstPageIsCover: false, offsetSwapped: true).coverAlone, isTrue);
    });

    test('any index lands on the spread containing it', () {
      final p = SpreadPairing(total: 10, paired: true);
      expect(p.spreadAt(2), Spread(1, 2));
      expect(p.spreadAt(1), Spread(1, 2));
      expect(p.spreadAt(0), Spread(0));
      expect(p.spreadAt(99), Spread(9)); // clamped
    });

    test('swapping keeps the current page on screen', () {
      const before = SpreadPairing(total: 10, paired: true);
      const after = SpreadPairing(total: 10, paired: true, offsetSwapped: true);
      expect(before.spreadAt(4), Spread(3, 4));
      expect(after.spreadAt(4), Spread(4, 5));
    });

    test('step sizes change around the cover', () {
      final p = SpreadPairing(total: 10, paired: true);
      expect(p.next(0), 1);
      expect(p.next(1), 3);
      expect(p.prev(3), 1);
      expect(p.prev(1), 0);
      expect(p.prev(0), isNull);
    });

    test('boundary when the spread holds the last page', () {
      final p = SpreadPairing(total: 4, paired: true, offsetSwapped: true);
      expect(p.next(2), isNull); // spread 2-3 is last; Python would show 3 alone
      expect(p.next(3), isNull);
    });

    test('single layout steps one page', () {
      final p = SpreadPairing(total: 3, paired: false);
      expect(_walk(p), [Spread(0), Spread(1), Spread(2)]);
      expect(p.prev(2), 1);
    });

    test('counter text', () {
      final p = SpreadPairing(total: 24, paired: true);
      expect(p.counter(3), '4–5 / 24');
      expect(const SpreadPairing(total: 24, paired: true, offsetSwapped: true).counter(3), '3–4 / 24');
      expect(p.counter(0), '1 / 24');
      expect(SpreadPairing(total: 24, paired: false).counter(5), '6 / 24');
    });

    test('empty book has no navigation', () {
      final p = SpreadPairing(total: 0, paired: true);
      expect(p.next(0), isNull);
      expect(p.prev(0), isNull);
    });

    test('fuzz: spreads tile the book; next/prev are inverse', () {
      final rng = math.Random(42);
      for (var n = 0; n < 500; n++) {
        final p = SpreadPairing(
          total: 1 + rng.nextInt(60),
          paired: rng.nextBool(),
          firstPageIsCover: rng.nextBool(),
          offsetSwapped: rng.nextBool(),
        );
        final pages = _walk(p).expand((s) => s.pages).toList();
        expect(pages, List.generate(p.total, (i) => i), reason: '$p');
        for (var i = 0; i < p.total; i++) {
          expect(p.spreadAt(i).pages, contains(i));
          final nx = p.next(i);
          if (nx != null) expect(p.prev(nx), p.spreadStart(i));
        }
      }
    });
  });

  group('smartStep', () {
    // Viewport 1000x800: steps 150 / 320, skip thresholds 100 / 40.
    StepResult step({
      required bool forward,
      required ScrollAxis h,
      required ScrollAxis v,
      FitMode fit = FitMode.fitWidth,
      PageLayout layout = PageLayout.single,
      bool rtl = false,
    }) =>
        smartStep(
            forward: forward, fit: fit, layout: layout, h: h, v: v, viewportWidth: 1000, viewportHeight: 800, rtl: rtl);

    test('fit page turns the page', () {
      expect(step(forward: true, fit: FitMode.fitPage, h: const ScrollAxis(0, 0, 0), v: const ScrollAxis(0, 0, 500)),
          const TurnPage(forward: true));
    });

    test('forward pans across first (LTR)', () {
      expect(step(forward: true, h: const ScrollAxis(0, 0, 600), v: const ScrollAxis(0, 0, 900)), const PanTo(150, 0));
    });

    test('pans across are clamped to the edge', () {
      expect(step(forward: true, h: const ScrollAxis(480, 0, 600), v: const ScrollAxis(0, 0, 900)), const PanTo(600, 0));
    });

    test('leftover under the threshold skips to the next row, back to row start', () {
      expect(step(forward: true, h: const ScrollAxis(550, 0, 600), v: const ScrollAxis(0, 0, 900)), const PanTo(0, 320));
    });

    test('RTL rows run right to left', () {
      expect(step(forward: true, rtl: true, h: const ScrollAxis(600, 0, 600), v: const ScrollAxis(0, 0, 900)),
          const PanTo(450, 0));
      expect(step(forward: true, rtl: true, h: const ScrollAxis(50, 0, 600), v: const ScrollAxis(0, 0, 900)),
          const PanTo(600, 320));
    });

    test('at the end corner the page turns', () {
      expect(step(forward: true, h: const ScrollAxis(600, 0, 600), v: const ScrollAxis(880, 0, 900)),
          const TurnPage(forward: true));
    });

    test('back reverses: across, then up to the row end, then turn', () {
      expect(step(forward: false, h: const ScrollAxis(600, 0, 600), v: const ScrollAxis(900, 0, 900)),
          const PanTo(450, 900));
      expect(step(forward: false, h: const ScrollAxis(0, 0, 600), v: const ScrollAxis(900, 0, 900)),
          const PanTo(600, 580));
      expect(step(forward: false, h: const ScrollAxis(0, 0, 600), v: const ScrollAxis(30, 0, 900)),
          const TurnPage(forward: false));
    });

    test('continuous scrolls normally and turns only at the ends', () {
      final mid = step(forward: true, layout: PageLayout.continuous, h: const ScrollAxis(0, 0, 0), v: const ScrollAxis(10, 0, 900));
      expect(mid, const PassThrough());
      expect(step(forward: true, layout: PageLayout.continuous, h: const ScrollAxis(0, 0, 0), v: const ScrollAxis(900, 0, 900)),
          const TurnPage(forward: true));
      expect(step(forward: false, layout: PageLayout.continuous, h: const ScrollAxis(0, 0, 0), v: const ScrollAxis(0, 0, 900)),
          const TurnPage(forward: false));
    });

    test('a full forward walk visits every row and ends in a turn', () {
      var h = const ScrollAxis(0, 0, 600), v = const ScrollAxis(0, 0, 900);
      var steps = 0;
      while (true) {
        final r = step(forward: true, h: h, v: v);
        if (r is TurnPage) break;
        final p = r as PanTo;
        h = ScrollAxis(p.x, h.min, h.max);
        v = ScrollAxis(p.y, v.min, v.max);
        expect(++steps, lessThan(100));
      }
      expect(v.value, 900);
      expect(h.value, 600);
    });
  });

  test('landing position: start corner forward, end corner going back', () {
    const h = ScrollAxis(0, 0, 600), v = ScrollAxis(0, 0, 900);
    expect(landingPosition(arrivedBack: false, h: h, v: v), (x: 0.0, y: 0.0));
    expect(landingPosition(arrivedBack: true, h: h, v: v), (x: 600.0, y: 900.0));
    expect(landingPosition(arrivedBack: false, h: h, v: v, rtl: true), (x: 600.0, y: 0.0));
    expect(landingPosition(arrivedBack: true, h: h, v: v, rtl: true), (x: 0.0, y: 900.0));
  });

  group('EdgeBumper', () {
    test('scrolls while it can; at the edge the second press turns', () {
      final b = EdgeBumper();
      expect(b.press('right', canScroll: true, hasRange: true), BumperAction.scroll);
      expect(b.press('right', canScroll: false, hasRange: true), BumperAction.armed);
      expect(b.press('right', canScroll: false, hasRange: true), BumperAction.turn);
      expect(b.armedKey, isNull);
    });

    test('no range turns at once', () {
      expect(EdgeBumper().press('down', canScroll: false, hasRange: false), BumperAction.turn);
    });

    test('a different key or a reset disarms', () {
      final b = EdgeBumper();
      b.press('right', canScroll: false, hasRange: true);
      expect(b.press('down', canScroll: false, hasRange: true), BumperAction.armed);
      expect(b.press('right', canScroll: false, hasRange: true), BumperAction.armed);
      b.reset();
      expect(b.press('right', canScroll: false, hasRange: true), BumperAction.armed);
    });
  });

  group('fit and zoom', () {
    test('fit scales', () {
      expect(fitScale(FitMode.fitPage, 1000, 1500, 800, 600), 0.4);
      expect(fitScale(FitMode.fitWidth, 1000, 1500, 800, 600), 0.8);
      expect(fitScale(FitMode.fitHeight, 1000, 1500, 800, 600), 0.4);
      expect(fitScale(FitMode.original, 1000, 1500, 800, 600), 1.0);
      expect(fitScale(FitMode.custom, 1000, 1500, 800, 600), isNull);
      expect(fitPageScale(0, 0, 800, 600), kMinScaleFallback);
    });

    test('continuous fit page shows ~1.5 page heights', () {
      // strip 1000 wide: target height 2250; min(900/2250, 1200/1000) = 0.4
      expect(continuousFitPageScale(1000, 1200, 900), closeTo(0.4, 1e-12));
      expect(continuousFitScale(FitMode.fitHeight, 1000, 1200, 900), continuousFitPageScale(1000, 1200, 900));
    });

    test('fit cycle restarts from custom', () {
      expect(FitMode.fitPage.nextInCycle, FitMode.fitWidth);
      expect(FitMode.original.nextInCycle, FitMode.fitPage);
      expect(FitMode.custom.nextInCycle, FitMode.fitPage);
    });

    test('zoom in leaves fit modes', () {
      final r = zoomBy(current: 0.5, factor: kZoomStepIn, minScale: 0.5, fit: FitMode.fitPage);
      expect(r.fit, FitMode.custom);
      expect(r.scale, closeTo(0.525, 1e-12));
    });

    test('zoom out stops at the floor, then snaps to fit page', () {
      final r = zoomBy(current: 0.51, factor: kZoomStepOut, minScale: 0.5, fit: FitMode.custom);
      expect(r, (scale: 0.5, fit: FitMode.custom));
      expect(zoomBy(current: 0.5, factor: kZoomStepOut, minScale: 0.5, fit: FitMode.custom),
          (scale: 0.5, fit: FitMode.fitPage));
    });

    test('zoom out within a fit mode keeps the mode (Python behaviour)', () {
      expect(zoomBy(current: 1.0, factor: kZoomStepOut, minScale: 0.5, fit: FitMode.fitWidth).fit, FitMode.fitWidth);
    });

    test('zoom cycle: 1.5x, 2.5x, 4x of fit page, then back to fit', () {
      var r = cycleZoom(0, 0.4);
      expect((r.levelIndex, r.fit), (1, FitMode.custom));
      expect(r.scale, closeTo(0.6, 1e-12));
      r = cycleZoom(r.levelIndex, 0.4);
      r = cycleZoom(r.levelIndex, 0.4);
      expect(r.scale, closeTo(1.6, 1e-12));
      r = cycleZoom(r.levelIndex, 0.4);
      expect(r, (levelIndex: 0, scale: 0.4, fit: FitMode.fitPage));
    });
  });

  group('display mode and spread layout', () {
    test('saved values are Python\'s; unknown reads as single; L cycles', () {
      expect(PageLayout.parse('double'), PageLayout.spread);
      expect(PageLayout.parse('auto'), PageLayout.auto);
      expect(PageLayout.parse('nonsense'), PageLayout.single);
      expect(PageLayout.parse(null), PageLayout.single);
      expect(PageLayout.single.nextInCycle, PageLayout.spread);
      expect(PageLayout.spread.nextInCycle, PageLayout.auto);
      expect(PageLayout.auto.nextInCycle, PageLayout.single);
    });

    test('pairingFor pairs only when the effective layout is two pages', () {
      expect(pairingFor(layout: PageLayout.auto, viewportWidth: 400, viewportHeight: 800, total: 6).paired, isFalse);
      expect(pairingFor(layout: PageLayout.auto, viewportWidth: 1200, viewportHeight: 800, total: 6).paired, isTrue);
      expect(pairingFor(layout: PageLayout.spread, viewportWidth: 400, viewportHeight: 800, total: 6).paired, isTrue);
    });

    test('pages are scaled to the taller height, side by side', () {
      final l = layoutSpread([(width: 100, height: 150), (width: 200, height: 300)]);
      expect(l.height, 300);
      expect(l.widths, [200, 200]);
      expect(l.lefts, [0, 200]);
      expect(l.width, 400);
    });

    test('right-to-left the first page is on the right', () {
      final l = layoutSpread([(width: 100, height: 100), (width: 50, height: 100)], rtl: true);
      expect(l.lefts, [50, 0]);
    });

    test('one page is itself', () {
      final l = layoutSpread([(width: 80, height: 120)]);
      expect((l.width, l.height), (80.0, 120.0));
      expect(l.lefts, [0]);
      expect(l.widths, [80]);
    });
  });

  group('slide turn release', () {
    test('only a flick away turns, however far it was pulled', () {
      expect(slideCompletes(offset: 300, velocity: 0), isFalse);
      expect(slideCompletes(offset: 30, velocity: kSlideFlickVelocity - 1), isFalse);
      expect(slideCompletes(offset: 30, velocity: kSlideFlickVelocity), isTrue);
      expect(slideCompletes(offset: 300, velocity: -900), isFalse);
      // Mirrored past the left edge.
      expect(slideCompletes(offset: -300, velocity: 0), isFalse);
      expect(slideCompletes(offset: -30, velocity: -900), isTrue);
      expect(slideCompletes(offset: -300, velocity: 900), isFalse);
      expect(slideCompletes(offset: 0, velocity: 900), isFalse);
    });

    test('only a mostly sideways flick turns: within 30 degrees of horizontal', () {
      // tan 30° = 0.577: 1000 sideways allows up to 577 up or down.
      expect(slideCompletes(offset: 30, velocity: 1000, across: 570), isTrue);
      expect(slideCompletes(offset: 30, velocity: 1000, across: -570), isTrue);
      expect(slideCompletes(offset: 30, velocity: 1000, across: 585), isFalse);
      expect(slideCompletes(offset: -30, velocity: -1000, across: -1000), isFalse, reason: '45 degrees');
    });
  });
}
