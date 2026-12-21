// Pages opened inside a tab survive the shell switching between its
// desktop (side rail) and mobile (bottom bar) layouts, as when a window is
// resized or a phone rotated across the breakpoint.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/ui/screens/feeds_tab.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final (from, to) in [(kDesktopBreakpoint + 200, kDesktopBreakpoint - 200), (kDesktopBreakpoint - 200, kDesktopBreakpoint + 200)]) {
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
}
