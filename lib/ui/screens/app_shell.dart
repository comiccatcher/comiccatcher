import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

import '../window_title.dart';
import '../keys/view_help.dart';
import '../../core/platform/ui_scale.dart';
import '../splash_screen.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import '../style/theme_manager.dart';
import '../../data/providers.dart';
import '../../core/platform/app_mode.dart';
import '../../data/opds/opds_providers.dart';
import '../../data/images/image_providers.dart';
import '../../data/api/download_manager.dart';
import 'feeds_tab.dart';
import 'downloads_tab.dart';
import 'library_tab.dart';

import 'feed_browser_view.dart';
import '../style/header_theme.dart';


// Providers for navigation index tracking
final navIndexProvider = StateProvider<int>((ref) {
  return ref.read(settingsProvider).lastNavIndex;
});

/// The phone layout's bottom bar, icons only.
const double kBottomBarHeight = 56;

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// The tab pages keep this identity in both layouts, so when the window
  /// (or a rotated phone) crosses the breakpoint they move to the new
  /// layout instead of being rebuilt, and pages opened inside a tab (its
  /// own navigator), such as book details, stay open.
  final GlobalKey _pagesKey = GlobalKey(debugLabel: 'tab pages');

  @override
  Widget build(BuildContext context) {
    final navIndex = ref.watch(navIndexProvider);
    final currentTheme = ref.watch(themeProvider);
    final colors = currentTheme.colors;

    final pages = [
      const FeedsTab(),
      const LibraryTab(),
      const DownloadsTab(),
      // Python SettingsView: only the common keys.
      ViewHelp(title: 'Settings', child: _buildSettingsView(context, ref)),
    ];

    double s(double val) => UIConstants.s(val);

    // Desktop window title: "ComicCatcher - <tab>" (the reader overrides it).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(windowTitleProvider).setSection(kNavSectionNames[navIndex]);
    });

    final activeCount = ref.watch(downloadTasksProvider).values.where((t) => t.status == kStatusDownloading || t.status == kStatusPending).length;

    // The app-wide keys (Ctrl+F / L, F, H, F5...) are in keys/app_keys.dart,
    // above every page, so they work wherever the keyboard focus is.
    return Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (!WindowSizeClass.forWidth(constraints.maxWidth).isCompact) {
            // Medium and expanded: sidebar navigation rail
            return Row(
              children: [
                NavigationRail(
                  backgroundColor: colors['bg_sidebar'],
                  selectedIndex: navIndex,
                  onDestinationSelected: (idx) {
                    ref.read(navIndexProvider.notifier).state = idx;
                    ref.read(settingsProvider.notifier).setLastNavIndex(idx);
                  },
                  labelType: NavigationRailLabelType.all,
                  selectedIconTheme: IconThemeData(
                    color: colors['text_selected'],
                    size: s(28.0),
                  ),
                  unselectedIconTheme: IconThemeData(
                    color: colors['content_secondary'],
                    size: s(24.0),
                  ),
                  selectedLabelTextStyle: TextStyle(
                    color: colors['text_selected'],
                    fontSize: s(12.0),
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    color: colors['content_secondary'],
                    fontSize: s(11.0),
                  ),
                  minWidth: s(85.0),
                  destinations: [
                    NavigationRailDestination(
                      icon: AppIcon('feeds'),
                      label: Text(kNavSectionNames[0]),
                    ),
                    NavigationRailDestination(
                      icon: AppIcon('library'),
                      label: Text(kNavSectionNames[1]),
                    ),
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: activeCount > 0,
                        label: Text(activeCount.toString()),
                        child: AppIcon('download'),
                      ),
                      label: Text(kNavSectionNames[2]),
                    ),
                    NavigationRailDestination(
                      icon: AppIcon('settings'),
                      label: Text(kNavSectionNames[3]),
                    ),
                  ],
                ),
                VerticalDivider(
                  width: s(1.0),
                  thickness: s(1.0),
                  color: colors['layout_divider'],
                ),
                Expanded(
                  child: IndexedStack(
                    key: _pagesKey,
                    index: navIndex,
                    children: pages,
                  ),
                ),
              ],
            );
          } else {
            // Mobile Layout: Bottom navigation bar
            return IndexedStack(
              key: _pagesKey,
              index: navIndex,
              children: pages,
            );
          }
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (WindowSizeClass.forWidth(constraints.maxWidth).isCompact) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Divider(
                  height: s(1.0),
                  thickness: s(1.0),
                  color: colors['layout_divider'],
                ),
                NavigationBar(
                  backgroundColor: colors['bg_sidebar'],
                  // Icons only: each view's header names it (a long press
                  // shows the name too).
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                  height: s(kBottomBarHeight),
                  selectedIndex: navIndex,
                  onDestinationSelected: (idx) {
                    ref.read(navIndexProvider.notifier).state = idx;
                    ref.read(settingsProvider.notifier).setLastNavIndex(idx);
                  },
                  destinations: [
                    NavigationDestination(
                      icon: AppIcon('feeds', size: s(24.0)),
                      label: kNavSectionNames[0],
                    ),
                    NavigationDestination(
                      icon: AppIcon('library', size: s(24.0)),
                      label: kNavSectionNames[1],
                    ),
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: activeCount > 0,
                        label: Text(activeCount.toString()),
                        child: AppIcon('download', size: s(24.0)),
                      ),
                      label: kNavSectionNames[2],
                    ),
                    NavigationDestination(
                      icon: AppIcon('settings', size: s(24.0)),
                      label: kNavSectionNames[3],
                    ),
                  ],
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    ));
  }

  Widget _buildSettingsView(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeProvider);
    final colors = currentTheme.colors;
    final settings = ref.watch(settingsProvider);
    double s(double val) => UIConstants.s(val);

    final libController = TextEditingController(text: settings.libraryDir);

    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: Text(
          'Settings',
          style: TextStyle(
            fontSize: headerTitleSize(context),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(s(20.0)),
        children: [
          Text(
            'THEME MODE',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          DropdownButtonFormField<String>(
            value: settings.theme,
            dropdownColor: colors['bg_header'],
            decoration: InputDecoration(
              filled: true,
              fillColor: colors['card_bg'],
              border: OutlineInputBorder(
                borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
            ),
            items: kThemeColorHexes.keys.map((themeName) {
              return DropdownMenuItem<String>(
                value: themeName,
                child: Text(
                  kThemeLabels[themeName] ?? themeName,
                  style: TextStyle(color: colors['content_primary']),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                ref.read(settingsProvider.notifier).setTheme(val);
              }
            },
          ),
          SizedBox(height: s(20.0)),
          Text(
            'UI SCALE',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          // Ctrl + / - / 0 on a keyboard; here for touch screens too.
          Row(
            children: [
              IconButton(
                key: const ValueKey('ui-scale-down'),
                tooltip: 'Smaller (Ctrl + -)',
                icon: Icon(Icons.remove, color: colors['content_primary']),
                onPressed: settings.uiScale <= kUiScaleMin
                    ? null
                    : () => ref.read(settingsProvider.notifier).setUiScale(stepUiScale(settings.uiScale, -1)),
              ),
              Text(uiScaleLabel(settings.uiScale), style: TextStyle(color: colors['content_primary'])),
              IconButton(
                key: const ValueKey('ui-scale-up'),
                tooltip: 'Larger (Ctrl + +)',
                icon: Icon(Icons.add, color: colors['content_primary']),
                onPressed: settings.uiScale >= kUiScaleMax
                    ? null
                    : () => ref.read(settingsProvider.notifier).setUiScale(stepUiScale(settings.uiScale, 1)),
              ),
              TextButton(
                key: const ValueKey('ui-scale-reset'),
                onPressed: settings.uiScale == kUiScaleDefault
                    ? null
                    : () => ref.read(settingsProvider.notifier).setUiScale(kUiScaleDefault),
                child: const Text('Reset (Ctrl + 0)'),
              ),
            ],
          ),
          SizedBox(height: s(20.0)),
          Text(
            'INTERFACE MODE',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          // Automatic follows the platform; a fixed mode overrides it, e.g.
          // desktop behaviour on a tablet with a keyboard and mouse.
          DropdownButtonFormField<String>(
            key: const ValueKey('setting-app-mode'),
            value: AppMode.parse(settings.appMode)?.value ?? kAppModeAuto,
            dropdownColor: colors['bg_header'],
            decoration: InputDecoration(
              filled: true,
              fillColor: colors['card_bg'],
              border: OutlineInputBorder(
                borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
            ),
            items: [
              DropdownMenuItem<String>(
                value: kAppModeAuto,
                child: Text(
                  'Automatic (${detectAppMode(ref.watch(hostOperatingSystemProvider)).label})',
                  style: TextStyle(color: colors['content_primary']),
                ),
              ),
              for (final mode in AppMode.values)
                DropdownMenuItem<String>(
                  value: mode.value,
                  child: Text(mode.label, style: TextStyle(color: colors['content_primary'])),
                ),
            ],
            onChanged: (val) {
              if (val != null) ref.read(settingsProvider.notifier).setAppMode(AppMode.parse(val));
            },
          ),
          SizedBox(height: s(20.0)),
          Text(
            'LIBRARY DIRECTORY',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          TextField(
            controller: libController,
            style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
            decoration: InputDecoration(
              filled: true,
              fillColor: colors['card_bg'],
              border: OutlineInputBorder(
                borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
              suffixIcon: IconButton(
                icon: const Icon(Icons.save),
                onPressed: () {
                  ref.read(settingsProvider.notifier).setLibraryDir(libController.text.trim());
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Library directory updated to: ${libController.text.trim()}')),
                  );
                },
              ),
            ),
            onSubmitted: (val) {
              ref.read(settingsProvider.notifier).setLibraryDir(val.trim());
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Library directory updated to: ${val.trim()}')),
              );
            },
          ),
          SizedBox(height: s(40.0)),
          Divider(color: colors['layout_divider'], thickness: s(1.0)),
          SizedBox(height: s(20.0)),
          Text(
            'SYSTEM MAINTENANCE',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          Text(
            'Perform maintenance tasks to free up space or fix database issues:',
            style: TextStyle(
              fontSize: s(14.0),
              color: colors['content_primary'],
            ),
          ),
          SizedBox(height: s(16.0)),
          Wrap(
            spacing: s(10.0),
            runSpacing: s(10.0),
            children: [
              OutlinedButton.icon(
                icon: Icon(Icons.refresh, size: s(16.0), color: colors['brand_primary']),
                label: Text('Clear Image Cache', style: TextStyle(color: colors['content_primary'])),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors['card_border']!),
                ),
                onPressed: () async {
                  await clearCoverCaches(ref.read(liveCoverCachesProvider), ref.read(coverDiskDirProvider));
                  final docsDir = await ref.read(appDocumentsDirProvider.future);
                  final coverCacheDir = Directory(p.join(docsDir, 'comiccatcher', 'covers'));
                  if (await coverCacheDir.exists()) {
                    await coverCacheDir.delete(recursive: true);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Image cache cleared!')),
                    );
                  }
                },
              ),
              OutlinedButton.icon(
                icon: Icon(Icons.refresh, size: s(16.0), color: colors['brand_primary']),
                label: Text('Clear Data Cache', style: TextStyle(color: colors['content_primary'])),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors['card_border']!),
                ),
                onPressed: () {
                  clearFeedCaches(ref.read(liveFeedLoadersProvider));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Data cache cleared!')),
                  );
                },
              ),
              OutlinedButton.icon(
                icon: Icon(Icons.delete, size: s(16.0), color: colors['status_danger']),
                label: Text('Wipe Library DB', style: TextStyle(color: colors['status_danger'])),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors['status_danger']!),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: colors['card_bg'],
                      title: Text('Wipe Library DB', style: TextStyle(color: colors['content_primary'])),
                      content: Text('Are you sure you want to reset the local library database?\n\nWARNING: This will permanently wipe all reading progress for local comics. The database will be rebuilt automatically next time you visit the Library.', style: TextStyle(color: colors['content_secondary'])),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Cancel', style: TextStyle(color: colors['content_primary'])),
                        ),
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(context);
                            final db = ref.read(databaseProvider);
                            await db.delete(db.comics).go();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Local library database has been cleared.')),
                              );
                            }
                          },
                          child: Text('Wipe', style: TextStyle(color: colors['status_danger'])),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          SizedBox(height: s(40.0)),
          Divider(color: colors['layout_divider'], thickness: s(1.0)),
          SizedBox(height: s(20.0)),
          Text(
            'ABOUT',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A tap plays the launch animation.
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  key: const ValueKey('about-icon'),
                  onTap: () => showSplashAnimation(context),
                  child: Image.asset('assets/app_icon.png', width: s(64.0), height: s(64.0)),
                ),
              ),
              SizedBox(width: s(16.0)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ComicCatcher v1.0.0',
                      style: TextStyle(
                        fontSize: s(18.0),
                        fontWeight: FontWeight.bold,
                        color: colors['content_primary'],
                      ),
                    ),
                    SizedBox(height: s(4.0)),
                    Text(
                      'A comic browser/streamer/downloader/reader for OPDS feeds',
                      style: TextStyle(
                        fontSize: s(14.0),
                        color: colors['content_secondary'],
                      ),
                    ),
                    SizedBox(height: s(8.0)),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () {
                          const url = 'https://github.com/comiccatcher/comiccatcher';
                          if (Platform.isLinux) {
                            Process.run('xdg-open', [url]);
                          } else if (Platform.isWindows) {
                            Process.run('explorer', [url]);
                          } else if (Platform.isMacOS) {
                            Process.run('open', [url]);
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.code, size: s(16.0), color: colors['brand_primary']),
                            SizedBox(width: s(4.0)),
                            Text(
                              'Project Home on GitHub',
                              style: TextStyle(
                                fontSize: s(14.0),
                                color: colors['brand_primary'],
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
