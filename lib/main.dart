import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui/style/theme_manager.dart';
import 'ui/screens/app_shell.dart';
import 'data/images/image_providers.dart';
import 'data/providers.dart';
import 'utils/logger.dart';
import 'package:window_manager/window_manager.dart';

void main(List<String> args) async {
  print('MAIN: Starting...');
  if (args.contains('--help') || args.contains('-h')) {
    print('ComicCatcher - A modern comic reader');
    print('');
    print('Usage: comiccatcher_flutter [options]');
    print('');
    print('Options:');
    print('  -h, --help       Show this help message');
    print('  --debug=<spec>   Set logging level/modules (e.g., --debug=all, --debug=scanner)');
    exit(0);
  }

  print('MAIN: Calling WidgetsFlutterBinding.ensureInitialized...');
  WidgetsFlutterBinding.ensureInitialized();
  
  if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
    print('MAIN: Initializing windowManager...');
    await windowManager.ensureInitialized();
  }
  
  String debugSpec = '';
  for (final arg in args) {
    if (arg.startsWith('--debug=')) {
      debugSpec = arg.substring('--debug='.length);
    }
  }
  
  print('MAIN: Calling setupLogging...');
  await setupLogging(debugSpec);
  
  print('MAIN: Calling SharedPreferences.getInstance()...');
  final prefs = await SharedPreferences.getInstance();
  final coverDir = Directory('${(await getApplicationCacheDirectory()).path}/$kCoverCacheFolder');

  print('MAIN: Calling runApp()...');
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        coverDiskDirProvider.overrideWithValue(coverDir),
      ],
      child: const ComicCatcherApp(),
    ),
  );
  print('MAIN: runApp() called.');
}

class ComicCatcherApp extends ConsumerWidget {
  const ComicCatcherApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appTheme = ref.watch(themeProvider);

    return MaterialApp(
      title: 'ComicCatcher',
      debugShowCheckedModeBanner: false,
      theme: appTheme.toThemeData(),
      home: const AppShell(),
    );
  }
}
