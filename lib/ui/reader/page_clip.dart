// Clip mode's cut: the part of the pages under the box, from their own
// full-size images (the file's pixels: no display effects), side by side
// as shown, the background beside them trimmed off.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../data/reader/page_source.dart';

/// One page's share of a clip: [source] in the page's own pixels, drawn
/// at [target] in the clip's.
typedef ClipPart = ({int page, Rect source, Rect target});

/// How to cut [box] (screen coordinates) from [pages] (each page shown and
/// where; [pixelSize] gives its full size): the clip's size in pixels, at
/// the sharpest page's resolution, and each page's part. Null when the box
/// covers no page.
({Size size, List<ClipPart> parts})? clipPlan(Rect box, List<(int, Rect)> pages, Size Function(int page) pixelSize) {
  final hits = [
    for (final (page, rect) in pages)
      if (rect.width > 0 && rect.height > 0 && rect.overlaps(box)) (page, rect, rect.intersect(box)),
  ];
  if (hits.isEmpty) return null;
  // Trimmed to the pages: the background beside them isn't page.
  final area = hits.map((h) => h.$3).reduce((a, b) => a.expandToInclude(b));
  final scale = hits.map((h) => pixelSize(h.$1).width / h.$2.width).reduce((a, b) => a > b ? a : b);
  return (
    size: Size((area.width * scale).roundToDouble(), (area.height * scale).roundToDouble()),
    parts: [
      for (final (page, rect, part) in hits)
        (
          page: page,
          source: Rect.fromLTRB(
            (part.left - rect.left) / rect.width,
            (part.top - rect.top) / rect.height,
            (part.right - rect.left) / rect.width,
            (part.bottom - rect.top) / rect.height,
          ).scaleBy(pixelSize(page)),
          target: part.shift(-area.topLeft).scaleBy(Size.square(scale)),
        ),
    ],
  );
}

extension on Rect {
  /// Scaled by [size]'s width across and height down.
  Rect scaleBy(Size size) => Rect.fromLTRB(left * size.width, top * size.height, right * size.width, bottom * size.height);
}

/// The clip of [box] from [pages] (as [clipPlan]), as a PNG; null when it
/// covers no page.
Future<Uint8List?> cutClip(PageSource source, Rect box, List<(int, Rect)> pages) async {
  final images = <int, PageImage>{
    for (final (page, _) in pages) page: await source.page(page),
  };
  final plan = clipPlan(box, pages, (p) => Size(images[p]!.width.toDouble(), images[p]!.height.toDouble()));
  if (plan == null || plan.size.isEmpty) return null;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final decoded = <ui.Image>[];
  try {
    for (final part in plan.parts) {
      final codec = await ui.instantiateImageCodec(images[part.page]!.bytes);
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      decoded.add(image);
      canvas.drawImageRect(image, part.source, part.target, Paint()..filterQuality = FilterQuality.high);
    }
    final clip = await recorder.endRecording().toImage(plan.size.width.toInt(), plan.size.height.toInt());
    try {
      return (await clip.toByteData(format: ui.ImageByteFormat.png))?.buffer.asUint8List();
    } finally {
      clip.dispose();
    }
  } finally {
    for (final image in decoded) {
      image.dispose();
    }
  }
}
