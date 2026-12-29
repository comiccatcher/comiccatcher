import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:comiccatcher_flutter/ui/style/ui_constants.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:comiccatcher_flutter/data/providers.dart' show kDefaultTheme;

import 'support/l10n.dart';

void main() {
  group('UIConstants Scaling Tests', () {
    test('Calculates scaled dimensions correctly based on scale factor', () {
      UIConstants.setScaleFactor(1.0);
      expect(UIConstants.headerHeight, equals(50.0));
      expect(UIConstants.s(10.0), equals(10.0));

      UIConstants.setScaleFactor(1.5);
      expect(UIConstants.headerHeight, equals(75.0));
      expect(UIConstants.s(10.0), equals(15.0));

      // Reset
      UIConstants.setScaleFactor(1.0);
    });
  });

  group('ThemeManager Colors & Parser Tests', () {
    test('Correctly parses normal hex and rgba colors', () {
      final lightTheme = AppTheme.fromName('light');
      expect(lightTheme.colors['bg_main'], equals(const Color(0xfff5f6f8)));
      expect(lightTheme.colors['bg_header'], equals(const Color(0xffffffff)));

      // brand_subtle is rgba(0, 75, 176, 40)
      // 40 alpha is the opacity value, which is parsed into transparency.
      final brandSubtle = lightTheme.colors['brand_subtle']!;
      expect(brandSubtle.red, equals(0));
      expect(brandSubtle.green, equals(75));
      expect(brandSubtle.blue, equals(176));
      expect(brandSubtle.alpha, equals(40));

      final darkTheme = AppTheme.fromName('dark');
      expect(darkTheme.colors['bg_main'], equals(const Color(0xff1e1e1e)));
    });

    test('Maps SVG names to Material icons correctly', () {
      expect(getIconData('home'), equals(Icons.home));
      expect(getIconData('settings'), equals(Icons.settings));
      expect(getIconData('feeds'), equals(Icons.rss_feed));
      expect(getIconData('download'), equals(Icons.file_download));
      expect(getIconData('unknown_icon_name'), equals(Icons.help));
    });

    test('Generates valid ThemeData', () {
      final theme = AppTheme.fromName('dark');
      final data = theme.toThemeData();
      expect(data.brightness, equals(Brightness.dark));
      expect(data.scaffoldBackgroundColor, equals(const Color(0xff1e1e1e)));
    });
  });

  test('every theme has the reader colours, with Python base_reader values by default', () {
    for (final name in kThemeColorHexes.keys) {
      final c = AppTheme.fromName(name).colors;
      for (final key in kReaderColorHexes.keys) {
        expect(c[key], isNotNull, reason: '$name lacks $key');
      }
      expect(c['reader_overlay_bg'], const Color.fromARGB(160, 0, 0, 0), reason: name);
      expect(c['reader_popup_bg'], const Color.fromARGB(230, 0, 0, 0), reason: name);
      expect(c['reader_popup_border'], const Color(0xFF555555), reason: name);
      expect(c['reader_overlay_subtitle'], const Color(0xFFBBBBBB), reason: name);
      expect(c['reader_page_bg'], const Color(0xFF000000), reason: name);
    }
  });

  test("the app's own first (the default), named for it", () {
    expect(kThemeColorHexes.keys.take(2), ['teal', 'light_teal']);
    expect(kDefaultTheme, 'teal');
    expect([themeLabel(en, 'teal'), themeLabel(en, 'light_teal')], ['ComicCatcher Dark', 'ComicCatcher Light']);
  });

  test('every theme has a label of its own; the servers by their names', () {
    final names = [for (final theme in kThemeColorHexes.keys) themeLabel(en, theme)];
    expect(names.toSet(), hasLength(kThemeColorHexes.length), reason: 'each its own: $names');
    for (final theme in kThemeColorHexes.keys) {
      expect(themeLabel(en, theme), isNot(theme), reason: '$theme has a name');
    }
    expect(themeLabel(en, 'oled'), 'Black');
    expect(themeLabel(en, 'light_blue'), 'Blue Light');
    expect(themeLabel(lookupAppLocalizations(const Locale('fr')), 'kavita'), 'Kavita', reason: 'not translated');
  });

  test('Dark Teal is dark, on the icon teal and cream', () {
    final t = AppTheme.fromName('teal');
    expect(t.toThemeData().brightness, Brightness.dark);
    expect(t.colors['bg_item_selected'], const Color(0xff0a667f));
    expect(t.colors['content_primary'], const Color(0xfff5f2d3));
  });

  test('Light Teal is light, the icon teal its accent', () {
    final t = AppTheme.fromName('light_teal');
    expect(t.toThemeData().brightness, Brightness.light);
    expect(t.colors['brand_primary'], const Color(0xff0a667f));
  });

  test('TV: a focused button is ringed and a focused row filled, in the accent; not off TV', () {
    final t = AppTheme.fromName('teal');
    final accent = t.colors['brand_primary']!;
    final tv = t.toThemeData(tv: true);
    final side = tv.iconButtonTheme.style!.side!;
    expect(side.resolve({WidgetState.focused})?.color, accent);
    expect(side.resolve({}), isNull, reason: 'only when focused');
    expect(tv.focusColor, accent.withValues(alpha: kTvFocusFillOpacity));

    final desktop = t.toThemeData();
    expect(desktop.iconButtonTheme.style, isNull);
    expect(desktop.focusColor, isNot(tv.focusColor));
  });

  test('Dark Teal is the default, and stands in for an unknown theme', () {
    expect(kDefaultTheme, 'teal');
    expect(AppTheme.fromName('gone').colors, AppTheme.fromName('teal').colors);
  });
}
