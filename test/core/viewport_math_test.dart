import 'package:comiccatcher_flutter/core/reader/viewport_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const r = AxisRange(0, 400);

  group('dragAxis (Python _apply_scroll_delta)', () {
    test('within range moves 1:1, opposite to the finger', () {
      expect(dragAxis(100, 30, r, allowOverscroll: true), 70);
      expect(dragAxis(100, -30, r, allowOverscroll: true), 130);
    });
    test('without overscroll it clamps', () {
      expect(dragAxis(10, 30, r, allowOverscroll: false), 0);
      expect(dragAxis(390, -30, r, allowOverscroll: false), 400);
    });
    test('further past an edge is damped; coming back is not', () {
      // Already 20 before the start, pulling further: 30 * 0.35.
      expect(dragAxis(-20, 30, r, allowOverscroll: true), closeTo(-30.5, 1e-9));
      // Coming back from -20 by 30: undamped.
      expect(dragAxis(-20, -30, r, allowOverscroll: true), 10);
      expect(dragAxis(420, -30, r, allowOverscroll: true), closeTo(430.5, 1e-9));
    });
    test('the stretch is capped at 250', () {
      var v = 0.0;
      for (var i = 0; i < 200; i++) {
        v = dragAxis(v, 50, r, allowOverscroll: true);
      }
      expect(v, -kMaxLogicalStretch);
    });
    test('the first step into overscroll is undamped (Python checks the old value)', () {
      expect(dragAxis(0, 30, r, allowOverscroll: true), -30);
    });
  });

  test('overscroll and its visual stretch', () {
    expect(overscrollOf(-100, r), -100);
    expect(overscrollOf(450, r), 50);
    expect(overscrollOf(200, r), 0);
    expect(visualStretch(-100), 35);
  });

  group('pullTurn (Python _finalize_scroll_gesture)', () {
    test('past the threshold turns, short of it does not', () {
      expect(pullTurn(overscroll: -150, range: r), PageTurn.previous);
      expect(pullTurn(overscroll: 150, range: r), PageTurn.next);
      expect(pullTurn(overscroll: 149, range: r), PageTurn.none);
    });
    test('pan lock: a pan that began mid-page does not turn at the edge', () {
      expect(pullTurn(overscroll: 200, range: r, startValue: 300), PageTurn.none);
      expect(pullTurn(overscroll: 200, range: r, startValue: 395), PageTurn.next);
      expect(pullTurn(overscroll: -200, range: r, startValue: 5), PageTurn.previous);
      expect(pullTurn(overscroll: -200, range: r, startValue: 50), PageTurn.none);
    });
    test('no pan lock without a range (page fits)', () {
      expect(pullTurn(overscroll: 200, range: const AxisRange(0, 0), startValue: 0), PageTurn.next);
    });
  });

  group('KineticFling', () {
    test('decays 0.96 per 16 ms tick and stops under 50 px/s', () {
      final f = KineticFling(1000);
      final moved = f.step(const Duration(milliseconds: 16), overscrolled: false);
      expect(moved, closeTo(16, 1e-9));
      expect(f.velocity, closeTo(960, 1e-9));
      var guard = 0;
      while (!f.done && guard++ < 1000) {
        f.step(const Duration(milliseconds: 16), overscrolled: false);
      }
      expect(f.velocity, 0);
      expect(guard, lessThan(100));
    });
    test('overscrolled friction is much stronger', () {
      final f = KineticFling(1000)..step(const Duration(milliseconds: 16), overscrolled: true);
      expect(f.velocity, closeTo(800, 1e-9));
    });
  });

  group('zoom', () {
    test('the point under the fingers stays put', () {
      // Content point 150 (scale 1, scroll 100, focal 50) at scale 2 -> 300.
      final s = zoomScroll(scroll: 100, oldScale: 1, newScale: 2, focal: 50);
      expect((s + 50) / 2, 150);
    });
    test('centring insets are honoured', () {
      final s = zoomScroll(scroll: 0, oldScale: 1, newScale: 2, focal: 200, insetOld: 100, insetNew: 0);
      expect((s + 200 - 0) / 2, 100); // content point (0 + 200 - 100) / 1
    });
    test('rubber band resists past the limits and is identity inside', () {
      expect(rubberBandScale(1.5, 1, 4), 1.5);
      final below = rubberBandScale(0.5, 1, 4);
      expect(below, lessThan(1));
      expect(below, greaterThan(0.5));
      expect(rubberBandScale(0.01, 1, 4), kMinPinchShrink, reason: 'a pinch out stops');
      final above = rubberBandScale(8, 1, 4);
      expect(above, greaterThan(4));
      expect(above, lessThan(8));
    });
  });

  group('tap zones', () {
    test('thirds, mirrored for right-to-left', () {
      expect(tapZoneAt(10, 300), TapZone.previous);
      expect(tapZoneAt(150, 300), TapZone.menu);
      expect(tapZoneAt(290, 300), TapZone.next);
      expect(tapZoneAt(10, 300, rtl: true), TapZone.next);
      expect(tapZoneAt(290, 300, rtl: true), TapZone.previous);
    });
    test('configurable side width', () {
      expect(tapZoneAt(100, 300, sideFraction: 0.25), TapZone.menu);
      expect(tapZoneAt(70, 300, sideFraction: 0.25), TapZone.previous);
    });
  });

  group('pull on a page that fits the width', () {
    test('builds up damped, is capped, and turns past the threshold', () {
      const fits = AxisRange(0, 0);
      var x = 0.0;
      // 10 px finger steps to the left (content moves left, scroll grows).
      var finger = 0.0;
      while (pullTurn(overscroll: overscrollOf(x, fits), range: fits) == PageTurn.none) {
        x = dragAxis(x, -10, fits, allowOverscroll: true);
        finger += 10;
      }
      expect(pullTurn(overscroll: overscrollOf(x, fits), range: fits), PageTurn.next);
      // First step undamped, the rest at kPullDamping: ~430 px of finger.
      expect(finger, closeTo(10 + (kPullThreshold - 10) / kPullDamping, 10));
      for (var i = 0; i < 200; i++) {
        x = dragAxis(x, -10, fits, allowOverscroll: true);
      }
      expect(x, kMaxLogicalStretch);
    });
  });
}
