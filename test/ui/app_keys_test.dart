// App-wide keys: H / Ctrl+H help for the view on screen, Ctrl + / - / 0
// UI scaling (saved, applied everywhere at once), and letter keys standing
// aside while the user types.

import 'dart:io';

import 'package:comiccatcher_flutter/core/platform/ui_scale.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/l10n/l10n.dart' show navSectionLabels;
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/ui/components/help_popover.dart';
import 'package:comiccatcher_flutter/ui/keys/app_keys.dart';
import 'package:comiccatcher_flutter/ui/keys/typing.dart';
import 'package:comiccatcher_flutter/ui/keys/ui_scale_keys.dart';
import 'package:comiccatcher_flutter/ui/keys/view_help.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart' show getIconData;
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:comiccatcher_flutter/ui/style/window_size.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:comiccatcher_flutter/ui/components/debug_bar.dart' show kDebugLogsTitle;
import 'package:comiccatcher_flutter/data/local/app_data.dart' show kLogFile;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:comiccatcher_flutter/ui/screens/input_diagnostics_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

Future<SharedPreferences> _app(WidgetTester tester, {Map<String, Object> prefs = const {}, String? dataDir}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(WindowSizeClass.mediumMinWidth + 400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() => UIConstants.setScaleFactor(kUiScaleDefault));
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      databaseProvider.overrideWithValue(db), // Settings lists the catalogs
      if (dataDir != null) appDataDirProvider.overrideWith((ref) async => dataDir),
      // Started in that section (Settings is never a start of its own).
      if (prefs[kSettingLastNavIndex] case final int section) navIndexProvider.overrideWith((ref) => section),
    ],
    child: const ComicCatcherApp(),
  ));
  await tester.pump();
  return sp;
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key, {bool control = false}) async {
  if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

String? _helpTitle(WidgetTester tester) {
  final f = find.byType(HelpPopover);
  return f.evaluate().isEmpty ? null : tester.widget<HelpPopover>(f).title;
}

/// Settings: Debug's own page (under Other).
Future<void> _debugPage(WidgetTester tester) async {
  final line = find.byKey(const ValueKey('setting-debug'));
  await tester.ensureVisible(line);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(line);
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets("H shows the help of the view on screen, then the common keys; a key closes it", (tester) async {
    await _app(tester);
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(_helpTitle(tester), 'Catalog Selection Controls');
    expect(find.text('GLOBAL NAVIGATION'), findsOneWidget);
    expect(find.text('Ctrl + +/-'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.keyX);
    expect(_helpTitle(tester), isNull);

    await _key(tester, LogicalKeyboardKey.keyL, control: true); // the library
    await _key(tester, LogicalKeyboardKey.keyH, control: true);
    expect(_helpTitle(tester), 'Library Controls');
    expect(find.text('VIEW CONTROLS'), findsOneWidget, reason: 'its own keys first');
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_helpTitle(tester), isNull);

    await tester.tap(find.text(navSectionLabels(en)[kSettingsSection]));
    await tester.pump(const Duration(seconds: 1));
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(_helpTitle(tester), 'Settings');
    await _key(tester, LogicalKeyboardKey.escape);
    // In a text field H is a letter; Ctrl+H still shows the help (Python).
    await tester.showKeyboard(find.byType(TextField).first);
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(_helpTitle(tester), isNull);
    await _key(tester, LogicalKeyboardKey.keyH, control: true);
    expect(_helpTitle(tester), 'Settings');
    await _key(tester, LogicalKeyboardKey.escape);
    await _end(tester);
  });

  testWidgets('the keys work wherever the focus is, but not under a page over the app', (tester) async {
    await _app(tester);
    // Focus fallen back to the app's top (as after a tab switch).
    FocusManager.instance.primaryFocus?.unfocus(disposition: UnfocusDisposition.scope);
    FocusManager.instance.rootScope.requestFocus();
    await tester.pump();
    await _key(tester, LogicalKeyboardKey.keyL, control: true);
    expect(find.text('Library Controls'), findsNothing);
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(_helpTitle(tester), 'Library Controls');
    await _key(tester, LogicalKeyboardKey.escape);
    // Under a page over the whole app (as the reader), the shell's keys rest.
    Navigator.of(tester.element(find.byType(AppShell)), rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => const Focus(autofocus: true, child: Scaffold(body: Text('over')))));
    await tester.pump(const Duration(seconds: 1));
    await _key(tester, LogicalKeyboardKey.keyH);
    expect(_helpTitle(tester), isNull);
    await _end(tester);
  });

  testWidgets('a page opened over a view hides that view\'s help', (tester) async {
    await _app(tester);
    final tabNavigator =
        tester.state<NavigatorState>(find.descendant(of: find.byType(FeedsTab), matching: find.byType(Navigator)).first);
    tabNavigator.push(MaterialPageRoute<void>(
        builder: (_) => const ViewHelp(title: 'Pushed', child: Scaffold(body: Text('page')))));
    await tester.pump(const Duration(seconds: 1));
    expect(ViewHelp.current()?.title, 'Pushed');
    tabNavigator.pop();
    await tester.pump(const Duration(seconds: 1));
    expect(ViewHelp.current()?.title, 'Catalog Selection Controls');
    // Over the whole app (as the reader is), no view's help is on screen.
    Navigator.of(tester.element(find.byType(AppShell)), rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('over all'))));
    await tester.pump(const Duration(seconds: 1));
    expect(ViewHelp.current(), isNull);
    await _end(tester);
  });

  testWidgets('Ctrl + / - / 0 scale the UI, saved; from a page over the app too', (tester) async {
    final prefs = await _app(tester);
    await _key(tester, LogicalKeyboardKey.equal, control: true);
    expect(prefs.getDouble(kSettingUiScale), 1.1);
    expect(UIConstants.s(10), closeTo(11, 1e-9));
    await _key(tester, LogicalKeyboardKey.minus, control: true);
    await _key(tester, LogicalKeyboardKey.minus, control: true);
    expect(prefs.getDouble(kSettingUiScale), 0.9);
    // A page on the root navigator (as the reader is) still gets them.
    Navigator.of(tester.element(find.byType(AppShell)), rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => const Focus(autofocus: true, child: Scaffold(body: Text('over all')))));
    await tester.pump(const Duration(seconds: 1));
    await _key(tester, LogicalKeyboardKey.digit0, control: true);
    expect(prefs.getDouble(kSettingUiScale), kUiScaleDefault);
    await _end(tester);
  });

  testWidgets('a saved scale applies at start; Settings has the same steps (no reset: 100 % is plain)', (tester) async {
    final prefs = await _app(tester, prefs: {kSettingUiScale: 1.5, kSettingLastNavIndex: kSettingsSection});
    expect(UIConstants.s(10), closeTo(15, 1e-9));
    expect(find.text('150 %'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ui-scale-up')));
    await tester.pump();
    expect(prefs.getDouble(kSettingUiScale), 1.6);
    expect(find.text('160 %'), findsOneWidget);
    expect(find.byKey(const ValueKey('ui-scale-reset')), findsNothing);
    await _end(tester);
  });

  testWidgets('Settings > Library > Allow non-comic downloads is saved, off by default (Python)', (tester) async {
    final prefs = await _app(tester, prefs: {kSettingLastNavIndex: kSettingsSection});
    final toggle = find.byKey(const ValueKey('setting-allow-non-comics'));
    await tester.ensureVisible(toggle);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pump();
    expect(prefs.getBool(kSettingAllowNonComics), isTrue);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await _end(tester);
  });

  testWidgets('Settings > Debug > Input diagnostics opens its screen', (tester) async {
    await _app(tester, prefs: {kSettingLastNavIndex: kSettingsSection});
    await _debugPage(tester);
    final entry = find.byKey(const ValueKey('setting-input-diagnostics'));
    await tester.ensureVisible(entry);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(entry);
    // The route's animation starts on the next frame.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(InputDiagnosticsScreen), findsOneWidget);
    await _end(tester);
  });

  testWidgets('Settings > Debug > View recent log opens the log', (tester) async {
    final dir = Directory.systemTemp.createTempSync('cc_settings_log');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/$kLogFile').writeAsStringSync('a logged line');
    await _app(tester, prefs: {kSettingLastNavIndex: kSettingsSection}, dataDir: dir.path);
    await _debugPage(tester);
    final entry = find.byKey(const ValueKey('setting-debug-log'));
    await tester.ensureVisible(entry);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(entry);
    // The log is read from disk: real time for the file, frames between.
    for (var i = 0; i < 10 && find.text(kDebugLogsTitle).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(kDebugLogsTitle), findsOneWidget);
    expect(find.text('a logged line'), findsOneWidget);
    await _end(tester);
  });

  testWidgets("a Settings page: the platform's back icon (iOS: its chevron); Esc back to the list, wherever the focus is",
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await _app(tester, prefs: {kSettingLastNavIndex: kSettingsSection});
    await _debugPage(tester);
    final back = find.byKey(const ValueKey('settings-back'));
    expect(getIconData('back'), Icons.arrow_back_ios_new_rounded);
    expect(find.descendant(of: back, matching: find.byIcon(Icons.arrow_back_ios_new_rounded)), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus(); // out of the page, as after a click elsewhere
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 500));
    expect(back, findsNothing, reason: 'back on the list');
    expect(find.byKey(const ValueKey('setting-debug')), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
    await _end(tester);
  });

  testWidgets('Settings > Debug > Show zoom level in reader is saved, off by default', (tester) async {
    final prefs = await _app(tester, prefs: {kSettingLastNavIndex: kSettingsSection});
    await _debugPage(tester);
    final toggle = find.byKey(const ValueKey('setting-debug-zoom'));
    await tester.ensureVisible(toggle);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pump();
    expect(prefs.getBool(kSettingDebugZoomLevel), isTrue);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await _end(tester);
  });

  testWidgets('a scale change rebuilds widgets that do not watch the setting', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    addTearDown(() => UIConstants.setScaleFactor(kUiScaleDefault));
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
    addTearDown(container.dispose);
    // The same child both times: only UiScaleKeys' rebuild resizes it.
    final child = Center(child: Builder(builder: (_) => SizedBox(key: const ValueKey('box'), width: UIConstants.s(100))));
    Widget app(double scale) => UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: UiScaleKeys(scale: scale, child: child),
          ),
        );
    await tester.pumpWidget(app(1));
    expect(tester.getSize(find.byKey(const ValueKey('box'))).width, 100);
    UIConstants.setScaleFactor(2);
    await tester.pumpWidget(app(2));
    expect(tester.getSize(find.byKey(const ValueKey('box'))).width, 200);
  });

  testWidgets('letter shortcuts stand aside while typing in a text field', (tester) async {
    var shown = 0;
    final field = FocusNode(), other = FocusNode();
    addTearDown(field.dispose);
    addTearDown(other.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Shortcuts(
        shortcuts: const {SingleActivator(LogicalKeyboardKey.keyH): ShowHelpIntent()},
        child: Actions(
          actions: {ShowHelpIntent: NotWhileTypingAction<ShowHelpIntent>(onInvoke: (_) => shown++)},
          child: Material(
              child: Column(children: [TextField(focusNode: field), Focus(focusNode: other, child: const Text('x'))])),
        ),
      ),
    ));
    await tester.showKeyboard(find.byType(TextField));
    expect(typingInTextField, isTrue);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyH), isFalse, reason: 'left for the field');
    expect(shown, 0);
    other.requestFocus();
    await tester.pump();
    expect(typingInTextField, isFalse);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.keyH), isTrue);
    expect(shown, 1);
  });

  testWidgets('Esc and F5 go to the view on screen: the top page of its navigator (Esc also over the whole app); a dialog takes Esc', (tester) async {
    final calls = <String>[];
    final appNavigator = GlobalKey<NavigatorState>();
    final tabNavigator = GlobalKey<NavigatorState>();
    Widget view(String name) => ViewHelp(
          title: name,
          onBack: () => calls.add('$name back'),
          onRefresh: () => calls.add('$name refresh'),
          child: Text(name),
        );
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        navigatorKey: appNavigator,
        builder: (context, child) => AppKeys(navigatorKey: appNavigator, child: child!),
        // A tab's own navigator inside the app's, as the shell has.
        home: Navigator(
          key: tabNavigator,
          onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => view('list')),
        ),
      ),
    ));
    await _key(tester, LogicalKeyboardKey.escape);
    await _key(tester, LogicalKeyboardKey.f5);
    expect(calls, ['list back', 'list refresh']);

    tabNavigator.currentState!.push(MaterialPageRoute(builder: (_) => view('page')));
    await tester.pumpAndSettle();
    calls.clear();
    await _key(tester, LogicalKeyboardKey.escape);
    await _key(tester, LogicalKeyboardKey.f5);
    expect(calls, ['page back', 'page refresh']);

    // A page over the whole app (as the TV setup screen): Esc is its Back;
    // the shell's other keys rest.
    appNavigator.currentState!.push(MaterialPageRoute(builder: (_) => view('over app')));
    await tester.pumpAndSettle();
    calls.clear();
    await _key(tester, LogicalKeyboardKey.escape);
    await _key(tester, LogicalKeyboardKey.f5);
    expect(calls, ['over app back']);

    showDialog<void>(context: appNavigator.currentContext!, builder: (_) => const AlertDialog(content: Text('dialog')));
    await tester.pumpAndSettle();
    calls.clear();
    await _key(tester, LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsNothing, reason: 'Esc closed the dialog');
    expect(calls, isEmpty, reason: 'and nothing else');
  });

  test('the common help names F5 as a refresh', () {
    final rows = [for (final (_, keys) in commonHelpSections(en, windowed: true)) ...keys];
    expect(rows, contains(('F5', 'Refresh the current view')));
  });
}
