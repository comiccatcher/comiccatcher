import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/l10n.dart';
import 'ui/style/theme_manager.dart';
import 'ui/screens/app_shell.dart';
import 'ui/splash_screen.dart';
import 'ui/licenses.dart';
import 'ui/platform/linux_launcher.dart';
import 'ui/keys/app_keys.dart';
import 'ui/keys/ui_scale_keys.dart';
import 'ui/style/ui_constants.dart';
import 'ui/platform/window_size_option.dart';
import 'core/platform/ui_scale.dart';
import 'core/platform/app_mode.dart';
import 'data/images/image_providers.dart';
import 'data/local/app_data.dart';
import 'data/platform/television.dart';
import 'data/providers.dart';
import 'utils/logger.dart';
import 'package:window_manager/window_manager.dart';
import 'ui/platform/pick_folder.dart';
import 'ui/style/header_theme.dart';
import 'ui/keys/menu_back.dart';

void main(List<String> args) async {
  print('MAIN: Starting...');
  if (args.contains('--help') || args.contains('-h')) {
    print('ComicCatcher - A modern comic reader');
    print('');
    print('Usage: comiccatcher [options]');
    print('');
    print('Options:');
    print('  -h, --help       Show this help message');
    print('  --debug=<spec>   Set logging level/modules (e.g., --debug=all, --debug=scanner)');
    print('  --mode=<mode>    Interface mode for this launch: ${AppMode.values.map((m) => m.value).join(', ')}');
    print('  --size=<W>x<H>   Window size for this launch, in logical pixels (desktop; e.g. a phone\'s: 412x915)');
    exit(0);
  }

  print('MAIN: Calling WidgetsFlutterBinding.ensureInitialized...');
  WidgetsFlutterBinding.ensureInitialized();
  // Before the app's own Back handler (runApp's): an open menu closes first.
  WidgetsBinding.instance.addObserver(MenuBack.instance);
  
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    print('MAIN: Initializing windowManager...');
    await windowManager.ensureInitialized();
    await windowManager.setMinimumSize(kMinWindowSize);
    final size = windowSizeFromArgs(args);
    if (size != null) await windowManager.setSize(size);
    if (size == null && args.any((a) => a.startsWith(kSizeOption))) {
      print('MAIN: Window size ignored; use $kSizeOption<width>x<height>');
    }
  }
  // Ubuntu's app grid and dock icon (Python _ensure_desktop_entry).
  if (Platform.isLinux) unawaited(ensureDesktopEntry());
  
  String debugSpec = '';
  for (final arg in args) {
    if (arg.startsWith('--debug=')) {
      debugSpec = arg.substring('--debug='.length);
    }
  }
  
  print('MAIN: Calling setupLogging...');
  await setupLogging(debugSpec);

  // Before the database opens: its old place was under Documents.
  try {
    await moveOldAppData(
        from: appDataDirIn((await getApplicationDocumentsDirectory()).path), to: await appDataDir());
  } catch (e) {
    print('MAIN: Could not move old app data: $e');
  }
  
  final launchMode = appModeFromArgs(args);
  if (launchMode == null && args.any((a) => a.startsWith(kModeOption))) {
    print('MAIN: Unknown interface mode ignored; use ${AppMode.values.map((m) => m.value).join(', ')}');
  }
  final television = await isTelevision();
  final canPickFolder = await deviceCanPickFolder();

  print('MAIN: Calling SharedPreferences.getInstance()...');
  final prefs = await SharedPreferences.getInstance();
  final coverDir = Directory('${(await getApplicationCacheDirectory()).path}/$kCoverCacheFolder');
  final feedIconDir = Directory('${(await getApplicationSupportDirectory()).path}/$kFeedIconFolder');

  registerBundledLicenses();

  print('MAIN: Calling runApp()...');
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        launchedWithDebugProvider.overrideWithValue(debugSpec.isNotEmpty),
        launchAppModeProvider.overrideWithValue(launchMode),
        televisionProvider.overrideWithValue(television),
        canPickFolderProvider.overrideWithValue(canPickFolder),
        coverDiskDirProvider.overrideWithValue(coverDir),
        feedIconDirProvider.overrideWithValue(feedIconDir),
      ],
      child: const ComicCatcherApp(splash: true),
    ),
  );
  print('MAIN: runApp() called.');
}

/// The smallest desktop window: a phone's width (the compact layout is
/// made for it) and room for the reader and dialogs. Logical pixels, not
/// scaled by the UI scale.
const Size kMinWindowSize = Size(360, 480);

/// The app's navigator (the app-wide keys act only while the shell is on
/// top).
final GlobalKey<NavigatorState> _navigatorKey = GlobalKey(debugLabel: 'app navigator');

class ComicCatcherApp extends ConsumerWidget {
  /// Play the launch animation first (main() asks; tests do not).
  final bool splash;

  const ComicCatcherApp({super.key, this.splash = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appTheme = ref.watch(themeProvider);
    // Widgets read the scale as they build (UIConstants.s); UiScaleKeys
    // rebuilds them all when it changes. In TV mode it follows the
    // window's height too.
    final tv = ref.watch(appModeProvider) == AppMode.tv;
    final scale = effectiveUiScale(
      ref.watch(settingsProvider.select((s) => s.uiScale)),
      tv: tv,
      windowHeight: tv ? MediaQuery.sizeOf(context).height : 0,
    );
    UIConstants.setScaleFactor(scale);

    return MaterialApp(
      title: 'ComicCatcher',
      debugShowCheckedModeBanner: false,
      theme: appTheme.toThemeData(tv: tv),
      // The app's text, and Flutter's own (tooltips, dialogs), in the
      // device's language where there is a translation; else English.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Settings > Language: one chosen, else the device's.
      locale: switch (ref.watch(settingsProvider.select((s) => s.language))) {
        kLanguageAuto => null,
        final code => Locale(code),
      },
      navigatorKey: _navigatorKey,
      // intl's formatting (dates, below the UI too) in the app's language.
      builder: (context, navigator) {
        Intl.defaultLocale = Localizations.localeOf(context).toLanguageTag();
        return UiScaleKeys(scale: scale, child: HeaderTheme(child: AppKeys(navigatorKey: _navigatorKey, child: navigator!)));
      },
      home: splash ? const SplashGate(child: AppShell()) : const AppShell(),
    );
  }
}
