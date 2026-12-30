// The detail page's pills look as Python's Badge.

import 'package:comiccatcher_flutter/ui/components/meta_badge.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _colors = {
  'bg_sidebar': Color(0xFF101010),
  'bg_item_hover': Color(0xFF202020),
  'layout_divider': Color(0xFF303030),
  'brand_primary': Color(0xFF0000FF),
  'content_primary': Color(0xFFEEEEEE),
  'content_secondary': Color(0xFF999999),
};

BoxDecoration _box(WidgetTester tester) => tester
    .widget<Container>(find.descendant(of: find.byType(MetaBadge), matching: find.byType(Container)))
    .decoration! as BoxDecoration;

Color? _text(WidgetTester tester) => tester.widget<Text>(find.byType(Text)).style!.color;

Future<void> _pump(WidgetTester tester, Widget badge) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: badge))));

void main() {
  testWidgets('a link: a rounded pill in the sidebar colour; under the mouse an accent edge', (tester) async {
    var taps = 0;
    await _pump(tester, MetaBadge('Saga', onTap: () => taps++, colors: _colors));
    expect(_box(tester).borderRadius, BorderRadius.circular(UIConstants.s(kBadgeRadius)));
    expect(_box(tester).color, _colors['bg_sidebar']);
    expect((_box(tester).border! as Border).top.color, _colors['layout_divider']);
    expect(_text(tester), _colors['content_primary']);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('Saga')));
    await tester.pump();
    expect(_box(tester).color, _colors['bg_item_hover']);
    expect((_box(tester).border! as Border).top.color, _colors['brand_primary']);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(_box(tester).color, _colors['bg_sidebar']);

    await tester.tap(find.text('Saga'));
    expect(taps, 1);
  });

  testWidgets('no link: a faint grey pill with secondary text, unchanged under the mouse', (tester) async {
    await _pump(tester, const MetaBadge('Drama', colors: _colors));
    expect(_box(tester).color, kStaticBadgeFill);
    expect((_box(tester).border! as Border).top.color, kStaticBadgeEdge);
    expect(_text(tester), _colors['content_secondary']);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('Drama')));
    await tester.pump();
    expect(_box(tester).color, kStaticBadgeFill);
  });
}
