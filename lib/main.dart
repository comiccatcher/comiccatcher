import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui/style/theme_manager.dart';
import 'ui/screens/app_shell.dart';
import 'data/providers.dart';
import 'utils/logger.dart';
import 'package:window_manager/window_manager.dart';

void main(List<String> args) async {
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
