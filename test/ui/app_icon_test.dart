// The icon SVGs are drawn in white: AppIcon tints them, by its own colour
// or else the surrounding icon colour, so they show on light themes too.

import 'dart:io';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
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

  for (final (platform, glyph) in [
    (TargetPlatform.iOS, Icons.arrow_back_ios_new_rounded),
    (TargetPlatform.macOS, Icons.arrow_back_ios_new_rounded),
    (TargetPlatform.android, Icons.arrow_back),
  ]) {
    testWidgets('back is the platform\'s back icon (${platform.name}), as the app bars draw it, tinted', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(const Directionality(
          textDirection: TextDirection.ltr,
          child: IconTheme(data: IconThemeData(color: Colors.red), child: AppIcon('back', size: 30))));
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, glyph);
      expect(icon.icon, getIconData('back'));
      expect(icon.color, Colors.red);
      expect(icon.size, 30);
      expect(find.byType(SvgPicture), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final (platform, glyph) in [
    (TargetPlatform.iOS, Icons.more_horiz),
    (TargetPlatform.macOS, Icons.more_horiz),
    (TargetPlatform.android, Icons.more_vert),
    (TargetPlatform.linux, Icons.more_vert),
  ]) {
    testWidgets("the menu's dots run across on Apple, down elsewhere (${platform.name}), as the app bars' More", (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: AppIcon('menu', size: 30)));
      expect(tester.widget<Icon>(find.byType(Icon)).icon, glyph);
      expect(getIconData('menu'), glyph, reason: 'the bars draw it from here');
      debugDefaultTargetPlatformOverride = null;
    });
  }

  test("every icon the app names has its SVG (or is drawn by platform)", () {
    final names = <String>{};
    for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final m in RegExp(r"AppIcon\(\s*'(\w+)'").allMatches(f.readAsStringSync())) {
        names.add(m.group(1)!);
      }
    }
    expect(names, containsAll(['settings', 'sliders', 'library', 'feeds']));
    for (final name in names.difference(kPlatformIcons)) {
      expect(File('assets/icons/$name.svg').existsSync(), isTrue, reason: name);
    }
  });

  for (final name in kThemeColorHexes.keys) {
    testWidgets('on the $name theme an untinted icon is the main text colour', (tester) async {
      final theme = AppTheme.fromName(name);
      await tester.pumpWidget(MaterialApp(theme: theme.toThemeData(), home: const Scaffold(body: AppIcon('home'))));
      expect(_filter(tester), ColorFilter.mode(theme.colors['content_primary']!, BlendMode.srcIn));
    });
  }

  testWidgets("without a size, the surrounding icon size (a rail's, a bar's), as an Icon; with none, 24", (tester) async {
    await tester.pumpWidget(const Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(data: IconThemeData(size: 48), child: Row(children: [AppIcon('home'), AppIcon('back')]))));
    expect(tester.getSize(find.byType(SvgPicture)), const Size(48, 48));
    expect(tester.widget<Icon>(find.byType(Icon)).size, 48);
    await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: Center(child: AppIcon('home'))));
    expect(tester.getSize(find.byType(SvgPicture)), const Size(kDefaultAppIconSize, kDefaultAppIconSize));
  });

}
