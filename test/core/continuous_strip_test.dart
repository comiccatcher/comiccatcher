// Continuous mode's strip of pages.

import 'package:comiccatcher_flutter/core/reader/continuous_strip.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final strip = StripLayout([1.5, 1.0, 1.5]);

  test('pages stack with no gaps', () {
    expect(strip.length, 3);
    expect(strip.height, 4.0);
    expect([strip.top(0), strip.top(1), strip.top(2)], [0, 1.5, 2.5]);
    expect(strip.heightOf(1), 1.0);
  });

  test('the page at a point, and the pages in a stretch', () {
    expect(strip.pageAt(0), 0);
    expect(strip.pageAt(1.49), 0);
    expect(strip.pageAt(1.5), 1);
    expect(strip.pageAt(3.9), 2);
    expect(strip.pageAt(-1), 0);
    expect(strip.pageAt(99), 2);
    expect(strip.pagesBetween(1.0, 2.6), [0, 1, 2]);
    expect(strip.pagesBetween(1.6, 2.0), [1]);
    expect(strip.pagesBetween(5, 6), isEmpty);
  });

  test('a page above changing height carries the point along', () {
    final loaded = StripLayout([2.0, 1.0, 1.5]); // page 0 was a placeholder
    // Halfway into page 1 stays halfway into page 1.
    expect(loaded.carry(strip, 2.0), 2.5);
    // A point within the changed page keeps its share of it.
    expect(loaded.carry(strip, 0.75), 1.0);
  });
}
