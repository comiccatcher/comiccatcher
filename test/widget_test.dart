import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:comiccatcher_flutter/main.dart';
import 'package:comiccatcher_flutter/data/providers.dart';

void main() {
  testWidgets('AppShell layout responsive test', (WidgetTester tester) async {
    // Set up mock SharedPreferences
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // 1. Simulate Desktop Width (800px)
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const ComicCatcherApp(),
      ),
    );

    // Verify NavigationRail is found (since width is 800)
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // 2. Simulate Mobile Width (400px)
    tester.view.physicalSize = const Size(400, 600);
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const ComicCatcherApp(),
      ),
    );
    await tester.pump();

    // Verify NavigationBar is found (since width is 400)
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // Reset physical size
    tester.view.resetPhysicalSize();
  });
}
