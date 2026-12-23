import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/tab_navigator.dart';
import 'package:comiccatcher_flutter/ui/screens/app_shell.dart' show navIndexProvider;
import 'package:comiccatcher_flutter/ui/window_title.dart';
import 'package:flutter/material.dart';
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
      navIndexProvider.overrideWith((ref) => kCatalogsSection),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) => IndexedStack(index: ref.watch(navIndexProvider), children: [
            for (final (i, section) in [kCatalogsSection, kLibrarySection].indexed)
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

    container.read(navIndexProvider.notifier).state = kLibrarySection;
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(keys[1].currentState!.canPop(), isFalse);
  });
}
