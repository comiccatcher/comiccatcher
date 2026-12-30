import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/providers.dart';
import '../../l10n/l10n.dart';
import 'page_transitions.dart';
import 'ui_constants.dart';

/// The reader's colours, the same in every theme: the overlays sit over
/// the page, so they stay dark whatever the app theme. Python hard-codes
/// these in base_reader.py; here they are theme keys, so a theme can
/// override one by listing it after the spread.
/// The splash screen's colour: the app icon's teal, which its animation
/// (assets/splash.gif, tool/make_splash_gif.py) is drawn on. The same in
/// every theme, as the icon is.
const Map<String, String> kSplashColorHexes = {
  'splash_bg': '#0a667f',
};

const Map<String, String> kReaderColorHexes = {
  // Python overlay_qss and the reader background default.
  'reader_page_bg': '#000000',
  'reader_overlay_bg': 'rgba(0, 0, 0, 160)',
  'reader_overlay_text': '#ffffff',
  'reader_overlay_text_dim': 'rgba(255, 255, 255, 179)',
  'reader_overlay_subtitle': '#bbbbbb',
  'reader_scrubber_track': 'rgba(255, 255, 255, 77)',
  // Python ThumbnailSlider popup.
  'reader_popup_bg': 'rgba(0, 0, 0, 230)',
  'reader_popup_border': '#555555',
  // Python HelpPopover.
  'reader_help_shadow': 'rgba(0, 0, 0, 150)',
  'reader_help_key_bg': 'rgba(128, 128, 128, 40)',
};

// Theme color definitions matching theme_manager.py exactly
/// The themes' names as Settings shows them (port: views/settings.py,
/// theme_combo).
/// The app's own themes' short name: CoCa Dark, CoCa Light.
const String kAppThemeName = 'CoCa';

/// A theme's name ([name]: a kThemeColorHexes key); an unknown one as it is.
String themeLabel(AppLocalizations l, String name) => switch (name) {
      'light' => l.themeLight,
      'dark' => l.themeDark,
      'oled' => l.themeOled,
      'blue' => l.themeBlue,
      'light_blue' => l.themeLightBlue,
      'teal' => l.themeServerDark(kAppThemeName),
      'light_teal' => l.themeServerLight(kAppThemeName),
      // A project's own name, not translated (Dark and Light are).
      'codex' => 'Codex',
      'komga_dark' => l.themeServerDark('Komga'),
      'komga_light' => l.themeServerLight('Komga'),
      'kavita' => 'Kavita',
      'stump_dark' => l.themeServerDark('Stump'),
      'stump_light' => l.themeServerLight('Stump'),
      _ => name,
    };

/// The dark themes (the rest are light).
const Set<String> kDarkThemes = {'dark', 'oled', 'blue', 'teal', 'codex', 'komga_dark', 'kavita', 'stump_dark'};

const Map<String, Map<String, String>> kThemeColorHexes = {
  // The app's own (first; the default): the icon's teal.
  // Not in Python: dark teal around the app icon's colours (its teal
  // #0a667f, selected; its cream #f5f2d3, the text).
  'teal': {
    'bg_main': '#0b2b34',
    'bg_sidebar': '#0e3640',
    'bg_header': '#0d313a',
    'bg_item_hover': '#164a56',
    'bg_item_selected': '#0a667f',
    'content_primary': '#f5f2d3',
    'content_secondary': '#9dbdc3',
    'text_selected': '#ffffff',
    'text_on_accent': '#0b2b34',
    'brand_primary': '#4cc3d6',
    'brand_subtle': 'rgba(76, 195, 214, 40)',
    'layout_divider': '#1c4a55',
    'card_bg': '#0e3640',
    'card_border': '#1f5260',
    'status_danger': '#ef5350',
    'status_success': '#66bb6a',
    'status_favorite': '#ffca28',
    'bg_reader': '#0e3640',
    'text_reader': '#f5f2d3',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // Not in Python: Dark Teal's light partner, on pale teal; the icon's
  // teal #0a667f is the accent.
  'light_teal': {
    'bg_main': '#f3f8f7',
    'bg_sidebar': '#e3eff0',
    'bg_header': '#ffffff',
    'bg_item_hover': '#d9eaed',
    'bg_item_selected': '#cbe5ea',
    'content_primary': '#12343c',
    'content_secondary': '#4c6d74',
    'text_selected': '#074e61',
    'text_on_accent': '#ffffff',
    'brand_primary': '#0a667f',
    'brand_subtle': 'rgba(10, 102, 127, 40)',
    'layout_divider': '#c5dadd',
    'card_bg': '#ffffff',
    'card_border': '#c9dde0',
    'status_danger': '#d32f2f',
    'status_success': '#2e7d32',
    'status_favorite': '#d4a106',
    'bg_reader': '#ffffff',
    'text_reader': '#12343c',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  'light': {
    'bg_main': '#f5f6f8',
    'bg_sidebar': '#e8ecf0',
    'bg_header': '#ffffff',
    'bg_item_hover': '#dde3ea',
    'bg_item_selected': '#c8ddf8',
    'content_primary': '#1a1d21',
    'content_secondary': '#5a6270',
    'text_selected': '#004bb0',
    'text_on_accent': '#ffffff',
    'brand_primary': '#004bb0',
    'brand_subtle': 'rgba(0, 75, 176, 40)',
    'layout_divider': '#c8cdd4',
    'card_bg': '#ffffff',
    'card_border': '#d1d5db',
    'status_danger': '#dc3545',
    'status_success': '#28a745',
    'status_favorite': '#facc15',
    'bg_reader': '#ffffff',
    'text_reader': '#1a1d21',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  'dark': {
    'bg_main': '#1e1e1e',
    'bg_sidebar': '#2d2d2d',
    'bg_header': '#252526',
    'bg_item_hover': '#3e3e42',
    'bg_item_selected': '#264f78',
    'content_primary': '#e1e1e1',
    'content_secondary': '#a0a0a0',
    'text_selected': '#ffffff',
    'text_on_accent': '#ffffff',
    'brand_primary': '#007fd4',
    'brand_subtle': 'rgba(0, 127, 212, 40)',
    'layout_divider': '#333333',
    'card_bg': '#252526',
    'card_border': '#3f3f46',
    'status_danger': '#f44336',
    'status_success': '#4caf50',
    'status_favorite': '#ffca28',
    'bg_reader': '#2d2d2d',
    'text_reader': '#e1e1e1',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  'oled': {
    'bg_main': '#000000',
    'bg_sidebar': '#000000',
    'bg_header': '#000000',
    'bg_item_hover': '#1a1a1a',
    'bg_item_selected': '#007fd4',
    'content_primary': '#ffffff',
    'content_secondary': '#bbbbbb',
    'text_selected': '#ffffff',
    'text_on_accent': '#ffffff',
    'brand_primary': '#007fd4',
    'brand_subtle': 'rgba(0, 127, 212, 60)',
    'layout_divider': '#404040',
    'card_bg': '#000000',
    'card_border': '#333333',
    'status_danger': '#f44336',
    'status_success': '#4caf50',
    'status_favorite': '#ffca28',
    'bg_reader': '#000000',
    'text_reader': '#ffffff',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  'blue': {
    'bg_main': '#0f172a',
    'bg_sidebar': '#1e293b',
    'bg_header': '#1e293b',
    'bg_item_hover': '#334155',
    'bg_item_selected': '#0ea5e9',
    'content_primary': '#f1f5f9',
    'content_secondary': '#94a3b8',
    'text_selected': '#ffffff',
    'text_on_accent': '#0f172a',
    'brand_primary': '#0ea5e9',
    'brand_subtle': 'rgba(14, 165, 233, 40)',
    'layout_divider': '#334155',
    'card_bg': '#1e293b',
    'card_border': '#334155',
    'status_danger': '#ef4444',
    'status_success': '#10b981',
    'status_favorite': '#f59e0b',
    'bg_reader': '#1e293b',
    'text_reader': '#f1f5f9',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  'light_blue': {
    'bg_main': '#f0f7ff',
    'bg_sidebar': '#e1effe',
    'bg_header': '#ffffff',
    'bg_item_hover': '#d1e9ff',
    'bg_item_selected': '#bfdbfe',
    'content_primary': '#1e3a8a',
    'content_secondary': '#3b82f6',
    'text_selected': '#1e3a8a',
    'text_on_accent': '#ffffff',
    'brand_primary': '#1d4ed8',
    'brand_subtle': 'rgba(29, 78, 216, 40)',
    'layout_divider': '#bfdbfe',
    'card_bg': '#ffffff',
    'card_border': '#bfdbfe',
    'status_danger': '#dc3545',
    'status_success': '#16a34a',
    'status_favorite': '#ca8a04',
    'bg_reader': '#ffffff',
    'text_reader': '#1e3a8a',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // The servers' looks: Codex and Kavita have only a dark one.
  // Codex's own (frontend/src/plugins/vuetify.js): Vuetify's dark surfaces, its orange, black on it.
  'codex': {
    'bg_main': '#121212',
    'bg_sidebar': '#212121',
    'bg_header': '#212121',
    'bg_item_hover': '#2a2a2a',
    'bg_item_selected': '#4a3114',
    'content_primary': '#ffffff',
    'content_secondary': '#a9a9a9',
    'text_selected': '#ffffff',
    'text_on_accent': '#000000',
    'brand_primary': '#cc7b19',
    'brand_subtle': 'rgba(204, 123, 25, 40)',
    'layout_divider': '#2a2a2a',
    'card_bg': '#212121',
    'card_border': '#2a2a2a',
    'status_danger': '#dc143c',
    'status_success': '#14dc3c',
    'status_favorite': '#e6bd0d',
    'bg_reader': '#121212',
    'text_reader': '#ffffff',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // Komga's dark (komga-webui/src/plugins/vuetify.ts): Vuetify 2's dark surfaces, its blue; black on
  // the blue (white on it is too faint).
  'komga_dark': {
    'bg_main': '#121212',
    'bg_sidebar': '#1e1e1e',
    'bg_header': '#272727',
    'bg_item_hover': '#2f2f2f',
    'bg_item_selected': '#314453',
    'content_primary': '#ffffff',
    'content_secondary': '#b3b3b3',
    'text_selected': '#ffffff',
    'text_on_accent': '#000000',
    'brand_primary': '#78baec',
    'brand_subtle': 'rgba(120, 186, 236, 40)',
    'layout_divider': '#2f2f2f',
    'card_bg': '#1e1e1e',
    'card_border': '#2f2f2f',
    'status_danger': '#ff5252',
    'status_success': '#4caf50',
    'status_favorite': '#fec000',
    'bg_reader': '#121212',
    'text_reader': '#ffffff',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // Komga's light (the same file): Vuetify 2's light surfaces (its grey lighten-4 under the
  // cards), its deeper blue.
  'komga_light': {
    'bg_main': '#f5f5f5',
    'bg_sidebar': '#ffffff',
    'bg_header': '#ffffff',
    'bg_item_hover': '#eeeeee',
    'bg_item_selected': '#d9e7f8',
    'content_primary': '#212121',
    'content_secondary': '#666666',
    'text_selected': '#005ed3',
    'text_on_accent': '#ffffff',
    'brand_primary': '#005ed3',
    'brand_subtle': 'rgba(0, 94, 211, 40)',
    'layout_divider': '#e0e0e0',
    'card_bg': '#ffffff',
    'card_border': '#e0e0e0',
    'status_danger': '#ff5252',
    'status_success': '#4caf50',
    'status_favorite': '#fec000',
    'bg_reader': '#ffffff',
    'text_reader': '#212121',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // Kavita's dark (UI/Web/src/theme/themes/dark.scss): its body, black bar, raised cards, green;
  // black on the green (its white is too faint).
  'kavita': {
    'bg_main': '#1f2020',
    'bg_sidebar': '#1a1b1b',
    'bg_header': '#000000',
    'bg_item_hover': '#3a3b3b',
    'bg_item_selected': '#2c5243',
    'content_primary': '#efefef',
    'content_secondary': '#848585',
    'text_selected': '#ffffff',
    'text_on_accent': '#000000',
    'brand_primary': '#4ac694',
    'brand_subtle': 'rgba(74, 198, 148, 40)',
    'layout_divider': '#313232',
    'card_bg': '#313232',
    'card_border': '#3a3b3b',
    'status_danger': '#bd362f',
    'status_success': '#4ac694',
    'status_favorite': '#ffc107',
    'bg_reader': '#1f2020',
    'text_reader': '#efefef',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // Stump's dark (packages/components/tailwind/themes.css): its greys, copper, the background's
  // near-black on the copper (its light text is too faint).
  'stump_dark': {
    'bg_main': '#161719',
    'bg_sidebar': '#151517',
    'bg_header': '#161719',
    'bg_item_hover': '#242628',
    'bg_item_selected': '#413229',
    'content_primary': '#f5f3ef',
    'content_secondary': '#898d94',
    'text_selected': '#f5f3ef',
    'text_on_accent': '#161719',
    'brand_primary': '#c48259',
    'brand_subtle': 'rgba(196, 130, 89, 40)',
    'layout_divider': '#292c30',
    'card_bg': '#1b1c1d',
    'card_border': '#292c30',
    'status_danger': '#e53935',
    'status_success': '#43a047',
    'status_favorite': '#f59e0b',
    'bg_reader': '#161719',
    'text_reader': '#f5f3ef',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
  // Stump's light (the same file; its oklch colours in hex): its greys, burnt orange, cream on it.
  'stump_light': {
    'bg_main': '#fafafa',
    'bg_sidebar': '#edeef0',
    'bg_header': '#ffffff',
    'bg_item_hover': '#e3e4e8',
    'bg_item_selected': '#efdbcd',
    'content_primary': '#26272a',
    'content_secondary': '#737373',
    'text_selected': '#bb4d00',
    'text_on_accent': '#fffbeb',
    'brand_primary': '#bb4d00',
    'brand_subtle': 'rgba(187, 77, 0, 40)',
    'layout_divider': '#e5e5e5',
    'card_bg': '#ffffff',
    'card_border': '#e5e5e5',
    'status_danger': '#e7000b',
    'status_success': '#43a047',
    'status_favorite': '#f59e0b',
    'bg_reader': '#ffffff',
    'text_reader': '#26272a',
    ...kReaderColorHexes,
    ...kSplashColorHexes,
  },
};

Color _parseHexColor(String hex) {
  if (hex.startsWith('rgba')) {
    final cleaned = hex.replaceAll('rgba(', '').replaceAll(')', '').replaceAll(' ', '');
    final parts = cleaned.split(',');
    if (parts.length == 4) {
      final r = int.parse(parts[0]);
      final g = int.parse(parts[1]);
      final b = int.parse(parts[2]);
      final opacity = double.parse(parts[3]);
      final alpha = opacity <= 1.0 ? (opacity * 255).round() : opacity.round();
      return Color.fromARGB(alpha, r, g, b);
    }
  }
  final buffer = StringBuffer();
  if (hex.length == 6 || hex.length == 7) buffer.write('ff');
  buffer.write(hex.replaceFirst('#', ''));
  return Color(int.parse(buffer.toString(), radix: 16));
}

class AppTheme {
  final String name;
  final Map<String, Color> colors;

  AppTheme({required this.name, required this.colors});

  factory AppTheme.fromName(String name) {
    final hexMap = kThemeColorHexes[name] ?? kThemeColorHexes[kDefaultTheme]!;
    final colorsMap = hexMap.map((key, hex) => MapEntry(key, _parseHexColor(hex)));
    return AppTheme(name: name, colors: colorsMap);
  }

  /// [tv]: a focused control stands out from across the room (worked by
  /// a remote's D-pad, not pointed at): buttons are ringed (a filled
  /// button in the text colour: the brand's would vanish against its
  /// fill), and rows and the rail's sections filled.
  ThemeData toThemeData({bool tv = false}) {
    final bgMain = colors['bg_main']!;
    final bgHeader = colors['bg_header']!;
    final contentPrimary = colors['content_primary']!;
    final brandPrimary = colors['brand_primary']!;
    final divider = colors['layout_divider']!;
    
    final isDark = kDarkThemes.contains(name);
    final ring = BorderSide(color: brandPrimary, width: UIConstants.s(kTvFocusRingWidth));

    return ThemeData(
      pageTransitionsTheme: kPageTransitionsTheme,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: bgMain,
      dividerColor: divider,
      focusColor: tv ? brandPrimary.withValues(alpha: kTvFocusFillOpacity) : null,
      iconButtonTheme: tv
          ? IconButtonThemeData(
              style: ButtonStyle(side: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? ring : null)),
            )
          : null,
      elevatedButtonTheme: tv
          ? ElevatedButtonThemeData(
              style: ButtonStyle(
                  side: WidgetStateProperty.resolveWith((s) =>
                      s.contains(WidgetState.focused) ? ring.copyWith(color: contentPrimary) : null)),
            )
          : null,
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: brandPrimary,
        onPrimary: colors['text_on_accent']!,
        secondary: brandPrimary,
        onSecondary: colors['text_on_accent']!,
        error: colors['status_danger']!,
        onError: Colors.white,
        background: bgMain,
        onBackground: contentPrimary,
        surface: bgHeader,
        onSurface: contentPrimary,
      ),
      // Icons without their own colour (and AppIcon's white SVGs) use the
      // theme's text colour.
      iconTheme: IconThemeData(color: contentPrimary),
      // Flutter's own back buttons draw the app's back icon too.
      actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => Icon(getIconData('back'))),
      appBarTheme: AppBarTheme(
        backgroundColor: bgHeader,
        foregroundColor: contentPrimary,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: colors['card_bg']!,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5.0),
          side: BorderSide(color: colors['card_border']!, width: 1.0),
        ),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: contentPrimary),
        bodyMedium: TextStyle(color: colors['content_secondary']!),
      ),
    );
  }
}

/// TV: the ring round a focused button (and the reader's scrubber).
const double kTvFocusRingWidth = 2;
const double kTvFocusRingRadius = 6;

/// TV: the fill behind a focused row or rail section (the theme's
/// accent, see-through).
const double kTvFocusFillOpacity = 0.3;

final themeProvider = Provider<AppTheme>((ref) {
  final settings = ref.watch(settingsProvider);
  return AppTheme.fromName(settings.theme);
});

/// The back arrow: Apple's chevron on iOS and macOS (as Flutter's own back
/// button draws it there), Material's arrow elsewhere.
IconData get _backIcon => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Icons.arrow_back_ios_new_rounded,
      _ => Icons.arrow_back,
    };

/// The menu ("more") icon: three dots in a row on iOS and macOS, as Apple
/// draws it, in a column elsewhere (Material's).
IconData get _menuIcon => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Icons.more_horiz,
      _ => Icons.more_vert,
    };

// Icon Mapping helper from SVG name to Material icon data
IconData getIconData(String name) {
  switch (name) {
    case 'action_delete': return Icons.delete;
    case 'action_read': return Icons.check_circle_outline;
    case 'action_unread': return Icons.radio_button_unchecked;
    case 'back': return _backIcon;
    case 'book': return Icons.book;
    case 'card_large': return Icons.grid_view;
    case 'card_medium': return Icons.grid_on;
    case 'card_small': return Icons.grid_goldenratio;
    case 'check': return Icons.check;
    case 'chevron_down': return Icons.keyboard_arrow_down;
    case 'chevron_left': return Icons.keyboard_arrow_left;
    case 'chevron_right': return Icons.keyboard_arrow_right;
    case 'chevrons_left': return Icons.keyboard_double_arrow_left;
    case 'chevrons_right': return Icons.keyboard_double_arrow_right;
    case 'close': return Icons.close;
    case 'download': return Icons.file_download;
    case 'eye': return Icons.visibility;
    case 'feeds': return Icons.rss_feed;
    case 'filter': return Icons.filter_list;
    case 'folder': return Icons.folder;
    case 'fullscreen': return Icons.fullscreen;
    case 'globe': return Icons.public;
    case 'home': return Icons.home;
    case 'help': return Icons.help_outline;
    case 'library': return Icons.local_library;
    case 'menu': return _menuIcon; // one menu icon app-wide (AppIcon draws it too)
    case 'plus': return Icons.add;
    case 'refresh': return Icons.refresh;
    case 'search': return Icons.search;
    case 'settings': return Icons.settings;
    case 'star': return Icons.star;
    default: return Icons.help;
  }
}
