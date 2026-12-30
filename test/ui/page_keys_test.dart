// PageKeys in TV mode: where the focus starts on a page, and that it
// starts only once.

import 'package:comiccatcher_flutter/ui/keys/page_keys.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _nav = GlobalKey<NavigatorState>();

/// A page in TV mode, beside a button outside it (as the rail), rebuilt by
/// [rebuild]; its own button only once [rebuild] reaches [buttonFrom].
Future<void> _pump(WidgetTester tester, ValueNotifier<int> rebuild, FocusNode outside, {int buttonFrom = 0}) async {
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
  await tester.pumpWidget(MaterialApp(
    navigatorKey: _nav,
    home: Row(children: [
      TextButton(focusNode: outside, onPressed: () {}, child: const Text('rail')),
      Expanded(
        child: ValueListenableBuilder<int>(
          valueListenable: rebuild,
          builder: (_, n, __) => PageKeys(
            scroll: scroll,
            tv: true,
            child: SingleChildScrollView(
              controller: scroll,
              child: n < buttonFrom ? const Text('loading') : ElevatedButton(onPressed: () {}, child: Text('Read $n')),
            ),
          ),
        ),
      ),
    ]),
  ));
  await tester.pump();
}

bool _onPageButton() => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ElevatedButton>() != null;

void main() {
  late ValueNotifier<int> rebuild;
  late FocusNode outside, top;
  setUp(() {
    rebuild = ValueNotifier(0);
    outside = FocusNode(debugLabel: 'rail');
    top = FocusNode(debugLabel: 'the page above');
  });
  tearDown(() {
    rebuild.dispose();
    outside.dispose();
    top.dispose();
  });

  testWidgets('TV: the page starts on its first control; rebuilt after the focus has gone elsewhere (the rail), '
      'it leaves it there', (tester) async {
    await _pump(tester, rebuild, outside);
    expect(_onPageButton(), isTrue);
    outside.requestFocus();
    await tester.pump();
    rebuild.value++;
    await tester.pump();
    await tester.pump();
    expect(outside.hasPrimaryFocus, isTrue);
  });

  testWidgets('TV: a page still loading when another opens over it (the reader) takes no focus from up there',
      (tester) async {
    await _pump(tester, rebuild, outside, buttonFrom: 1);
    expect(_onPageButton(), isFalse, reason: 'nothing to start on yet');
    _nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => Focus(focusNode: top, autofocus: true, child: const SizedBox())));
    await tester.pumpAndSettle();
    expect(top.hasPrimaryFocus, isTrue);
    rebuild.value++; // the button comes, below
    await tester.pump();
    await tester.pump();
    expect(top.hasPrimaryFocus, isTrue);
    _nav.currentState!.pop();
    await tester.pumpAndSettle();
    rebuild.value++;
    await tester.pump();
    await tester.pump();
    expect(_onPageButton(), isTrue, reason: 'on top again, it starts');
  });

  testWidgets("TV: Select on a focused control is the control's, not the page's own Select key", (tester) async {
    var pressed = 0, pageSelect = 0;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: PageKeys(
        scroll: scroll,
        tv: true,
        keys: {LogicalKeyboardKey.select: () => pageSelect++},
        child: SingleChildScrollView(
          controller: scroll,
          child: ElevatedButton(onPressed: () => pressed++, child: const Text('Download')),
        ),
      ),
    ));
    await tester.pump();
    expect(_onPageButton(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(pressed, 1);
    expect(pageSelect, 0);
  });

}
