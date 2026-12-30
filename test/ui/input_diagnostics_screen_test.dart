// Settings > Debug > Input diagnostics: each kind of pointer event is
// logged as it arrives, with the gesture readout.

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/screens/input_diagnostics_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const MaterialApp(home: InputDiagnosticsScreen()),
  ));
}

List<String> _log(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: find.byKey(const ValueKey('diagnostics-log')), matching: find.byType(Text)))
    .map((t) => t.data!)
    .toList();

String _readout(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('diagnostics-readout'))).data!;

void main() {
  testWidgets('a trackpad gesture: start, pan/zoom updates with totals, end; the readout follows', (tester) async {
    await _pump(tester);
    final at = tester.getCenter(find.byKey(const ValueKey('diagnostics-area')));
    final pad = TestPointer(1, PointerDeviceKind.trackpad);
    await tester.sendEventToBinding(pad.panZoomStart(at));
    await tester.sendEventToBinding(pad.panZoomUpdate(at, pan: const Offset(10, 0), scale: 1.25));
    await tester.sendEventToBinding(pad.panZoomEnd());
    await tester.pump();
    final log = _log(tester);
    expect(log[2], contains('pan/zoom start · trackpad'));
    expect(log[1], allOf(contains('pan/zoom · trackpad'), contains('total 10.0, 0.0'), contains('× 1.250')));
    expect(log[0], contains('pan/zoom end · trackpad'));
    expect(_readout(tester), allOf(contains('pan 10.0, 0.0'), contains('zoom × 1.250')));
    expect(find.text('pan/zoom · trackpad: 1'), findsOneWidget);
  });

  testWidgets('a mouse wheel step and a touch are told apart', (tester) async {
    await _pump(tester);
    final at = tester.getCenter(find.byKey(const ValueKey('diagnostics-area')));
    final mouse = TestPointer(2, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(at));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 53.5)));
    final finger = await tester.startGesture(at);
    await finger.up();
    await tester.pump();
    final log = _log(tester);
    expect(log.any((l) => l.contains('scroll · mouse') && l.contains('Δ 0.0, 53.5')), isTrue);
    expect(log.any((l) => l.contains('down · touch')), isTrue);
    expect(log.any((l) => l.contains('up · touch')), isTrue);
  });

  testWidgets('Copy puts the log on the clipboard; Clear empties it', (tester) async {
    await _pump(tester);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final at = tester.getCenter(find.byKey(const ValueKey('diagnostics-area')));
    final finger = await tester.startGesture(at);
    await finger.up();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diagnostics-copy')));
    await tester.pump();
    expect(copied, allOf(contains(kInputDiagnosticsTitle), contains('down · touch')));
    await tester.tap(find.byKey(const ValueKey('diagnostics-clear')));
    await tester.pump();
    expect(_log(tester), isEmpty);
  });
}
