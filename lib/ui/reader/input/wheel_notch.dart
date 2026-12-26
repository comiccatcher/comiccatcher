// Telling a mouse wheel's notches from a trackpad's smooth scroll when both
// arrive as mouse scroll events (X11, and older Windows trackpad drivers).
//
// port: ui/base_reader.py (eventFilter: is_standard_wheel, the sticky
//       trackpad check)

import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/painting.dart' show Offset;

/// One wheel notch on Linux, in logical pixels: Flutter's GTK embedder
/// scales 53 by the screen scale, which logical pixels divide out.
const double kLinuxWheelNotch = 53.0;

/// Windows' default "lines to scroll" per notch (Mouse settings).
const int kWindowsDefaultWheelLines = 3;

/// Flutter's Windows embedder scrolls this many physical pixels per notch
/// for each "line to scroll" (Chromium's 100 per 3 lines).
const double kWindowsPixelsPerWheelLine = 100.0 / 3.0;

/// A trackpad's scroll burst sometimes has a step of exactly one notch;
/// within this time of an uneven step it still belongs to the burst. A
/// real wheel sends nothing uneven in between. Python's 300 ms: older
/// Windows drivers keep sending their own glide after the lift.
const Duration kSmoothScrollHold = Duration(milliseconds: 300);

/// How far from a whole number of notches still counts as one.
const double _notchTolerance = 0.01;

/// One wheel notch in logical pixels on [platform], or null where scroll
/// events are not told apart (elsewhere trackpads send gestures).
/// [windowsWheelLines] is Windows' "lines to scroll" setting.
double? wheelNotch(TargetPlatform platform, double devicePixelRatio, {int? windowsWheelLines}) => switch (platform) {
      TargetPlatform.linux => kLinuxWheelNotch,
      TargetPlatform.windows =>
        (windowsWheelLines ?? kWindowsDefaultWheelLines) * kWindowsPixelsPerWheelLine / devicePixelRatio,
      _ => null,
    };

/// A trackpad's smooth scroll rather than wheel notches: a step that is
/// not a whole number of [notch]es. False when [notch] is unknown.
bool isSmoothScroll(Offset delta, double? notch) {
  if (notch == null || delta == Offset.zero) return false;
  bool notches(double v) {
    final n = v / notch;
    return (n - n.roundToDouble()).abs() < _notchTolerance;
  }

  return !notches(delta.dx) || !notches(delta.dy);
}

const int _spiGetWheelScrollLines = 0x0068;

/// Windows' "page at a time" value of the setting; not a line count.
const int _wheelPageScroll = 0xFFFFFFFF;

/// Windows' "lines to scroll" setting, as Flutter's embedder reads it at
/// startup, or null if it can't be read (or is "a page at a time").
int? readWindowsWheelLines() {
  try {
    final spi = DynamicLibrary.open('user32.dll').lookupFunction<
        Int32 Function(Uint32, Uint32, Pointer<Uint32>, Uint32),
        int Function(int, int, Pointer<Uint32>, int)>('SystemParametersInfoW');
    final out = calloc<Uint32>();
    try {
      if (spi(_spiGetWheelScrollLines, 0, out, 0) == 0) return null;
      final lines = out.value;
      return lines == 0 || lines == _wheelPageScroll ? null : lines;
    } finally {
      calloc.free(out);
    }
  } catch (_) {
    return null;
  }
}
