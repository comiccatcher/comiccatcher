import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/tab_navigator.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart' show navIndexProvider;
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets("the system back goes back in the tab shown, and only there", (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final keys = [GlobalKey<NavigatorState>(), GlobalKey<NavigatorState>()];
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      navIndexProvider.overrideWith((ref) => kLibrarySection),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) => IndexedStack(index: ref.watch(navIndexProvider), children: [
            for (final (i, section) in [kLibrarySection, kCatalogsSection].indexed)
              TabNavigator(section: section, navigatorKey: keys[i], first: (_) => Text('first $i')),
          ]),
        ),
      ),
    ));
    for (final (i, key) in keys.indexed) {
      key.currentState!.push(MaterialPageRoute(builder: (_) => Text('second $i')));
    }
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(keys[0].currentState!.canPop(), isFalse, reason: 'the tab shown went back');
    expect(keys[1].currentState!.canPop(), isTrue, reason: 'the other tab kept its page');

    container.read(navIndexProvider.notifier).state = kCatalogsSection;
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(keys[1].currentState!.canPop(), isFalse);
  });

  // Android's back gesture, as the engine sends it: start, then commit.
  Future<void> gesture(WidgetTester tester) async {
    Future<void> send(String method, [Object? args]) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.backGesture.name, SystemChannels.backGesture.codec.encodeMethodCall(MethodCall(method, args)), (_) {});
    await send('startBackGesture', {'touchOffset': [5.0, 300.0], 'progress': 0.0, 'swipeEdge': 0});
    await tester.pump();
    await send('commitBackGesture');
    await tester.pumpAndSettle();
  }

  /// Two tabs, Catalogs shown, each with a second page; the app's theme
  /// (its page transitions).
  Future<List<GlobalKey<NavigatorState>>> twoTabs(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final keys = [GlobalKey<NavigatorState>(), GlobalKey<NavigatorState>()];
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      navIndexProvider.overrideWith((ref) => kLibrarySection),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.fromName('dark').toThemeData(),
        home: Consumer(
          builder: (context, ref, _) => IndexedStack(index: ref.watch(navIndexProvider), children: [
            for (final (i, section) in [kLibrarySection, kCatalogsSection].indexed)
              TabNavigator(section: section, navigatorKey: keys[i], first: (_) => Text('first $i')),
          ]),
        ),
      ),
    ));
    for (final (i, key) in keys.indexed) {
      key.currentState!.push(MaterialPageRoute(builder: (_) => Text('second $i')));
    }
    await tester.pumpAndSettle();
    return keys;
  }

  group("Android's back gesture (predictive back)", () {
    testWidgets('over the reader (a top-level page): closes only it', (tester) async {
      final keys = await twoTabs(tester);
      Navigator.of(tester.element(find.text('second 0')), rootNavigator: true)
          .push(MaterialPageRoute(builder: (_) => const Text('reader')));
      await tester.pumpAndSettle();
      await gesture(tester);
      expect(find.text('reader'), findsNothing);
      expect(find.text('second 0'), findsOneWidget, reason: 'back from the reader lands on the details');
      expect(keys[1].currentState!.canPop(), isTrue);
    });

    testWidgets('in a tab: back a page there, the hidden tab kept', (tester) async {
      final keys = await twoTabs(tester);
      await gesture(tester);
      expect(keys[0].currentState!.canPop(), isFalse);
      expect(keys[1].currentState!.canPop(), isTrue, reason: 'the hidden tab kept its page');
    });

    testWidgets('over a dialog: closes only the dialog', (tester) async {
      final keys = await twoTabs(tester);
      showDialog<void>(context: tester.element(find.text('second 0')), builder: (_) => const AlertDialog(content: Text('dialog')));
      await tester.pumpAndSettle();
      await gesture(tester);
      expect(find.text('dialog'), findsNothing);
      expect(keys[0].currentState!.canPop(), isTrue, reason: 'the page behind it stays');
    });
  });
}
