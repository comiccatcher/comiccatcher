import 'package:comiccatcher_flutter/data/providers.dart' show kDefaultTheme;
import 'package:comiccatcher_flutter/ui/components/section_header.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _entry = 'Do it';

Future<List<String>> _pump(WidgetTester tester, {List<Widget>? menu}) async {
  final log = <String>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SectionHeaderRow(
        title: 'Section',
        collapsed: false,
        colors: AppTheme.fromName(kDefaultTheme).colors,
        onToggle: () => log.add('toggle'),
        menuItems: menu ?? [MenuItemButton(onPressed: () => log.add('menu'), child: const Text(_entry))],
      ),
    ),
  ));
  return log;
}

void main() {
  testWidgets('a right-click opens the menu (not a toggle)', (tester) async {
    final log = await _pump(tester);
    await tester.tap(find.text('Section'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text(_entry), findsOneWidget);
    await tester.tap(find.text(_entry));
    await tester.pumpAndSettle();
    expect(log, ['menu']);
  });

  testWidgets('a long press opens it too (touch)', (tester) async {
    final log = await _pump(tester);
    await tester.longPress(find.text('Section'));
    await tester.pumpAndSettle();
    expect(find.text(_entry), findsOneWidget);
    expect(log, isEmpty, reason: 'no toggle');
  });

  testWidgets('with a menu, a tap still toggles', (tester) async {
    final log = await _pump(tester);
    await tester.tap(find.text('Section'));
    await tester.pumpAndSettle();
    expect(log, ['toggle']);
    expect(find.text(_entry), findsNothing);
  });

  testWidgets('a tap still toggles; without entries, no menu', (tester) async {
    final log = await _pump(tester, menu: const []);
    await tester.tap(find.text('Section'));
    await tester.pumpAndSettle();
    expect(log, ['toggle']);
    expect(find.byType(MenuAnchor), findsNothing);
  });
}
