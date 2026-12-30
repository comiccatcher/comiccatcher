import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import '../../l10n/l10n.dart';
import '../../core/build_info.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../window_title.dart';
import '../keys/view_help.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import '../style/theme_manager.dart';
import '../../data/providers.dart';
import '../../core/platform/app_mode.dart';
import '../keys/tv_focus.dart';
import 'feeds_tab.dart';
import 'settings_view.dart';
import 'library_tab.dart';

import '../../data/platform/ui_sounds.dart';
import '../keys/tv_click_sounds.dart';
import '../keys/tv_text_input.dart';



// Providers for navigation index tracking
final navIndexProvider = StateProvider<int>((ref) => startSection(ref.read(settingsProvider)));

/// The section the app starts in, by Settings > Startup Screen: the one
/// last shown (Settings: the library instead; none yet: the catalogs).
int startSection(SettingsState settings) {
  final screen = settings.startScreen;
  if (screen == kStartLibrary) return kLibrarySection;
  if (screen == kStartCatalogs || startFeedId(screen) != null) return kCatalogsSection;
  final last = settings.lastNavIndex;
  if (last == kSettingsSection) return kLibrarySection;
  return last >= 0 && last < kSectionCount ? last : kCatalogsSection;
}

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

/// The About section's build line: 'Build e53dee3 · 2026-12-29T10:44:05-08:00'
/// (in the language), or a development build (with its date when stamped).
String buildLabel(AppLocalizations l, {String commit = kBuildCommit, String date = kBuildDate}) =>
    [commit.isEmpty ? l.settingsDevelopmentBuild : l.settingsBuild(commit), if (date.isNotEmpty) date].join(' · ');

/// An interface mode's name.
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

  /// Settings: the open choice's page (null: the list).
  String? _settingsPage;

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
            if (didPop || _pageBefore()) return;
            // Settings: out of a choice's page first.
            if (_settingsPage != null && ref.read(navIndexProvider) == kSettingsSection) {
              setState(() => _settingsPage = null);
            } else {
              _toRail();
            }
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
      // Esc: from a page back to the list; TV: on the list, as the
      // remote's Back (to the rail).
      ViewHelp(
        title: context.l10n.settingsTitle,
        onBack: _settingsPage != null ? () => setState(() => _settingsPage = null) : (tv ? _toRail : null),
        child: SettingsView(page: _settingsPage, onPage: (page) => setState(() => _settingsPage = page)),
      ),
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
}
