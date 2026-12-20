// Which pages of a sparse grid to fetch or cancel, page URLs, and the other
// paging rules of the feed browser.
//
// port: ui/views/scrolled_feed_view.py (_handle_fetching,
//       _check_infinite_scroll, get_first_visible_page_index)
// port: ui/views/feed_browser.py (_on_paging_mode_changed, _on_nav_clicked)

import 'dart:math' as math;

/// Pages kept around the visible range; in-flight fetches outside it are cancelled.
const int kSparseFetchBuffer = 1;

/// New page fetches started per planning pass.
const int kMaxConcurrentFetches = 1;

/// Placeholder in pagination templates.
const String kPagePlaceholder = '{page}';

/// Infinite scroll loads the next page when less than this much content
/// (logical pixels, before UI scaling) remains below the viewport, or two
/// viewport heights if larger.
const double kInfiniteScrollMinThreshold = 1500;
const int kInfiniteScrollViewports = 2;

/// Items per page assumed when switching from paged to scrolled mode
/// without any declared page size.
const int kPagedToScrolledFallbackIpp = 20;

/// The outcome of one planning pass.
class PageFetchPlan {
  /// Pages to start fetching now, most important first.
  final List<int> toFetch;

  /// In-flight pages that scrolled out of range and should be cancelled.
  final List<int> toCancel;

  const PageFetchPlan({required this.toFetch, required this.toCancel});
}

/// Plans fetches for the main grid given the visible item range
/// [firstVisible]..[lastVisible] (absolute indices, inclusive).
///
/// - The range ± [buffer] pages is the "keep" window; in-flight fetches
///   outside it are cancelled.
/// - Candidates are the pages with visible items plus [pendingRequests]
///   (pages asked for while painting), limited to the keep window.
/// - Visible pages go first, those covering more visible items before
///   others; then requested pages. Ties go to the lower page.
/// - Pages already loaded or in flight are skipped; at most [maxNew] start.
PageFetchPlan planPageFetches({
  required int firstVisible,
  required int lastVisible,
  required int itemsPerPage,
  required Set<int> inFlight,
  required bool Function(int page) isLoaded,
  Iterable<int> pendingRequests = const [],
  int buffer = kSparseFetchBuffer,
  int maxNew = kMaxConcurrentFetches,
}) {
  final firstPage = firstVisible ~/ itemsPerPage + 1;
  final lastPage = lastVisible ~/ itemsPerPage + 1;
  final keepFrom = math.max(1, firstPage - buffer);
  final keepTo = lastPage + buffer;
  bool inWindow(int p) => p >= keepFrom && p <= keepTo;

  final toCancel = inFlight.where((p) => !inWindow(p)).toList()..sort();

  // Visible item count per page.
  final visibleCounts = <int, int>{};
  for (var row = firstVisible; row <= lastVisible; row++) {
    final p = row ~/ itemsPerPage + 1;
    visibleCounts[p] = (visibleCounts[p] ?? 0) + 1;
  }

  final candidates = {...visibleCounts.keys, ...pendingRequests}.where(inWindow).toList()
    ..sort((a, b) {
      final av = visibleCounts[a], bv = visibleCounts[b];
      if (av != null && bv != null) return bv != av ? bv - av : a - b;
      if (av != null) return -1;
      if (bv != null) return 1;
      return a - b;
    });

  final toFetch = <int>[];
  for (final p in candidates) {
    if (toFetch.length >= maxNew) break;
    if (!inFlight.contains(p) && !isLoaded(p)) toFetch.add(p);
  }
  return PageFetchPlan(toFetch: toFetch, toCancel: toCancel);
}

/// URL of [page] (1-based) from a pagination template.
///
/// Page 1 uses [firstPageUrl] when known. Otherwise the placeholder becomes
/// an item offset (`(page - 1) * itemsPerPage`) for offset-based feeds, or
/// the page number counted from [baseNumber] (0 or 1).
String pageUrl({
  required int page,
  required String template,
  required int itemsPerPage,
  bool isOffsetBased = false,
  int baseNumber = 1,
  String? firstPageUrl,
}) {
  if (page == 1 && firstPageUrl != null && firstPageUrl.isNotEmpty) return firstPageUrl;
  final value = isOffsetBased ? (page - 1) * itemsPerPage : (baseNumber == 0 ? page - 1 : page);
  return template.replaceAll(kPagePlaceholder, '$value');
}

/// Whether an infinite feed should load its next page: less than the
/// prefetch threshold of content remains below the viewport.
bool shouldLoadNext({
  required double contentHeight,
  required double scrollOffset,
  required double viewportHeight,
  double minThreshold = kInfiniteScrollMinThreshold,
}) {
  final threshold = math.max(minThreshold, viewportHeight * kInfiniteScrollViewports);
  return contentHeight - (scrollOffset + viewportHeight) < threshold;
}

/// Page shown at the top of a scrolled grid whose first visible item is
/// [firstVisibleIndex] (for switching to paged mode).
int pageAtIndex(int firstVisibleIndex, int itemsPerPage) => firstVisibleIndex ~/ itemsPerPage + 1;

/// First item of [page] when switching from paged to scrolled mode. Uses the
/// feed's page size, else the main section's, else
/// [kPagedToScrolledFallbackIpp].
int indexForPage(int page, {int? feedItemsPerPage, int? sectionItemsPerPage}) {
  int ipp = kPagedToScrolledFallbackIpp;
  if (feedItemsPerPage != null && feedItemsPerPage != 0) {
    ipp = feedItemsPerPage;
  } else if (sectionItemsPerPage != null && sectionItemsPerPage != 0) {
    ipp = sectionItemsPerPage;
  }
  return (page - 1) * ipp;
}

/// Paged-mode navigation targets.
enum PageNavRel { first, previous, next, last }

/// The page a paged-mode navigation lands on. `last` stays put when the
/// total is unknown.
int targetPage(PageNavRel rel, {required int current, int? totalPages}) => switch (rel) {
      PageNavRel.first => 1,
      PageNavRel.last => (totalPages != null && totalPages != 0) ? totalPages : current,
      PageNavRel.next => current + 1,
      PageNavRel.previous => math.max(1, current - 1),
    };

final RegExp _pageSuffix = RegExp(r' \(Page \d+\)$');

/// History title for a page: the base title with " (Page N)" for pages
/// after the first. Any existing suffix is replaced.
String pagedTitle(String title, int page) {
  final base = title.replaceFirst(_pageSuffix, '');
  return page > 1 ? '$base (Page $page)' : base;
}
