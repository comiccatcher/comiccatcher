import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui/style/theme_manager.dart';
import 'ui/screens/app_shell.dart';
import 'data/providers.dart';
import 'utils/logger.dart';
import 'package:window_manager/window_manager.dart';

void main(List<String> args) async {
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

  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  
  String debugSpec = '';
  for (final arg in args) {
    if (arg.startsWith('--debug=')) {
      debugSpec = arg.substring('--debug='.length);
    }
  }
  await setupLogging(debugSpec);
  
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ComicCatcherApp(),
    ),
  );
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
