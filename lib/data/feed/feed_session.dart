// State of one open feed in the browser: the reconciled page, its scroll
// mode, the main grid's sparse items, page fetching and "load more".
//
// port: ui/views/scrolled_feed_view.py (render, _handle_fetching,
//       _fetch_page, _fetch_next_page, _on_page_needed, debounce)
//
// Widgets report what is visible; this class decides what to fetch. The
// maths lives in core (scroll_mode, page_fetch, sparse_items).

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/feed/feed_navigation.dart';
import '../../core/feed/feed_page.dart';
import '../../core/feed/feed_reconciler.dart';
import '../../core/feed/scroll_mode.dart';
import '../../core/paging/page_fetch.dart';
import '../../core/paging/sparse_items.dart';
import '../../core/opds/models.dart';
import '../../core/util/url.dart';
import '../opds/feed_loader.dart';

/// Pause in scrolling before page fetches are planned (Python debounce).
const Duration kFetchDebounce = Duration(milliseconds: 150);

enum FeedSessionStatus { loading, ready, error }

/// Python's paging-mode values, as stored on the feed profile.
const String kPagingModeScrolled = 'scrolled';
const String kPagingModePaged = 'paged';

class FeedSession extends ChangeNotifier {
  final FeedLoader loader;
  final bool allowNonComics;

  /// The words for titles a feed leaves out, in the app's language; pages
  /// already loaded keep theirs.
  FeedFallbackTitles titles = const FeedFallbackTitles();

  /// The page currently shown. Changes when paged mode moves between pages.
  String url;

  /// Paged mode: one server page at a time, with first/previous/next/last
  /// navigation, instead of one continuous scroll (Python paging_mode).
  bool get paged => _paged;
  bool _paged;

  FeedSession({required this.loader, required this.url, this.allowNonComics = false, bool paged = false})
      : _paged = paged;

  /// Paging links of the current page, resolved (Python _paging_urls).
  Map<PageNavRel, String> pagingUrls = const {};

  /// The page a paged navigation is heading for, while it loads.
  int? loadingPage;

  /// After switching to scrolled mode: the item to bring into view. The
  /// browser consumes it with [takeJumpIndex].
  int? _jumpIndex;
  int? takeJumpIndex() {
    final i = _jumpIndex;
    _jumpIndex = null;
    return i;
  }

  OPDSFeed? _feed;

  FeedSessionStatus status = FeedSessionStatus.loading;
  String? errorMessage;

  /// The reconciled first page.
  FeedPage? page;
  FeedScrollMode mode = FeedScrollMode.static;

  /// Sections in display order (grows in infinite-sections mode).
  List<FeedSection> sections = const [];

  /// The main grid section, backed by [grid].
  FeedSection? main;

  /// Main grid items by absolute index.
  SparseItemList? grid;

  /// Next page for the infinite modes.
  String? nextUrl;
  bool loadingMore = false;
  String? loadMoreError;

  /// Pages being fetched, with their URLs (for cancellation).
  final Map<int, String> _inFlight = {};
  final Set<int> _pendingPages = {};
  (int, int)? _visible;
  Timer? _debounce;
  bool _fetchHeld = false;

  /// Increases on every (re)load; results from older generations are dropped
  /// (Python's context id).
  int _generation = 0;
  bool _disposed = false;

  /// Whether pages of the main grid are fetched on demand.
  bool get isSparse => mode == FeedScrollMode.virtualizedGrid;

  bool get canLoadMore =>
      (mode == FeedScrollMode.infiniteGrid || mode == FeedScrollMode.infiniteSections) && nextUrl != null;

  /// First main-grid item on screen, once the grid has reported (sparse mode).
  int? get firstVisibleIndex => _visible?.$1;

  /// Pages currently being fetched (for a busy indicator).
  int get fetchingPages => _inFlight.length;

  /// The loaded feed's "start" link, if it has one.
  String? get startUrl {
    final feed = _feed;
    return feed == null ? null : startLinkUrl(feed, url);
  }

  Future<void> load({bool refresh = false, int? expectedPage}) async {
    final gen = ++_generation;
    _cancelFetches();
    status = FeedSessionStatus.loading;
    errorMessage = null;
    _notify();
    try {
      final target = url;
      final feed = await loader.getFeed(target, forceRefresh: refresh);
      if (gen != _generation) return;
      _feed = feed;
      _apply(_reconcile(feed, target, expectedPage));
      status = FeedSessionStatus.ready;
      loadingPage = null;
    } on FeedCancelled {
      return;
    } catch (e) {
      if (gen != _generation) return;
      status = FeedSessionStatus.error;
      errorMessage = e.toString();
      loadingPage = null;
    }
    _notify();
  }

  FeedPage _reconcile(OPDSFeed feed, String target, int? expectedPage) {
    final p = FeedReconciler.reconcile(feed, target, allowNonComics: allowNonComics, titles: titles);
    // Servers that omit currentPage (Codex 1.2): trust the page we asked for.
    // Python infers it from the " (Page N)" history title.
    if (expectedPage != null && feed.metadata?.currentPage == null && p.currentPage == 1) {
      p.currentPage = expectedPage;
      p.mainSection?.currentPage = expectedPage;
    }
    pagingUrls = {
      for (final l in feed.links)
        for (final r in PageNavRel.values)
          if (l.href != null && l.rels.contains(r.name)) r: urljoin(target, l.href),
    };
    return p;
  }

  /// Whether the page has any first/previous/next/last link.
  bool get hasPaging => pagingUrls.isNotEmpty;

  /// Paged mode: moves to the page [rel] points at, in place.
  Future<void> goTo(PageNavRel rel) async {
    final target = pagingUrls[rel];
    final p = page;
    if (target == null || p == null) return;
    final expected = targetPage(rel, current: p.currentPage, totalPages: p.totalPages);
    url = target;
    loadingPage = expected;
    await load(expectedPage: expected);
  }

  /// Switches between paged and scrolled mode, keeping the reader's place
  /// (Python _on_paging_mode_changed): scrolled to paged opens the page
  /// that was on screen; paged to scrolled brings that page's first item
  /// into view.
  Future<void> setPaged(bool value) async {
    if (value == _paged) return;
    final p = page;
    final feed = _feed;
    _paged = value;
    if (p == null || feed == null) {
      _notify();
      return;
    }
    if (value) {
      final first = firstVisibleIndex;
      final template = p.paginationTemplate;
      final targetNo = first == null ? p.currentPage : pageAtIndex(first, itemsPerPageFor(p));
      if (targetNo != p.currentPage && template != null) {
        url = pageUrl(
          page: targetNo,
          template: template,
          itemsPerPage: itemsPerPageFor(p),
          isOffsetBased: p.isOffsetBased,
          baseNumber: p.paginationBaseNumber,
          firstPageUrl: p.firstPageUrl,
        );
        loadingPage = targetNo;
        await load(expectedPage: targetNo);
        return;
      }
    } else {
      _jumpIndex = indexForPage(p.currentPage,
          feedItemsPerPage: p.feedItemsPerPage, sectionItemsPerPage: p.mainSection?.itemsPerPage);
    }
    _cancelFetches();
    _apply(_reconcile(feed, url, p.currentPage));
    _notify();
  }

  void _apply(FeedPage p) {
    page = p;
    // Paged mode shows the page as served: sections in order, no paging.
    mode = _paged ? FeedScrollMode.static : scrollModeFor(p);
    sections = _paged ? p.sections : orderedSections(p, mode);
    main = p.mainSection;
    nextUrl = p.nextUrl;
    loadingMore = false;
    loadMoreError = null;
    _pendingPages.clear();
    _visible = null;

    final m = main;
    if (m == null) {
      grid = null;
      return;
    }
    final g = SparseItemList(
      itemsPerPage: itemsPerPageFor(p),
      total: isSparse ? (m.totalItems ?? m.items.length) : 0,
    );
    if (isSparse) {
      g.setItemsForPage(m.currentPage, m.items);
    } else {
      g.appendItems(m.items);
    }
    grid = g;
  }

  /// Item at [index] of the main grid, or null while its page is loading.
  /// Asking for an unloaded item queues its page.
  FeedItem? mainItem(int index) {
    final g = grid;
    if (g == null) return null;
    final item = g[index];
    if (item == null && isSparse) {
      final p = g.requestPageFor(index);
      if (p != null) {
        _pendingPages.add(p);
        _scheduleFetch();
      }
    }
    return item;
  }

  /// The main grid's visible item range changed.
  void reportVisibleRange(int first, int last) {
    if (!isSparse || grid == null) return;
    final total = grid!.total;
    if (total == 0) return;
    final range = (first.clamp(0, total - 1), last.clamp(0, total - 1));
    if (range == _visible) return;
    _visible = range;
    _scheduleFetch();
  }

  void _scheduleFetch() {
    _debounce?.cancel();
    if (_fetchHeld) return;
    _debounce = Timer(kFetchDebounce, _planFetches);
  }

  /// Holds page fetching while the scrollbar thumb is being dragged, so
  /// sweeping across a big feed does not fetch the pages it passes over.
  /// Releasing plans fetches for wherever the drag ended, at once.
  set fetchHeld(bool held) {
    if (held == _fetchHeld) return;
    _fetchHeld = held;
    if (held) {
      _debounce?.cancel();
    } else if (_visible != null) {
      _planFetches();
    }
  }

  bool get fetchHeld => _fetchHeld;

  void _planFetches() {
    final g = grid;
    final p = page;
    final range = _visible;
    final template = p?.paginationTemplate;
    if (_disposed || g == null || p == null || range == null || template == null) return;

    final plan = planPageFetches(
      firstVisible: range.$1,
      lastVisible: range.$2,
      itemsPerPage: g.itemsPerPage,
      inFlight: _inFlight.keys.toSet(),
      isLoaded: g.isPageLoaded,
      pendingRequests: _pendingPages,
    );
    _pendingPages.clear();
    for (final pageNo in plan.toCancel) {
      final u = _inFlight.remove(pageNo);
      if (u != null) loader.cancel(u);
    }
    for (final pageNo in plan.toFetch) {
      final target = pageUrl(
        page: pageNo,
        template: template,
        itemsPerPage: g.itemsPerPage,
        isOffsetBased: p.isOffsetBased,
        baseNumber: p.paginationBaseNumber,
        firstPageUrl: p.firstPageUrl,
      );
      _fetchPage(pageNo, target, _generation);
    }
    if (plan.toCancel.isNotEmpty || plan.toFetch.isNotEmpty) _notify();
  }

  Future<void> _fetchPage(int pageNo, String target, int gen) async {
    _inFlight[pageNo] = target;
    try {
      final feed = await loader.getFeed(target);
      if (gen != _generation) return;
      final fetched = FeedReconciler.reconcile(feed, target, allowNonComics: allowNonComics, titles: titles);
      final mainId = main?.sectionId;
      final match = fetched.sections.where((s) => s.sectionId == mainId).firstOrNull ?? fetched.mainSection;
      if (match != null) grid?.setItemsForPage(pageNo, match.items);
    } on FeedCancelled {
      // Scrolled out of range.
    } catch (e) {
      if (gen == _generation) debugPrint('Fetch failed for page $pageNo: $e');
    } finally {
      if (gen == _generation && _inFlight[pageNo] == target) _inFlight.remove(pageNo);
    }
    if (gen != _generation) return;
    _notify();
    // One fetch at a time: plan the next once this one settles.
    if (_visible != null && !_fetchHeld) _planFetches();
  }

  /// Loads the next page in the infinite modes.
  Future<void> loadMore() async {
    final next = nextUrl;
    if (!canLoadMore || loadingMore || next == null) return;
    final gen = _generation;
    loadingMore = true;
    loadMoreError = null;
    _notify();
    try {
      final feed = await loader.getFeed(next);
      if (gen != _generation) return;
      final fetched = FeedReconciler.reconcile(feed, next, allowNonComics: allowNonComics, titles: titles);
      nextUrl = fetched.nextUrl;
      if (mode == FeedScrollMode.infiniteGrid) {
        final m = fetched.mainSection;
        if (m != null && m.items.isNotEmpty) grid?.appendItems(m.items);
      } else {
        sections = [...sections, ...fetched.sections];
      }
    } on FeedCancelled {
      return;
    } catch (e) {
      if (gen != _generation) return;
      loadMoreError = e.toString();
    } finally {
      if (gen == _generation) loadingMore = false;
    }
    _notify();
  }

  void _cancelFetches() {
    _debounce?.cancel();
    for (final u in _inFlight.values) {
      loader.cancel(u);
    }
    _inFlight.clear();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _cancelFetches();
    super.dispose();
  }
}
