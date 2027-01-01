// The v2 feed browser: one scroll view of section headers, ribbons and
// fixed-extent grids, with a sparse main grid for large paged feeds.
//
// port: ui/views/feed_browser.py, ui/views/scrolled_feed_view.py
// Behaviour and paging rules live in data/feed/feed_session.dart and core.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../../core/feed/card_cursor.dart';
import '../../core/feed/facets.dart';
import '../../core/feed/feed_navigation.dart';
import '../../core/feed/feed_page.dart';
import '../../core/feed/feed_reconciler.dart';
import '../../core/paging/page_fetch.dart';
import '../../data/feed/feed_session.dart';
import '../../data/images/cover_cache.dart';
import '../../data/images/image_providers.dart';
import '../../data/local/database.dart';
import '../../data/opds/opds_http.dart';
import '../../data/opds/opds_providers.dart';
import '../../core/platform/app_mode.dart';
import '../keys/tv_focus.dart';
import '../../data/providers.dart';
import '../../data/reader/catalog_books.dart';
import '../reader/reader_screen.dart';
import '../components/card_ribbon.dart';
import '../components/section_header.dart';
import '../components/see_all_button.dart';
import '../feed/browse_trail.dart';
import '../feed/feed_space.dart';
import '../feed/card_cursor_controller.dart';
import '../feed/feed_card.dart';
import '../feed/book_list_row.dart';
import '../feed/nav_list_row.dart';
import '../components/confirm_dialog.dart';
import '../feed/feed_icon.dart';
import '../feed/feed_scrollbar.dart';
import '../feed/facets_panel.dart';
import '../feed/card_size_gestures.dart';
import '../components/debug_bar.dart';
import '../components/position_pill.dart';
import '../feed/view_options.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import '../window_title.dart';
import 'comic_detail_view.dart';
import '../keys/view_help.dart';
import '../components/header_overflow_menu.dart';
import '../feed/quick_details.dart';
import '../feed/book_download.dart';
import '../components/app_icon.dart';
import '../../core/feed/card_selection.dart';
import '../components/selection_bar.dart';
import '../feed/card_keyboard.dart';
import '../components/downloads_button.dart';
import '../components/card_grid.dart';

/// Python LoadingOverlay: the catalog icon while a feed loads.
const double kLoadingFeedIconSize = 256;
const double kLoadingFeedIconOpacity = 0.15;

/// Preference key prefix for collapsed sections, per page.
const String kCollapsedSectionsPrefKey = 'v2.collapsed_sections.';

/// Preference key prefix for the sections expanded on a page that the
/// catalog's always-collapsed groups would collapse (the page's choice
/// wins).
const String kExpandedSectionsPrefKey = 'v2.expanded_sections.';

/// The pages whose collapsed sections are kept, most recently changed
/// first: the oldest beyond [kCollapsedPagesKept] are forgotten, so the
/// saved pages don't build up without end.
const String kCollapsedPagesPrefKey = 'v2.collapsed_pages';
const int kCollapsedPagesKept = 200;

/// Saves the sections collapsed on [page], and those [expanded] there
/// against the catalog's always-collapsed groups. Neither: nothing kept.
void saveCollapsedSections(SharedPreferences prefs, String page, Set<String> ids, {Set<String> expanded = const {}}) {
  void store(String key, Set<String> v) => v.isEmpty ? prefs.remove(key) : prefs.setStringList(key, v.toList());
  final pages = (prefs.getStringList(kCollapsedPagesPrefKey) ?? const []).where((p) => p != page).toList();
  store('$kCollapsedSectionsPrefKey$page', ids);
  store('$kExpandedSectionsPrefKey$page', expanded);
  if (ids.isNotEmpty || expanded.isNotEmpty) {
    pages.insert(0, page);
    for (final old in pages.skip(kCollapsedPagesKept)) {
      prefs.remove('$kCollapsedSectionsPrefKey$old');
      prefs.remove('$kExpandedSectionsPrefKey$old');
    }
  }
  prefs.setStringList(kCollapsedPagesPrefKey, pages.take(kCollapsedPagesKept).toList());
}

/// How long the scroll position label stays after scrolling stops.
const Duration kPositionLabelLinger = Duration(milliseconds: 900);


/// Reloading a view: one arrow (Feather rotate-cw); a library scan, which
/// syncs with the folders, has its own (kScanLibraryIcon).
const String kReloadIcon = 'reload';
class FeedBrowserView extends ConsumerStatefulWidget {
  /// The catalog: its `url` is the feed shown, its `name` the catalog's.
  final Feed feed;

  /// This page's breadcrumb: the title of the link that opened it (Python
  /// navigate_requested title), and an optional icon. Without a title the
  /// page's own title is used.
  final String? title;
  final String? crumbIcon;

  /// The trail of the page that opened this one (none for a catalog's
  /// first page).
  final BrowseTrail? from;

  /// Load from the server, bypassing the feed cache (Python force_refresh).
  final bool refresh;

  const FeedBrowserView({super.key, required this.feed, this.title, this.crumbIcon, this.from, this.refresh = false});

  @override
  ConsumerState<FeedBrowserView> createState() => _FeedBrowserViewState();
}

class _FeedBrowserViewState extends ConsumerState<FeedBrowserView> {
  late final FeedAuth _auth = FeedAuth.fromFeed(widget.feed);
  late final FeedSession _session;
  late final CoverCache _covers;
  final ScrollController _scroll = ScrollController();
  late final CardCursorController _cursor = CardCursorController(_scroll);
  final FocusNode _focus = FocusNode(debugLabel: 'feed browser');

  /// TV mode: the header's buttons, Up from the top row of cards.
  final FocusNode _headerFocus = FocusNode(debugLabel: 'feed browser header');

  /// TV: the selection bar's buttons (in select mode, between the header
  /// and the cards).
  final FocusNode _barFocus = FocusNode(debugLabel: 'feed browser selection bar');

  bool get _tv => ref.watch(appModeProvider) == AppMode.tv;

  /// Select mode (Python _bulk_selection_mode) and the cards selected.
  final CardSelection<CardSpot> _selection = CardSelection();
  /// The sections collapsed on this page, and those expanded here that
  /// the catalog's always-collapsed groups ([_alwaysCollapsed], by name)
  /// would collapse.
  Set<String> _collapsed = {};
  Set<String> _expanded = {};
  Set<String> _alwaysCollapsed = {};
  String? _positionLabel;

  /// URL of the page last shown, to notice paged-mode page changes.
  String? _shownUrl;
  Timer? _labelTimer;

  /// Set on a catalog's first page: the window title names the catalog.
  WindowTitle? _windowTitle;

  /// This page, as its collapsed sections are saved.
  String get _page => FeedReconciler.normalizeUrl(widget.feed.url);

  @override
  void initState() {
    super.initState();
    _session = FeedSession(
      loader: ref.read(feedLoaderProvider(_auth)),
      url: widget.feed.url,
      paged: widget.feed.pagingMode == kPagingModePaged,
      allowNonComics: ref.read(settingsProvider).allowNonComics,
    )..addListener(_onSession);
    _covers = ref.read(coverCacheProvider(_auth));
    final prefs = ref.read(sharedPreferencesProvider);
    _collapsed = (prefs.getStringList('$kCollapsedSectionsPrefKey$_page') ?? const []).toSet();
    _expanded = (prefs.getStringList('$kExpandedSectionsPrefKey$_page') ?? const []).toSet();
    ref.read(databaseProvider).collapsedGroupsOf(widget.feed.id).then((names) {
      if (mounted) setState(() => _alwaysCollapsed = names);
    });
    _session.load(refresh: widget.refresh);
    if (widget.from == null) {
      // Python load_url: a visit fetches the catalog's icon if it is not
      // stored yet, for next time (showing one never fetches).
      final iconUrl = widget.feed.iconUrl;
      if (iconUrl != null && iconUrl.isNotEmpty) {
        final dio = createOpdsDio(_auth);
        unawaited(ref.read(feedIconStoreProvider).fetchIfMissing(iconUrl, dio).whenComplete(dio.close));
      }
      final title = ref.read(windowTitleProvider);
      _windowTitle = title;
      title.setSectionDetail(kCatalogsSection, widget.feed.name);
    }
  }

  /// The catalog this page is in, if any (told of select mode).
  FeedSpaceState? _space;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _space = FeedSpaceScope.read(context);
    _session.titles = feedFallbackTitles(context.l10n);
    // Browse's first page: reloaded when the header is clicked from Search.
    if (widget.from == null) _space?.browseRootReload = () => _session.load(refresh: true);
  }

  /// TV: Down from the header: the selection bar (in select mode), else
  /// the cards.
  void _fromHeader() {
    if (!_selection.on || !TvRow.enter(_barFocus)) _focus.requestFocus();
  }

  @override
  void dispose() {
    _space?.noteSelecting(this, false);
    _windowTitle?.clearSectionDetail(kCatalogsSection, widget.feed.name);
    _labelTimer?.cancel();
    _session
      ..removeListener(_onSession)
      ..dispose();
    _cursor.dispose();
    _focus.dispose();
    _headerFocus.dispose();
    _barFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The kind of feed the catalog last answered with (the catalog list's
  /// badge), saved when a page shows another.
  late String? _feedKind = widget.feed.feedKind;

  void _noteFeedKind() {
    final page = _session.page;
    if (page == null) return;
    final kind = page.opds12 ? kFeedKindOpds12 : kFeedKindOpds2;
    if (kind == _feedKind) return;
    _feedKind = kind;
    ref.read(databaseProvider).setFeedKind(widget.feed.id, kind);
  }

  void _onSession() {
    if (!mounted) return;
    // Python _sticky_search_templates: the catalog's search, from any page.
    FeedSpaceScope.read(context)?.noteSearchTemplate(_session.page?.searchTemplate);
    _noteFeedKind();
    // A page loading, or another page (paged mode): its cards are new.
    if (_session.status == FeedSessionStatus.loading || _session.url != _shownUrl) {
      _cursor.clear();
      _selection.clearItems();
    }
    setState(() {});
    final jump = _session.takeJumpIndex();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (jump != null) {
        _scrollToMainIndex(jump);
      } else if (_session.status == FeedSessionStatus.ready && _session.url != _shownUrl) {
        // A new page (paged mode) starts at the top, as Python's render.
        if (_shownUrl != null && _scroll.hasClients) _scroll.jumpTo(0);
      }
      if (_session.status == FeedSessionStatus.ready) _shownUrl = _session.url;
      // Content may still be shorter than the screen: keep loading.
      _maybeLoadMore();
    });
  }

  /// Scrolls the main grid so item [index] is on the top row. Only for a
  /// single-section page, where the grid starts at the top of the scroll.
  void _scrollToMainIndex(int index, {CardMetrics? metrics}) {
    if (!mounted || !_scroll.hasClients || _session.sections.length != 1) return;
    final settings = ref.read(settingsProvider);
    final m = metrics ?? CardMetrics.of(settings.cardScale, showLabels: settings.showLabels);
    final list = _kindOf(0) == _SectionKind.mainList;
    final columns = list ? 1 : cardColumns(context.size?.width ?? 0, m);
    final target = (index ~/ columns) * (list ? _rowExtent(0) : m.height);
    _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent));
  }

  String get _pagingMode => _session.paged ? kPagingModePaged : kPagingModeScrolled;

  void _setPaged(bool paged) {
    if (paged == _session.paged) return;
    _session.setPaged(paged);
    ref.read(databaseProvider).setFeedPagingMode(widget.feed.id, _pagingMode);
  }

  void _maybeLoadMore() {
    if (!mounted || !_session.canLoadMore || _session.loadingMore || _session.loadMoreError != null) return;
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    if (shouldLoadNext(
      contentHeight: pos.maxScrollExtent + pos.viewportDimension,
      scrollOffset: pos.pixels,
      viewportHeight: pos.viewportDimension,
      minThreshold: UIConstants.s(kInfiniteScrollMinThreshold),
    )) {
      _session.loadMore();
    }
  }

  /// The page's own choice, else the catalog's always-collapsed groups.
  bool _isCollapsed(FeedSection s) =>
      _collapsed.contains(s.sectionId) || (_alwaysCollapsed.contains(s.title) && !_expanded.contains(s.sectionId));

  void _toggleSection(FeedSection s) {
    final id = s.sectionId;
    if (_isCollapsed(s)) {
      _setCollapsed(_collapsed..remove(id), expanded: _alwaysCollapsed.contains(s.title) ? (_expanded..add(id)) : _expanded);
    } else {
      _setCollapsed(_collapsed..add(id), expanded: _expanded..remove(id));
    }
  }

  /// [ids] collapsed on this page and [expanded] (none: all as the
  /// catalog's groups say) expanded.
  void _setCollapsed(Set<String> ids, {Set<String> expanded = const {}}) {
    setState(() {
      _collapsed = ids;
      _expanded = expanded;
    });
    saveCollapsedSections(ref.read(sharedPreferencesProvider), _page, ids, expanded: expanded);
  }

  /// Every section expanded on this page (against the catalog's groups too).
  void _expandAll() =>
      _setCollapsed({}, expanded: {for (final s in _session.sections) if (_alwaysCollapsed.contains(s.title)) s.sectionId});

  void _collapseAll() => _setCollapsed({for (final s in _session.sections) s.sectionId});

  /// [s]'s name as one of the catalog's always-collapsed groups, or not:
  /// on, it collapses here at once; off, the page's own choice is left.
  void _toggleAlwaysCollapsed(FeedSection s) {
    final names = {..._alwaysCollapsed};
    if (!names.remove(s.title)) names.add(s.title);
    final named = {for (final x in _session.sections) if (x.title == s.title) x.sectionId};
    setState(() => _alwaysCollapsed = names);
    _setCollapsed(_collapsed, expanded: _expanded.difference(named));
    ref.read(databaseProvider).setCollapsedGroups(widget.feed.id, names);
  }

  Future<void> _showFacets(BuildContext anchor, List<FacetGroup> groups) async {
    final picked = await showFacets(anchor, groups);
    if (picked == null || !mounted) return;
    final (group, option) = picked;
    if (option.active) return;
    // Like Python, each choice is a new step in the history: back undoes it.
    _push(option.url, facetCrumbTitle(group.title, option.title), icon: kCrumbIconFilter);
  }

  /// One card-size step bigger (+1) or smaller (-1), from a gesture. In a
  /// single-section grid the first visible item stays at the top.
  void _stepCardSize(int delta) {
    final first = _session.firstVisibleIndex;
    if (!stepCardScale(ref, delta) || first == null) return;
    final settings = ref.read(settingsProvider);
    final m = CardMetrics.of(settings.cardScale, showLabels: settings.showLabels);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToMainIndex(first, metrics: m));
  }

  void _showViewOptions(BuildContext anchor) {
    showViewOptions(anchor,
        paged: _session.paged,
        onPagedChanged: _setPaged,
        skipDetail: _skipDetail,
        onSkipDetailChanged: _setSkipDetail,
        labelFocus: labelFocusOf(ref, widget.feed),
        onLabelFocusChanged: _setLabelFocus,
        layout: layoutOf(ref, widget.feed),
        onLayoutChanged: _setLayout,
        pathBar: true,
        opds12: _session.page?.opds12 ?? false);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollUpdateNotification) {
      _maybeLoadMore();
      _updatePositionLabel();
    }
    return false;
  }

  void _updatePositionLabel() {
    final g = _session.grid;
    final first = _session.firstVisibleIndex;
    if (!_session.isSparse || g == null || first == null) return;
    final label = context.l10n.browserPosition(first + 1, g.total, pageAtIndex(first, g.itemsPerPage));
    _labelTimer?.cancel();
    _labelTimer = Timer(kPositionLabelLinger, () {
      if (mounted) setState(() => _positionLabel = null);
    });
    if (label != _positionLabel) setState(() => _positionLabel = label);
  }

  /// This page's crumb title: the link's title (else the page's, else the
  /// catalog's), with " (Page N)" in paged mode (Python _sync_history_title).
  String get _crumbTitle {
    final p = _session.page;
    final base = widget.title ?? (p?.title.isNotEmpty == true ? p!.title : widget.feed.name);
    return _session.paged && p != null ? pagedTitle(base, p.currentPage) : base;
  }

  /// The trail up to and including this page.
  BrowseTrail get _trail {
    final crumb = Crumb(
      title: _crumbTitle,
      icon: widget.crumbIcon,
      route: ModalRoute.of(context)!,
      url: widget.feed.url,
      reload: () => _session.load(refresh: true),
    );
    final p = _session.page;
    final header = p == null ? (widget.from?.browserTitle ?? '') : browserTitleOf(p.title, p.subtitle);
    return BrowseTrail(
      crumbs: [...?widget.from?.crumbs, crumb],
      browserTitle: header,
      startUrl: _session.startUrl ?? widget.from?.startUrl,
    );
  }

  /// Opens [url] in a new browser page of this catalog, in this mode.
  void _push(String url, String title, {String? icon, bool refresh = false}) {
    final trail = _trail;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FeedBrowserView(
          feed: widget.feed.copyWith(url: url, pagingMode: _pagingMode),
          title: title,
          crumbIcon: icon,
          from: trail,
          refresh: refresh,
        ),
      ),
    );
  }

  /// Python navigate_requested(self_url, title): a section's full feed.
  void _openSection(FeedSection s) => _push(s.selfUrl!, s.title);

  /// [shelf] gives the books of the section [item] is in.
  void _open(FeedItem item, List<FeedItem> Function() shelf) {
    // Relative links resolve against the page on screen (Python
    // _last_loaded_url), which in paged mode is not the starting URL.
    final base = _session.url;
    final target = folderTarget(item, base);
    if (target != null) {
      _push(target, item.title);
      return;
    }
    final pub = item.rawPub;
    if (pub == null) return;
    if (_skipDetail) {
      // As the detail page's Read: its pages listed, or a manifest linked
      // (OPDS 2 servers).
      if (streamsPages(pub)) _readHere(item, bookShelf(shelf(), base), base);
      return;
    }
    final trail = _trail;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComicDetailView(
          catalogPublication: pub,
          baseUrl: base,
          coverUrl: item.coverUrl,
          feed: widget.feed,
          from: trail,
          // Python gather_context_pubs: the section's books (not folders).
          catalogShelf: bookShelf(shelf(), base),
        ),
      ),
    );
  }

  /// Python on_item_clicked with skip_detail_view: a streamable book opens
  /// in the reader over this page, reading on through [books]; leaving it
  /// comes back here. A book that can't stream opens nothing.
  void _readHere(FeedItem item, List<FeedItem> books, String base) {
    final settings = ref.read(settingsProvider);
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      builder: (_) => ReaderScreen(
        book: catalogStreamBook(item, base, auth: _auth, deviceId: settings.deviceId, seriesFirst: _seriesFirst),
        shelf: catalogReaderShelf(books, base, auth: _auth, deviceId: settings.deviceId, seriesFirst: _seriesFirst),
        shelfIndex: books.indexOf(item),
      ),
    ));
  }

  /// Whether [item] has a page to open: always, unless the catalog skips
  /// the detail page and the book can't stream (Python disables Details).
  bool _canOpen(FeedItem item) {
    final pub = item.rawPub;
    return !_skipDetail || pub == null || streamsPages(pub);
  }

  /// Skip Book Details as now set (watched in [build]): as changed while
  /// the app runs, else this page's copy of the catalog.
  bool get _skipDetail => ref.read(feedSkipDetailProvider(widget.feed.id)) ?? widget.feed.skipDetailView;

  /// Label Focus: Series, the books' titles led by their series
  /// (watched in [build]).
  bool get _seriesFirst => seriesFirstIn(ref, widget.feed);

  void _setLabelFocus(String focus) {
    ref.read(feedLabelFocusProvider(widget.feed.id).notifier).state = focus;
    ref.read(databaseProvider).setFeedLabelFocus(widget.feed.id, focus);
  }

  String get _layout => layoutOf(ref, widget.feed);

  void _setLayout(String layout) {
    ref.read(feedLayoutProvider(widget.feed.id).notifier).state = layout;
    ref.read(databaseProvider).setFeedLayout(widget.feed.id, layout);
  }

  void _setSkipDetail(bool skip) {
    ref.read(feedSkipDetailProvider(widget.feed.id).notifier).state = skip;
    ref.read(databaseProvider).setFeedSkipDetailView(widget.feed.id, skip);
  }

  /// Python BaseBrowserView get_help_popover_*: its keys come later.
  @override
  Widget build(BuildContext context) {
    ref.watch(feedSkipDetailProvider(widget.feed.id)); // the cards' state follows it
    ref.watch(feedLabelFocusProvider(widget.feed.id)); // and their titles
    ref.watch(feedLayoutProvider(widget.feed.id)); // and their layout
    return _build(context);
  }

  Widget _build(BuildContext context) => ViewHelp(
        title: context.l10n.browserHelpTitle,
        // Python BaseBrowserView get_help_popover_sections: the keys
        // handled so far.
        sections: [
          ...cardKeysHelp(context.l10n, layout: context.l10n.browserHelpLayout, bulk: context.l10n.browserHelpBulk),
          if (FeedSpaceScope.maybeOf(context) != null) feedControlsHelp(context.l10n),
        ],
        // Python: leave select mode first; then the page before, or (from
        // a catalog's first page) the catalog list.
        onBack: () {
          if (_selection.on) {
            _setSelecting(false);
          } else {
            goBack(context);
          }
        },
        onRefresh: () => _session.load(refresh: true),
        // Android's back as Esc: select mode is left first.
        child: PopScope(
          canPop: !_selection.on,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _setSelecting(false);
          },
          child: _buildView(context),
        ),
      );

  Widget _buildView(BuildContext context) {
    final colors = ref.watch(themeProvider).colors;
    final page = _session.page;
    final trail = _trail;
    final crumbs = showBreadcrumbs(ref);
    // Touch devices pull the page down to refresh: no button.
    final refreshButton = ref.watch(appModeProvider) != AppMode.touch;
    final search = feedSpaceSearchAction(context);
    final facets = page == null ? const <FacetGroup>[] : facetGroupsOf(page, _session.url);
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: TvHeader(
        node: _headerFocus,
        onExit: _fromHeader,
        enabled: _tv,
        child: AppBar(
        title: CatalogHeaderTitle(
          feed: widget.feed,
          browserTitle: trail.browserTitle,
          onTap: () => catalogHeaderTapped(
                context,
                trail,
                (start, from) => catalogPageRoute(widget.feed.copyWith(pagingMode: _pagingMode), start, kStartCrumbTitle, from,
                    refresh: true),
              ),
        ),
        leading: feedSpaceLeading(context),
        backgroundColor: colors['bg_sidebar'],
        foregroundColor: colors['content_primary'],
        elevation: 0,
        bottom: feedSpaceAppBarBottom(context, colors,
            loading: _session.fetchingPages > 0 || _session.status == FeedSessionStatus.loading,
            coversPending: _covers.pending),
        actions: foldHeaderActions(context)
            ? [
                ?search,
                const DownloadsButton(),
                HeaderOverflowMenu(
                  items: (anchor) => [
                    MenuItemButton(
                      leadingIcon: _selection.on ? const Icon(Icons.check) : const AppIcon('select'),
                      onPressed: () => _setSelecting(!_selection.on),
                      child: Text(context.l10n.selectMode),
                    ),
                    if (facets.isNotEmpty)
                      MenuItemButton(
                        leadingIcon: const Icon(Icons.filter_list),
                        onPressed: () => _showFacets(anchor(), facets),
                        child: Text(context.l10n.browserFilterSort),
                      ),
                    if (refreshButton)
                      MenuItemButton(
                        leadingIcon: const AppIcon(kReloadIcon),
                        onPressed: () => _session.load(refresh: true),
                        child: Text(context.l10n.commonRefresh),
                      ),
                    MenuItemButton(
                      leadingIcon: const AppIcon('sliders'),
                      onPressed: () => _showViewOptions(anchor()),
                      child: Text(context.l10n.browserViewOptions),
                    ),
                  ],
                ),
              ]
            : [
          ?search,
          const DownloadsButton(),
          if (facets.isNotEmpty)
            Builder(
              builder: (anchor) => IconButton(
                tooltip: context.l10n.browserFilterSort,
                icon: const Icon(Icons.filter_list),
                onPressed: () => _showFacets(anchor, facets),
              ),
            ),
          // Python btn_select: checkable.
          IconButton(
            tooltip: context.l10n.selectMode,
            isSelected: _selection.on,
            icon: AppIcon('select', color: colors['content_primary']),
            selectedIcon: AppIcon('select', color: colors['brand_primary']),
            onPressed: () => _setSelecting(!_selection.on),
          ),
          if (refreshButton)
            IconButton(
              tooltip: context.l10n.commonRefresh,
              icon: const AppIcon(kReloadIcon),
              onPressed: () => _session.load(refresh: true),
            ),
          // Last: its panel drops flush with the window's edge.
          Builder(
            builder: (anchor) => IconButton(
              tooltip: context.l10n.browserViewOptions,
              icon: const AppIcon('sliders'),
              onPressed: () => _showViewOptions(anchor),
            ),
          ),
              ],
      )),
      body: BrowseScope(trail: trail, child: Column(children: [
        if (crumbs) BreadcrumbBar(crumbs: trail.crumbs, colors: colors),
        DebugBar(position: trail.crumbs.length, urls: [(label: kDebugPageLabel, url: _session.url)]),
        if (_selection.on)
          SelectionBar(
            count: _selection.count,
            colors: colors,
            onCancel: () => _setSelecting(false),
            tvNode: _tv ? _barFocus : null,
            tvDown: _focus.requestFocus,
            tvUp: () => TvHeader.enter(_headerFocus),
            actions: [SelectionBarAction(label: context.l10n.detailDownload, iconName: 'download', onPressed: _bulkDownload)],
          ),
        Expanded(child: switch (_session.status) {
        // Python LoadingOverlay: the catalog's icon, large and faint.
        FeedSessionStatus.loading when _session.page == null => Center(
            child: Opacity(
              opacity: kLoadingFeedIconOpacity,
              child: FeedIcon(feed: widget.feed, size: UIConstants.s(kLoadingFeedIconSize)),
            ),
          ),
        FeedSessionStatus.error => _ErrorView(
          message: _session.errorMessage ?? context.l10n.browserLoadError,
          colors: colors,
          onRetry: () => _session.load(refresh: true),
        ),
        _ => _content(colors),
      }),
      ])),
      bottomNavigationBar: _session.paged && _session.hasPaging && _session.page != null
          ? _PagingBar(session: _session, colors: colors)
          : null,
    );
  }

  Widget _content(Map<String, Color> colors) {
    final settings = ref.watch(settingsProvider);
    final metrics = CardMetrics.of(settings.cardScale, showLabels: settings.showLabels);
    final sections = _session.sections;
    final multi = sections.length > 1;

    final slivers = <Widget>[];
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      final collapsed = _isCollapsed(s);
      if (multi) {
        slivers.add(
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: s.title,
              collapsed: collapsed,
              colors: colors,
              onToggle: () => _toggleSection(s),
              cursor: _cursor,
              section: i,
              seeAllLabel: s.selfUrl == null ? null : seeAllLabel(context.l10n, s.totalItems, shown: s.items.length),
              onSeeAll: s.selfUrl == null ? null : () => _openSection(s),
              // Python _show_header_context_menu.
              menuItems: [
                MenuItemButton(onPressed: _expandAll, child: Text(context.l10n.commonExpandAll)),
                MenuItemButton(onPressed: _collapseAll, child: Text(context.l10n.commonCollapseAll)),
                // Not in Python: a group the catalog repeats on every page
                // (Codex's Top Collections), collapsed on each to start.
                // Offered only when Settings > Advanced says so.
                if (settings.alwaysCollapseMenu)
                CheckboxMenuButton(
                  value: _alwaysCollapsed.contains(s.title),
                  onChanged: (_) => _toggleAlwaysCollapsed(s),
                  child: Text(context.l10n.groupAlwaysCollapse),
                ),
              ],
            ),
          ),
        );
      }
      if (collapsed) continue;
      final section = i;
      Widget card(int index) => _card((section: section, index: index), metrics, colors);
      switch (_kindOf(i)) {
        case _SectionKind.main:
          slivers.add(_MainGrid(session: _session, metrics: metrics, builder: card));
        case _SectionKind.mainList:
          slivers.add(_MainGrid(session: _session, metrics: metrics, builder: card, listRow: _rowExtent(i)));
        case _SectionKind.list:
          slivers.add(_RowList(count: s.items.length, extent: _rowExtent(i), builder: card));
        case _SectionKind.ribbon:
          slivers.add(
            SliverToBoxAdapter(
              child: CardRibbon(
                itemCount: s.items.length,
                itemBuilder: (context, index) => card(index),
                cardHeight: metrics.height,
                itemExtent: metrics.ribbonExtent,
                padding: cardGridPadding,
              ),
            ),
          );
        case _SectionKind.grid:
          slivers.add(_StaticGrid(count: s.items.length, metrics: metrics, builder: card));
      }
    }
    slivers.add(
      SliverToBoxAdapter(
        child: _Footer(session: _session, colors: colors),
      ),
    );

    // The keyboard cursor's keys; a click or the wheel leaves cursor mode
    // (Python eventFilter).
    return CardKeyboard(
      focusNode: _focus,
      cursor: _cursor,
      tv: _tv,
      header: _selection.on ? _barFocus : _headerFocus,
      actions: CardKeyActions(
        shapes: _cursorShapes,
        open: (spot) {
          final item = _itemAt(spot);
          if (item != null) _open(item, () => _shelfOf(spot.section));
        },
        menu: _quickDetails,
        toggleSelected: _toggleSelected,
        selecting: _selection.on,
        toggleSelecting: () => _setSelecting(!_selection.on),
        bulkKeys: {LogicalKeyboardKey.keyD: _bulkDownload},
        viewKeys: _viewKeys,
        toggleSection: (section) => _toggleSection(_session.sections[section]),
        hasMore: _hasMore,
        openMore: (section) => _openSection(_session.sections[section]),
        shiftViewKeys: {LogicalKeyboardKey.keyZ: (_) => stepCardScale(ref, -1)},
      ),
        child: CardSizeGestures(
      onStep: _stepCardSize,
      child: RefreshIndicator(
        onRefresh: () => _session.load(refresh: true),
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: Stack(
            children: [
              FeedScrollbar(
                controller: _scroll,
                color: colors['content_secondary']!.withValues(alpha: 0.6),
                onThumbHeld: (held) => _session.fetchHeld = held,
                child: CustomScrollView(
                  key: _cursor.viewportKey,
                  controller: _scroll,
                  physics: const CardSizeScrollPhysics(),
                  slivers: slivers,
                ),
              ),
              if (_positionLabel != null)
                Positioned(
                  top: UIConstants.s(8),
                  right: UIConstants.s(24),
                  child: PositionPill(text: _positionLabel!, colors: colors),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  /// The card at [spot] (its section and place), the keyboard cursor's
  /// ring on it when there.
  Widget _card(CardSpot spot, CardMetrics metrics, Map<String, Color> colors) {
    final item = _itemAt(spot);
    final kind = _kindOf(spot.section);
    // A row for a book, or for a place still loading in a list that may
    // hold books (as a card, an empty item is loading).
    final loading = item == null || item.type == ItemType.empty;
    final book = loading ? !_session.sections[spot.section].isNavigation : item.type == ItemType.book;
    if ((kind == _SectionKind.mainList || kind == _SectionKind.list) && book) {
      return CardCursorTarget(
        cursor: _cursor,
        spot: spot,
        builder: (context, atCursor) => BookListRow(
          item: loading ? null : item,
          first: spot.index == 0,
          last: spot.index == _countOf(spot.section) - 1,
          covers: _covers,
          colors: colors,
          onTap: item == null ? null : () => _selection.on ? _toggleSelected(spot) : _open(item, () => _shelfOf(spot.section)),
          onMenu: hasQuickDetails(item) ? (at) => _quickDetails(spot, at: at) : null,
          atCursor: atCursor,
          selected: _selection.contains(spot),
          seriesFirst: _seriesFirst,
        ),
      );
    }
    if (kind == _SectionKind.mainList || kind == _SectionKind.list) {
      return CardCursorTarget(
        cursor: _cursor,
        spot: spot,
        builder: (context, atCursor) => NavListRow(
          item: item,
          first: spot.index == 0,
          last: spot.index == _countOf(spot.section) - 1,
          covers: _covers,
          colors: colors,
          brandingUrl: widget.feed.iconUrl,
          onTap: item == null ? null : () => _open(item, () => _shelfOf(spot.section)),
          atCursor: atCursor,
        ),
      );
    }
    return CardCursorTarget(
      cursor: _cursor,
      spot: spot,
      builder: (context, atCursor) => FeedCard(
        item: item,
        metrics: metrics,
        covers: _covers,
        colors: colors,
        // Python: in select mode a click selects (Qt MultiSelection).
        onTap: item == null ? null : () => _selection.on ? _toggleSelected(spot) : _open(item, () => _shelfOf(spot.section)),
        onMenu: hasQuickDetails(item) ? () => _quickDetails(spot) : null,
        brandingUrl: widget.feed.iconUrl,
        atCursor: atCursor,
        selected: _selection.contains(spot),
        seriesFirst: _seriesFirst,
      ),
    );
  }

  /// Python's view keys: P paging, T labels, Z card size, \ all sections,
  /// [ the active section, ] its See All. Each gets the active section.
  late final Map<LogicalKeyboardKey, ViewKeyAction> _viewKeys = {
    LogicalKeyboardKey.keyP: (_) => _setPaged(!_session.paged),
    LogicalKeyboardKey.keyT: (_) => toggleCardLabels(ref),
    LogicalKeyboardKey.keyZ: (_) => stepCardScale(ref, 1),
    // Python base_browser: / switches to the Search tab.
    LogicalKeyboardKey.slash: (_) => FeedSpaceScope.read(context)?.select(FeedTab.search),
    LogicalKeyboardKey.backslash: (_) => _toggleAllSections(),
    LogicalKeyboardKey.bracketLeft: (section) {
      if (section != null && _session.sections.length > 1) _toggleSection(_session.sections[section]);
    },
    LogicalKeyboardKey.bracketRight: (section) {
      if (section != null && _hasMore(section)) _openSection(_session.sections[section]);
    },
  };

  /// Section [section]'s header has a More button: it has its own feed,
  /// and there are headers (more than one section).
  bool _hasMore(int section) =>
      _session.sections.length > 1 && section < _session.sections.length && _session.sections[section].selfUrl != null;

  /// Python toggle_all_sections: by the first section's state, all
  /// expanded or all collapsed.
  void _toggleAllSections() {
    final sections = _session.sections;
    if (sections.length < 2) return;
    _isCollapsed(sections.first) ? _expandAll() : _collapseAll();
  }

  /// Python toggle_bulk_selection: leaving select mode drops the selection.
  void _setSelecting(bool on) {
    setState(() => _selection.setOn(on));
    _space?.noteSelecting(this, _selection.on);
  }

  /// Python keyboard_toggle_bulk_item: select mode on, the card in or out.
  void _toggleSelected(CardSpot spot) {
    setState(() => _selection.toggle(spot));
    _space?.noteSelecting(this, _selection.on);
  }

  /// Python _on_bulk_download: the selected books with a download link,
  /// after asking; then select mode ends.
  Future<void> _bulkDownload() async {
    final books = [
      for (final spot in _selection.items)
        if (_itemAt(spot) case final item? when item.downloadUrl != null && item.rawPub != null) item,
    ];
    if (books.isEmpty) {
      await messageDialog(
        context,
        colors: ref.read(themeProvider).colors,
        title: context.l10n.browserNoDownloads,
        message: context.l10n.browserNoDownloadsMessage,
      );
      return;
    }
    final yes = await confirmDialog(
      context,
      colors: ref.read(themeProvider).colors,
      title: context.l10n.browserBulkDownload,
      message: context.l10n.browserBulkDownloadMessage(context.l10n.itemCount(books.length)),
      confirmLabel: context.l10n.commonYes,
      cancelLabel: context.l10n.commonNo,
    );
    if (!yes || !mounted) return;
    final downloads = ref.read(downloadManagerProvider);
    for (final book in books) {
      downloads.startDownload(book.identifier, book.title, book.downloadUrl!, feedHeaders(_auth));
    }
    _setSelecting(false);
  }

  /// Python _show_mini_detail: a book's quick details beside its card.
  void _quickDetails(CardSpot spot, {Offset? at}) {
    final item = _itemAt(spot);
    final card = _cursor.rectOf(spot);
    if (!hasQuickDetails(item) || card == null) return;
    final kind = _kindOf(spot.section);
    final row = kind == _SectionKind.mainList || kind == _SectionKind.list;
    showQuickDetails(
      context: context,
      target: row ? _rowTarget(spot, card, at) : card,
      item: item!,
      baseUrl: _session.url,
      loader: ref.read(feedLoaderProvider(_auth)),
      colors: ref.read(themeProvider).colors,
      // A row's cover is a thumbnail: the popover shows it (a card's is
      // beside it already).
      covers: row ? _covers : null,
      onDetails: _canOpen(item) ? () => _open(item, () => _shelfOf(spot.section)) : null,
      onSelect: () => setState(() {
        _selection.add(spot);
      }),
      // An action on a selected book with others acts on them all.
      selected: _selection.contains(spot),
      bulk: _selection.contains(spot) && _selection.count > 1 ? (count: _selection.count, download: _bulkDownload) : null,
      tv: _tv,
      seriesFirst: _seriesFirst,
      allowNonComics: ref.read(settingsProvider).allowNonComics,
      onDownload: (url) => startBookDownload(
        context,
        ref,
        id: item.identifier,
        title: item.title,
        url: url,
        headers: feedHeaders(_auth),
      ),
    );
  }

  /// What a book row's quick details go beside: the point it was
  /// right-clicked or long-pressed at ([at]), else (the keyboard, a TV
  /// remote) its text, up to where its title or line ends.
  Rect _rowTarget(CardSpot spot, Rect row, Offset? at) {
    if (at != null) return Rect.fromLTRB(at.dx, row.top, at.dx, row.bottom);
    final built = _cursor.contextOf(spot);
    final end = built == null ? null : bookRowTextEnd(built);
    return end == null ? row : Rect.fromLTRB(row.left, row.top, end, row.bottom);
  }

  /// How section [i] is laid out (Python: the main grid; a ribbon on a
  /// page of several sections; otherwise a grid). As a list: every
  /// section in the Lists layout, navigation in the Mixed one ([_layout]).
  _SectionKind _kindOf(int i) {
    final sections = _session.sections;
    final s = sections[i];
    final layout = _layout;
    final list = layout == kCatalogLayoutLists || (layout == kCatalogLayoutMixed && s.isNavigation);
    if (identical(s, _session.main)) return list ? _SectionKind.mainList : _SectionKind.main;
    if (list) return _SectionKind.list;
    if (sections.length > 1 && s.layout == SectionLayout.ribbon) return _SectionKind.ribbon;
    return _SectionKind.grid;
  }

  /// Section [i]'s row height as a list: a navigation row's, a book row's
  /// if it may hold books (a list's rows are all one height).
  double _rowExtent(int i) => UIConstants.s(_session.sections[i].isNavigation ? kNavRowHeight : kBookRowHeight);

  /// Section [i]'s card count (the main section's: the feed's total).
  int _countOf(int i) => switch (_kindOf(i)) {
        _SectionKind.main || _SectionKind.mainList => _session.grid?.total ?? 0,
        _ => _session.sections[i].items.length,
      };

  /// The item at [spot] (null while the main grid's page is loading).
  FeedItem? _itemAt(CardSpot spot) {
    if (_kindOf(spot.section) case _SectionKind.main || _SectionKind.mainList) return _session.mainItem(spot.index);
    final items = _session.sections[spot.section].items;
    return spot.index < items.length ? items[spot.index] : null;
  }

  /// The books of section [i] (the detail page's shelf).
  List<FeedItem> _shelfOf(int i) => switch (_kindOf(i)) {
        _SectionKind.main || _SectionKind.mainList => _session.grid?.loadedItems ?? const [],
        _ => _session.sections[i].items,
      };

  /// The sections as the keyboard cursor sees them (collapsed ones empty);
  /// their headers, shown on a page of several, are stops.
  List<CardSectionShape> _cursorShapes() {
    final settings = ref.read(settingsProvider);
    final metrics = CardMetrics.of(settings.cardScale, showLabels: settings.showLabels);
    final columns = cardColumns(_cursor.viewportKey.currentContext?.size?.width ?? 0, metrics);
    final sections = _session.sections;
    final header = sections.length > 1;
    return [
      for (var i = 0; i < sections.length; i++)
        if (_isCollapsed(sections[i]))
          CardSectionShape.grid(0, columns, header: header)
        else
          switch (_kindOf(i)) {
            _SectionKind.main => CardSectionShape.grid(_countOf(i), columns, header: header),
            _SectionKind.ribbon => CardSectionShape.ribbon(_countOf(i), header: header),
            _SectionKind.grid => CardSectionShape.grid(_countOf(i), columns, header: header),
            // A list: a grid of one column.
            _SectionKind.mainList || _SectionKind.list => CardSectionShape.grid(_countOf(i), 1, header: header),
          },
    ];
  }
}

enum _SectionKind {
  main,

  /// The main section as a list.
  mainList,
  ribbon,
  grid,

  /// A list: rows, not cards.
  list,
}

/// The main grid: every slot of the feed is laid out up front (sparse mode)
/// and reports which items are on screen so their pages can be fetched.
class _MainGrid extends StatelessWidget {
  final FeedSession session;
  final CardMetrics metrics;

  /// The card at a place in the grid.
  final Widget Function(int index) builder;

  /// A list's row height: one column of rows, not cards.
  final double? listRow;
  const _MainGrid({required this.session, required this.metrics, required this.builder, this.listRow});

  @override
  Widget build(BuildContext context) {
    final total = session.grid?.total ?? 0;
    final listRow = this.listRow;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = listRow == null ? cardColumns(constraints.crossAxisExtent, metrics) : 1;
        if (total > 0 && constraints.remainingPaintExtent > 0) {
          final rowExtent = listRow ?? metrics.height;
          final firstRow = (constraints.scrollOffset / rowExtent).floor();
          final lastRow = ((constraints.scrollOffset + constraints.remainingPaintExtent) / rowExtent).ceil() - 1;
          session.reportVisibleRange(firstRow * columns, math.min(total - 1, (lastRow + 1) * columns - 1));
        }
        return SliverPadding(
          padding: listRow == null ? cardGridPadding : navListPadding,
          sliver: listRow != null
              ? SliverFixedExtentList(
                  itemExtent: listRow,
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => builder(i),
                    childCount: total,
                    addAutomaticKeepAlives: false,
                  ),
                )
              : SliverGrid(
                  gridDelegate: cardGridDelegate(columns, metrics),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Center(child: builder(i)),
                    childCount: total,
                    addAutomaticKeepAlives: false,
                  ),
                ),
        );
      },
    );
  }
}

/// A list's padding: a grid's, and a gap below it.
EdgeInsets get navListPadding => cardGridPadding.copyWith(bottom: UIConstants.s(kNavListBottomGap));

/// A section as a list: rows of one joined card, all [extent] high.
class _RowList extends StatelessWidget {
  final int count;
  final double extent;

  /// The row at a place in the list.
  final Widget Function(int index) builder;
  const _RowList({required this.count, required this.extent, required this.builder});

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: navListPadding,
        sliver: SliverFixedExtentList(
          itemExtent: extent,
          delegate: SliverChildBuilderDelegate((context, i) => builder(i), childCount: count, addAutomaticKeepAlives: false),
        ),
      );
}

class _StaticGrid extends StatelessWidget {
  final int count;
  final CardMetrics metrics;

  /// The card at a place in the grid.
  final Widget Function(int index) builder;
  const _StaticGrid({required this.count, required this.metrics, required this.builder});

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        return SliverPadding(
          padding: cardGridPadding,
          sliver: SliverGrid(
            gridDelegate: cardGridDelegate(cardColumns(constraints.crossAxisExtent, metrics), metrics),
            delegate: SliverChildBuilderDelegate(
              (context, i) => Center(child: builder(i)),
              childCount: count,
              addAutomaticKeepAlives: false,
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool collapsed;
  final Map<String, Color> colors;
  final VoidCallback onToggle;

  /// A stop for the keyboard cursor (a TV's D-pad); Right from it goes to
  /// the See All button.
  final CardCursorController cursor;
  final int section;

  /// A section with its own feed (Python self_url) offers See All.
  final String? seeAllLabel;
  final VoidCallback? onSeeAll;

  /// Its menu (right-click or long press).
  final List<Widget>? menuItems;

  const _SectionHeader({
    required this.title,
    required this.collapsed,
    required this.colors,
    required this.onToggle,
    required this.cursor,
    required this.section,
    this.seeAllLabel,
    this.onSeeAll,
    this.menuItems,
  });

  @override
  Widget build(BuildContext context) => CardCursorTarget(
        cursor: cursor,
        spot: (section: section, index: kHeaderIndex),
        builder: (context, atCursor) => Padding(
        // Lined up with the cards below.
        padding: EdgeInsets.symmetric(horizontal: UIConstants.gridGutter),
        child: SectionHeaderRow(
          title: title,
          collapsed: collapsed,
          colors: colors,
          onToggle: onToggle,
          afterTitle: onSeeAll == null
              ? null
              : ListenableBuilder(
                  listenable: cursor,
                  builder: (context, _) {
                    final atCursor = cursor.shown && cursor.more == section;
                    if (atCursor) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (context.mounted) {
                          Scrollable.ensureVisible(context, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
                        }
                      });
                    }
                    return SeeAllButton(label: seeAllLabel!, onPressed: onSeeAll!, colors: colors, atCursor: atCursor);
                  },
                ),
          menuItems: menuItems,
          atCursor: atCursor,
          cursor: cursor,
          section: section,
        ),
      ));
}

class _Footer extends StatelessWidget {
  final FeedSession session;
  final Map<String, Color> colors;
  const _Footer({required this.session, required this.colors});

  @override
  Widget build(BuildContext context) {
    final pad = EdgeInsets.all(UIConstants.s(16));
    if (session.loadingMore) {
      return Padding(
        padding: pad,
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    final err = session.loadMoreError;
    if (err != null) {
      return Padding(
        padding: pad,
        child: Column(
          children: [
            Text(err, style: TextStyle(color: colors['content_secondary'])),
            TextButton(onPressed: session.loadMore, child: Text(context.l10n.commonRetry)),
          ],
        ),
      );
    }
    return SizedBox(height: UIConstants.viewportMargin);
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final Map<String, Color> colors;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.colors, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(UIConstants.s(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: UIConstants.s(48), color: colors['content_secondary']),
            SizedBox(height: UIConstants.s(12)),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors['content_primary']),
            ),
            SizedBox(height: UIConstants.s(12)),
            FilledButton(onPressed: onRetry, child: Text(context.l10n.commonRetry)),
          ],
        ),
      ),
    );
  }
}

/// First / previous / "Page n of m" / next / last, for paged mode.
/// port: ui/components/paging_control.py (update_state, set_loading_state)
class _PagingBar extends StatelessWidget {
  final FeedSession session;
  final Map<String, Color> colors;
  const _PagingBar({required this.session, required this.colors});

  @override
  Widget build(BuildContext context) {
    final p = session.page!;
    final loading = session.loadingPage;
    final total = p.totalPages;
    final String label;
    if (loading != null) {
      label = total != null ? context.l10n.pagingLoadingOf(loading, total) : context.l10n.pagingLoading(loading);
    } else {
      label = total != null ? context.l10n.pagingPageOf(p.currentPage, total) : context.l10n.pagingPage(p.currentPage);
    }
    Widget button(PageNavRel rel, IconData icon, String tooltip) => IconButton(
          tooltip: tooltip,
          icon: Icon(icon),
          visualDensity: VisualDensity.compact,
          color: colors['content_primary'],
          onPressed: loading == null && session.pagingUrls.containsKey(rel) ? () => session.goTo(rel) : null,
        );
    return Material(
      color: colors['bg_sidebar'],
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: UIConstants.headerHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              button(PageNavRel.first, Icons.first_page, context.l10n.pagingFirst),
              button(PageNavRel.previous, Icons.chevron_left, context.l10n.pagingPrevious),
              // The label gives way on narrow screens or with large text.
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: UIConstants.s(8)),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors['content_primary'], fontSize: UIConstants.fontSizePaging),
                  ),
                ),
              ),
              button(PageNavRel.next, Icons.chevron_right, context.l10n.pagingNext),
              button(PageNavRel.last, Icons.last_page, context.l10n.pagingLast),
            ],
          ),
        ),
      ),
    );
  }
}
