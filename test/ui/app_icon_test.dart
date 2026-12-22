// The icon SVGs are drawn in white: AppIcon tints them, by its own colour
// or else the surrounding icon colour, so they show on light themes too.

import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

ColorFilter? _filter(WidgetTester tester) => tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter;

void main() {
  testWidgets('without a colour it takes the icon theme colour', (tester) async {
    await tester.pumpWidget(const IconTheme(data: IconThemeData(color: Colors.red), child: AppIcon('home')));
    expect(_filter(tester), const ColorFilter.mode(Colors.red, BlendMode.srcIn));
  });

  testWidgets('its own colour wins', (tester) async {
    await tester.pumpWidget(
        const IconTheme(data: IconThemeData(color: Colors.red), child: AppIcon('home', color: Colors.blue)));
    expect(_filter(tester), const ColorFilter.mode(Colors.blue, BlendMode.srcIn));
  });

  for (final name in kThemeColorHexes.keys) {
    testWidgets('on the $name theme an untinted icon is the main text colour', (tester) async {
      final theme = AppTheme.fromName(name);
      await tester.pumpWidget(MaterialApp(theme: theme.toThemeData(), home: const Scaffold(body: AppIcon('home'))));
      expect(_filter(tester), ColorFilter.mode(theme.colors['content_primary']!, BlendMode.srcIn));
    });
  }
}
