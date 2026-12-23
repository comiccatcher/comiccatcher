// The v2 feed browser: one scroll view of section headers, ribbons and
// fixed-extent grids, with a sparse main grid for large paged feeds.
//
// port: ui/views/feed_browser.py, ui/views/scrolled_feed_view.py
// Behaviour and paging rules live in data/feed/feed_session.dart and core.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import '../../data/providers.dart';
import '../components/card_ribbon.dart';
import '../components/section_header.dart';
import '../components/see_all_button.dart';
import '../feed/browse_trail.dart';
import '../feed/card_cursor_controller.dart';
import '../feed/feed_card.dart';
import '../feed/feed_icon.dart';
import '../feed/feed_scrollbar.dart';
import '../feed/facets_panel.dart';
import '../feed/card_size_gestures.dart';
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

/// Python LoadingOverlay: the catalog icon while a feed loads.
const double kLoadingFeedIconSize = 256;
const double kLoadingFeedIconOpacity = 0.15;

/// Preference key prefix for collapsed sections, per feed.
const String kCollapsedSectionsPrefKey = 'v2.collapsed_sections.';

/// How long the scroll position label stays after scrolling stops.
const Duration kPositionLabelLinger = Duration(milliseconds: 900);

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

  /// Select mode (Python _bulk_selection_mode) and the cards selected.
  bool _selecting = false;
  final Set<CardSpot> _selected = {};
  Set<String> _collapsed = {};
  String? _positionLabel;

  /// URL of the page last shown, to notice paged-mode page changes.
  String? _shownUrl;
  Timer? _labelTimer;

  /// Set on a catalog's first page: the window title names the catalog.
  WindowTitle? _windowTitle;

  String get _prefKey => '$kCollapsedSectionsPrefKey${FeedReconciler.normalizeUrl(widget.feed.url)}';

  @override
  void initState() {
    super.initState();
    _session = FeedSession(
      loader: ref.read(feedLoaderProvider(_auth)),
      url: widget.feed.url,
      paged: widget.feed.pagingMode == kPagingModePaged,
    )..addListener(_onSession);
    _covers = ref.read(coverCacheProvider(_auth));
    _collapsed = (ref.read(sharedPreferencesProvider).getStringList(_prefKey) ?? const []).toSet();
    _session.load(refresh: widget.refresh);
    if (widget.from == null) {
      final title = ref.read(windowTitleProvider);
      _windowTitle = title;
      title.setSectionDetail(kNavSectionNames[kCatalogsSection], widget.feed.name);
    }
  }

  @override
  void dispose() {
    _windowTitle?.clearSectionDetail(kNavSectionNames[kCatalogsSection], widget.feed.name);
    _labelTimer?.cancel();
    _session
      ..removeListener(_onSession)
      ..dispose();
    _cursor.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSession() {
    if (!mounted) return;
    // A page loading, or another page (paged mode): its cards are new.
    if (_session.status == FeedSessionStatus.loading || _session.url != _shownUrl) {
      _cursor.clear();
      _selected.clear();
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
    final m = metrics ?? CardMetrics.of(settings.cardSize, showLabels: settings.showLabels);
    final columns = _columnsFor(context.size?.width ?? 0, m);
    final target = (index ~/ columns) * m.height;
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

  void _toggleSection(String id) {
    _setCollapsed(_collapsed.contains(id) ? (_collapsed..remove(id)) : (_collapsed..add(id)));
  }

  void _setCollapsed(Set<String> ids) {
    setState(() => _collapsed = ids);
    ref.read(sharedPreferencesProvider).setStringList(_prefKey, ids.toList());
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
    final settings = ref.read(settingsProvider);
    final i = kCardSizes.indexOf(settings.cardSize);
    final next = ((i < 0 ? kCardSizes.indexOf(kCardSizeMedium) : i) + delta).clamp(0, kCardSizes.length - 1);
    if (kCardSizes[next] == settings.cardSize) return;
    final first = _session.firstVisibleIndex;
    ref.read(settingsProvider.notifier).setCardSize(kCardSizes[next]);
    if (first == null) return;
    final m = CardMetrics.of(kCardSizes[next], showLabels: settings.showLabels);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToMainIndex(first, metrics: m));
  }

  void _showViewOptions(BuildContext anchor) {
    final multi = _session.sections.length > 1;
    showViewOptions(
      anchor,
      paged: _session.paged,
      onPagedChanged: _setPaged,
      onExpandAll: multi ? () => _setCollapsed({}) : null,
      onCollapseAll: multi ? () => _setCollapsed({for (final s in _session.sections) s.sectionId}) : null,
    );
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
    final label = 'Item ${first + 1} of ${g.total} · Page ${pageAtIndex(first, g.itemsPerPage)}';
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

  /// Python BaseBrowserView get_help_popover_*: its keys come later.
  @override
  Widget build(BuildContext context) => ViewHelp(
        title: 'Browser Controls',
        // Python BaseBrowserView get_help_popover_sections: the keys
        // handled so far.
        sections: const [
          (
            'KEYBOARD CURSOR',
            [
              ('Ctrl + Arrows', 'Enter cursor mode and move across visible cards'),
              ('Enter', 'Open focused card'),
              ('Menu / Shift+F10', 'Open focused card menu'),
              ('Space', 'Toggle bulk-selection on focused card'),
              ('Esc / Mouse / Other key', 'Exit cursor mode'),
            ],
          ),
          (
            'VIEW CONTROLS',
            [
              ('P', 'Cycle layout / paging mode'),
              ('T', 'Toggle item labels'),
              ('Z', 'Cycle card size (S, M, L)'),
              ('S', 'Toggle bulk-selection mode'),
              ('D', 'Perform bulk action (Download)'),
              ('\\', 'Toggle all sections (expand/collapse)'),
              ('[', 'Toggle active section'),
              (']', 'Follow section link (e.g. See All)'),
            ],
          ),
        ],
        // Python: leave select mode first; then the page before, or (from
        // a catalog's first page) the catalog list.
        onBack: () {
          if (_selecting) {
            _setSelecting(false);
          } else {
            Navigator.of(context).maybePop();
          }
        },
        onRefresh: () => _session.load(refresh: true),
        child: _buildView(context),
      );

  Widget _buildView(BuildContext context) {
    final colors = ref.watch(themeProvider).colors;
    final page = _session.page;
    final trail = _trail;
    final crumbs = showBreadcrumbs(context);
    final refresh = IconButton(
      tooltip: 'Refresh',
      icon: const Icon(Icons.refresh),
      onPressed: () => _session.load(refresh: true),
    );
    final facets = page == null ? const <FacetGroup>[] : facetGroupsOf(page, _session.url);
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: CatalogHeaderTitle(
          feed: widget.feed,
          browserTitle: trail.browserTitle,
          onTap: () => goCatalogHome(context, trail, (start) => _push(start, kStartCrumbTitle, refresh: true)),
        ),
        backgroundColor: colors['bg_sidebar'],
        foregroundColor: colors['content_primary'],
        elevation: 0,
        bottom: _session.fetchingPages > 0 || _session.status == FeedSessionStatus.loading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2, color: colors['brand_primary']),
              )
            : null,
        actions: foldHeaderActions(context)
            ? [
                HeaderOverflowMenu(
                  items: (anchor) => [
                    MenuItemButton(
                      leadingIcon: _selecting ? const Icon(Icons.check) : const AppIcon('select'),
                      onPressed: () => _setSelecting(!_selecting),
                      child: const Text(kSelectModeLabel),
                    ),
                    if (facets.isNotEmpty)
                      MenuItemButton(
                        leadingIcon: const Icon(Icons.filter_list),
                        onPressed: () => _showFacets(anchor(), facets),
                        child: const Text('Filter and sort'),
                      ),
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.tune),
                      onPressed: () => _showViewOptions(anchor()),
                      child: const Text('View options'),
                    ),
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.refresh),
                      onPressed: () => _session.load(refresh: true),
                      child: const Text('Refresh'),
                    ),
                  ],
                ),
              ]
            : [
          if (facets.isNotEmpty)
            Builder(
              builder: (anchor) => IconButton(
                tooltip: 'Filter and sort',
                icon: const Icon(Icons.filter_list),
                onPressed: () => _showFacets(anchor, facets),
              ),
            ),
          // Python btn_select: checkable.
          IconButton(
            tooltip: kSelectModeLabel,
            isSelected: _selecting,
            icon: AppIcon('select', color: colors['content_primary']),
            selectedIcon: AppIcon('select', color: colors['brand_primary']),
            onPressed: () => _setSelecting(!_selecting),
          ),
          Builder(
            builder: (anchor) => IconButton(
              tooltip: 'View options',
              icon: const Icon(Icons.tune),
              onPressed: () => _showViewOptions(anchor),
            ),
          ),
          // With breadcrumbs, refresh ends the crumb row as in Python.
          if (!crumbs) refresh,
              ],
      ),
      body: BrowseScope(trail: trail, child: Column(children: [
        if (crumbs) BreadcrumbBar(crumbs: trail.crumbs, colors: colors, trailing: refresh),
        if (_selecting)
          SelectionBar(
            count: _selected.length,
            colors: colors,
            onCancel: () => _setSelecting(false),
            onDownload: _bulkDownload,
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
          message: _session.errorMessage ?? 'Failed to load feed',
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
    final metrics = CardMetrics.of(settings.cardSize, showLabels: settings.showLabels);
    final sections = _session.sections;
    final multi = sections.length > 1;

    final slivers = <Widget>[];
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      final collapsed = _collapsed.contains(s.sectionId);
      if (multi) {
        slivers.add(
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: s.title,
              collapsed: collapsed,
              colors: colors,
              onToggle: () => _toggleSection(s.sectionId),
              seeAllLabel: s.selfUrl == null ? null : seeAllLabel(s.totalItems, shown: s.items.length),
              onSeeAll: s.selfUrl == null ? null : () => _openSection(s),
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
        case _SectionKind.ribbon:
          slivers.add(
            SliverToBoxAdapter(
              child: CardRibbon(
                itemCount: s.items.length,
                itemBuilder: (context, index) => card(index),
                cardHeight: metrics.height,
                itemExtent: metrics.width,
                padding: _gridPadding,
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
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Listener(
        onPointerDown: (_) => _cursor.clear(),
        onPointerSignal: (_) => _cursor.clear(),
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
                  child: _PositionPill(text: _positionLabel!, colors: colors),
                ),
            ],
          ),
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
    return CardCursorTarget(
      cursor: _cursor,
      spot: spot,
      builder: (context, atCursor) => FeedCard(
        item: item,
        metrics: metrics,
        covers: _covers,
        colors: colors,
        // Python: in select mode a click selects (Qt MultiSelection).
        onTap: item == null ? null : () => _selecting ? _toggleSelected(spot) : _open(item, () => _shelfOf(spot.section)),
        onMenu: hasQuickDetails(item) ? () => _quickDetails(spot) : null,
        brandingUrl: widget.feed.iconUrl,
        atCursor: atCursor,
        selected: _selected.contains(spot),
      ),
    );
  }

  /// Python's view keys: P paging, T labels, Z card size, \ all sections,
  /// [ the active section, ] its See All. Each gets the active section.
  late final Map<LogicalKeyboardKey, void Function(int? section)> _viewKeys = {
    LogicalKeyboardKey.keyP: (_) => _setPaged(!_session.paged),
    LogicalKeyboardKey.keyT: (_) {
      final settings = ref.read(settingsProvider);
      ref.read(settingsProvider.notifier).setShowLabels(!settings.showLabels);
    },
    LogicalKeyboardKey.keyZ: (_) => _cycleCardSize(),
    LogicalKeyboardKey.backslash: (_) => _toggleAllSections(),
    LogicalKeyboardKey.bracketLeft: (section) {
      if (section != null && _session.sections.length > 1) _toggleSection(_session.sections[section].sectionId);
    },
    LogicalKeyboardKey.bracketRight: (section) {
      if (section == null || _session.sections.length < 2) return;
      final s = _session.sections[section];
      if (s.selfUrl != null) _openSection(s);
    },
  };

  /// Python cycle_card_size: S, M, L, then S again.
  void _cycleCardSize() {
    final settings = ref.read(settingsProvider);
    final i = kCardSizes.indexOf(settings.cardSize);
    ref.read(settingsProvider.notifier).setCardSize(kCardSizes[(i + 1) % kCardSizes.length]);
  }

  /// Python toggle_all_sections: by the first section's state, all
  /// expanded or all collapsed.
  void _toggleAllSections() {
    final sections = _session.sections;
    if (sections.length < 2) return;
    _setCollapsed(_collapsed.contains(sections.first.sectionId) ? {} : {for (final s in sections) s.sectionId});
  }

  /// Python toggle_bulk_selection: leaving select mode drops the selection.
  void _setSelecting(bool on) => setState(() {
        _selecting = on;
        if (!on) _selected.clear();
      });

  /// Python keyboard_toggle_bulk_item: select mode on, the card in or out.
  void _toggleSelected(CardSpot spot) => setState(() {
        _selecting = true;
        if (!_selected.remove(spot)) _selected.add(spot);
      });

  /// Python _on_bulk_download: the selected books with a download link,
  /// after asking; then select mode ends.
  Future<void> _bulkDownload() async {
    final books = [
      for (final spot in _selected)
        if (_itemAt(spot) case final item? when item.downloadUrl != null && item.rawPub != null) item,
    ];
    if (books.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('No Downloads Available'),
          content: const Text('None of the selected items have acquisition links.'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Bulk Download'),
        content: Text('Are you sure you want to download ${itemCount(books.length)}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final downloads = ref.read(downloadManagerProvider);
    for (final book in books) {
      downloads.startDownload(book.identifier, book.title, book.downloadUrl!, authHeaders(_auth));
    }
    _setSelecting(false);
  }

  /// Python _show_mini_detail: a book's quick details beside its card.
  void _quickDetails(CardSpot spot) {
    final item = _itemAt(spot);
    final target = _cursor.rectOf(spot);
    if (!hasQuickDetails(item) || target == null) return;
    showQuickDetails(
      context: context,
      target: target,
      item: item!,
      baseUrl: _session.url,
      loader: ref.read(feedLoaderProvider(_auth)),
      colors: ref.read(themeProvider).colors,
      onDetails: () => _open(item, () => _shelfOf(spot.section)),
      onSelect: () => setState(() {
        _selecting = true;
        _selected.add(spot);
      }),
      onDownload: (url) => startBookDownload(
        context,
        ref,
        id: item.identifier,
        title: item.title,
        url: url,
        headers: authHeaders(_auth),
      ),
    );
  }

  /// How section [i] is laid out (Python: the main grid; a ribbon on a
  /// page of several sections; otherwise a grid).
  _SectionKind _kindOf(int i) {
    final sections = _session.sections;
    final s = sections[i];
    if (identical(s, _session.main)) return _SectionKind.main;
    if (sections.length > 1 && s.layout == SectionLayout.ribbon) return _SectionKind.ribbon;
    return _SectionKind.grid;
  }

  /// The item at [spot] (null while the main grid's page is loading).
  FeedItem? _itemAt(CardSpot spot) {
    if (_kindOf(spot.section) == _SectionKind.main) return _session.mainItem(spot.index);
    final items = _session.sections[spot.section].items;
    return spot.index < items.length ? items[spot.index] : null;
  }

  /// The books of section [i] (the detail page's shelf).
  List<FeedItem> _shelfOf(int i) => _kindOf(i) == _SectionKind.main
      ? _session.grid?.loadedItems ?? const []
      : _session.sections[i].items;

  /// The sections as the keyboard cursor sees them (collapsed ones empty).
  List<CardSectionShape> _cursorShapes() {
    final settings = ref.read(settingsProvider);
    final metrics = CardMetrics.of(settings.cardSize, showLabels: settings.showLabels);
    final columns = _columnsFor(_cursor.viewportKey.currentContext?.size?.width ?? 0, metrics);
    final sections = _session.sections;
    return [
      for (var i = 0; i < sections.length; i++)
        if (_collapsed.contains(sections[i].sectionId))
          CardSectionShape.grid(0, columns)
        else
          switch (_kindOf(i)) {
            _SectionKind.main => CardSectionShape.grid(_session.grid?.total ?? 0, columns),
            _SectionKind.ribbon => CardSectionShape.ribbon(sections[i].items.length),
            _SectionKind.grid => CardSectionShape.grid(sections[i].items.length, columns),
          },
    ];
  }

  /// Python KeyboardBrowserNavigator._handle_key_event, the cursor's keys:
  /// Ctrl + arrows move it, Enter opens its card, Menu or Shift+F10 shows
  /// its quick details, Space selects it, Esc leaves cursor mode (then
  /// select mode, then goes back); any other key leaves it too. And S
  /// (select mode) and D (download the selection).
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final keys = HardwareKeyboard.instance;
    final move = _kCursorMoves[key];
    if (move != null && keys.isControlPressed && !keys.isShiftPressed && !keys.isAltPressed) {
      _cursor.move(move, _cursorShapes());
      return KeyEventResult.handled;
    }
    final plain = !keys.isControlPressed && !keys.isShiftPressed && !keys.isAltPressed && !keys.isMetaPressed;
    // Python KeyboardBrowserNavigator: the view keys, each leaving cursor
    // mode. [ and ] act on the cursor's section, else the first on screen.
    final act = plain ? _viewKeys[key] : null;
    if (act != null) {
      final section = (_cursor.spot ?? _cursor.firstVisible())?.section;
      _cursor.clear();
      act(section);
      return KeyEventResult.handled;
    }
    if (plain && key == LogicalKeyboardKey.keyS) {
      _cursor.clear();
      _setSelecting(!_selecting);
      return KeyEventResult.handled;
    }
    if (plain && key == LogicalKeyboardKey.keyD && _selecting) {
      _cursor.clear();
      _bulkDownload();
      return KeyEventResult.handled;
    }
    final spot = _cursor.spot;
    if (spot == null || _kModifierKeys.contains(key)) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.space) {
      _toggleSelected(spot);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      final item = _itemAt(spot);
      if (item != null) _open(item, () => _shelfOf(spot.section));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.contextMenu || (key == LogicalKeyboardKey.f10 && keys.isShiftPressed)) {
      _quickDetails(spot);
      return KeyEventResult.handled;
    }
    _cursor.clear();
    return key == LogicalKeyboardKey.escape ? KeyEventResult.handled : KeyEventResult.ignored;
  }
}

enum _SectionKind { main, ribbon, grid }

final Map<LogicalKeyboardKey, CardMove> _kCursorMoves = {
  LogicalKeyboardKey.arrowLeft: CardMove.left,
  LogicalKeyboardKey.arrowRight: CardMove.right,
  LogicalKeyboardKey.arrowUp: CardMove.up,
  LogicalKeyboardKey.arrowDown: CardMove.down,
};

/// Keys that alone leave the cursor where it is.
final Set<LogicalKeyboardKey> _kModifierKeys = {
  LogicalKeyboardKey.controlLeft,
  LogicalKeyboardKey.controlRight,
  LogicalKeyboardKey.shiftLeft,
  LogicalKeyboardKey.shiftRight,
  LogicalKeyboardKey.altLeft,
  LogicalKeyboardKey.altRight,
  LogicalKeyboardKey.metaLeft,
  LogicalKeyboardKey.metaRight,
};

/// Columns that fit [width] for cards of [metrics].
int _columnsFor(double width, CardMetrics metrics) =>
    math.max(1, ((width - UIConstants.gridGutter * 2) / metrics.width).floor());

SliverGridDelegate _gridDelegate(int columns, CardMetrics metrics) =>
    SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisExtent: metrics.height);

EdgeInsets get _gridPadding => EdgeInsets.symmetric(horizontal: UIConstants.gridGutter);

/// The main grid: every slot of the feed is laid out up front (sparse mode)
/// and reports which items are on screen so their pages can be fetched.
class _MainGrid extends StatelessWidget {
  final FeedSession session;
  final CardMetrics metrics;

  /// The card at a place in the grid.
  final Widget Function(int index) builder;
  const _MainGrid({required this.session, required this.metrics, required this.builder});

  @override
  Widget build(BuildContext context) {
    final total = session.grid?.total ?? 0;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = _columnsFor(constraints.crossAxisExtent, metrics);
        if (total > 0 && constraints.remainingPaintExtent > 0) {
          final rowExtent = metrics.height;
          final firstRow = (constraints.scrollOffset / rowExtent).floor();
          final lastRow = ((constraints.scrollOffset + constraints.remainingPaintExtent) / rowExtent).ceil() - 1;
          session.reportVisibleRange(firstRow * columns, math.min(total - 1, (lastRow + 1) * columns - 1));
        }
        return SliverPadding(
          padding: _gridPadding,
          sliver: SliverGrid(
            gridDelegate: _gridDelegate(columns, metrics),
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
          padding: _gridPadding,
          sliver: SliverGrid(
            gridDelegate: _gridDelegate(_columnsFor(constraints.crossAxisExtent, metrics), metrics),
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

  /// A section with its own feed (Python self_url) offers See All.
  final String? seeAllLabel;
  final VoidCallback? onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.collapsed,
    required this.colors,
    required this.onToggle,
    this.seeAllLabel,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) => Padding(
        // Lined up with the cards below.
        padding: EdgeInsets.symmetric(horizontal: UIConstants.gridGutter),
        child: SectionHeaderRow(
          title: title,
          collapsed: collapsed,
          colors: colors,
          onToggle: onToggle,
          afterTitle: onSeeAll == null ? null : SeeAllButton(label: seeAllLabel!, onPressed: onSeeAll!, colors: colors),
        ),
      );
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
            TextButton(onPressed: session.loadMore, child: const Text('Retry')),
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
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _PositionPill extends StatelessWidget {
  final String text;
  final Map<String, Color> colors;
  const _PositionPill({required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors['bg_header']!.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(UIConstants.s(14)),
          border: Border.all(color: colors['layout_divider']!),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: UIConstants.s(12), vertical: UIConstants.s(6)),
          child: Text(
            text,
            style: TextStyle(color: colors['content_primary'], fontSize: UIConstants.fontSizeStatus),
          ),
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
      label = total != null ? 'Page $loading (of $total)' : 'Loading Page $loading…';
    } else {
      label = total != null ? 'Page ${p.currentPage} of $total' : 'Page ${p.currentPage}';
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
              button(PageNavRel.first, Icons.first_page, 'First page'),
              button(PageNavRel.previous, Icons.chevron_left, 'Previous page'),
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
              button(PageNavRel.next, Icons.chevron_right, 'Next page'),
              button(PageNavRel.last, Icons.last_page, 'Last page'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Python btn_select's tooltip.
const String kSelectModeLabel = 'Select Mode';

/// The selection bar's button icons.
const double kSelectionBarIconSize = 16;

/// Python's "N item(s)".
String itemCount(int n) => '$n item${n == 1 ? '' : 's'}';

/// Python selection_bar: under the header while select mode is on:
/// Cancel, how many are selected, Download (on once some are).
class SelectionBar extends StatelessWidget {
  final int count;
  final Map<String, Color> colors;
  final VoidCallback onCancel;
  final VoidCallback onDownload;

  const SelectionBar({super.key, required this.count, required this.colors, required this.onCancel, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final active = count > 0;
    return Container(
      key: const ValueKey('selection-bar'),
      color: colors['bg_header'],
      padding: EdgeInsets.symmetric(horizontal: s(kCrumbRowMargin)),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: onCancel,
            icon: AppIcon('close', size: s(kSelectionBarIconSize), color: colors['content_primary']),
            label: Text('Cancel', style: TextStyle(color: colors['content_primary'])),
          ),
          SizedBox(width: s(kCrumbRowMargin)),
          Expanded(
            child: Text(itemCount(count), style: TextStyle(color: colors['content_secondary'])),
          ),
          TextButton.icon(
            onPressed: active ? onDownload : null,
            icon: AppIcon('download', size: s(kSelectionBarIconSize), color: colors[active ? 'brand_primary' : 'content_secondary']),
            label: Text('Download', style: TextStyle(color: colors[active ? 'brand_primary' : 'content_secondary'])),
          ),
        ],
      ),
    );
  }
}
