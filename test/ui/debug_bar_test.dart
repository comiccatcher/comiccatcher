// The debug bar: off unless Settings > Debug or --debug turns it on; the
// page's addresses with Copy; the log's last lines (Python's debug_bar).

import 'dart:io';

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/debug_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _page = 'https://example.test/opds/v2.0/s/1';
const _cover = 'https://example.test/opds/bin/c/7/cover.webp';

Future<void> _pump(WidgetTester tester, {bool setting = false, bool launched = false}) async {
  SharedPreferences.setMockInitialValues({kSettingDebugBar: setting});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      launchedWithDebugProvider.overrideWithValue(launched),
    ],
    child: const MaterialApp(
      home: Scaffold(
        body: DebugBar(position: 3, urls: [
          (label: kDebugBookLabel, url: _page),
          (label: kDebugCoverLabel, url: _cover),
        ]),
      ),
    ),
  ));
}

void main() {
  testWidgets('off by default', (tester) async {
    await _pump(tester);
    expect(find.byKey(const ValueKey('debug-bar')), findsNothing);
  });

  testWidgets('on with the setting, or when started with --debug', (tester) async {
    await _pump(tester, setting: true);
    expect(find.byKey(const ValueKey('debug-bar')), findsOneWidget);
    expect(find.text('[3]'), findsOneWidget);
    expect(find.text(_page), findsOneWidget);
    expect(find.text(_cover), findsOneWidget);

    await _pump(tester, launched: true);
    expect(find.byKey(const ValueKey('debug-bar')), findsOneWidget);
  });

  testWidgets("Copy puts the row's address on the clipboard", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _pump(tester, setting: true);
    await tester.tap(find.byKey(const ValueKey('debug-copy-1')));
    await tester.pump();
    expect(copied, _cover);
  });

  test("the log's last lines, oldest first; none without a log", () async {
    final dir = Directory.systemTemp.createTempSync('cc_debug_log');
    addTearDown(() => dir.deleteSync(recursive: true));
    final log = File('${dir.path}/comiccatcher.log')
      ..writeAsStringSync([for (var i = 1; i <= 300; i++) 'line $i'].join('\n'));
    final tail = (await readLogTail(log.path)).split('\n');
    expect(tail, hasLength(kDebugLogLines));
    expect(tail.first, 'line 101');
    expect(tail.last, 'line 300');
    expect(await readLogTail('${dir.path}/none.log'), '');
  });
}
