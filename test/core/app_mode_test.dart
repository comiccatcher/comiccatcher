// The interface mode: detection from the platform, the saved choice, and
// the one given at launch.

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

  test('a TV (Android TV, Google TV, Fire TV) starts in TV mode', () {
    expect(detectAppMode('android', television: true), AppMode.tv);
  });

  test('a saved mode overrides the platform; automatic or unknown follows it', () {
    expect(resolveAppMode('desktop', 'android'), AppMode.desktop);
    expect(resolveAppMode('touch', 'linux'), AppMode.touch);
    expect(resolveAppMode('tv', 'linux'), AppMode.tv);
    expect(resolveAppMode(kAppModeAuto, 'android'), AppMode.touch);
    expect(resolveAppMode(kAppModeAuto, 'android', television: true), AppMode.tv);
    expect(resolveAppMode(null, 'linux'), AppMode.desktop);
    expect(resolveAppMode('phone', 'linux'), AppMode.desktop);
  });

  test('a mode given at launch overrides the saved one and the platform', () {
    expect(resolveAppMode('desktop', 'linux', launch: AppMode.tv), AppMode.tv);
    expect(resolveAppMode(kAppModeAuto, 'android', launch: AppMode.desktop, television: true), AppMode.desktop);
  });

  test('--mode= on the command line', () {
    expect(appModeFromArgs(['--mode=tv']), AppMode.tv);
    expect(appModeFromArgs(['--debug=all', '--mode=touch']), AppMode.touch);
    expect(appModeFromArgs(['--mode=phone']), isNull);
    expect(appModeFromArgs(['--debug=all']), isNull);
    expect(appModeFromArgs([]), isNull);
  });
}
