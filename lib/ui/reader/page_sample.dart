// A small decode of a page, for the background sampling and de-yellow
// levels (core/reader/page_background.dart). Each page is decoded once
// and kept as long as the page itself is (an Expando on the PageImage).

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../core/reader/page_background.dart';
import '../../data/reader/page_source.dart';

final Expando<Future<RgbaImage>> _samples = Expando('page sample');
final Expando<Future<ChannelLevels>> _levels = Expando('de-yellow levels');

/// [page] decoded at most [kSampleWidth] wide.
Future<RgbaImage> pageSample(PageImage page) => _samples[page] ??= _decode(page);

Future<RgbaImage> _decode(PageImage page) async {
  final codec = await ui.instantiateImageCodec(page.bytes, targetWidth: math.min(kSampleWidth, math.max(1, page.width)));
  final frame = await codec.getNextFrame();
  codec.dispose();
  final image = frame.image;
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return RgbaImage(data!.buffer.asUint8List(), image.width, image.height);
  } finally {
    image.dispose();
  }
}

/// De-yellow's levels for [page] (Python autocontrast on the page).
Future<ChannelLevels> deYellowLevels(PageImage page) =>
    _levels[page] ??= pageSample(page).then(autoContrastLevels);
