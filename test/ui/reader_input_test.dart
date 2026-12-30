// Desktop input (keyboard, mouse wheel, trackpad) and per-device behaviour
// profiles, through the real viewport and input adapters.

import 'package:comiccatcher_flutter/core/reader/fit_zoom.dart';
import 'package:comiccatcher_flutter/core/reader/spreads.dart' show PageLayout;
import 'package:comiccatcher_flutter/core/reader/reader_behavior.dart';
import 'package:comiccatcher_flutter/ui/reader/input/pointer_input.dart';
import 'package:comiccatcher_flutter/ui/reader/input/wheel_notch.dart';
import 'package:comiccatcher_flutter/ui/reader/input/windows_pinch.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_viewport.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Offset, SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'reader_harness.dart';

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> _wheel(WidgetTester tester, double dy, {PointerDeviceKind kind = PointerDeviceKind.mouse}) async {
  await _scroll(tester, Offset(0, dy), kind: kind);
}

Future<void> _scroll(WidgetTester tester, Offset delta, {PointerDeviceKind kind = PointerDeviceKind.mouse}) async {
  final p = TestPointer(1, kind);
  await tester.sendEventToBinding(p.hover(const Offset(200, 400)));
  await tester.sendEventToBinding(p.scroll(delta));
  await tester.pumpAndSettle();
}

void main() {
  group('profiles', () {
    test('desktop devices carry the Python values; only the mouse has no pan lock', () {
      final b = ReaderBehaviors.standard;
      expect(b.mouse.panLock, isFalse);
      expect([b.touch, b.trackpad, b.keyboard].every((x) => x.panLock), isTrue);
      expect(b.mouse.pullThreshold, 150);
      expect(kDoubleTapZoomLevel, kZoomLevels[2]);
      expect(inputDeviceOf(PointerDeviceKind.stylus), InputDevice.touch);
    });

    testWidgets('a touch profile change leaves the mouse alone', (tester) async {
      final quick = ReaderBehaviors.standard.copyWith(
        // The Python pull on touch, with a lower threshold.
        touch: ReaderBehaviors.standard.touch.copyWith(slideTurn: false, pullThreshold: 40),
      );
      final h = await pumpReader(tester, start: 1, behaviors: quick);

      Future<void> drag(PointerDeviceKind kind) async {
        final g = await tester.startGesture(const Offset(390, 400), kind: kind);
        for (var i = 0; i < 15; i++) {
          await g.moveBy(const Offset(-10, 0));
        }
        await g.up();
        await tester.pumpAndSettle(kDoubleTapTimeout);
      }

      await drag(PointerDeviceKind.mouse);
      expect(h.index, 1, reason: 'mouse: 150 px of drag is short of the Python threshold');
      await drag(PointerDeviceKind.touch);
      expect(h.index, 2, reason: 'touch: the tuned threshold turns');
    });
  });

  group('TV (remote or controller: arrows, Enter, Esc)', () {
    testWidgets('a press of Select steps through the zoom levels; held, it shows the overlays once instead',
        (tester) async {
      final h = await pumpReader(tester, start: 1, tv: true);
      final fit = readerState(tester).controller.scale;
      await _key(tester, LogicalKeyboardKey.enter);
      expect(readerState(tester).controller.scale, closeTo(fit * kZoomLevels[1], 0.001), reason: 'the first level');
      await _key(tester, LogicalKeyboardKey.enter);
      expect(readerState(tester).controller.scale, closeTo(fit * kZoomLevels[2], 0.001), reason: 'the next');
      expect(h.chromeToggles, 0);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      for (var i = 0; i < 5; i++) {
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(h.chromeToggles, 1, reason: 'once, however long the hold');
      expect(readerState(tester).controller.scale, closeTo(fit * kZoomLevels[2], 0.001), reason: 'a hold does not zoom');
    });

    testWidgets('Up and Down do nothing on a page with nothing to pan (no overlays, no turn); zoomed, they pan',
        (tester) async {
      final h = await pumpReader(tester, start: 1, tv: true);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      await _key(tester, LogicalKeyboardKey.arrowUp);
      expect(h.chromeToggles, 0);
      expect(h.index, 1, reason: 'no turn');
      await zoomAt(tester, const Offset(200, 10)); // zoomed, at the top
      final y0 = readerState(tester).controller.pageRect.top;
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(readerState(tester).controller.pageRect.top, lessThan(y0), reason: 'panned down');
      expect(h.chromeToggles, 0);
    });

    testWidgets('Back (Esc): zoomed, back to fit; at fit, leaves', (tester) async {
      final h = await pumpReader(tester, start: 1, tv: true);
      await zoomAt(tester, const Offset(200, 400));
      expect(readerState(tester).zoomed, isTrue);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(readerState(tester).zoomed, isFalse);
      expect(h.exits, 0);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(h.exits, 1);
    });

    group('zoom centre', () {
      Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
        await _key(tester, key);
        await tester.pumpAndSettle();
      }

      ReaderController c(WidgetTester tester) => readerState(tester).controller;
      double level(WidgetTester tester, double fit) => c(tester).scale / fit;

      testWidgets('a fresh page zooms in from the top, where reading starts; unpanned, the next level too',
          (tester) async {
        await pumpReader(tester, start: 1, tv: true);
        await press(tester, LogicalKeyboardKey.enter);
        expect(c(tester).pageRect.topLeft, Offset.zero);
        await press(tester, LogicalKeyboardKey.enter);
        expect(c(tester).pageRect.topLeft, Offset.zero);
      });

      testWidgets('right to left: from the top right', (tester) async {
        await pumpReader(tester, start: 1, tv: true, rtl: true);
        await press(tester, LogicalKeyboardKey.enter);
        final r = c(tester).pageRect;
        expect(r.top, 0);
        expect(r.right, closeTo(tester.getSize(find.byType(ReaderViewport)).width, 0.5));
      });

      /// The page point in the screen's middle (in the page's own pixels).
      Offset centre(WidgetTester tester) {
        final r = c(tester).pageRect;
        final mid = tester.getSize(find.byType(ReaderViewport)).center(Offset.zero);
        return (mid - r.topLeft) / c(tester).scale;
      }

      void near(Offset a, Offset b, String why) {
        expect(a.dx, closeTo(b.dx, 0.5), reason: why);
        expect(a.dy, closeTo(b.dy, 0.5), reason: why);
      }

      testWidgets('a pan sets the centre for every level: the next level up, and back in from fit, around it',
          (tester) async {
        await pumpReader(tester, start: 1, tv: true);
        final fit = c(tester).scale;
        await press(tester, LogicalKeyboardKey.enter);
        await press(tester, LogicalKeyboardKey.arrowDown);
        final first = c(tester).pageRect;
        final panned = centre(tester);
        await press(tester, LogicalKeyboardKey.enter);
        expect(level(tester, fit), closeTo(kZoomLevels[2], 0.001), reason: 'the same cycle');
        near(centre(tester), panned, 'the next level up, about the centre');
        await press(tester, LogicalKeyboardKey.escape);
        expect(c(tester).zoomed, isFalse);
        await press(tester, LogicalKeyboardKey.enter);
        expect(c(tester).pageRect, first, reason: 'back in from fit');
      });

      testWidgets('a pan at a higher level moves the centre for the lower ones too', (tester) async {
        await pumpReader(tester, start: 1, tv: true);
        await press(tester, LogicalKeyboardKey.enter);
        await press(tester, LogicalKeyboardKey.arrowDown);
        final first = c(tester).pageRect;
        await press(tester, LogicalKeyboardKey.enter);
        await press(tester, LogicalKeyboardKey.arrowRight); // at the second level
        await press(tester, LogicalKeyboardKey.escape);
        await press(tester, LogicalKeyboardKey.enter);
        expect(c(tester).pageRect.left, isNot(closeTo(first.left, 0.5)), reason: 'moved right with the pan');
      });

      testWidgets('near an edge, round and round the cycle: every level lands where it did', (tester) async {
        await pumpReader(tester, start: 1, tv: true);
        await press(tester, LogicalKeyboardKey.enter);
        for (var i = 0; i < 4; i++) {
          await press(tester, LogicalKeyboardKey.arrowDown); // to the bottom edge
        }
        await press(tester, LogicalKeyboardKey.arrowRight);
        Future<List<Rect>> round() async {
          final rects = <Rect>[];
          for (var i = 0; i < kZoomLevels.length; i++) {
            await press(tester, LogicalKeyboardKey.enter);
            rects.add(c(tester).pageRect);
          }
          return rects;
        }

        final once = await round(); // levels 2, 3, fit, 1
        expect(await round(), once);
        expect(await round(), once);
      });

      // The fake pages are 1000 x 1500; the screen's shape stands in for a
      // page's: a 16:9 screen has a modern page, a narrower one a wider page.
      Future<List<double>> levels(WidgetTester tester, Size screen, {bool tv = true}) async {
        await pumpReader(tester, start: 1, tv: tv, screen: screen);
        final fit = c(tester).scale;
        final got = <double>[];
        for (var i = 1; i < kZoomLevels.length; i++) {
          if (tv) {
            await press(tester, LogicalKeyboardKey.enter);
          } else {
            c(tester).perform(ReaderAction.cycleZoom);
            await tester.pumpAndSettle();
          }
          got.add(c(tester).scale / fit);
        }
        return got;
      }

      testWidgets('a wider portrait page: the third level keeps its whole width on the screen, a thin margin each side',
          (tester) async {
        const screen = Size(1400, 900);
        final got = await levels(tester, screen);
        expect(got[0], closeTo(kZoomLevels[1], 0.001));
        expect(got[2], closeTo(kZoomLevels[3], 0.001), reason: 'the last level as ever');
        expect(got[1], lessThan(kZoomLevels[2]));
        await press(tester, LogicalKeyboardKey.enter); // to fit
        await press(tester, LogicalKeyboardKey.enter);
        await press(tester, LogicalKeyboardKey.enter);
        expect(c(tester).pageRect.width, closeTo(screen.width * kTvWidthCapFill, 0.5));
      });

      for (final (what, screen, tv) in [
        ('a modern page (16:9)', const Size(1600, 900), true),
        ('a landscape page (a square screen)', const Size(900, 900), true),
        ('outside TV mode, a wider page', const Size(1400, 900), false),
      ]) {
        testWidgets('$what: the levels as ever', (tester) async {
          final got = await levels(tester, screen, tv: tv);
          for (var i = 0; i < got.length; i++) {
            expect(got[i], closeTo(kZoomLevels[i + 1], 0.001), reason: 'level ${i + 1}');
          }
        });
      }

      testWidgets('another page forgets it: there and back, a fresh page again', (tester) async {
        await pumpReader(tester, start: 1, tv: true);
        await press(tester, LogicalKeyboardKey.enter);
        await press(tester, LogicalKeyboardKey.arrowDown);
        await press(tester, LogicalKeyboardKey.escape);
        await press(tester, LogicalKeyboardKey.arrowRight);
        await press(tester, LogicalKeyboardKey.arrowLeft);
        expect(c(tester).index, 1);
        await press(tester, LogicalKeyboardKey.enter);
        expect(c(tester).pageRect.topLeft, Offset.zero);
      });

      testWidgets('not outside TV mode: zooms about the centre, back to fit, then the cycle starts over',
          (tester) async {
        await pumpReader(tester, start: 1);
        final ctl = c(tester);
        ctl.perform(ReaderAction.cycleZoom);
        await tester.pumpAndSettle();
        final fresh = ctl.pageRect;
        expect(fresh.topLeft, isNot(Offset.zero), reason: 'about the centre');
        ctl.perform(ReaderAction.panDown);
        await tester.pumpAndSettle();
        expect(ctl.pageRect, isNot(fresh), reason: 'panned');
        ctl.perform(ReaderAction.back);
        await tester.pumpAndSettle();
        expect(ctl.zoomed, isFalse);
        ctl.perform(ReaderAction.cycleZoom);
        await tester.pumpAndSettle();
        expect(ctl.pageRect, fresh, reason: 'not where it was panned to');
      });
    });

    testWidgets('a held arrow never turns the page; a press does', (tester) async {
      final h = await pumpReader(tester, start: 1, tv: true);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(h.index, 1);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(h.index, 2);
    });

    testWidgets('zoomed, a held arrow pans to the edge and stops there', (tester) async {
      final h = await pumpReader(tester, start: 0, tv: true);
      await zoomAt(tester, const Offset(10, 400)); // zoomed, at the left edge
      final x0 = readerState(tester).controller.pageRect.left;
      for (var i = 0; i < 100; i++) {
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      }
      await tester.pumpAndSettle();
      expect(readerState(tester).controller.pageRect.left, lessThan(x0), reason: 'panned');
      expect(h.index, 0, reason: 'stopped at the edge');
    });

    /// [key] held: down, [repeats] repeats, up.
    Future<void> hold(WidgetTester tester, LogicalKeyboardKey key, {int repeats = 5}) async {
      await tester.sendKeyDownEvent(key);
      for (var i = 0; i < repeats; i++) {
        await tester.sendKeyRepeatEvent(key);
      }
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
    }

    testWidgets('at fit, a held Up or Down shows the overlays, once a hold (no turn); Left and Right do not',
        (tester) async {
      final h = await pumpReader(tester, start: 1, tv: true);
      await hold(tester, LogicalKeyboardKey.arrowDown);
      expect(h.chromeToggles, 1, reason: 'once, however long the hold');
      expect(h.index, 1, reason: 'no turn');
      await hold(tester, LogicalKeyboardKey.arrowUp);
      expect(h.chromeToggles, 2);
      await hold(tester, LogicalKeyboardKey.arrowRight);
      await hold(tester, LogicalKeyboardKey.arrowLeft);
      expect(h.chromeToggles, 2, reason: 'paged: a held Left or Right still turns nothing, shows nothing');
      expect(h.index, 1);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(h.index, 2, reason: 'a press still turns (on release)');
      expect(h.chromeToggles, 2);
    });

    testWidgets('zoomed, a held Down pans instead (no overlays)', (tester) async {
      final h = await pumpReader(tester, start: 1, tv: true);
      await zoomAt(tester, const Offset(200, 10)); // zoomed, at the top
      final y0 = readerState(tester).controller.pageRect.top;
      await hold(tester, LogicalKeyboardKey.arrowDown);
      expect(h.chromeToggles, 0);
      expect(readerState(tester).controller.pageRect.top, lessThan(y0), reason: 'panned down');
    });

    testWidgets('continuous: a held Left or Right (no strip wider than the screen) shows the overlays; '
        'a held Down scrolls', (tester) async {
      final h = await pumpReader(tester, start: 0, tv: true, layout: PageLayout.continuous);
      final ctl = readerState(tester).controller;
      expect(ctl.canPan(horizontal: true), isFalse);
      await hold(tester, LogicalKeyboardKey.arrowRight);
      expect(h.chromeToggles, 1);
      await hold(tester, LogicalKeyboardKey.arrowLeft);
      expect(h.chromeToggles, 2);
      await hold(tester, LogicalKeyboardKey.arrowDown);
      expect(h.chromeToggles, 2, reason: 'the strip scrolls down instead');
    });

    testWidgets('off TV, a held arrow repeats as on a keyboard and turns', (tester) async {
      final h = await pumpReader(tester, start: 1);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(h.index, 2);
    });
  });

  group('keyboard', () {
    testWidgets('arrows turn at once on a page that fits', (tester) async {
      final h = await pumpReader(tester, start: 1);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(h.index, 2);
      await _key(tester, LogicalKeyboardKey.arrowLeft);
      expect(h.index, 1);
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(h.index, 2);
    });

    testWidgets('zoomed: arrows pan, then the edge bumper needs a second press', (tester) async {
      final h = await pumpReader(tester, start: 0);
      await zoomAt(tester, const Offset(10, 400)); // zoomed, at the left edge
      expect(readerState(tester).zoomed, isTrue);
      var presses = 0;
      while (h.index == 0 && presses < 100) {
        await _key(tester, LogicalKeyboardKey.arrowRight);
        presses++;
      }
      expect(h.index, 1);
      expect(presses, greaterThan(3), reason: 'panned in tenths of the screen first');

    });

    testWidgets('the edge bumper: at the edge one press arms, the next turns', (tester) async {
      final h = await pumpReader(tester, start: 0);
      // 2.5x on the right edge: x = 585 of a 0..600 range (page 1000 px wide
      // at fit 0.4 in a 400 px screen).
      await zoomAt(tester, const Offset(390, 400));
      await _key(tester, LogicalKeyboardKey.arrowRight); // pans the last 15 px
      expect(h.index, 0);
      await _key(tester, LogicalKeyboardKey.arrowRight); // at the edge: arms
      expect(h.index, 0);
      await _key(tester, LogicalKeyboardKey.arrowRight); // turns
      expect(h.index, 1);
    });

    testWidgets('Space steps, Home / End jump, Enter toggles chrome, Escape leaves', (tester) async {
      final h = await pumpReader(tester, start: 2);
      await _key(tester, LogicalKeyboardKey.space);
      expect(h.index, 3);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _key(tester, LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(h.index, 2);
      await _key(tester, LogicalKeyboardKey.end);
      expect(h.index, 4);
      await _key(tester, LogicalKeyboardKey.home);
      expect(h.index, 0);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(h.chromeToggles, 1);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(h.exits, 1);
    });

    testWidgets('= zooms in a step, - back down to fit, 0 fits, C cycles the fit mode', (tester) async {
      await pumpReader(tester);
      final s = readerState(tester);
      await _key(tester, LogicalKeyboardKey.equal);
      expect(s.zoomed, isTrue);
      expect(s.controller.fit, FitMode.custom);
      await _key(tester, LogicalKeyboardKey.minus);
      await _key(tester, LogicalKeyboardKey.minus);
      expect(s.zoomed, isFalse, reason: 'never below fit page');
      await _key(tester, LogicalKeyboardKey.keyC);
      expect(s.controller.fit, FitMode.fitWidth);
      await _key(tester, LogicalKeyboardKey.digit0);
      expect(s.controller.fit, FitMode.fitPage);
    });
  });

  group('mouse wheel', () {
    testWidgets('a notch is a smart step; Ctrl+wheel zooms', (tester) async {
      final h = await pumpReader(tester, start: 1);
      await _wheel(tester, 120);
      expect(h.index, 2);
      await _wheel(tester, -120);
      expect(h.index, 1);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await _wheel(tester, -120);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(readerState(tester).zoomed, isTrue);
      expect(h.index, 1);
    });
  });

  group('X11 trackpad scroll (Python basic emulation)', () {
    test('a notch: 53 on Linux; on Windows lines x 100/3 over the screen scale', () {
      expect(wheelNotch(TargetPlatform.linux, 2), kLinuxWheelNotch);
      expect(wheelNotch(TargetPlatform.windows, 2), 50, reason: 'keylime: 3 lines, 200 %');
      expect(wheelNotch(TargetPlatform.windows, 1, windowsWheelLines: 6), 200);
      expect(wheelNotch(TargetPlatform.macOS, 1), isNull);
    });

    test('whole notches are a wheel; anything else is smooth', () {
      const notch = kLinuxWheelNotch;
      expect(isSmoothScroll(const Offset(0, notch), notch), isFalse);
      expect(isSmoothScroll(const Offset(0, -2 * notch), notch), isFalse);
      expect(isSmoothScroll(const Offset(-62.9, 0), notch), isTrue);
      expect(isSmoothScroll(const Offset(0, 78.3), notch), isTrue);
      expect(isSmoothScroll(Offset.zero, notch), isFalse);
      expect(isSmoothScroll(const Offset(0, 78.3), null), isFalse, reason: 'unknown platform');
      expect(isSmoothScroll(const Offset(0, -12.1), 50), isTrue, reason: "keylime's Windows glide");
      expect(isSmoothScroll(const Offset(0, -50), 50), isFalse);
    });

    testWidgets('smooth scroll pans a zoomed page both ways, never past the edge or to another page', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        final h = await pumpReader(tester, start: 1);
        await zoomAt(tester, const Offset(200, 400));
        final s = readerState(tester);
        final start = s.controller.pageRect.topLeft;
        await _scroll(tester, const Offset(62.9, 0));
        expect(s.controller.pageRect.left, lessThan(start.dx), reason: 'panned sideways');
        await _scroll(tester, const Offset(0, 78.3));
        expect(s.controller.pageRect.top, lessThan(start.dy), reason: 'panned down');
        for (var i = 0; i < 100; i++) {
          await _scroll(tester, const Offset(62.9, 0));
        }
        expect(h.index, 1, reason: 'no page turn at the edge');
        expect(s.zoomed, isTrue);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('a notch-sized step inside a trackpad burst is not a wheel notch', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        final h = await pumpReader(tester, start: 1);
        final p = TestPointer(1, PointerDeviceKind.mouse);
        await tester.sendEventToBinding(p.hover(const Offset(200, 400)));
        await tester.sendEventToBinding(p.scroll(const Offset(0, 62.0), timeStamp: const Duration(seconds: 1)));
        await tester.sendEventToBinding(
            p.scroll(const Offset(0, kLinuxWheelNotch), timeStamp: const Duration(seconds: 1, milliseconds: 10)));
        await tester.pumpAndSettle();
        expect(h.index, 1, reason: 'part of the burst');
        await tester.sendEventToBinding(p.scroll(const Offset(0, kLinuxWheelNotch), timeStamp: const Duration(seconds: 2)));
        await tester.pumpAndSettle();
        expect(h.index, 2, reason: 'a notch on its own steps');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('a notch still steps', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        final h = await pumpReader(tester, start: 1);
        await _wheel(tester, kLinuxWheelNotch);
        expect(h.index, 2);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('trackpad', () {
    testWidgets('a two-finger pan is a pull, not a pinch, and turns past the threshold', (tester) async {
      final h = await pumpReader(tester, start: 1);
      final g = await tester.createGesture(kind: PointerDeviceKind.trackpad);
      await g.panZoomStart(const Offset(200, 400));
      var pan = Offset.zero;
      for (var i = 0; i < 25; i++) {
        pan += const Offset(-10, 0);
        await g.panZoomUpdate(const Offset(200, 400), pan: pan);
      }
      await tester.pump();
      expect(readerState(tester).zoomed, isFalse);
      expect(find.byType(NavIndicator), findsOneWidget);
      for (var i = 0; i < 25; i++) {
        pan += const Offset(-10, 0);
        await g.panZoomUpdate(const Offset(200, 400), pan: pan);
      }
      await g.panZoomEnd();
      await tester.pumpAndSettle();
      expect(h.index, 2);
    });

    testWidgets('a trackpad pinch zooms', (tester) async {
      await pumpReader(tester);
      final g = await tester.createGesture(kind: PointerDeviceKind.trackpad);
      await g.panZoomStart(const Offset(200, 400));
      for (var s = 1.1; s <= 2.0; s += 0.1) {
        await g.panZoomUpdate(const Offset(200, 400), scale: s);
      }
      await g.panZoomEnd();
      await tester.pumpAndSettle();
      expect(readerState(tester).zoomed, isTrue);
    });

    test("Windows' pinch pan is all zoom movement: the work laptop's log", () {
      // Every update fitted pan = c(1 - s) with one centre; nothing is left.
      const centre = Offset(556.9, 190.7);
      for (final (pan, scale) in [(const Offset(-40.6, -13.9), 1.073), (const Offset(-509.0, -174.3), 1.914)]) {
        final left = pinchPanWithoutZoom(pan, centre, scale);
        expect(left.distance, lessThan(1), reason: 'at × $scale');
      }
      expect(pinchPanWithoutZoom(const Offset(66, 1.2), centre, 1), const Offset(66, 1.2), reason: 'a plain pan is untouched');
    });

    testWidgets('a Windows pinch zooms about the fingers, like the same pinch elsewhere', (tester) async {
      const at = Offset(120, 300);
      Future<Rect> pinch(TargetPlatform platform) async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          await tester.pumpWidget(const SizedBox()); // a fresh reader each time
          await pumpReader(tester);
          final g = await tester.createGesture(kind: PointerDeviceKind.trackpad);
          await g.panZoomStart(at);
          for (var s = 1.1; s <= 2.0; s += 0.1) {
            // Windows reports the zoom's movement about the pointer as pan.
            final pan = platform == TargetPlatform.windows ? at * (1 - s) : Offset.zero;
            await g.panZoomUpdate(at, pan: pan, scale: s);
          }
          await g.panZoomEnd();
          await tester.pumpAndSettle();
          return readerState(tester).controller.pageRect;
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      }

      final linux = await pinch(TargetPlatform.linux);
      final windows = await pinch(TargetPlatform.windows);
      expect(windows.topLeft.dx, closeTo(linux.topLeft.dx, 0.5));
      expect(windows.topLeft.dy, closeTo(linux.topLeft.dy, 0.5));
      expect(windows.width, closeTo(linux.width, 0.5));
    });
  });

  group('mouse clicks (Python click handling)', () {
    Future<void> click(WidgetTester tester, Offset at) =>
        tester.tapAt(at, kind: PointerDeviceKind.mouse);

    testWidgets('side zones are 20 %; a click acts after the 150 ms guard', (tester) async {
      final h = await pumpReader(tester, start: 1);
      await click(tester, const Offset(390, 400));
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.index, 1, reason: 'still inside the click guard');
      await tester.pump(const Duration(milliseconds: 60));
      expect(h.index, 2, reason: 'after 150 ms, well before the 300 ms touch double-tap wait');

      // x = 300 is in the right third but not the right 20 %: the middle.
      await click(tester, const Offset(300, 400));
      await tester.pump(kPythonClickGuard);
      expect(h.chromeToggles, 1);
      expect(h.index, 2);
    });

    testWidgets('touch: 15 % side zones turn as the finger lifts, even zoomed; a side double tap turns twice',
        (tester) async {
      final h = await pumpReader(tester, start: 0);
      final s = readerState(tester);
      await tester.tapAt(const Offset(350, 400)); // just inside the right 15 %
      await tester.pump();
      expect(h.index, 1, reason: 'no double-tap wait on a side');

      await tester.tapAt(const Offset(330, 400)); // just outside: the middle
      await tester.pump(kTouchDoubleTapWindow + const Duration(milliseconds: 10));
      expect(h.chromeToggles, 1);
      expect(h.index, 1);

      await tester.tapAt(const Offset(390, 400));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(const Offset(390, 400));
      await tester.pumpAndSettle();
      expect(h.index, 3, reason: 'two side taps, two turns');
      expect(s.zoomed, isFalse, reason: 'no zoom from a side');

      await doubleTap(tester, const Offset(200, 400));
      expect(s.zoomed, isTrue, reason: 'a middle double tap zooms');
      await tester.tapAt(const Offset(390, 400));
      await tester.pumpAndSettle();
      expect(h.index, 4, reason: 'a zoomed page turns on a side tap (no pan step)');
    });

    testWidgets('a middle tap waits out the double-tap window; a double tap a little apart zooms', (tester) async {
      final h = await pumpReader(tester, start: 1);
      final s = readerState(tester);
      await tester.tapAt(const Offset(200, 400));
      await tester.pump(kTouchDoubleTapWindow - const Duration(milliseconds: 10));
      expect(h.chromeToggles, 0, reason: 'still waiting for a second tap');
      await tester.pump(const Duration(milliseconds: 20));
      expect(h.chromeToggles, 1);

      await tester.tapAt(const Offset(200, 400));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tapAt(const Offset(230, 420)); // a finger lands a little off
      await tester.pumpAndSettle();
      expect(s.zoomed, isTrue);
      expect(h.chromeToggles, 1);
    });

    testWidgets('double click in the middle cycles the zoom levels; on the sides it does nothing', (tester) async {
      final h = await pumpReader(tester, start: 1);
      final s = readerState(tester);
      Future<void> dbl(Offset at) async {
        await click(tester, at);
        await tester.pump(const Duration(milliseconds: 50));
        await click(tester, at);
        await tester.pumpAndSettle();
      }

      final fit = s.controller.pageRect.width;
      for (final level in kZoomLevels.skip(1)) {
        await dbl(const Offset(200, 400));
        expect(s.controller.pageRect.width, closeTo(fit * level, 0.01));
      }
      await dbl(const Offset(200, 400));
      expect(s.zoomed, isFalse, reason: 'back to fit after the last level');

      await dbl(const Offset(390, 400));
      await tester.pump(kPythonClickGuard);
      expect(h.index, 1, reason: 'a double click on a side zone cancels the click');
      expect(s.zoomed, isFalse);
    });

    testWidgets('a double click slower than the click guard still cycles the zoom (Qt double-click interval)',
        (tester) async {
      final h = await pumpReader(tester, start: 1);
      final s = readerState(tester);
      final fit = s.controller.pageRect.width;
      await click(tester, const Offset(200, 400));
      await tester.pump(const Duration(milliseconds: 250));
      expect(h.chromeToggles, 1, reason: 'the first click has acted, as in Python');
      await click(tester, const Offset(200, 400));
      await tester.pumpAndSettle();
      expect(s.controller.pageRect.width, closeTo(fit * kZoomLevels[1], 0.01));
      expect(h.chromeToggles, 1, reason: 'the second click is the double click, not a click');

      // Further apart than the double-click time: two clicks.
      await click(tester, const Offset(200, 400));
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      await click(tester, const Offset(200, 400));
      await tester.pump(kPythonClickGuard);
      expect(h.chromeToggles, 3);
      expect(s.controller.pageRect.width, closeTo(fit * kZoomLevels[1], 0.01), reason: 'no zoom change');
    });
  });
}
