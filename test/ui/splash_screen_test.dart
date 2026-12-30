// The launch animation plays (Touch and TV modes), then the app fades in; a
// tap or key skips it. In Desktop mode the app starts straight away.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/splash_screen.dart';
import 'package:material_ui/material_ui.dart';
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
  testWidgets('plays to its last frame, holds it, then the app, however late the GIF starts', (tester) async {
    await _pump(tester);
    expect(find.byKey(const ValueKey('splash')), findsOneWidget);
    // A slow launch: the GIF not yet decoded (no frames shown) well past
    // its length.
    await tester.pump(kSplashLength * 2);
    expect(find.text('the app'), findsNothing, reason: 'not before the GIF has played');
    // The GIF plays (decoded for real), frame by frame.
    final stream = const AssetImage(kSplashAsset).resolve(createLocalImageConfiguration(tester.element(find.byType(Image))));
    var shown = 0;
    final listener = ImageStreamListener((image, _) {
      image.dispose();
      shown++;
    });
    stream.addListener(listener);
    addTearDown(() => stream.removeListener(listener));
    for (var i = 0; i < 400 && shown < kSplashFrames; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(shown, kSplashFrames);
    expect(find.text('the app'), findsNothing, reason: 'the last frame held first');
    await tester.pump(kSplashHold);
    await tester.pumpAndSettle(); // the fade, and the splash leaving
    expect(find.text('the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('splash')), findsNothing);
  });

  testWidgets('a GIF that never plays: the app anyway, after a while', (tester) async {
    await _pump(tester);
    await tester.pump(kSplashGiveUp - const Duration(milliseconds: 100));
    expect(find.text('the app'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('the app'), findsOneWidget);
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

  testWidgets('a tap skips it: the app at once, no fade', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('splash')));
    await tester.pump();
    expect(find.text('the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('splash')), findsNothing);
  });

  testWidgets('TV mode plays it too; Enter (a remote\'s Select) skips it', (tester) async {
    await _pump(tester, mode: 'tv');
    expect(find.byKey(const ValueKey('splash')), findsOneWidget);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text('the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('splash')), findsNothing);
  });

  testWidgets('a key skips it, at once', (tester) async {
    await _pump(tester);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('splash')), findsNothing);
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
      await tester.pump();
      expect(find.byType(SplashAnimation), findsNothing, reason: '$clear: at once');
    }
  });
}
