// Scrubber position <-> page, as Python's ThumbnailSlider._page_at.

import 'package:comiccatcher_flutter/core/reader/scrubber.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('equal zones per page, floor bucketing, clamped', () {
    expect(scrubberPageAt(0, 100, 10), 0);
    expect(scrubberPageAt(9.9, 100, 10), 0);
    expect(scrubberPageAt(10, 100, 10), 1);
    expect(scrubberPageAt(99.9, 100, 10), 9);
    expect(scrubberPageAt(100, 100, 10), 9);
    expect(scrubberPageAt(-5, 100, 10), 0);
    expect(scrubberPageAt(500, 100, 10), 9);
    expect(scrubberPageAt(50, 100, 1), 0);
  });

  test('right to left runs from the right', () {
    expect(scrubberPageAt(0, 100, 10, inverted: true), 9);
    expect(scrubberPageAt(95, 100, 10, inverted: true), 0);
  });

  test('every page mark lies in its own zone', () {
    for (final n in [2, 3, 7, 24, 200]) {
      for (final inverted in [false, true]) {
        for (var i = 0; i < n; i++) {
          final x = scrubberXOf(i, 300, n, inverted: inverted);
          expect(scrubberPageAt(x, 300, n, inverted: inverted), i, reason: 'n=$n i=$i inverted=$inverted');
        }
      }
    }
  });
}
