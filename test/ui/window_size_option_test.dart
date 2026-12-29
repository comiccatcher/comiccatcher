import 'dart:ui' show Size;

import 'package:comiccatcher_flutter/ui/platform/window_size_option.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('--size=WIDTHxHEIGHT on the command line', () {
    expect(windowSizeFromArgs(['--size=412x915']), const Size(412, 915));
    expect(windowSizeFromArgs(['--mode=touch', '--size=800X600']), const Size(800, 600));
    expect(windowSizeFromArgs(['--size=412']), isNull);
    expect(windowSizeFromArgs(['--size=0x915']), isNull);
    expect(windowSizeFromArgs(['--size=wide']), isNull);
    expect(windowSizeFromArgs(['--mode=tv']), isNull);
    expect(windowSizeFromArgs([]), isNull);
  });
}
