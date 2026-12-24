import 'package:comiccatcher_flutter/core/build_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a stamped build: its commit and date', () {
    expect(buildString(commit: 'e53dee3', date: '2026-12-23 14:25'), 'Build e53dee3 · 2026-12-23 14:25');
    expect(buildString(commit: 'e53dee3-dirty', date: ''), 'Build e53dee3-dirty');
  });

  test("the title: pubspec's version when stamped", () {
    expect(appTitle(version: '1.0.0'), 'ComicCatcher v1.0.0');
    expect(appTitle(), 'ComicCatcher', reason: 'tests run unstamped');
  });

  test('not stamped: a development build', () {
    expect(buildString(commit: '', date: '2026-12-23'), kDevelopmentBuild);
    expect(buildString(), kDevelopmentBuild, reason: 'tests run unstamped');
  });
}
