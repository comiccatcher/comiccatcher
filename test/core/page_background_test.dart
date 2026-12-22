// The reader's background sampling and de-yellow levels (pure maths).

import 'dart:typed_data';

import 'package:comiccatcher_flutter/core/reader/page_background.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [w] x [h] image of [fill], with [paint] overriding chosen pixels.
RgbaImage _image(int w, int h, Rgb fill, [Rgb? Function(int x, int y)? paint]) {
  final b = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = paint?.call(x, y) ?? fill;
      final i = (y * w + x) * 4;
      b[i] = c.r;
      b[i + 1] = c.g;
      b[i + 2] = c.b;
      b[i + 3] = 255;
    }
  }
  return RgbaImage(b, w, h);
}

const Rgb _red = (r: 200, g: 40, b: 40);
const Rgb _blue = (r: 40, g: 40, b: 200);
const Rgb _grey = (r: 128, g: 128, b: 128);

bool _onEdge(int x, int y, int w, int h) => x == 0 || y == 0 || x == w - 1 || y == h - 1;

void main() {
  group('modes', () {
    test('parse and the saved values are Python\'s', () {
      expect(BackgroundMode.parse('vibe_gradient'), BackgroundMode.vibeGradient);
      expect(BackgroundMode.parse('temporal_vibe'), BackgroundMode.temporalVibe);
      expect(BackgroundMode.parse(null), BackgroundMode.black);
      expect(BackgroundMode.parse('bogus'), BackgroundMode.black);
      expect(BackgroundMode.values.map((m) => m.value), [
        'black', 'white', 'custom', 'median', 'vibrant', 'contrast', 'smooth', 'gradient', 'clean', 'vibe', //
        'vibe_gradient', 'temporal_vibe',
      ]);
    });

    test('kinds; continuous shows black for the sampled ones', () {
      expect(BackgroundMode.values.where((m) => m.animated), [BackgroundMode.smooth, BackgroundMode.temporalVibe]);
      expect(BackgroundMode.values.where((m) => !m.sampled),
          [BackgroundMode.black, BackgroundMode.white, BackgroundMode.custom]);
      expect(BackgroundMode.median.inLayout(continuous: true), BackgroundMode.black);
      expect(BackgroundMode.custom.inLayout(continuous: true), BackgroundMode.custom);
      expect(BackgroundMode.median.inLayout(continuous: false), BackgroundMode.median);
    });

    test('fixed colours and hex', () {
      expect(fixedBackground(BackgroundMode.white, _red).color, kWhite);
      expect(fixedBackground(BackgroundMode.custom, _red).color, _red);
      expect(fixedBackground(BackgroundMode.black, _red).color, kBlack);
      expect(parseHexColor('#c82828'), _red);
      expect(hexColor(_red), '#c82828');
      expect(parseHexColor('red'), isNull);
      expect(parseHexColor(null), isNull);
    });
  });

  group('Qt colour components', () {
    test('hue, saturation, value, lightness', () {
      expect(qtHue((r: 255, g: 0, b: 0)), 0);
      expect(qtHue((r: 0, g: 255, b: 0)), 120);
      expect(qtHue((r: 0, g: 0, b: 255)), 240);
      expect(qtHue(_grey), -1);
      expect(qtHsvSaturation((r: 255, g: 0, b: 0)), 255);
      expect(qtHsvSaturation(_grey), 0);
      expect(qtValue(_red), 200);
      expect(qtLightness(_red), 120);
      expect(qtHslSaturation(_grey), 0);
    });

    test('fromHsl inverts the HSL components', () {
      for (final c in [_red, _blue, (r: 30, g: 160, b: 90), _grey]) {
        final back = fromHsl(qtHue(c), qtHslSaturation(c), qtLightness(c));
        expect((back.r - c.r).abs(), lessThanOrEqualTo(2), reason: '$c -> $back');
        expect((back.g - c.g).abs(), lessThanOrEqualTo(2));
        expect((back.b - c.b).abs(), lessThanOrEqualTo(2));
      }
    });
  });

  group('edge sampling', () {
    // A grey page with a red frame and a blue interior.
    final framed = _image(100, 150, _blue, (x, y) => _onEdge(x, y, 100, 150) ? _red : null);

    test('median, mean, clean and vibrant follow the edges, not the interior', () {
      for (final m in [BackgroundMode.median, BackgroundMode.smooth, BackgroundMode.clean, BackgroundMode.vibrant]) {
        expect(sampleBackground(m, framed).color, _red, reason: m.name);
      }
    });

    test('median takes each channel\'s middle sample', () {
      // Top and bottom edges red, the sides blue: more red samples.
      final img = _image(100, 100, _grey, (x, y) => y == 0 || y == 99 ? _red : (x == 0 || x == 99 ? _blue : null));
      expect(sampleBackground(BackgroundMode.median, img).color, _red);
    });

    test('clean margin ignores a few dark specks', () {
      final img = _image(100, 100, _grey, (x, y) => x == 0 && y < 12 ? kBlack : (_onEdge(x, y, 100, 100) ? kWhite : null));
      expect(sampleBackground(BackgroundMode.clean, img).color, kWhite);
      expect(sampleBackground(BackgroundMode.smooth, img).color, isNot(kWhite), reason: 'the mean is pulled down');
    });

    test('vibrant favours saturated samples', () {
      final img = _image(100, 100, _grey, (x, y) => y == 0 ? _red : (_onEdge(x, y, 100, 100) ? _grey : null));
      final c = sampleBackground(BackgroundMode.vibrant, img).color;
      expect(c.r, greaterThan(170), reason: 'mostly red though most samples are grey');
    });

    test('contrast frame: the commonest edge colour, darker when light, lighter when dark', () {
      final light = sampleBackground(BackgroundMode.contrast, _image(50, 50, (r: 220, g: 220, b: 220))).color;
      expect(light, (r: 190, g: 190, b: 190));
      final dark = sampleBackground(BackgroundMode.contrast, _image(50, 50, (r: 20, g: 20, b: 20))).color;
      expect(dark, (r: 50, g: 50, b: 50));
    });

    test('gradient: top edge to bottom edge, overall average for the colour', () {
      final img = _image(100, 100, _grey, (x, y) => y == 0 ? _red : (y == 99 ? _blue : null));
      final bg = sampleBackground(BackgroundMode.gradient, img);
      expect(bg.top, _red);
      expect(bg.bottom, _blue);
      expect(bg.color, isNot(_red));
    });

    test('a 1-pixel image is black', () {
      expect(sampleBackground(BackgroundMode.median, _image(1, 1, _red)).color, kBlack);
    });
  });

  group('vibe sampling', () {
    test('the dominant vivid hue of the interior, ignoring greys', () {
      // Mostly grey, a big red block and a smaller blue one.
      final img = _image(128, 128, _grey, (x, y) => x < 60 && y < 60 ? _red : (x > 100 && y > 100 ? _blue : null));
      expect(sampleBackground(BackgroundMode.vibe, img).color, _red);
      expect(sampleBackground(BackgroundMode.temporalVibe, img).color, _red);
    });

    test('a page with no vivid hue snaps to white or black', () {
      expect(sampleBackground(BackgroundMode.vibe, _image(64, 64, (r: 240, g: 240, b: 240))).color, kWhite);
      expect(sampleBackground(BackgroundMode.vibe, _image(64, 64, (r: 20, g: 20, b: 20))).color, kBlack);
    });

    test('vibe gradient: the top half\'s vibe to the bottom half\'s', () {
      // Red in the top 24 rows: most of the top half, but less of the whole.
      final img = _image(64, 64, _grey, (x, y) => y < 24 ? _red : _blue);
      final bg = sampleBackground(BackgroundMode.vibeGradient, img);
      expect(bg.top, _red);
      expect(bg.bottom, _blue);
      expect(bg.color, (r: 120, g: 40, b: 120));
      expect(sampleBackground(BackgroundMode.vibe, img).color, _blue, reason: 'the whole page is mostly blue');
    });
  });

  test('a spread is sampled as both pages side by side, at one height', () {
    final left = _image(10, 20, _red), right = _image(5, 10, _blue);
    final both = RgbaImage.beside(left, right);
    expect(both.width, 20);
    expect(both.height, 20);
    expect(both.at(0, 0), _red);
    expect(both.at(19, 19), _blue);
  });

  group('de-yellow levels (Pillow autocontrast, cutoff 1 %)', () {
    test('each channel stretched from its darkest to its brightest', () {
      // Yellowed paper: blue is lowest; ink at 20, paper at (230, 220, 160).
      final img = _image(10, 10, (r: 230, g: 220, b: 160), (x, y) => x < 5 ? (r: 20, g: 20, b: 20) : null);
      final l = autoContrastLevels(img);
      expect(l, const ChannelLevels([20, 20, 20], [230, 220, 160]));
      expect(l.apply(2, 160), 255, reason: 'the paper turns white');
      expect(l.apply(0, 230), 255);
      expect(l.apply(1, 20), 0);
      expect(img.leveled(l).at(9, 9), kWhite);
    });

    test('the darkest and brightest 1 % are cut first', () {
      // 1000 pixels: 10 pure black specks are cut; the rest is 50..200.
      final img = _image(100, 10, _grey, (x, y) => y == 0 && x < 10 ? kBlack : (x < 50 ? (r: 50, g: 50, b: 50) : (r: 200, g: 200, b: 200)));
      expect(autoContrastLevels(img), const ChannelLevels([50, 50, 50], [200, 200, 200]));
    });

    test('a flat channel is left alone', () {
      final l = autoContrastLevels(_image(10, 10, _grey));
      expect(l.apply(0, 128), 128);
      expect(l.colorMatrix, ChannelLevels.identity.colorMatrix);
    });

    test('the colour matrix is the same stretch', () {
      const l = ChannelLevels([20, 0, 10], [230, 255, 160]);
      final m = l.colorMatrix;
      for (var c = 0; c < 3; c++) {
        for (final v in [30, 100, 150]) {
          expect((v * m[c * 5 + c] + m[c * 5 + 4]).clamp(0, 255).truncate(), l.apply(c, v));
        }
      }
      expect(m[18], 1, reason: 'alpha kept');
    });
  });
}
