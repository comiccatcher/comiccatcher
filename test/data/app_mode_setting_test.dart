// The Interface Mode setting: saved, and resolved against the platform.

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(ProviderContainer, SharedPreferences)> _container(String os, [Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues({kSettingLibraryDir: '/lib', 'device_id': 'd', ...prefs});
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
    hostOperatingSystemProvider.overrideWithValue(os),
  ]);
  addTearDown(c.dispose);
  return (c, sp);
}

void main() {
  test('starts automatic: the platform decides', () async {
    final (c, _) = await _container('android');
    expect(c.read(settingsProvider).appMode, kAppModeAuto);
    expect(c.read(appModeProvider), AppMode.touch);
  });

  test('a chosen mode applies at once and is saved; automatic again follows the platform', () async {
    final (c, sp) = await _container('android');
    await c.read(settingsProvider.notifier).setAppMode(AppMode.desktop);
    expect(c.read(appModeProvider), AppMode.desktop);
    expect(sp.getString(kSettingAppMode), 'desktop');
    await c.read(settingsProvider.notifier).setAppMode(null);
    expect(c.read(appModeProvider), AppMode.touch);
    expect(sp.getString(kSettingAppMode), kAppModeAuto);
  });

  test('the saved mode is read back', () async {
    final (c, _) = await _container('linux', {kSettingAppMode: 'touch'});
    expect(c.read(appModeProvider), AppMode.touch);
  });
}
