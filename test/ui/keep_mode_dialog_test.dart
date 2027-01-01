// Leaving TV mode: keep the new interface, or go back to TV by itself.

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/keep_mode_dialog.dart';
import 'package:comiccatcher_flutter/ui/screens/settings_view.dart' show changeAppMode;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n.dart';

late ProviderContainer _container;

/// A button that changes the mode to [to], saved as [from] to start.
Future<void> _pump(WidgetTester tester, String from, AppMode? to) async {
  SharedPreferences.setMockInitialValues({kSettingAppMode: from});
  _container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
  ]);
  addTearDown(_container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: _container,
    child: MaterialApp(
      home: Scaffold(body: Builder(builder: (context) => TextButton(onPressed: () => changeAppMode(context, to), child: const Text('change')))),
    ),
  ));
  await tester.tap(find.text('change'));
  await tester.pumpAndSettle();
}

AppMode _mode() => _container.read(appModeProvider);

void main() {
  testWidgets('leaving TV: the new mode at once, asking to keep it; left alone, back to TV once the time is up',
      (tester) async {
    await _pump(tester, 'tv', AppMode.desktop);
    expect(_mode(), AppMode.desktop);
    expect(find.text(en.keepModeMessage(kKeepModeSeconds)), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(en.keepModeMessage(kKeepModeSeconds - 1)), findsOneWidget, reason: 'counting down');
    await tester.pump(const Duration(seconds: kKeepModeSeconds));
    await tester.pumpAndSettle();
    expect(find.byType(KeepModeDialog), findsNothing);
    expect(_mode(), AppMode.tv);
  });

  testWidgets('Keep keeps it', (tester) async {
    await _pump(tester, 'tv', AppMode.touch);
    await tester.tap(find.text(en.keepModeKeep));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: kKeepModeSeconds + 1));
    expect(_mode(), AppMode.touch);
  });

  testWidgets('Switch Back has the focus to start: Enter (a remote\'s Select) goes back to TV', (tester) async {
    await _pump(tester, 'tv', null); // automatic: desktop here
    expect(_mode(), AppMode.desktop);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_mode(), AppMode.tv);
    expect(_container.read(settingsProvider).appMode, 'tv', reason: 'the setting as it was');
  });

  testWidgets('a change that leaves TV mode alone, or not from TV: not asked', (tester) async {
    await _pump(tester, 'desktop', AppMode.touch);
    expect(find.byType(KeepModeDialog), findsNothing);
    expect(_mode(), AppMode.touch);
    await _pump(tester, 'desktop', AppMode.tv);
    expect(find.byType(KeepModeDialog), findsNothing);
    expect(_mode(), AppMode.tv);
  });
}
