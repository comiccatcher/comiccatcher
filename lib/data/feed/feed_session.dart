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

import '../../core/feed/feed_page.dart';
import '../../core/feed/feed_reconciler.dart';
import '../../core/feed/scroll_mode.dart';
import '../../core/paging/page_fetch.dart';
import '../../core/paging/sparse_items.dart';
import '../opds/feed_loader.dart';

/// Pause in scrolling before page fetches are planned (Python debounce).
const Duration kFetchDebounce = Duration(milliseconds: 150);

enum FeedSessionStatus { loading, ready, error }

class FeedSession extends ChangeNotifier {
  final FeedLoader loader;
  final String url;
  final bool allowNonComics;

  FeedSession({required this.loader, required this.url, this.allowNonComics = false});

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

  Future<void> load({bool refresh = false}) async {
    final gen = ++_generation;
    _cancelFetches();
    status = FeedSessionStatus.loading;
    errorMessage = null;
    _notify();
    try {
      final feed = await loader.getFeed(url, forceRefresh: refresh);
      if (gen != _generation) return;
      _apply(FeedReconciler.reconcile(feed, url, allowNonComics: allowNonComics));
      status = FeedSessionStatus.ready;
    } on FeedCancelled {
      return;
    } catch (e) {
      if (gen != _generation) return;
      status = FeedSessionStatus.error;
      errorMessage = e.toString();
    }
    _notify();
  }

  void _apply(FeedPage p) {
    page = p;
    mode = scrollModeFor(p);
    sections = orderedSections(p, mode);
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
      final fetched = FeedReconciler.reconcile(feed, target, allowNonComics: allowNonComics);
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
      final fetched = FeedReconciler.reconcile(feed, next, allowNonComics: allowNonComics);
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
