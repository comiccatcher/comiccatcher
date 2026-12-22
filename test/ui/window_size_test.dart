// Window size classes (Material 3 widths).

import 'package:comiccatcher_flutter/ui/style/window_size.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compact below 600, medium to 840, expanded from 840', () {
    expect(WindowSizeClass.forWidth(400), WindowSizeClass.compact);
    expect(WindowSizeClass.forWidth(599.9), WindowSizeClass.compact);
    expect(WindowSizeClass.forWidth(600), WindowSizeClass.medium);
    expect(WindowSizeClass.forWidth(839.9), WindowSizeClass.medium);
    expect(WindowSizeClass.forWidth(840), WindowSizeClass.expanded);
    expect(WindowSizeClass.forWidth(1600), WindowSizeClass.expanded);
  });
}
