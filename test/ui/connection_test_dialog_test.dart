// The Test Connection result dialog (Python ConnectionTestResultDialog).

import 'package:comiccatcher_flutter/data/feed/connection_test.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/components/connection_test_dialog.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final Map<String, Color> _colors = AppTheme.fromName('dark').colors;

Future<void> _show(WidgetTester tester, ConnectionTestResult r) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => showConnectionTestResult(context, r, _colors),
        child: const Text('go'),
      ),
    ),
  ));
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('success: green title, message, the generic icon when none was found; Got it closes', (tester) async {
    await _show(tester, const ConnectionTestResult(success: true, message: 'Connected successfully to x.'));
    final title = tester.widget<Text>(find.text('SUCCESS'));
    expect(title.style!.color, _colors['status_success']);
    expect(find.text('Connected successfully to x.'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is AppIcon && w.name == 'feeds'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('SUCCESS'), findsNothing);
  });

  testWidgets('failure: red CONNECTION FAILED', (tester) async {
    await _show(tester, const ConnectionTestResult(success: false, message: 'Server returned status 401'));
    expect(tester.widget<Text>(find.text('CONNECTION FAILED')).style!.color, _colors['status_danger']);
    expect(find.text('Server returned status 401'), findsOneWidget);
  });
}
