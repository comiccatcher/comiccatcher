import 'input_diagnostics_screen.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import '../../l10n/l10n.dart';
import '../components/app_storage_comics.dart';
import '../../core/build_info.dart';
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
import '../../data/local/app_data.dart' show kLocalCoversFolder;
import '../../data/providers.dart';
import '../../core/platform/app_mode.dart';
import '../../data/opds/opds_providers.dart';
import '../../data/images/image_providers.dart';
import '../keys/tv_focus.dart';
import 'feeds_tab.dart';
import 'library_tab.dart';

import 'feed_browser_view.dart';
import '../style/header_theme.dart';
import '../platform/open_link.dart';
import '../components/library_folder_field.dart';
import '../components/confirm_dialog.dart';
import '../components/scale_stepper.dart';
import '../components/debug_bar.dart' show showDebugLog;
import '../../data/platform/ui_sounds.dart';
import '../keys/tv_click_sounds.dart';
import '../keys/tv_text_input.dart';



// Providers for navigation index tracking
final navIndexProvider = StateProvider<int>((ref) {
  final last = ref.read(settingsProvider).lastNavIndex;
  return last >= 0 && last < kSectionCount ? last : kCatalogsSection;
});

/// The phone layout's bottom bar, icons only.
const double kBottomBarHeight = 56;

/// Where the sections' navigation goes: a bottom bar for a compact window
/// (phones in portrait); in touch mode also for any window taller than
/// wide (tablets in portrait, a tall split-screen pane), where height is
/// spare and the bar is in thumbs' reach. Otherwise the side rail, which
/// spends width instead (landscape, desktop windows). Only the navigation
/// follows the orientation: headers and the like go by width alone.
bool navBarAtBottom(Size window, AppMode mode) =>
    WindowSizeClass.forWidth(window.width).isCompact ||
    (mode == AppMode.touch && window.height > window.width);

/// An interface mode's name.
/// The About section's build line: 'Build e53dee3 · 2026-12-23 14:25' (in
/// the language), or a development build when not stamped.
String buildLabel(AppLocalizations l, {String commit = kBuildCommit, String date = kBuildDate}) =>
    commit.isEmpty ? l.settingsDevelopmentBuild : [l.settingsBuild(commit), if (date.isNotEmpty) date].join(' · ');

String appModeLabel(AppLocalizations l, AppMode mode) => switch (mode) {
      AppMode.desktop => l.modeDesktop,
      AppMode.touch => l.modeTouch,
      AppMode.tv => l.modeTv,
    };

/// An interface sound level's name.
String uiSoundLabel(AppLocalizations l, UiSoundLevel level) => switch (level) {
      UiSoundLevel.off => l.soundOff,
      UiSoundLevel.imperceptible => l.soundImperceptible,
      UiSoundLevel.quiet => l.soundQuiet,
      UiSoundLevel.normal => l.soundNormal,
    };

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

  /// TV mode: the side rail's keys, and a focus scope per tab, which
  /// remembers where in it the D-pad was when it went to the rail.
  final FocusNode _railFocus = FocusNode(debugLabel: 'rail');
  final List<FocusScopeNode> _tabScopes = [
    for (var i = 0; i < kSectionCount; i++) FocusScopeNode(debugLabel: 'section $i'),
  ];
  bool _tvStarted = false;

  @override
  void dispose() {
    _railFocus.dispose();
    for (final scope in _tabScopes) {
      scope.dispose();
    }
    super.dispose();
  }

  void _select(int idx) {
    ref.read(navIndexProvider.notifier).state = idx;
    ref.read(settingsProvider.notifier).setLastNavIndex(idx);
  }

  /// TV: the D-pad on the rail, on the current section.
  void _toRail() => TvRail.enter(_railFocus, ref.read(navIndexProvider));

  /// TV: the system back (a remote's Back) on a section's first page, where
  /// it would otherwise leave the app: to the rail instead. From the rail
  /// it leaves. A page with one before it (in the tab's navigator, or in
  /// one inside it, as an open catalog's) is theirs, not this.
  Widget _tvBack(Widget shell) => ListenableBuilder(
        listenable: _railFocus,
        builder: (context, child) => PopScope(
          canPop: _railFocus.hasFocus,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (!_pageBefore()) _toRail();
          },
          child: child!,
        ),
        child: shell,
      );

  /// A navigator holding the focus (it or one round it) has a page before
  /// the one shown.
  bool _pageBefore() {
    var nav = FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<NavigatorState>();
    while (nav != null) {
      if (nav.canPop()) return true;
      nav = nav.context.findAncestorStateOfType<NavigatorState>();
    }
    return false;
  }

  /// TV: the D-pad back where it was in the current section's page, or
  /// where it starts there ([tvPageStart]). After a frame: a section just chosen only takes
  /// focus once shown.
  void _toPage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = _tabScopes[ref.read(navIndexProvider)];
      if (scope.focusedChild != null) {
        scope.requestFocus();
      } else {
        (tvPageStart(scope) ?? scope).requestFocus();
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) {
    final navIndex = ref.watch(navIndexProvider);
    final currentTheme = ref.watch(themeProvider);
    final colors = currentTheme.colors;

    final tv = ref.watch(appModeProvider) == AppMode.tv;
    final pages = [
      const LibraryTab(),
      const FeedsTab(),
      // Python SettingsView: only the common keys.
      // TV: Esc as the remote's Back (to the rail).
      ViewHelp(title: context.l10n.settingsTitle, onBack: tv ? _toRail : null, child: _buildSettingsView(context, ref)),
    ];
    if (tv) {
      for (var i = 0; i < pages.length; i++) {
        pages[i] = FocusScope(node: _tabScopes[i], child: pages[i]);
      }
      // Every tab's page autofocuses as it is built: the D-pad starts in
      // the one shown.
      if (!_tvStarted) {
        _tvStarted = true;
        _toPage();
      }
    }

    double s(double val) => UIConstants.s(val);
    final bottomBar = navBarAtBottom(MediaQuery.sizeOf(context), ref.watch(appModeProvider));

    // Desktop window title: "ComicCatcher - <tab>" (the reader overrides it).
    final sectionName = navSectionLabels(context.l10n)[navIndex];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(windowTitleProvider).setSection(navIndex, sectionName);
    });


    // The app-wide keys (Ctrl+F / L, F, H, F5...) are in keys/app_keys.dart,
    // above every page, so they work wherever the keyboard focus is.
    final shell = Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors['bg_main'],
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (!bottomBar) {
            // The side rail
            return Row(
              children: [
                TvRail(
                  node: _railFocus,
                  onSelect: (idx) {
                    _select(idx);
                    _toPage();
                  },
                  onExit: _toPage,
                  child: NavigationRail(
                  backgroundColor: colors['bg_sidebar'],
                  selectedIndex: navIndex,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  // TV mode: no selection pill. Flutter draws it at a fixed
                  // 56 x 32, which the TV's large UI scale leaves small and
                  // off centre behind the icon; the section's colour and the
                  // D-pad's ring mark it there.
                  useIndicator: !tv,
                  // The selected icon as large as the rest (as ever drawn:
                  // AppIcon long ignored the 28 asked here), and in the
                  // colour for text on the accent, which fills its pill (in
                  // light themes the selected text's colour is the accent's
                  // own, or near it). TV has no pill.
                  selectedIconTheme: IconThemeData(
                    color: colors[tv ? 'text_selected' : 'text_on_accent'],
                    size: s(24.0),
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
                      icon: AppIcon('library'),
                      label: Text(context.l10n.navLibrary),
                    ),
                    NavigationRailDestination(
                      icon: AppIcon('feeds'),
                      label: Text(context.l10n.navCatalogs),
                    ),
                    NavigationRailDestination(
                      icon: AppIcon('settings'),
                      label: Text(context.l10n.navSettings),
                    ),
                  ],
                )),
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
            // The bottom bar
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
          if (bottomBar) {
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
                  onDestinationSelected: _select,
                  destinations: [
                    NavigationDestination(
                      icon: AppIcon('library', size: s(24.0)),
                      label: context.l10n.navLibrary,
                    ),
                    NavigationDestination(
                      icon: AppIcon('feeds', size: s(24.0)),
                      label: context.l10n.navCatalogs,
                    ),
                    NavigationDestination(
                      icon: AppIcon('settings', size: s(24.0)),
                      label: context.l10n.navSettings,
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
    return tv ? TvNav(toRail: _toRail, child: TvClickSounds(child: TvTextInput(child: Shortcuts(shortcuts: kTvUpDownShortcuts, child: _tvBack(shell))))) : shell;
  }

  Widget _buildSettingsView(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeProvider);
    final colors = currentTheme.colors;
    final settings = ref.watch(settingsProvider);
    double s(double val) => UIConstants.s(val);

    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: Text(
          context.l10n.settingsTitle,
          style: TextStyle(
            fontSize: headerTitleSize(context),
          ),
        ),
      ),
      // Every control built (not lazily, as a ListView would): the D-pad
      // moves only to controls that are there.
      body: SingleChildScrollView(
        padding: EdgeInsets.all(s(20.0)),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.settingsThemeMode,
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
                  themeLabel(context.l10n, themeName),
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
            context.l10n.settingsUiScale,
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          // Ctrl + / - / 0 on a keyboard; here for touch screens too.
          Align(
            alignment: Alignment.centerLeft,
            child: ScaleStepper(
              value: settings.uiScale,
              range: kUiScaleRange,
              onChanged: ref.read(settingsProvider.notifier).setUiScale,
              colors: colors,
              keyPrefix: 'ui-scale',
              downTooltip: context.l10n.settingsSmaller,
              upTooltip: context.l10n.settingsLarger,
              resetLabel: context.l10n.settingsResetScale,
            ),
          ),
          SizedBox(height: s(20.0)),
          Text(
            context.l10n.settingsInterfaceMode,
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
                  context.l10n.settingsModeAutomatic(appModeLabel(context.l10n, detectAppMode(ref.watch(hostOperatingSystemProvider), television: ref.watch(televisionProvider)))),
                  style: TextStyle(color: colors['content_primary']),
                ),
              ),
              for (final mode in AppMode.values)
                DropdownMenuItem<String>(
                  value: mode.value,
                  child: Text(appModeLabel(context.l10n, mode), style: TextStyle(color: colors['content_primary'])),
                ),
            ],
            onChanged: (val) {
              if (val != null) ref.read(settingsProvider.notifier).setAppMode(AppMode.parse(val));
            },
          ),
          // TV mode only: a click on each press of the remote (Android).
          if (ref.watch(appModeProvider) == AppMode.tv) ...[
            SizedBox(height: s(20.0)),
            Text(
              context.l10n.settingsUiSounds,
              style: TextStyle(
                fontSize: s(12.0),
                fontWeight: FontWeight.bold,
                color: colors['content_secondary'],
              ),
            ),
            SizedBox(height: s(10.0)),
            DropdownButtonFormField<UiSoundLevel>(
              key: const ValueKey('setting-ui-sounds'),
              initialValue: settings.uiSounds,
              dropdownColor: colors['bg_header'],
              decoration: InputDecoration(
                filled: true,
                fillColor: colors['card_bg'],
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: colors['card_border']!, width: s(1.0)),
                ),
              ),
              items: [
                for (final level in UiSoundLevel.values)
                  DropdownMenuItem(
                    value: level,
                    child: Text(uiSoundLabel(context.l10n, level), style: TextStyle(color: colors['content_primary'])),
                  ),
              ],
              onChanged: (level) {
                if (level != null) ref.read(settingsProvider.notifier).setUiSounds(level);
              },
            ),
          ],
          SizedBox(height: s(20.0)),
          Text(
            context.l10n.settingsLibraryFolder,
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          LibraryFolderField(colors: colors),
          SizedBox(height: s(20.0)),
          Text(
            context.l10n.settingsMisc,
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SwitchListTile(
            key: const ValueKey('setting-allow-non-comics'),
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsAllowNonComics, style: TextStyle(color: colors['content_primary'])),
            value: settings.allowNonComics,
            onChanged: ref.read(settingsProvider.notifier).setAllowNonComics,
          ),
          SizedBox(height: s(40.0)),
          Divider(color: colors['layout_divider'], thickness: s(1.0)),
          SizedBox(height: s(20.0)),
          Text(
            context.l10n.settingsDebug,
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SwitchListTile(
            key: const ValueKey('setting-debug-zoom'),
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsDebugZoom, style: TextStyle(color: colors['content_primary'])),
            value: settings.debugZoomLevel,
            onChanged: ref.read(settingsProvider.notifier).setDebugZoomLevel,
          ),
          SwitchListTile(
            key: const ValueKey('setting-debug-bar'),
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsDebugBar, style: TextStyle(color: colors['content_primary'])),
            value: settings.debugBar,
            onChanged: ref.read(settingsProvider.notifier).setDebugBar,
          ),
          ListTile(
            key: const ValueKey('setting-debug-log'),
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsDebugLog, style: TextStyle(color: colors['content_primary'])),
            trailing: Icon(Icons.chevron_right, color: colors['content_secondary']),
            onTap: () => showDebugLog(context, ref),
          ),
          ListTile(
            key: const ValueKey('setting-input-diagnostics'),
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.settingsInputDiagnostics, style: TextStyle(color: colors['content_primary'])),
            trailing: Icon(Icons.chevron_right, color: colors['content_secondary']),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const InputDiagnosticsScreen())),
          ),
          SizedBox(height: s(20.0)),
          Divider(color: colors['layout_divider'], thickness: s(1.0)),
          SizedBox(height: s(20.0)),
          Text(
            context.l10n.settingsMaintenance,
            style: TextStyle(
              fontSize: s(12.0),
              fontWeight: FontWeight.bold,
              color: colors['content_secondary'],
            ),
          ),
          SizedBox(height: s(10.0)),
          Text(
            context.l10n.settingsMaintenanceHint,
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
                label: Text(context.l10n.settingsClearImageCache, style: TextStyle(color: colors['content_primary'])),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors['card_border']!),
                ),
                onPressed: () async {
                  await clearCoverCaches(ref.read(liveCoverCachesProvider), ref.read(coverDiskDirProvider));
                  final dataDir = await ref.read(appDataDirProvider.future);
                  final coverCacheDir = Directory(p.join(dataDir, kLocalCoversFolder));
                  if (await coverCacheDir.exists()) {
                    await coverCacheDir.delete(recursive: true);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.settingsImageCacheCleared)),
                    );
                  }
                },
              ),
              OutlinedButton.icon(
                icon: Icon(Icons.refresh, size: s(16.0), color: colors['brand_primary']),
                label: Text(context.l10n.settingsClearDataCache, style: TextStyle(color: colors['content_primary'])),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors['card_border']!),
                ),
                onPressed: () {
                  clearFeedCaches(ref.read(liveFeedLoadersProvider));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.settingsDataCacheCleared)),
                  );
                },
              ),
              OutlinedButton.icon(
                icon: Icon(Icons.delete, size: s(16.0), color: colors['status_danger']),
                label: Text(context.l10n.settingsWipeLibrary, style: TextStyle(color: colors['status_danger'])),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: colors['status_danger']!),
                ),
                onPressed: () async {
                  final yes = await confirmDialog(
                    context,
                    colors: colors,
                    title: context.l10n.settingsWipeLibrary,
                    message: context.l10n.settingsWipeLibraryMessage,
                    confirmLabel: context.l10n.settingsWipe,
                    destructive: true,
                  );
                  if (!yes) return;
                  final db = ref.read(databaseProvider);
                  await db.delete(db.comics).go();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.settingsLibraryWiped)),
                    );
                  }
                },
              ),
            ],
          ),
          AppStorageComicsRow(colors: colors),
          SizedBox(height: s(40.0)),
          Divider(color: colors['layout_divider'], thickness: s(1.0)),
          SizedBox(height: s(20.0)),
          Text(
            context.l10n.settingsAbout,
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
                      appTitle(),
                      style: TextStyle(
                        fontSize: s(18.0),
                        fontWeight: FontWeight.bold,
                        color: colors['content_primary'],
                      ),
                    ),
                    SelectableText(
                      buildLabel(context.l10n),
                      style: TextStyle(
                        fontSize: s(12.0),
                        color: colors['content_secondary'],
                      ),
                    ),
                    SizedBox(height: s(4.0)),
                    Text(
                      context.l10n.settingsAppDescription,
                      style: TextStyle(
                        fontSize: s(14.0),
                        color: colors['content_secondary'],
                      ),
                    ),
                    SizedBox(height: s(8.0)),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        key: const ValueKey('project-home-link'),
                        onTap: () => openLink(kProjectHomeUrl),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Python: the globe icon, the link not underlined.
                            AppIcon('globe', size: s(16.0), color: colors['brand_primary']),
                            SizedBox(width: s(5.0)),
                            Text(
                              context.l10n.settingsProjectHome,
                              style: TextStyle(
                                fontSize: s(14.0),
                                color: colors['brand_primary'],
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
      )),
    );
  }
}
