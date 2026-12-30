import 'package:comiccatcher_flutter/ui/feed/elided_label.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

double _w(String s, TextStyle style) {
  final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
  return tp.width;
}

void main() {
  const style = TextStyle(fontSize: 13);
  const title = 'The Amazing Spider-Man (1963) #300 - Venom Begins';

  test('text that fits is unchanged', () {
    expect(elideMiddle('Short', 1000, style), 'Short');
  });

  test('long text keeps its start and end around one ellipsis, within budget', () {
    final budget = _w(title, style) / 2;
    final out = elideMiddle(title, budget, style);
    expect(out, contains(kEllipsis));
    expect(kEllipsis.allMatches(out).length, 1);
    final parts = out.split(kEllipsis);
    expect(title.startsWith(parts[0]), isTrue);
    expect(title.endsWith(parts[1]), isTrue);
    expect(parts[0].length - parts[1].length, inInclusiveRange(0, 1)); // balanced like Qt
    expect(_w(out, style), lessThanOrEqualTo(budget));
    // One more character would not fit.
    final more = title.substring(0, parts[0].length + 1) + kEllipsis + parts[1];
    expect(_w(more, style), greaterThan(budget));
  });

  test('issue number at the end survives (why middle elision)', () {
    final out = elideMiddle(title, _w(title, style) * 0.6, style);
    expect(out.endsWith('Begins'), isTrue);
  });

  test('never splits a grapheme cluster', () {
    const emoji = 'Family 👨‍👩‍👧‍👦 adventures in the big city of comics';
    final out = elideMiddle(emoji, _w(emoji, style) / 3, style);
    expect(out.contains('\u200d') ? out.contains('👨‍👩‍👧‍👦') : true, isTrue);
  });
}
