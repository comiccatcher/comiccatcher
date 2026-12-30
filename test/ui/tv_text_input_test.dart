// TV: Android is told when a text field has the focus (for the
// Chromecast's keyboard).

import 'package:comiccatcher_flutter/ui/keys/tv_text_input.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('told as a text field takes the focus and as it goes elsewhere; once per change', (tester) async {
    final told = <bool>[];
    final button = FocusNode();
    addTearDown(button.dispose);
    await tester.pumpWidget(MaterialApp(
      home: TvTextInput(
        tell: told.add,
        child: Scaffold(
          body: Column(children: [
            const TextField(),
            TextButton(focusNode: button, onPressed: () {}, child: const Text('elsewhere')),
          ]),
        ),
      ),
    ));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(told, [true]);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(told, [true], reason: 'typing changes nothing');
    button.requestFocus();
    await tester.pump();
    expect(told, [true, false]);
  });
}
