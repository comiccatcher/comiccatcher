// The interface mode: detection from the platform, and the saved choice.

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phones and tablets start in touch mode; everything else desktop', () {
    expect(detectAppMode('android'), AppMode.touch);
    expect(detectAppMode('ios'), AppMode.touch);
    for (final os in ['linux', 'windows', 'macos', 'web']) {
      expect(detectAppMode(os), AppMode.desktop, reason: os);
    }
  });

  test('a saved mode overrides the platform; automatic or unknown follows it', () {
    expect(resolveAppMode('desktop', 'android'), AppMode.desktop);
    expect(resolveAppMode('touch', 'linux'), AppMode.touch);
    expect(resolveAppMode(kAppModeAuto, 'android'), AppMode.touch);
    expect(resolveAppMode(null, 'linux'), AppMode.desktop);
    expect(resolveAppMode('tv', 'linux'), AppMode.desktop);
  });
}
