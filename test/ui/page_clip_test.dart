// Clip mode's cut: the box mapped into each page's own pixels, the pages
// side by side at the sharpest one's resolution, the background trimmed.

import 'package:comiccatcher_flutter/ui/reader/clip_preview.dart' show clipFileName;
import 'package:comiccatcher_flutter/ui/reader/page_clip.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("one page: the box's part of it, in the page's own pixels", () {
    // A 2000 x 3000 page shown 200 x 300 at (100, 0): ten pixels a point.
    final plan = clipPlan(const Rect.fromLTRB(150, 50, 250, 100), [(4, const Rect.fromLTWH(100, 0, 200, 300))],
        (_) => const Size(2000, 3000))!;
    expect(plan.size, const Size(1000, 500));
    expect(plan.parts.single.page, 4);
    expect(plan.parts.single.source, const Rect.fromLTRB(500, 500, 1500, 1000));
    expect(plan.parts.single.target, const Rect.fromLTRB(0, 0, 1000, 500));
  });

  test('a spread: both pages side by side at the sharper one; the background beside them trimmed', () {
    final plan = clipPlan(
      const Rect.fromLTRB(50, 100, 350, 200), // from the background, across both pages
      [(1, const Rect.fromLTWH(100, 0, 100, 300)), (2, const Rect.fromLTWH(200, 0, 100, 300))],
      (p) => p == 1 ? const Size(1000, 3000) : const Size(500, 1500),
    )!;
    expect(plan.size, const Size(2000, 1000), reason: 'ten pixels a point (page 1), only the pages (200 wide)');
    expect([for (final p in plan.parts) (p.page, p.source, p.target)], [
      (1, const Rect.fromLTRB(0, 1000, 1000, 2000), const Rect.fromLTRB(0, 0, 1000, 1000)),
      (2, const Rect.fromLTRB(0, 500, 500, 1000), const Rect.fromLTRB(1000, 0, 2000, 1000)),
    ]);
  });

  test('a box over no page: nothing to cut', () {
    expect(clipPlan(const Rect.fromLTRB(0, 0, 50, 50), [(0, const Rect.fromLTWH(100, 0, 100, 300))], (_) => const Size(10, 30)),
        isNull);
  });

  test("the clip's file name: the book's title and page, characters a system refuses replaced", () {
    expect(clipFileName('Lantern Bay #1', 12), 'Lantern Bay #1 - p12.png');
    expect(clipFileName('AC/DC: Live?', 3), 'AC_DC_ Live_ - p3.png');
  });
}
