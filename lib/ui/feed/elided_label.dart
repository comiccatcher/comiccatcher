// Card titles drawn the way the PyQt app draws them: middle-elided to a
// width budget, then word-wrapped, centred, and clipped to two lines.
//
// port: ui/components/base_card_delegate.py (draw_label, draw_internal_label)
//       QFontMetrics.elidedText(text, ElideMiddle, width)

import 'dart:collection';

import 'package:flutter/widgets.dart';

/// Qt's elision mark.
const String kEllipsis = '\u2026';

/// Elided strings kept for reuse (Python caches rendered labels, max 500).
const int kElideCacheSize = 500;

final LinkedHashMap<(String, double, TextStyle, double), String> _cache = LinkedHashMap();

double _widthOf(String s, TextStyle style, TextScaler scaler) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final w = tp.width;
  tp.dispose();
  return w;
}

/// [text] shortened in the middle so that, on one line, it is at most
/// [maxWidth] wide (QFontMetrics.elidedText with ElideMiddle). Text that
/// fits is returned unchanged.
String elideMiddle(String text, double maxWidth, TextStyle style, {TextScaler scaler = TextScaler.noScaling}) {
  final key = (text, maxWidth, style, scaler.scale(1));
  final hit = _cache.remove(key);
  if (hit != null) return _cache[key] = hit;

  String result;
  if (_widthOf(text, style, scaler) <= maxWidth) {
    result = text;
  } else {
    // Work on grapheme clusters so emoji and accents are never split.
    final chars = text.characters.toList();
    String candidate(int keep) {
      final head = (keep + 1) ~/ 2;
      final tail = keep - head;
      return chars.take(head).join() + kEllipsis + chars.skip(chars.length - tail).join();
    }

    // Largest number of kept characters that fits.
    var lo = 0, hi = chars.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (_widthOf(candidate(mid), style, scaler) <= maxWidth) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    result = candidate(lo);
  }

  _cache[key] = result;
  if (_cache.length > kElideCacheSize) _cache.remove(_cache.keys.first);
  return result;
}

/// A title middle-elided to [widthFactor] × the available width, then
/// wrapped, centred and clipped to [maxLines].
class ElidedLabel extends StatelessWidget {
  final String text;
  final TextStyle style;
  final double widthFactor;
  final int maxLines;
  final TextAlign align;

  const ElidedLabel({
    super.key,
    required this.text,
    required this.style,
    required this.widthFactor,
    this.maxLines = 2,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(builder: (context, box) {
      final elided = elideMiddle(text, box.maxWidth * widthFactor, style, scaler: scaler);
      return Text(
        elided,
        style: style,
        textAlign: align,
        maxLines: maxLines,
        softWrap: true,
        overflow: TextOverflow.clip,
      );
    });
  }
}
