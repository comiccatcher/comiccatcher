// The reader's background behind the pages: fixed colours, colours sampled
// from real (PNG) pages, the temporal fade and de-yellow's effect on what
// is sampled.

import 'dart:ui' as ui;

import 'package:comiccatcher_flutter/core/reader/page_background.dart';
import 'package:comiccatcher_flutter/data/reader/page_source.dart';
import 'package:comiccatcher_flutter/ui/reader/page_sample.dart';
import 'package:comiccatcher_flutter/ui/reader/reader_background.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const Rgb _red = (r: 200, g: 40, b: 40);
const Rgb _blue = (r: 40, g: 40, b: 200);
const Rgb _paper = (r: 230, g: 220, b: 160); // yellowed
const Rgb _ink = (r: 20, g: 20, b: 20);

/// A 100 x 150 PNG: [fill] with a 4 px [frame], or top / bottom halves.
Future<PageImage> _png({required Rgb fill, Rgb? frame, Rgb? bottomHalf}) async {
  const w = 100.0, h = 150.0;
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  Paint paint(Rgb c) => Paint()..color = colorOf(c);
  canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), paint(frame ?? fill));
  if (frame != null) canvas.drawRect(const Rect.fromLTWH(4, 4, w - 8, h - 8), paint(fill));
  if (bottomHalf != null) canvas.drawRect(const Rect.fromLTWH(0, h / 2, w, h / 2), paint(bottomHalf));
  final image = await rec.endRecording().toImage(w.toInt(), h.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return PageImage(data!.buffer.asUint8List(), w.toInt(), h.toInt());
}

class _Pages implements PageSource {
  final List<PageImage> pages;
  _Pages(this.pages);
  @override
  String get title => 'Pages';
  @override
  int get pageCount => pages.length;
  @override
  PageImage? peek(int index) => pages[index];
  @override
  Future<PageImage> page(int index, {bool prefetch = false}) async => pages[index];
  @override
  void prefetchAround(int index) {}
  @override
  Future<void> close() async {}
}

/// Pages made for one test (a page's sample, once decoded, belongs to
/// that test's clock).
Future<_Pages> _make(WidgetTester tester, List<Future<PageImage> Function()> makers) async =>
    _Pages((await tester.runAsync(() => Future.wait([for (final m in makers) m()])))!);

Future<_Pages> _framed(WidgetTester tester) => _make(tester, [() => _png(fill: _blue, frame: _red)]);

Future<void> _show(WidgetTester tester, PageSource source,
    {List<int> pages = const [0], required BackgroundMode mode, Rgb custom = kBlack, bool deYellow = false}) async {
  await tester.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: ReaderBackground(source: source, pages: pages, mode: mode, custom: custom, deYellow: deYellow),
  ));
  // Decoding the sample is real work: let it finish.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pumpAndSettle();
}

BoxDecoration _decoration(WidgetTester t) =>
    t.widget<AnimatedContainer>(find.byKey(const ValueKey('reader-background'))).decoration! as BoxDecoration;

Color? _color(WidgetTester t) => _decoration(t).color;

/// Close to [c] (the PNG round trip and Qt's integer maths allow a step).
Matcher _near(Rgb c) => predicate<Color?>((v) {
      if (v == null) return false;
      final got = rgbOf(v);
      return (got.r - c.r).abs() <= 2 && (got.g - c.g).abs() <= 2 && (got.b - c.b).abs() <= 2;
    }, 'near $c');

void main() {
  testWidgets('black, white and the custom colour', (tester) async {
    final framed = await _framed(tester);
    await _show(tester, framed, mode: BackgroundMode.black);
    expect(_color(tester), _near(kBlack));
    await _show(tester, framed, mode: BackgroundMode.white);
    expect(_color(tester), _near(kWhite));
    await _show(tester, framed, mode: BackgroundMode.custom, custom: _blue);
    expect(_color(tester), _near(_blue));
  });

  testWidgets('edge median: the colour of the page\'s edges, not its interior', (tester) async {
    final framed = await _framed(tester);
    await _show(tester, framed, mode: BackgroundMode.median);
    expect(_color(tester), _near(_red));
  });

  testWidgets('vibe: the interior\'s colour', (tester) async {
    final framed = await _framed(tester);
    await _show(tester, framed, mode: BackgroundMode.vibe);
    expect(_color(tester), _near(_blue));
  });

  testWidgets('the gradient modes paint top to bottom', (tester) async {
    final halves = await _make(tester, [() => _png(fill: _red, bottomHalf: _blue)]);
    await _show(tester, halves, mode: BackgroundMode.gradient);
    final g = _decoration(tester).gradient! as LinearGradient;
    expect(g.colors.first, _near(_red));
    expect(g.colors.last, _near(_blue));
    expect(_color(tester), isNull);
  });

  testWidgets('a spread is sampled across both pages', (tester) async {
    final two = await _make(tester, [() => _png(fill: _red), () => _png(fill: _blue)]);
    await _show(tester, two, pages: const [0, 1], mode: BackgroundMode.gradient);
    final g = _decoration(tester).gradient! as LinearGradient;
    // Each edge is half red, half blue.
    expect(rgbOf(g.colors.first).r, inInclusiveRange(100, 140));
    expect(rgbOf(g.colors.first).b, inInclusiveRange(100, 140));
  });

  testWidgets('the temporal modes fade; the others switch at once', (tester) async {
    final framed = await _framed(tester);
    await _show(tester, framed, mode: BackgroundMode.smooth);
    expect(tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration, kBackgroundFade);
    await _show(tester, framed, mode: BackgroundMode.median);
    expect(tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration, Duration.zero);
  });

  for (final deYellow in [false, true]) {
    testWidgets('a turn to a page sampled ahead changes the colour in the same frame${deYellow ? ' (de-yellow)' : ''}',
        (tester) async {
      final two = await _make(tester, [() => _png(fill: _red), () => _png(fill: _blue)]);
      await _show(tester, two, mode: BackgroundMode.vibe, deYellow: deYellow);
      expect(_color(tester), _near(_red));
      // The viewport samples the next page ahead (with its levels, for de-yellow).
      await tester.runAsync(() => deYellow ? deYellowLevels(two.pages[1]) : pageSample(two.pages[1]));
      // One frame: no waiting on a decode.
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: ReaderBackground(source: two, pages: const [1], mode: BackgroundMode.vibe, custom: kBlack, deYellow: deYellow),
      ));
      expect(_color(tester), _near(_blue));
    });
  }

  testWidgets('with de-yellow on, the page is sampled as it is shown', (tester) async {
    // Yellowed paper framing dark ink: de-yellow turns the paper white.
    final yellowed = await _make(tester, [() => _png(fill: _ink, frame: _paper)]);
    await _show(tester, yellowed, mode: BackgroundMode.median);
    expect(_color(tester), _near(_paper));
    await _show(tester, yellowed, mode: BackgroundMode.median, deYellow: true);
    expect(_color(tester), _near(kWhite));
  });
}
