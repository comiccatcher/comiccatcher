// Settings > Startup Screen: the section the app starts in.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart' show startSection;
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// The settings as stored: [screen] the start, [last] the section last shown.
  Future<SettingsState> state(String screen, int last) async {
    SharedPreferences.setMockInitialValues({kSettingStartScreen: screen, kSettingLastNavIndex: last});
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance())]);
    addTearDown(container.dispose);
    return container.read(settingsProvider);
  }

  test('Last Visited: the section last shown; Settings, the library; none yet, the catalogs', () async {
    expect(startSection(await state(kStartLastVisited, kLibrarySection)), kLibrarySection);
    expect(startSection(await state(kStartLastVisited, kCatalogsSection)), kCatalogsSection);
    expect(startSection(await state(kStartLastVisited, kSettingsSection)), kLibrarySection);
    expect(startSection(await state(kStartLastVisited, -1)), kCatalogsSection);
  });

  test('a chosen start, whatever was last shown: the library, the catalog list, a catalog', () async {
    expect(startSection(await state(kStartLibrary, kCatalogsSection)), kLibrarySection);
    expect(startSection(await state(kStartCatalogs, kLibrarySection)), kCatalogsSection);
    expect(startSection(await state(startFeedScreen('f1'), kLibrarySection)), kCatalogsSection);
    expect(startFeedId(startFeedScreen('f1')), 'f1');
    expect(startFeedId(kStartCatalogs), isNull);
  });

  testWidgets('the start catalog removed: the start is the catalog list', (tester) async {
    SharedPreferences.setMockInitialValues({kSettingStartScreen: startFeedScreen('gone'), kSettingAppMode: 'desktop'});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const ComicCatcherApp(splash: false)));
    for (var i = 0; i < 10 && container.read(settingsProvider).startScreen != kStartCatalogs; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(container.read(settingsProvider).startScreen, kStartCatalogs);
    expect(prefs.getString(kSettingStartScreen), kStartCatalogs);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
