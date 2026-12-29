// Clip mode's box: what a press takes hold of, and how a drag moves or
// sizes it, always within the page's area.

import 'package:comiccatcher_flutter/ui/reader/clip_overlay.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const box = Rect.fromLTRB(100, 100, 300, 200);
  const bounds = Rect.fromLTRB(0, 0, 400, 400);

  test('a press takes a corner first, then an edge, then the middle; nothing outside', () {
    expect(clipHandleAt(box, const Offset(105, 95), 10), ClipHandle.topLeft);
    expect(clipHandleAt(box, const Offset(295, 205), 10), ClipHandle.bottomRight);
    expect(clipHandleAt(box, const Offset(200, 92), 10), ClipHandle.top);
    expect(clipHandleAt(box, const Offset(308, 150), 10), ClipHandle.right);
    expect(clipHandleAt(box, const Offset(200, 150), 10), ClipHandle.move);
    expect(clipHandleAt(box, const Offset(200, 250), 10), isNull);
  });

  test('moved whole, stopping at the edges of the area', () {
    expect(clipDragged(box, ClipHandle.move, const Offset(20, 30), bounds, 32), const Rect.fromLTRB(120, 130, 320, 230));
    expect(clipDragged(box, ClipHandle.move, const Offset(500, -500), bounds, 32), const Rect.fromLTRB(200, 0, 400, 100));
  });

  test('sized by a corner or an edge, never past the area nor smaller than the least', () {
    expect(clipDragged(box, ClipHandle.bottomRight, const Offset(50, 40), bounds, 32), const Rect.fromLTRB(100, 100, 350, 240));
    expect(clipDragged(box, ClipHandle.left, const Offset(-500, 0), bounds, 32), const Rect.fromLTRB(0, 100, 300, 200));
    expect(clipDragged(box, ClipHandle.top, const Offset(0, 500), bounds, 32), const Rect.fromLTRB(100, 168, 300, 200),
        reason: 'the top stops short of the bottom');
  });

  test('drawn from either corner, kept within the area', () {
    expect(clipDrawn(const Offset(300, 200), const Offset(100, 50), bounds), const Rect.fromLTRB(100, 50, 300, 200));
    expect(clipDrawn(const Offset(350, 350), const Offset(500, 450), bounds), const Rect.fromLTRB(350, 350, 400, 400));
  });
}
