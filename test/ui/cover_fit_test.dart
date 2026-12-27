// Covers fill their box's height (portrait; a wide one's sides trimmed) or
// width (landscape); cards are their cover box (UIConstants.cardCoverAspect)
// plus padding.

import 'dart:ui' as ui;

import 'package:comiccatcher_flutter/ui/feed/cover_image.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const box = Size(120, 180); // medium, 1.5

  test('a US comic (about 1.55) fills the height, a hair narrower than the box', () {
    final s = coverFitSize(const Size(663, 1025), box);
    expect(s.height, 180);
    expect(s.width, closeTo(116.4, 0.1));
  });

  test('a wider portrait cover (an album, about 1.33) fills the height; its sides go past the box', () {
    final s = coverFitSize(const Size(300, 400), box);
    expect(s.height, 180);
    expect(s.width, 135);
  });

  test('a landscape cover fills the width', () {
    final s = coverFitSize(const Size(400, 300), box);
    expect(s.width, 120);
    expect(s.height, 90);
  });

  test('an icon is enlarged at most 2x', () {
    expect(coverFitSize(const Size(40, 40), box, small: true), const Size(80, 80));
  });

  test('card widths: the cover box at the cover aspect, plus padding, at any card size', () {
    for (final scale in [0.6, 1.0, 1.4, 2.0]) {
      final width = UIConstants.cardWidthAt(scale);
      final cover = UIConstants.cardCoverHeightAt(scale);
      expect(cover, closeTo(UIConstants.cardCoverHeight * scale, 0.001));
      expect((width - 2 * UIConstants.cardPadding) * UIConstants.cardCoverAspect, closeTo(cover, 0.001));
    }
  });

  Future<void> pumpCover(WidgetTester tester, int width, int height) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), Paint());
    final image = await tester.runAsync(() => recorder.endRecording().toImage(width, height));
    await tester.pumpWidget(Center(
      child: SizedBox.fromSize(size: box, child: FittedCover(info: ImageInfo(image: image!))),
    ));
  }

  testWidgets('a wide portrait cover is trimmed to the box, centred', (tester) async {
    await pumpCover(tester, 300, 400);
    expect(tester.getSize(find.byType(RawImage)), const Size(135, 180));
    expect(tester.getCenter(find.byType(RawImage)), tester.getCenter(find.byType(FittedCover)));
    expect(tester.getSize(find.byType(ClipRect)), box, reason: 'drawn only inside the box');
  });

  testWidgets('a landscape cover keeps its shape: the box width, shorter, centred', (tester) async {
    // Injustice 2's wraparound covers: 1988 x 1528. Release builds stretched
    // these to the box when the size was only a maximum.
    await pumpCover(tester, 1988, 1528);
    expect(tester.takeException(), isNull);
    final s = tester.getSize(find.byType(RawImage));
    expect(s.width, 120);
    expect(s.height, closeTo(92.2, 0.1));
    expect(tester.getCenter(find.byType(RawImage)), tester.getCenter(find.byType(FittedCover)));
  });
}
