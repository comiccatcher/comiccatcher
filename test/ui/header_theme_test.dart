// The top bars are smaller in the compact (phone) layout; wider layouts
// keep Flutter's AppBar defaults.

import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/style/header_theme.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => HeaderTheme(child: child!),
    home: Builder(
      builder: (context) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text('Library', style: TextStyle(fontSize: headerTitleSize(context))),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: () {}),
            IconButton(icon: const AppIcon('select'), onPressed: () {}),
          ],
        ),
      ),
    ),
  ));
}

void main() {
  testWidgets('compact: a shorter bar, a narrower back slot, smaller title and icons', (tester) async {
    await _pump(tester, 400);
    expect(tester.getSize(find.byType(AppBar)).height, kCompactHeaderHeight);
    expect(tester.widget<Text>(find.text('Library')).style?.fontSize, kCompactHeaderTitleSize);
    expect(tester.getSize(find.byIcon(Icons.refresh)).width, kCompactHeaderIconSize);
    expect(tester.getSize(find.byType(BackButtonIcon)).width, kCompactHeaderIconSize);
    // The title starts right after the narrower back slot.
    expect(tester.getTopLeft(find.text('Library')).dx, kCompactHeaderLeadingWidth + kCompactHeaderTitleSpacing);
  });

  testWidgets('wider: the AppBar defaults', (tester) async {
    await _pump(tester, 1200);
    expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight);
    expect(tester.widget<Text>(find.text('Library')).style?.fontSize, kHeaderTitleSize);
    expect(tester.getSize(find.byIcon(Icons.refresh)).width, 24);
  });

  testWidgets('wider, at a larger UI scale (TV mode on a big screen, or Ctrl +): the bar, its title and its icons '
      'all scaled (the title once overflowed a bar of the default height)', (tester) async {
    UIConstants.setScaleFactor(2.5);
    addTearDown(() => UIConstants.setScaleFactor(1));
    await _pump(tester, 2400);
    expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight * 2.5);
    expect(tester.widget<Text>(find.text('Library')).style?.fontSize, kHeaderTitleSize * 2.5);
    expect(tester.getSize(find.byIcon(Icons.refresh)).width, 24 * 2.5);
    expect(tester.getSize(find.byType(AppIcon)).width, 24 * 2.5, reason: 'an app icon given no size too');
  });

}
