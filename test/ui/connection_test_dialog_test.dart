// The Test Connection result dialog (Python ConnectionTestResultDialog).

import 'package:comiccatcher_flutter/data/feed/connection_test.dart';
import 'package:comiccatcher_flutter/data/local/database.dart' show kFeedKindOpds12;
import 'package:comiccatcher_flutter/l10n/l10n.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/components/connection_test_dialog.dart';
import 'package:comiccatcher_flutter/ui/components/opds_badge.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/l10n.dart';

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
    await _show(tester, const ConnectionTestResult(url: 'http://catalog.example.test/opds', status: 200));
    final title = tester.widget<Text>(find.text('SUCCESS'));
    expect(title.style!.color, _colors['status_success']);
    expect(find.text('Connected successfully to http://catalog.example.test/opds.\nStatus Code: 200'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is AppIcon && w.name == 'feeds'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('SUCCESS'), findsNothing);
  });

  testWidgets('success: the kind of feed it answered with, as on the catalog list; none when not known', (tester) async {
    await _show(tester,
        const ConnectionTestResult(url: 'http://catalog.example.test/opds', status: 200, kind: kFeedKindOpds12));
    expect(find.text(en.catalogKindOpds12), findsOneWidget);
    expect(find.descendant(of: find.byType(OpdsBadge), matching: find.text('1.2')), findsOneWidget);
    expect(tester.widget<Text>(find.descendant(of: find.byType(OpdsBadge), matching: find.text('1.2'))).style!.color,
        _colors['content_secondary'], reason: "the theme's quiet colour, not black on white");
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await _show(tester, const ConnectionTestResult(url: 'http://catalog.example.test/opds', status: 200));
    expect(find.byType(OpdsBadge), findsNothing);
  });

  testWidgets('failure: red CONNECTION FAILED', (tester) async {
    await _show(tester, const ConnectionTestResult(url: 'http://catalog.example.test/opds', status: 401));
    expect(tester.widget<Text>(find.text('CONNECTION FAILED')).style!.color, _colors['status_danger']);
    expect(find.text('Server returned status 401'), findsOneWidget);
  });

  test("the message, in the language: connected, an error status (Cloudflare's check says why), no answer", () {
    const url = 'http://catalog.example.test/opds';
    final fr = lookupAppLocalizations(const Locale('fr'));
    for (final l in [en, fr]) {
      expect(connectionTestMessage(l, const ConnectionTestResult(url: url, status: 200)), l.connectionConnected(url, 200));
      expect(connectionTestMessage(l, const ConnectionTestResult(url: url, status: 404)), l.connectionStatus(404));
      expect(connectionTestMessage(l, const ConnectionTestResult(url: url, status: 403, cloudflare: true)),
          '${l.connectionStatus(403)}\n\n${l.connectionCloudflare}');
      expect(connectionTestMessage(l, const ConnectionTestResult(url: url, error: 'Connection refused')),
          l.connectionError('Connection refused'));
    }
    expect(connectionTestMessage(en, const ConnectionTestResult(url: url, status: 200, debugNote: 'Icon found via: None')),
        endsWith('\n\nIcon found via: None'), reason: "the developers' note, as it is");
  });
}
