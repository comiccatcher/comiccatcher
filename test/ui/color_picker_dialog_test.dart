// The colour chooser (the reader's Custom Color...).

import 'package:comiccatcher_flutter/core/reader/page_background.dart';
import 'package:comiccatcher_flutter/ui/components/color_picker_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_harness.dart';

Future<Future<Rgb?>> _ask(WidgetTester tester, Rgb initial) async {
  late Future<Rgb?> result;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => result = showColorPickerDialog(context, initial: initial, colors: kTestColors),
        child: const Text('ask'),
      ),
    ),
  ));
  await tester.tap(find.text('ask'));
  await tester.pumpAndSettle();
  return result;
}

String _hex(WidgetTester t) => t.widget<TextField>(find.byKey(const ValueKey('color-hex'))).controller!.text;

void main() {
  testWidgets('starts from the colour given; a slider moves the hex and the preview', (tester) async {
    final result = await _ask(tester, (r: 0x10, g: 0x20, b: 0x30));
    expect(_hex(tester), '#102030');
    final red = find.byKey(const ValueKey('channel-R'));
    await tester.tapAt(tester.getTopRight(red) + const Offset(-24, 12)); // near the right end
    await tester.pump();
    final r = int.parse(_hex(tester).substring(1, 3), radix: 16);
    expect(r, greaterThan(0xe0));
    final preview = tester.widget<Container>(find.byKey(const ValueKey('color-preview'))).decoration! as BoxDecoration;
    expect((preview.color!.r * 255).round(), r);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await result, (r: r, g: 0x20, b: 0x30));
  });

  testWidgets('a typed hex moves the sliders; Cancel gives nothing', (tester) async {
    final result = await _ask(tester, kBlack);
    await tester.enterText(find.byKey(const ValueKey('color-hex')), '#80ff00');
    await tester.pump();
    expect(tester.widget<Slider>(find.byKey(const ValueKey('channel-G'))).value, 255);
    expect(tester.widget<Slider>(find.byKey(const ValueKey('channel-R'))).value, 128);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });
}
