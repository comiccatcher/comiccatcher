// The launch animation plays (Touch and TV modes), then the app fades in; a
// tap or key skips it. In Desktop mode the app starts straight away.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester tester, {String mode = 'touch', bool? animation}) async {
  SharedPreferences.setMockInitialValues({kSettingAppMode: mode, kSettingStartupAnimation: ?animation});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const MaterialApp(home: SplashGate(child: Text('the app'))),
  ));
}

void main() {
  testWidgets('plays for its length, then the app', (tester) async {
    await _pump(tester);
    expect(find.byKey(const ValueKey('splash')), findsOneWidget);
    expect(find.text('the app'), findsNothing);
    await tester.pump(kSplashLength - const Duration(milliseconds: 100));
    expect(find.text('the app'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle(); // the fade, and the splash leaving
    expect(find.text('the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('splash')), findsNothing);
  });

  testWidgets('Desktop mode plays it too (on by default everywhere)', (tester) async {
    await _pump(tester, mode: 'desktop');
    expect(find.byKey(const ValueKey('splash')), findsOneWidget);
  });

  testWidgets('Startup Animation off: straight into the app', (tester) async {
    await _pump(tester, animation: false);
    expect(find.text('the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('splash')), findsNothing);
  });

  testWidgets('a tap skips it', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('splash')));
    await tester.pump();
    await tester.pump(kSplashFade);
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('TV mode plays it too; Enter (a remote\'s Select) skips it', (tester) async {
    await _pump(tester, mode: 'tv');
    expect(find.byKey(const ValueKey('splash')), findsOneWidget);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(kSplashFade);
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('a key skips it', (tester) async {
    await _pump(tester);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump(kSplashFade);
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('showSplashAnimation plays over the screen until a tap or key; again on request', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        home: Builder(builder: (context) => TextButton(onPressed: () => showSplashAnimation(context), child: const Text('about'))),
      ),
    ));
    for (final clear in ['tap', 'key']) {
      await tester.tap(find.text('about'));
      await tester.pumpAndSettle(); // fade in (the GIF is still)
      await tester.pump(kSplashLength * 2);
      await tester.pumpAndSettle();
      expect(find.byType(SplashAnimation), findsOneWidget, reason: 'stays after its length ($clear)');
      if (clear == 'tap') {
        await tester.tap(find.byType(SplashAnimation));
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
      expect(find.byType(SplashAnimation), findsNothing, reason: clear);
    }
  });
}
