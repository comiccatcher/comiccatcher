import 'package:comiccatcher_flutter/core/build_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("the title: pubspec's version when stamped", () {
    expect(appTitle(version: '1.0.0'), 'ComicCatcher v1.0.0');
    expect(appTitle(), 'ComicCatcher', reason: 'tests run unstamped');
  });
}
