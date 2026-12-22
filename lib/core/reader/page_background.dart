// The reader's background modes and image filter, as pure maths on page
// pixels: the colour behind a page sampled from it, and de-yellow's levels.
//
// port: ui/base_reader.py (BackgroundMode, _BG_LABELS, _update_background,
//       _get_edge_color, _get_vibe_color, _apply_image_filters_async,
//       Page Quality menu / _set_scaling_quality)
//       and Pillow's ImageOps.autocontrast (cutoff=1), which de-yellow uses.
//
// Python samples the page pixmap as shown; here a page is sampled from a
// small decode of it (kSampleWidth), which the caller provides.

import 'dart:math' as math;
import 'dart:typed_data';

/// Python BackgroundMode, in its menu order, with _BG_LABELS.
enum BackgroundMode {
  black('black', 'Black'),
  white('white', 'White'),
  custom('custom', 'Custom Color...'),
  median('median', 'Sampling: Edge Median'),
  vibrant('vibrant', 'Sampling: Edge Vibrant'),
  contrast('contrast', 'Sampling: Edge Contrast Frame'),
  smooth('smooth', 'Sampling: Edge Temporal Mean'),
  gradient('gradient', 'Sampling: Edge 4-Way Gradient'),
  clean('clean', 'Sampling: Edge Clean Margin'),
  vibe('vibe', 'Sampling: Vibe Solid'),
  vibeGradient('vibe_gradient', 'Sampling: Vibe Gradient'),
  temporalVibe('temporal_vibe', 'Sampling: Temporal Vibe');

  final String value;
  final String label;
  const BackgroundMode(this.value, this.label);

  /// Python's default (config get_reader_bg_mode).
  static const BackgroundMode initial = black;

  static BackgroundMode parse(String? value) =>
      values.firstWhere((m) => m.value == value, orElse: () => initial);

  /// Sampled from the page (not a fixed colour).
  bool get sampled => this != black && this != white && this != custom;

  /// Fades to each new colour (Python _bg_anim) rather than switching.
  bool get animated => this == smooth || this == temporalVibe;

  /// Sampled from the page's interior rather than its edges.
  bool get fromVibe => this == vibe || this == vibeGradient || this == temporalVibe;

  /// In continuous flow the sampled modes show black (Python: the strip
  /// has no one page to sample).
  BackgroundMode inLayout({required bool continuous}) => continuous && sampled ? black : this;
}

/// Python Page Quality (reader_scaling_mode): how a page is scaled to the
/// screen; Fast is nearest-pixel, Smooth filtered.
enum PageQuality {
  fast('fast', 'Fast'),
  smooth('smooth', 'Smooth');

  final String value;
  final String label;
  const PageQuality(this.value, this.label);

  /// Python's default (config get_reader_scaling_mode).
  static const PageQuality initial = smooth;

  static PageQuality parse(String? value) => values.firstWhere((q) => q.value == value, orElse: () => initial);

  /// Python q_icons.
  String get icon => this == fast ? 'quality_fast' : 'quality_smooth';
}

/// Python's temporal fade (_bg_anim.setDuration).
const Duration kBackgroundFade = Duration(milliseconds: 400);

/// Pages are sampled from a decode this many pixels wide.
const int kSampleWidth = 256;

/// An 8-bit colour, without alpha.
typedef Rgb = ({int r, int g, int b});

const Rgb kBlack = (r: 0, g: 0, b: 0);
const Rgb kWhite = (r: 255, g: 255, b: 255);

/// Parses "#rrggbb" (Python QColor.name()); null when it is not one.
Rgb? parseHexColor(String? hex) {
  if (hex == null || hex.length != 7 || !hex.startsWith('#')) return null;
  final v = int.tryParse(hex.substring(1), radix: 16);
  if (v == null) return null;
  return (r: v >> 16 & 0xff, g: v >> 8 & 0xff, b: v & 0xff);
}

/// "#rrggbb", as Python saves reader_bg_color.
String hexColor(Rgb c) => '#${[c.r, c.g, c.b].map((v) => v.toRadixString(16).padLeft(2, '0')).join()}';

/// A decoded image: RGBA bytes, row by row.
class RgbaImage {
  final Uint8List bytes;
  final int width;
  final int height;
  RgbaImage(this.bytes, this.width, this.height) : assert(bytes.length >= width * height * 4);

  Rgb at(int x, int y) {
    final i = (y * width + x) * 4;
    return (r: bytes[i], g: bytes[i + 1], b: bytes[i + 2]);
  }

  /// Python _compose_spread: two pages side by side, both [height] tall
  /// (as the reader lays a spread out). Nearest-pixel scaling.
  static RgbaImage beside(RgbaImage left, RgbaImage right) {
    final h = math.max(left.height, right.height);
    final l = left._scaledToHeight(h), r = right._scaledToHeight(h);
    final w = l.width + r.width;
    final out = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      out.setRange(y * w * 4, (y * w + l.width) * 4, l.bytes, y * l.width * 4);
      out.setRange((y * w + l.width) * 4, (y + 1) * w * 4, r.bytes, y * r.width * 4);
    }
    return RgbaImage(out, w, h);
  }

  RgbaImage _scaledToHeight(int h) =>
      h == height ? this : resized(math.max(1, (width * h / height).round()), h);

  /// Nearest-pixel resize (Qt FastTransformation).
  RgbaImage resized(int w, int h) {
    final out = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      final sy = y * height ~/ h;
      for (var x = 0; x < w; x++) {
        final s = (sy * width + x * width ~/ w) * 4, d = (y * w + x) * 4;
        out[d] = bytes[s];
        out[d + 1] = bytes[s + 1];
        out[d + 2] = bytes[s + 2];
        out[d + 3] = bytes[s + 3];
      }
    }
    return RgbaImage(out, w, h);
  }

  /// This image through per-channel [levels] (what de-yellow shows).
  RgbaImage leveled(ChannelLevels levels) {
    final out = Uint8List.fromList(bytes);
    for (var i = 0; i < width * height * 4; i += 4) {
      for (var c = 0; c < 3; c++) {
        out[i + c] = levels.apply(c, out[i + c]);
      }
    }
    return RgbaImage(out, width, height);
  }
}

// ---- Qt colour components (QColor's integer HSV / HSL) -----------------------------

int _max(Rgb c) => math.max(c.r, math.max(c.g, c.b));
int _min(Rgb c) => math.min(c.r, math.min(c.g, c.b));

/// QColor.hue(): 0-359, or -1 for a grey.
int qtHue(Rgb c) {
  final mx = _max(c), mn = _min(c), d = mx - mn;
  if (d == 0) return -1;
  double h;
  if (mx == c.r) {
    h = (c.g - c.b) / d;
  } else if (mx == c.g) {
    h = 2 + (c.b - c.r) / d;
  } else {
    h = 4 + (c.r - c.g) / d;
  }
  return ((h * 60).round() + 360) % 360;
}

/// QColor.hsvSaturation() (and saturation()): 0-255.
int qtHsvSaturation(Rgb c) {
  final mx = _max(c);
  return mx == 0 ? 0 : ((mx - _min(c)) * 255 / mx).round();
}

/// QColor.value(): 0-255.
int qtValue(Rgb c) => _max(c);

/// QColor.lightness(): 0-255.
int qtLightness(Rgb c) => ((_max(c) + _min(c)) / 2).round();

/// QColor.hslSaturation(): 0-255.
int qtHslSaturation(Rgb c) {
  final mx = _max(c) / 255, mn = _min(c) / 255, d = mx - mn;
  if (d == 0) return 0;
  final l = (mx + mn) / 2;
  return (255 * (l <= 0.5 ? d / (mx + mn) : d / (2 - mx - mn))).round();
}

/// QColor.fromHsl(hue, saturation, lightness), each 0-255 (hue 0-359 or -1).
Rgb fromHsl(int hue, int saturation, int lightness) {
  final s = saturation / 255, l = lightness / 255;
  if (hue < 0 || s == 0) {
    final v = (l * 255).round();
    return (r: v, g: v, b: v);
  }
  final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
  final p = 2 * l - q;
  double channel(double t) {
    if (t < 0) t += 1;
    if (t > 1) t -= 1;
    if (t < 1 / 6) return p + (q - p) * 6 * t;
    if (t < 1 / 2) return q;
    if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
    return p;
  }

  final h = hue / 360;
  int to8(double v) => (v * 255).round().clamp(0, 255);
  return (r: to8(channel(h + 1 / 3)), g: to8(channel(h)), b: to8(channel(h - 1 / 3)));
}

Rgb _mean(List<Rgb> px) {
  if (px.isEmpty) return kBlack;
  var r = 0, g = 0, b = 0;
  for (final p in px) {
    r += p.r;
    g += p.g;
    b += p.b;
  }
  return (r: r ~/ px.length, g: g ~/ px.length, b: b ~/ px.length);
}

// ---- Sampling ----------------------------------------------------------------------

/// What a page's background is: one colour, or (the gradient modes) a
/// fade from [top] to [bottom]; [color] is then their average.
typedef PageBackground = ({Rgb color, Rgb? top, Rgb? bottom});

PageBackground _solid(Rgb c) => (color: c, top: null, bottom: null);

/// A fixed background: Black, White or the custom colour.
PageBackground fixedBackground(BackgroundMode mode, Rgb custom) => _solid(switch (mode) {
      BackgroundMode.white => kWhite,
      BackgroundMode.custom => custom,
      _ => kBlack,
    });

/// Python _update_background for a sampled [mode]: the background of the
/// page (or composed spread) [image].
PageBackground sampleBackground(BackgroundMode mode, RgbaImage image) {
  assert(mode.sampled);
  if (mode.fromVibe) return _vibe(image, gradient: mode == BackgroundMode.vibeGradient);
  return _edge(mode, image);
}

/// Python _get_vibe_color: the dominant vivid hue of a 64 x 64 thumbnail.
const int _kVibeThumb = 64;

/// Below these (or above, for brightness) a pixel is noise, not a hue.
const int _kVibeMinSaturation = 30;
const int _kVibeMinBrightness = 30;
const int _kVibeMaxBrightness = 225;

/// Hues are binned this many degrees wide.
const int _kVibeHueBin = 30;

/// Lightness above which a hue-less page snaps to white (else black).
const int _kMidLightness = 128;

PageBackground _vibe(RgbaImage image, {required bool gradient}) {
  final thumb = image.resized(_kVibeThumb, _kVibeThumb);
  Rgb extract(int startY, int endY) {
    final bins = <int, List<Rgb>>{};
    var noiseLightness = 0, noise = 0;
    for (var y = startY; y < endY; y++) {
      for (var x = 0; x < _kVibeThumb; x++) {
        final c = thumb.at(x, y);
        final s = qtHsvSaturation(c), v = qtValue(c), l = qtLightness(c);
        if (s < _kVibeMinSaturation ||
            v < _kVibeMinBrightness ||
            v > _kVibeMaxBrightness ||
            l < _kVibeMinBrightness ||
            l > _kVibeMaxBrightness) {
          noiseLightness += l;
          noise++;
          continue;
        }
        bins.putIfAbsent(qtHue(c) ~/ _kVibeHueBin, () => []).add(c);
      }
    }
    if (bins.isEmpty) {
      final avg = noise > 0 ? noiseLightness ~/ noise : 0;
      return avg > _kMidLightness ? kWhite : kBlack;
    }
    // Python max(): the first of equally large bins, in the order first seen.
    var biggest = bins.values.first;
    for (final b in bins.values) {
      if (b.length > biggest.length) biggest = b;
    }
    return _mean(biggest);
  }

  if (!gradient) return _solid(extract(0, _kVibeThumb));
  const half = _kVibeThumb ~/ 2;
  final top = extract(0, half), bottom = extract(half, _kVibeThumb);
  return (color: _mean([top, bottom]), top: top, bottom: bottom);
}

/// Python _get_edge_color: about this many samples along each edge.
const int _kEdgeSamples = 25;

/// The gradient mode samples its edges more densely (Python POINTS).
const int _kGradientSamples = 40;

/// Contrast Frame moves the edge colour this far in lightness, away from
/// the edge's own (darker when light).
const int _kContrastShift = 30;

/// Clean Margin drops this fraction of the darkest and brightest samples.
const int _kCleanTrimDivisor = 10;

PageBackground _edge(BackgroundMode mode, RgbaImage image) {
  final w = image.width, h = image.height;
  if (w < 2 || h < 2) return _solid(kBlack);

  if (mode == BackgroundMode.gradient) {
    final sx = math.max(1, w ~/ _kGradientSamples), sy = math.max(1, h ~/ _kGradientSamples);
    final top = [for (var x = 0; x < w; x += sx) image.at(x, 0)];
    final bottom = [for (var x = 0; x < w; x += sx) image.at(x, h - 1)];
    final left = [for (var y = 0; y < h; y += sy) image.at(0, y)];
    final right = [for (var y = 0; y < h; y += sy) image.at(w - 1, y)];
    return (color: _mean([...top, ...bottom, ...left, ...right]), top: _mean(top), bottom: _mean(bottom));
  }

  final sx = math.max(1, w ~/ _kEdgeSamples), sy = math.max(1, h ~/ _kEdgeSamples);
  final px = <Rgb>[];
  for (var x = 0; x < w; x += sx) {
    px
      ..add(image.at(x, 0))
      ..add(image.at(x, h - 1));
  }
  for (var y = sy; y < h - sy; y += sy) {
    px
      ..add(image.at(0, y))
      ..add(image.at(w - 1, y));
  }
  if (px.isEmpty) return _solid(kBlack);

  switch (mode) {
    case BackgroundMode.median:
      final rs = px.map((p) => p.r).toList()..sort();
      final gs = px.map((p) => p.g).toList()..sort();
      final bs = px.map((p) => p.b).toList()..sort();
      final mid = px.length ~/ 2;
      return _solid((r: rs[mid], g: gs[mid], b: bs[mid]));
    case BackgroundMode.vibrant:
      // Weighted by saturation squared, to favour vivid samples.
      var r = 0.0, g = 0.0, b = 0.0, weights = 0.0;
      for (final p in px) {
        final s = qtHsvSaturation(p) + 1;
        final weight = (s * s).toDouble();
        r += p.r * weight;
        g += p.g * weight;
        b += p.b * weight;
        weights += weight;
      }
      return _solid((r: r ~/ weights, g: g ~/ weights, b: b ~/ weights));
    case BackgroundMode.contrast:
      // The commonest edge colour (the first seen of equally common ones,
      // as Python's Counter), moved away from its own lightness.
      final counts = <Rgb, int>{};
      for (final p in px) {
        counts[p] = (counts[p] ?? 0) + 1;
      }
      var common = px.first;
      for (final e in counts.entries) {
        if (e.value > counts[common]!) common = e.key;
      }
      final l = qtLightness(common);
      final shift = l > _kMidLightness ? -_kContrastShift : _kContrastShift;
      return _solid(fromHsl(qtHue(common), qtHslSaturation(common), (l + shift).clamp(0, 255)));
    case BackgroundMode.clean:
      final sorted = [...px]..sort((a, b) => qtLightness(a).compareTo(qtLightness(b)));
      final margin = sorted.length ~/ _kCleanTrimDivisor;
      // Python sorted_px[margin:-margin]: empty when margin is 0.
      final cleaned = margin > 0 ? sorted.sublist(margin, sorted.length - margin) : const <Rgb>[];
      return _solid(_mean(cleaned.isEmpty ? px : cleaned));
    case BackgroundMode.smooth:
      return _solid(_mean(px));
    default:
      return _solid(kBlack);
  }
}

// ---- De-yellow (Pillow ImageOps.autocontrast, cutoff=1) ----------------------------

/// Python _apply_image_filters_async: autocontrast(img, cutoff=1).
const double kDeYellowCutoffPercent = 1;

/// Per-channel stretch: [lows] map to 0 and [highs] to 255 (identity for
/// a channel whose high is not above its low).
class ChannelLevels {
  final List<int> lows;
  final List<int> highs;
  const ChannelLevels(this.lows, this.highs);

  static const ChannelLevels identity = ChannelLevels([0, 0, 0], [255, 255, 255]);

  bool _flat(int c) => highs[c] <= lows[c];

  /// Pillow's lookup for channel [c]: int(v * scale + offset), clamped.
  int apply(int c, int v) {
    if (_flat(c)) return v;
    final scale = 255 / (highs[c] - lows[c]);
    return (v * scale - lows[c] * scale).truncate().clamp(0, 255);
  }

  /// The same stretch as a 4 x 5 colour matrix (alpha untouched).
  List<double> get colorMatrix {
    final m = List<double>.filled(20, 0);
    for (var c = 0; c < 3; c++) {
      final scale = _flat(c) ? 1.0 : 255 / (highs[c] - lows[c]);
      m[c * 5 + c] = scale;
      m[c * 5 + 4] = _flat(c) ? 0 : -lows[c] * scale;
    }
    m[18] = 1;
    return m;
  }

  @override
  bool operator ==(Object other) =>
      other is ChannelLevels &&
      List.generate(3, (c) => lows[c] == other.lows[c] && highs[c] == other.highs[c]).every((e) => e);

  @override
  int get hashCode => Object.hashAll([...lows, ...highs]);

  @override
  String toString() => 'ChannelLevels($lows, $highs)';
}

/// Pillow autocontrast's levels: per channel, the darkest and brightest
/// values left once [cutoffPercent] of the pixels are cut from each end.
ChannelLevels autoContrastLevels(RgbaImage image, {double cutoffPercent = kDeYellowCutoffPercent}) {
  final lows = <int>[], highs = <int>[];
  final n = image.width * image.height;
  for (var c = 0; c < 3; c++) {
    final h = List<int>.filled(256, 0);
    for (var i = 0; i < n; i++) {
      h[image.bytes[i * 4 + c]]++;
    }
    final cut = (n * cutoffPercent) ~/ 100;
    // Cut from the low end, then the high end, as Pillow.
    var left = cut;
    for (var v = 0; v < 256 && left > 0; v++) {
      final take = math.min(left, h[v]);
      h[v] -= take;
      left -= take;
    }
    left = cut;
    for (var v = 255; v >= 0 && left > 0; v--) {
      final take = math.min(left, h[v]);
      h[v] -= take;
      left -= take;
    }
    var lo = 0, hi = 255;
    while (lo < 256 && h[lo] == 0) {
      lo++;
    }
    while (hi >= 0 && h[hi] == 0) {
      hi--;
    }
    lows.add(lo > 255 ? 0 : lo);
    highs.add(hi < 0 ? 0 : hi);
  }
  return ChannelLevels(lows, highs);
}
