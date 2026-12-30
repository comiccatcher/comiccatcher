// The word balloon: the box and its tail are one outline, so no border
// crosses the tail's base (Python popover_mixin: path.simplified()).

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:comiccatcher_flutter/ui/components/bubble_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _fill = Color(0xFF00FF00);
const _border = Color(0xFFFF0000);
const _size = Size(200, 120);

/// The tail's length (BubblePainter's, at scale 1).
const double _tail = 15;

Future<ByteData> _paint(String side) async {
  final recorder = ui.PictureRecorder();
  BubblePainter(backgroundColor: _fill, borderColor: _border, arrowSide: side).paint(Canvas(recorder), _size);
  final image = await recorder.endRecording().toImage(_size.width.toInt(), _size.height.toInt());
  return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
}

/// Whether the pixel at ([x], [y]) is more border than fill.
bool _isBorder(ByteData px, int x, int y) {
  final i = (y * _size.width.toInt() + x) * 4;
  return px.getUint8(i) > px.getUint8(i + 1);
}

void main() {
  // (side, the box's edge: a point on it at the tail, one away from it)
  final cases = <String, ((int, int), (int, int))>{
    'left': ((_tail.toInt(), 60), (_tail.toInt(), 25)),
    'right': ((200 - _tail.toInt() - 1, 60), (200 - _tail.toInt() - 1, 25)),
    'top': ((100, _tail.toInt()), (30, _tail.toInt())),
    'bottom': ((100, 120 - _tail.toInt() - 1), (30, 120 - _tail.toInt() - 1)),
  };
  for (final MapEntry(key: side, value: (atTail, away)) in cases.entries) {
    test('$side tail: no border across its base; the edge elsewhere keeps it', () async {
      final px = await _paint(side);
      expect(_isBorder(px, atTail.$1, atTail.$2), isFalse, reason: 'the base of the tail');
      expect(_isBorder(px, away.$1, away.$2), isTrue, reason: 'the box edge');
    });
  }
}
