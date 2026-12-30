// The toolbar pop-up panel: in TV mode its first control takes the D-pad
// as it opens.

import 'package:comiccatcher_flutter/core/platform/app_mode.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/adaptive_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _first = Key('first');

Future<void> _open(WidgetTester tester, AppMode mode) async {
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [appModeProvider.overrideWithValue(mode)],
    child: MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topRight,
          child: Builder(
            builder: (anchor) => IconButton(
              icon: const Icon(Icons.tune),
              onPressed: () => showAdaptivePanel<void>(
                anchor,
                builder: (_) => Column(children: [
                  TextButton(key: _first, onPressed: () {}, child: const Text('First')),
                  TextButton(onPressed: () {}, child: const Text('Second')),
                ]),
              ),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.byIcon(Icons.tune));
  await tester.pumpAndSettle();
}

bool _firstFocused(WidgetTester tester) =>
    Focus.of(tester.element(find.descendant(of: find.byKey(_first), matching: find.byType(Text)))).hasPrimaryFocus;

void main() {
  testWidgets("TV: the panel's first control has focus as it opens; the arrows go on from there", (tester) async {
    await _open(tester, AppMode.tv);
    expect(_firstFocused(tester), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_firstFocused(tester), isFalse, reason: 'on to the second');
  });

  testWidgets('off TV: nothing in it is focused (a click opened it)', (tester) async {
    await _open(tester, AppMode.desktop);
    expect(_firstFocused(tester), isFalse);
  });
}
