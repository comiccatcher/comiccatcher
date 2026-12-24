// The one card painter (Python BaseCardDelegate.paint_card): the progress
// strip and the read (dimmed) cover the library's cards use.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/book_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _colors = {
  'bg_item_hover': Color(0xFF202020),
  'card_bg': Color(0xFF181818),
  'card_border': Color(0xFF303030),
  'brand_primary': Color(0xFF0000FF),
  'status_success': Color(0xFF00FF00),
  'content_primary': Color(0xFFEEEEEE),
  'content_secondary': Color(0xFF999999),
  'text_on_accent': Color(0xFFFFFFFF),
  'bg_main': Color(0xFF000000),
  'layout_divider': Color(0xFF404040),
};

Future<void> _pump(WidgetTester tester, {double progress = 0, bool finished = false, bool reserve = true, bool folder = false}) =>
    tester.pumpWidget(MaterialApp(
      home: Center(
        child: BookCard(
          title: 'Saga #1',
          metrics: CardMetrics.of(kCardSizeMedium, showLabels: true, reserveProgress: reserve),
          colors: _colors,
          branding: (size, _) => SizedBox(width: size, height: size),
          cover: (_) => const ColoredBox(key: ValueKey('cover'), color: Color(0xFF808080)),
          isFolder: folder,
          progress: progress,
          finished: finished,
        ),
      ),
    ));

Finder get _bar => find.byKey(const ValueKey('progress-bar'));

/// The bar's filled part: its colour and share of the bar.
(Color, double) _fill(WidgetTester tester) {
  final box = tester.widget<FractionallySizedBox>(find.descendant(of: _bar, matching: find.byType(FractionallySizedBox)));
  final color = tester.widget<ColoredBox>(find.descendant(of: _bar, matching: find.byType(ColoredBox)).last).color;
  return (color, box.widthFactor!);
}

double? _coverOpacity(WidgetTester tester) {
  final dim = find.ancestor(of: find.byKey(const ValueKey('cover')), matching: find.byType(Opacity));
  return dim.evaluate().isEmpty ? null : tester.widget<Opacity>(dim.first).opacity;
}

void main() {
  test("the progress strip makes the card taller by Python's gap and bar area", () {
    final plain = CardMetrics.of(kCardSizeMedium, showLabels: true);
    final reserved = CardMetrics.of(kCardSizeMedium, showLabels: true, reserveProgress: true);
    expect(reserved.width, plain.width);
    expect(reserved.height - plain.height, reserved.progressStrip);
    expect(reserved.progressStrip, greaterThan(0));
  });

  testWidgets('part read: a bar in the accent colour, as far as read; the cover as is', (tester) async {
    await _pump(tester, progress: 0.4);
    expect(_fill(tester), (_colors['brand_primary']!, 0.4));
    expect(_coverOpacity(tester), isNull);
  });

  testWidgets('not begun, or past 99 %: no bar (Python 0 < progress < 0.99)', (tester) async {
    for (final progress in [0.0, kProgressShownBelow]) {
      await _pump(tester, progress: progress);
      expect(_bar, findsNothing, reason: '$progress');
    }
  });

  testWidgets('read: the cover dimmed, and a full bar in the success colour', (tester) async {
    await _pump(tester, progress: 0.9, finished: true);
    expect(_coverOpacity(tester), kReadCoverOpacity);
    expect(_fill(tester), (_colors['status_success']!, 1.0));
  });

  testWidgets('no strip (the catalog): no bar, whatever the progress; a folder never has one', (tester) async {
    await _pump(tester, progress: 0.4, reserve: false);
    expect(_bar, findsNothing);
    await _pump(tester, progress: 0.4, folder: true);
    expect(_bar, findsNothing);
  });
}
