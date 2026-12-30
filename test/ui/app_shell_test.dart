// Pages opened inside a tab survive the shell switching between its
// desktop (side rail) and mobile (bottom bar) layouts, as when a window is
// resized or a phone rotated across the breakpoint.

import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'dart:math' as math;
import 'package:comiccatcher_flutter/core/build_info.dart';
import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/l10n/l10n.dart' show navSectionLabels;
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:comiccatcher_flutter/ui/style/window_size.dart';

import '../support/l10n.dart';

void main() {
  for (final (from, to) in [(WindowSizeClass.mediumMinWidth + 200, WindowSizeClass.mediumMinWidth - 200), (WindowSizeClass.mediumMinWidth - 200, WindowSizeClass.mediumMinWidth + 200)]) {
    testWidgets('a page opened in a tab stays open: width $from -> $to', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = Size(from, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const ComicCatcherApp(),
      ));
      await tester.pump();

      // Open a page inside the Catalogs tab, as the details page is.
      final tabNavigator = tester.state<NavigatorState>(
          find.descendant(of: find.byType(FeedsTab), matching: find.byType(Navigator)).first);
      tabNavigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Book details'))));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Book details'), findsOneWidget);

      tester.view.physicalSize = Size(to, 800);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Book details'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1)); // let pending timers run
    });
  }

  testWidgets("the rail's selected icon stands out from its pill in every theme", (tester) async {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance(), b.computeLuminance());
      return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
    }

    tester.view.physicalSize = const Size(WindowSizeClass.mediumMinWidth + 200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final theme in kThemeColorHexes.keys) {
      SharedPreferences.setMockInitialValues({kSettingTheme: theme});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const ComicCatcherApp(),
      ));
      await tester.pump();
      final rail = find.byType(NavigationRail);
      final icon = tester.widget<NavigationRail>(rail).selectedIconTheme!.color!;
      final pill = Theme.of(tester.element(rail)).colorScheme.secondaryContainer;
      // WCAG's least for icons and other non-text marks.
      expect(contrast(icon, pill), greaterThanOrEqualTo(3), reason: theme);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('three tabs, no Downloads; a saved tab out of range opens Catalogs', (tester) async {
    SharedPreferences.setMockInitialValues({kSettingLastNavIndex: kSectionCount});
    final prefs = await SharedPreferences.getInstance();
    final shown = <String>[];
    tester.view.physicalSize = const Size(WindowSizeClass.mediumMinWidth + 200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        windowTitleProvider.overrideWithValue(WindowTitle(shown.add)),
      ],
      child: const ComicCatcherApp(),
    ));
    await tester.pump();
    expect(navSectionLabels(en), ['Library', 'Catalogs', 'Settings']);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).destinations, hasLength(3));
    expect(find.text('Downloads'), findsNothing);
    expect(shown.last, 'ComicCatcher - ${navSectionLabels(en)[kCatalogsSection]}');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the window title follows the tab', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final shown = <String>[];
    tester.view.physicalSize = const Size(WindowSizeClass.mediumMinWidth + 200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        windowTitleProvider.overrideWithValue(WindowTitle(shown.add)),
      ],
      child: const ComicCatcherApp(),
    ));
    await tester.pump();
    expect(shown.last, 'ComicCatcher - ${navSectionLabels(en)[kCatalogsSection]}');
    await tester.tap(find.text(navSectionLabels(en)[kSettingsSection]));
    await tester.pump(const Duration(seconds: 1));
    expect(shown.last, 'ComicCatcher - ${navSectionLabels(en)[kSettingsSection]}');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets("Settings > Language: the app in the one chosen, at once; Automatic, the device's", (tester) async {
    SharedPreferences.setMockInitialValues({kSettingLanguage: 'fr'});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(WindowSizeClass.mediumMinWidth + 200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const ComicCatcherApp()));
    await tester.pump();
    final fr = lookupAppLocalizations(const Locale('fr'));
    expect(find.text(navSectionLabels(fr)[kSettingsSection]), findsOneWidget);
    await container.read(settingsProvider.notifier).setLanguage(kLanguageAuto);
    await tester.pump();
    expect(find.text(navSectionLabels(en)[kSettingsSection]), findsOneWidget, reason: "the test device's: English");
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('About, on its own page, shows which build this is', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(WindowSizeClass.mediumMinWidth + 200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const ComicCatcherApp(),
    ));
    await tester.pump();
    await tester.tap(find.text(navSectionLabels(en)[kSettingsSection]));
    await tester.pump(const Duration(seconds: 1));
    // Its own page, under Other.
    final about = find.byKey(const ValueKey('setting-about'));
    await tester.scrollUntilVisible(about, 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(about);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(en.settingsDevelopmentBuild), findsOneWidget, reason: 'tests run unstamped');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  group('navigation: bottom bar or side rail', () {
    // A tablet's window, in logical pixels.
    const portrait = Size(800, 1280);
    const landscape = Size(1280, 800);
    const phone = Size(WindowSizeClass.mediumMinWidth - 200, 800);

    test('touch: the bottom bar when taller than wide; else by width', () {
      expect(navBarAtBottom(portrait, AppMode.touch), isTrue);
      expect(navBarAtBottom(landscape, AppMode.touch), isFalse);
      expect(navBarAtBottom(phone, AppMode.touch), isTrue);
      expect(navBarAtBottom(const Size(800, 400), AppMode.touch), isFalse, reason: 'a phone in landscape');
    });

    test('desktop: by width alone (a tall window keeps its rail)', () {
      expect(navBarAtBottom(portrait, AppMode.desktop), isFalse);
      expect(navBarAtBottom(phone, AppMode.desktop), isTrue);
    });

    for (final (size, bottom) in [(portrait, true), (landscape, false)]) {
      testWidgets('a touch tablet ${size.width}x${size.height}: ${bottom ? 'bottom bar' : 'side rail'}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appModeProvider.overrideWithValue(AppMode.touch),
          ],
          child: const ComicCatcherApp(),
        ));
        await tester.pump();
        expect(find.byType(NavigationBar), bottom ? findsOneWidget : findsNothing);
        expect(find.byType(NavigationRail), bottom ? findsNothing : findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  });
}
