// The command-line option that sizes the desktop window for one launch:
// --size=412x915 (logical pixels, as the layout counts them), e.g. a
// phone's screen, to see the phone layout on a desktop.

import 'dart:ui' show Size;

const String kSizeOption = '--size=';

final RegExp _size = RegExp(r'^(\d+)[xX](\d+)$');

/// The window size [args] ask for, or null (none, or not WIDTHxHEIGHT).
Size? windowSizeFromArgs(List<String> args) {
  for (final arg in args) {
    if (!arg.startsWith(kSizeOption)) continue;
    final m = _size.firstMatch(arg.substring(kSizeOption.length));
    if (m == null) return null;
    final width = int.parse(m.group(1)!), height = int.parse(m.group(2)!);
    return width > 0 && height > 0 ? Size(width.toDouble(), height.toDouble()) : null;
  }
  return null;
}
