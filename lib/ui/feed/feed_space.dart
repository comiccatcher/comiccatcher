// A catalog once opened: two tabs, Browse and Search, each with its own
// pages (its own navigator), so a search and its results stay put while
// browsing, and the other way round.
//
// The tabs are hidden until Search is opened (the search icon in Browse's
// header, or /): a catalog not being searched shows no second row. The
// tabs' close button hides them again, back on Browse; Search keeps its
// pages for the next time.
//
// Back (the arrow, Esc, Android's back gesture) goes back within the tab;
// from the start of Search it returns to Browse, from the start of Browse
// it leaves the catalog. Tapping the tab you are on returns to its start.
//
// port: ui/app_layout.py (btn_tab_feed "Browse" / btn_tab_search,
//       _on_tab_clicked, search_histories, _on_server_pill_clicked) and the
//       tab_button style in ui/theme_manager.py

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/feed/search_url.dart';
import '../../data/local/database.dart';
import '../components/app_icon.dart';
import '../components/help_popover.dart';
import '../screens/feed_browser_view.dart';
import '../screens/search_root_view.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'browse_trail.dart';

enum FeedTab { browse, search }

/// Python's tab buttons: label, icon.
const String kBrowseTabLabel = 'Browse';
const String kSearchTabLabel = 'Search';
const String kBrowseTabIcon = 'home';
const String kSearchTabIcon = 'search';

/// Python tab_button: font size, padding, the active tab's underline, and
/// the icon size.
const double kFeedTabFontSize = 13;
const double kFeedTabPadH = 15;
const double kFeedTabPadV = 6;
const double kFeedTabUnderline = 2;
const double kFeedTabIconSize = 18;
const double kFeedTabIconGap = 6;

/// The tab label's line height (a multiple of its font size), fixed so the
/// tabs' height is known.
const double kFeedTabLineHeight = 1.5;

/// Python BaseBrowserView's FEED CONTROLS help.
const HelpSection kFeedControlsHelp = (
  'FEED CONTROLS',
  [
    ('Ctrl + B', 'Switch to Browse tab'),
    ('/', 'Switch to Search tab'),
  ],
);

/// Browse's header search icon, and the tabs' close button.
const String kSearchActionTooltip = 'Search';
const String kCloseTabsTooltip = 'Close Search';

/// The loading bar under the tabs.
const double kFeedTabProgressHeight = 2;

/// The catalog [feed] with its Browse and Search tabs.
class FeedSpace extends ConsumerStatefulWidget {
  final Feed feed;
  const FeedSpace({super.key, required this.feed});

  @override
  ConsumerState<FeedSpace> createState() => FeedSpaceState();
}

class FeedSpaceState extends ConsumerState<FeedSpace> {
  final GlobalKey<NavigatorState> _browseNav = GlobalKey(debugLabel: 'browse');
  final GlobalKey<NavigatorState> _searchNav = GlobalKey(debugLabel: 'search');
  FeedTab _tab = FeedTab.browse;

  /// The tabs are shown: from opening Search until they are closed.
  bool _tabsShown = false;

  /// Search, built the first time it is opened and kept from then on.
  bool _searchBuilt = false;

  /// The catalog's search template: the last one a page gave (Python
  /// _sticky_search_templates), so searching works from any page. The
  /// header's search icon shows once there is one.
  final ValueNotifier<String?> _searchTemplate = ValueNotifier(null);
  String? get searchTemplate => _searchTemplate.value;
  ValueListenable<String?> get searchTemplateListenable => _searchTemplate;

  /// Reloads the Browse tab's first page (it registers this).
  VoidCallback? browseRootReload;

  /// Browse's pages in select mode (back leaves select mode first).
  final Set<Object> _selecting = {};

  /// Pages pushed and popped in Browse: [_swipeLeaves] is worked out again.
  late final NavigatorObserver _browseStack = _StackObserver(_refresh);
  bool _refreshScheduled = false;

  /// Rebuilds after the current frame's work: a navigator or a page tells
  /// this while the tree is being built or torn down.
  void _refresh() {
    if (_refreshScheduled) return;
    _refreshScheduled = true;
    scheduleMicrotask(() {
      _refreshScheduled = false;
      if (mounted) setState(() {});
    });
  }

  /// A Browse page [page] entering or leaving select mode.
  void noteSelecting(Object page, bool on) {
    if (on ? _selecting.add(page) : _selecting.remove(page)) _refresh();
  }

  /// iOS's edge swipe closes the catalog from Browse's first page, as from
  /// any page in an iOS app; else back stays in the catalog (Android's back
  /// goes through [back], and iOS turns the swipe off for such a page).
  bool get _swipeLeaves =>
      defaultTargetPlatform == TargetPlatform.iOS &&
      _tab == FeedTab.browse &&
      _selecting.isEmpty &&
      !(_browseNav.currentState?.canPop() ?? false);

  FeedTab get tab => _tab;
  bool get tabsShown => _tabsShown;
  Feed get feed => widget.feed;

  @override
  void dispose() {
    _searchTemplate.dispose();
    super.dispose();
  }

  NavigatorState? _navOf(FeedTab t) => (t == FeedTab.browse ? _browseNav : _searchNav).currentState;

  /// Shows [t]; the tab already shown goes back to its start.
  void select(FeedTab t) {
    if (t == _tab) {
      _navOf(t)?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() {
      _tab = t;
      if (t == FeedTab.search) _tabsShown = _searchBuilt = true;
    });
  }

  /// The tabs' close button: hides them, back on Browse.
  void closeTabs() => setState(() {
        _tabsShown = false;
        _tab = FeedTab.browse;
      });

  /// Back within the tab; from Search's start to Browse; from Browse's start
  /// out of the catalog.
  ///
  /// The tab's page is asked first (maybePop), so one can keep back for
  /// itself (the browser in select mode).
  Future<void> back() async {
    final nav = _navOf(_tab);
    if (nav != null && await nav.maybePop()) return;
    if (!mounted) return;
    if (_tab == FeedTab.search) {
      select(FeedTab.browse);
    } else {
      Navigator.of(context).pop();
    }
  }

  /// Python _on_server_pill_clicked from Search: Search back to its start,
  /// and Browse's first page, reloaded.
  void browseHome() {
    _navOf(FeedTab.search)?.popUntil((r) => r.isFirst);
    setState(() => _tab = FeedTab.browse);
    _navOf(FeedTab.browse)?.popUntil((r) => r.isFirst);
    browseRootReload?.call();
  }

  /// A page's search template, kept as the catalog's.
  void noteSearchTemplate(String? template) {
    if (template != null && template.isNotEmpty) _searchTemplate.value = template;
  }

  /// Opens the results of [query] in the Search tab, after its start page.
  void openSearch(BuildContext from, String query, BrowseTrail trail) {
    final template = searchTemplate;
    if (template == null) return;
    Navigator.of(from).push(MaterialPageRoute(
      builder: (_) => FeedBrowserView(
        feed: widget.feed.copyWith(url: searchUrl(template, query)),
        title: searchTitle(query),
        crumbIcon: kSearchTabIcon,
        from: trail,
      ),
    ));
  }

  Navigator _navigator(GlobalKey<NavigatorState> key, WidgetBuilder first) => Navigator(
        key: key,
        observers: [if (key == _browseNav) _browseStack],
        onGenerateRoute: (_) => MaterialPageRoute(builder: first),
      );

  @override
  Widget build(BuildContext context) => FeedSpaceScope(
        space: this,
        tab: _tab,
        tabsShown: _tabsShown,
        // Ctrl+B: Browse, from anywhere in the catalog (/ for Search is the
        // browser's: here it would take the / typed into the search box).
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.keyB, control: true): () => select(FeedTab.browse)},
          // Android's back gesture: back within the tab first.
          child: PopScope(
          canPop: _swipeLeaves,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) back();
          },
          child: IndexedStack(
            index: _tab.index,
            children: [
              _navigator(_browseNav, (_) => FeedBrowserView(feed: widget.feed)),
              if (_searchBuilt)
                _navigator(_searchNav, (_) => SearchRootView(feed: widget.feed))
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
        ),
      );
}

/// Gives the pages inside a catalog its tabs.
class FeedSpaceScope extends InheritedWidget {
  final FeedSpaceState space;
  final FeedTab tab;
  final bool tabsShown;

  const FeedSpaceScope({super.key, required this.space, required this.tab, required this.tabsShown, required super.child});

  static FeedSpaceState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FeedSpaceScope>()?.space;

  /// [maybeOf] outside build (no rebuild when it changes).
  static FeedSpaceState? read(BuildContext context) => context.getInheritedWidgetOfExactType<FeedSpaceScope>()?.space;

  @override
  bool updateShouldNotify(FeedSpaceScope old) => old.tab != tab || old.tabsShown != tabsShown || old.space != space;
}

/// Back from a page: within its catalog's tab (see [FeedSpaceState.back]),
/// else the page before.
void goBack(BuildContext context) {
  final space = FeedSpaceScope.maybeOf(context);
  if (space != null) {
    space.back();
  } else {
    Navigator.of(context).maybePop();
  }
}

/// The header's catalog name clicked (Python _on_server_pill_clicked): from
/// Search, Browse's first page; else [goCatalogHome].
void catalogHeaderTapped(BuildContext context, BrowseTrail trail, StartRoute? startRoute) {
  final space = FeedSpaceScope.maybeOf(context);
  if (space != null && space.tab == FeedTab.search) {
    space.browseHome();
  } else {
    goCatalogHome(context, trail, startRoute);
  }
}

/// The back arrow for a tab's first page, which its own navigator can't go
/// back from (null elsewhere: the usual arrow).
Widget? feedSpaceLeading(BuildContext context) {
  if (FeedSpaceScope.maybeOf(context) == null || Navigator.of(context).canPop()) return null;
  return IconButton(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    icon: const BackButtonIcon(),
    onPressed: () => goBack(context),
  );
}

/// The header's search icon, on Browse's pages in a catalog that can search:
/// it opens Search, showing the tabs (null elsewhere).
Widget? feedSpaceSearchAction(BuildContext context) {
  final space = FeedSpaceScope.maybeOf(context);
  if (space == null || space.tab != FeedTab.browse) return null;
  return ValueListenableBuilder<String?>(
    valueListenable: space.searchTemplateListenable,
    builder: (context, template, _) => template == null
        ? const SizedBox.shrink()
        : IconButton(
            tooltip: kSearchActionTooltip,
            icon: const AppIcon(kSearchTabIcon),
            onPressed: () => space.select(FeedTab.search),
          ),
  );
}

/// An AppBar's bottom inside a catalog: the tabs (once shown), with the
/// loading bar under them; else just the loading bar. The bar shows while
/// [loading] or, given [coversPending], while covers are still loading.
PreferredSizeWidget? feedSpaceAppBarBottom(BuildContext context, Map<String, Color> colors,
    {required bool loading, ValueListenable<int>? coversPending}) {
  // port: theme_manager.py QProgressBar (brand chunk on a bg_item_hover track)
  Widget bar() => LinearProgressIndicator(
      minHeight: kFeedTabProgressHeight, color: colors['brand_primary'], backgroundColor: colors['bg_item_hover']);
  final Widget? progress = coversPending != null
      ? ValueListenableBuilder<int>(
          valueListenable: coversPending,
          builder: (context, covers, _) => loading || covers > 0 ? bar() : const SizedBox.shrink())
      : loading
          ? bar()
          : null;
  final space = FeedSpaceScope.maybeOf(context);
  if (space == null || !space.tabsShown) {
    return progress == null
        ? null
        : PreferredSize(preferredSize: const Size.fromHeight(kFeedTabProgressHeight), child: progress);
  }
  final height = FeedTabs.heightOf() + kFeedTabProgressHeight;
  return PreferredSize(
    preferredSize: Size.fromHeight(height),
    child: Column(children: [
      const FeedTabs(),
      SizedBox(height: kFeedTabProgressHeight, child: progress),
    ]),
  );
}

/// Python's Browse and Search tab buttons.
class FeedTabs extends ConsumerWidget {
  const FeedTabs({super.key});

  /// Its height at the current scale.
  static double heightOf() {
    final s = UIConstants.s;
    return s(kFeedTabFontSize) * kFeedTabLineHeight + 2 * s(kFeedTabPadV) + s(kFeedTabUnderline);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final space = FeedSpaceScope.maybeOf(context)!;
    final colors = ref.watch(themeProvider).colors;
    Widget tab(FeedTab t, String label, String icon) =>
        _FeedTabButton(label: label, icon: icon, active: space.tab == t, colors: colors, onTap: () => space.select(t));
    return SizedBox(
      height: heightOf(),
      child: Row(children: [
        tab(FeedTab.browse, kBrowseTabLabel, kBrowseTabIcon),
        tab(FeedTab.search, kSearchTabLabel, kSearchTabIcon),
        const Spacer(),
        IconButton(
          tooltip: kCloseTabsTooltip,
          icon: AppIcon('close', size: UIConstants.s(kFeedTabIconSize), color: colors['content_secondary']),
          padding: EdgeInsets.symmetric(horizontal: UIConstants.s(kFeedTabPadH)),
          constraints: const BoxConstraints(),
          onPressed: space.closeTabs,
        ),
      ]),
    );
  }
}

class _FeedTabButton extends StatefulWidget {
  final String label;
  final String icon;
  final bool active;
  final Map<String, Color> colors;
  final VoidCallback onTap;

  const _FeedTabButton({required this.label, required this.icon, required this.active, required this.colors, required this.onTap});

  @override
  State<_FeedTabButton> createState() => _FeedTabButtonState();
}

class _FeedTabButtonState extends State<_FeedTabButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final colors = widget.colors;
    final color = widget.active
        ? colors['brand_primary']
        : _hover
            ? colors['content_primary']
            : colors['content_secondary'];
    return Semantics(
      button: true,
      selected: widget.active,
      label: widget.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: s(kFeedTabPadH), vertical: s(kFeedTabPadV)),
            decoration: BoxDecoration(
              color: widget.active || _hover ? colors['bg_item_hover'] : null,
              border: Border(
                bottom: BorderSide(
                  color: widget.active ? colors['brand_primary']! : Colors.transparent,
                  width: s(kFeedTabUnderline),
                ),
              ),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              AppIcon(widget.icon, size: s(kFeedTabIconSize), color: color),
              SizedBox(width: s(kFeedTabIconGap)),
              Text(widget.label,
                  style: TextStyle(fontSize: s(kFeedTabFontSize), height: kFeedTabLineHeight, color: color)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Tells [onChange] of every page pushed, popped, removed or replaced.
class _StackObserver extends NavigatorObserver {
  final VoidCallback onChange;
  _StackObserver(this.onChange);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => onChange();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => onChange();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => onChange();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => onChange();
}
