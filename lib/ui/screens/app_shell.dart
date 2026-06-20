import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'dart:io';

import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../../data/providers.dart';
import 'feeds_tab.dart';
import 'downloads_tab.dart';
import 'library_tab.dart';

import 'feed_browser_view.dart';

class FullscreenIntent extends Intent { const FullscreenIntent(); }
class QuitIntent extends Intent { const QuitIntent(); }
class SwitchTabIntent extends Intent { 
  final int tabIndex;
  const SwitchTabIntent(this.tabIndex);
}
class ScanIntent extends Intent { const ScanIntent(); }

// Responsive layout breakpoint named constant
const double kDesktopBreakpoint = 600.0;

// Providers for navigation index tracking
final navIndexProvider = StateProvider<int>((ref) {
  return ref.read(settingsProvider).lastNavIndex;
});

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  Widget build(BuildContext context) {
    final navIndex = ref.watch(navIndexProvider);
    final currentTheme = ref.watch(themeProvider);
    final colors = currentTheme.colors;

    final pages = [
      const FeedsTab(),
      const LibraryTab(),
      const DownloadsTab(),
      _buildSettingsView(context, ref),
    ];

    double s(double val) => UIConstants.s(val);

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.f11): const FullscreenIntent(),
        const SingleActivator(LogicalKeyboardKey.keyF): const FullscreenIntent(),
        const SingleActivator(LogicalKeyboardKey.keyQ, control: true): const QuitIntent(),
        const SingleActivator(LogicalKeyboardKey.keyL, control: true): const SwitchTabIntent(1),
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): const SwitchTabIntent(0),
        const SingleActivator(LogicalKeyboardKey.f5): const ScanIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          FullscreenIntent: CallbackAction<FullscreenIntent>(
            onInvoke: (intent) async {
              bool isFullscreen = await windowManager.isFullScreen();
              await windowManager.setFullScreen(!isFullscreen);
              return null;
            },
          ),
          QuitIntent: CallbackAction<QuitIntent>(
            onInvoke: (intent) {
              exit(0);
              return null;
            },
          ),
          SwitchTabIntent: CallbackAction<SwitchTabIntent>(
            onInvoke: (intent) {
              ref.read(navIndexProvider.notifier).state = intent.tabIndex;
              ref.read(settingsProvider.notifier).setLastNavIndex(intent.tabIndex);
              return null;
            },
          ),
          ScanIntent: CallbackAction<ScanIntent>(
            onInvoke: (intent) {
              final scanState = ref.read(scanStateProvider);
              if (!scanState.isScanning) {
                ref.read(scanStateProvider.notifier).scan();
              }
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= kDesktopBreakpoint) {
            // Desktop Layout: Sidebar navigation rail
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
                      icon: Icon(getIconData('feeds')),
                      label: const Text('Catalogs'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(getIconData('library')),
                      label: const Text('Library'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(getIconData('download')),
                      label: const Text('Downloads'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(getIconData('settings')),
                      label: const Text('Settings'),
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
                    index: navIndex,
                    children: pages,
                  ),
                ),
              ],
            );
          } else {
            // Mobile Layout: Bottom navigation bar
            return IndexedStack(
              index: navIndex,
              children: pages,
            );
          }
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < kDesktopBreakpoint) {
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
                  selectedIndex: navIndex,
                  onDestinationSelected: (idx) {
                    ref.read(navIndexProvider.notifier).state = idx;
                    ref.read(settingsProvider.notifier).setLastNavIndex(idx);
                  },
                  destinations: [
                    NavigationDestination(
                      icon: Icon(getIconData('feeds'), size: s(24.0)),
                      label: 'Catalogs',
                    ),
                    NavigationDestination(
                      icon: Icon(getIconData('library'), size: s(24.0)),
                      label: 'Library',
                    ),
                    NavigationDestination(
                      icon: Icon(getIconData('download'), size: s(24.0)),
                      label: 'Downloads',
                    ),
                    NavigationDestination(
                      icon: Icon(getIconData('settings'), size: s(24.0)),
                      label: 'Settings',
                    ),
                  ],
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    ))));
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
            fontSize: s(20.0),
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
                  themeName.toUpperCase(),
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
            'CARD SIZE',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          DropdownButtonFormField<String>(
            value: settings.cardSize,
            dropdownColor: colors['bg_header'],
            decoration: InputDecoration(
              filled: true,
              fillColor: colors['card_bg'],
              border: OutlineInputBorder(
                borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
            ),
            items: const [
              DropdownMenuItem(value: kCardSizeSmall, child: Text('Small')),
              DropdownMenuItem(value: kCardSizeMedium, child: Text('Medium')),
              DropdownMenuItem(value: kCardSizeLarge, child: Text('Large')),
            ],
            onChanged: (val) {
              if (val != null) {
                ref.read(settingsProvider.notifier).setCardSize(val);
              }
            },
          ),
          SizedBox(height: s(20.0)),
          Text(
            'GROUP BY',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          DropdownButtonFormField<String>(
            value: settings.groupBy,
            dropdownColor: colors['bg_header'],
            decoration: InputDecoration(
              filled: true,
              fillColor: colors['card_bg'],
              border: OutlineInputBorder(
                borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
            ),
            items: const [
              DropdownMenuItem(value: kGroupByNone, child: Text('None (Flat Grid)')),
              DropdownMenuItem(value: kGroupBySeries, child: Text('Series')),
              DropdownMenuItem(value: kGroupByFolder, child: Text('Folder')),
              DropdownMenuItem(value: kGroupByPublisher, child: Text('Publisher')),
            ],
            onChanged: (val) {
              if (val != null) {
                ref.read(settingsProvider.notifier).setGroupBy(val);
              }
            },
          ),
          SizedBox(height: s(20.0)),
          Text(
            'LABEL FOCUS',
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          DropdownButtonFormField<String>(
            value: settings.labelFocus,
            dropdownColor: colors['bg_header'],
            decoration: InputDecoration(
              filled: true,
              fillColor: colors['card_bg'],
              border: OutlineInputBorder(
                borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'series', child: Text('Series First (Series (Year) #Issue)')),
              DropdownMenuItem(value: 'title', child: Text('Title First (Title)')),
            ],
            onChanged: (val) {
              if (val != null) {
                ref.read(settingsProvider.notifier).setLabelFocus(val);
              }
            },
          ),
          SizedBox(height: s(20.0)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Show Labels under Grid Cards',
              style: TextStyle(
                fontSize: s(14.0),
                fontWeight: FontWeight.bold,
                color: colors['content_primary'],
              ),
            ),
            subtitle: Text(
              'Displays titles and authors beneath covers',
              style: TextStyle(color: colors['content_secondary'], fontSize: s(12.0)),
            ),
            activeColor: colors['brand_primary'],
            value: settings.showLabels,
            onChanged: (val) {
              ref.read(settingsProvider.notifier).setShowLabels(val);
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
        ],
      ),
    );
  }
}
