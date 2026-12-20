// How a reconciled feed scrolls.
//
// port: ui/views/scrolled_feed_view.py (ScrolledFeedView.render: mode
//       selection, main-section reordering, items-per-page stride)

import '../util/py_compat.dart';
import 'feed_page.dart';

/// Page stride used when a feed gives no usable items-per-page.
const int kDefaultPagingStride = 50;

enum FeedScrollMode {
  /// Totals are known: the main grid is laid out at full size up front and
  /// pages are fetched sparsely as they come into view.
  virtualizedGrid,

  /// No totals: `next` pages are appended to the main grid.
  infiniteGrid,

  /// No main section and no root lists: `next` pages bring new sections.
  infiniteSections,

  /// Everything is on this page.
  static,
}

/// Chooses the scroll mode for [page].
FeedScrollMode scrollModeFor(FeedPage page) {
  final main = page.mainSection;
  final hasNext = pyTruthy(page.nextUrl);
  if (main != null && main.totalItems != null && pyTruthy(page.paginationTemplate)) {
    return FeedScrollMode.virtualizedGrid;
  }
  if (main != null && hasNext) return FeedScrollMode.infiniteGrid;
  // Only feeds without root-level lists grow by whole sections.
  if (main == null && hasNext && !page.sections.any((s) => s.isRootSource)) {
    return FeedScrollMode.infiniteSections;
  }
  return FeedScrollMode.static;
}

/// Sections in display order for [mode]: an infinite grid's main section
/// moves to the end, so appended items extend the bottom of the view.
List<FeedSection> orderedSections(FeedPage page, FeedScrollMode mode) {
  final main = page.mainSection;
  if (mode != FeedScrollMode.infiniteGrid || main == null) return page.sections;
  return [...page.sections.where((s) => !identical(s, main)), main];
}

/// Items per fetched page for the main grid: the section's declared size,
/// else its loaded count, else [kDefaultPagingStride].
int itemsPerPageFor(FeedPage page) {
  final main = page.mainSection;
  if (main == null) return kDefaultPagingStride;
  if (pyTruthy(main.itemsPerPage)) return main.itemsPerPage!;
  if (main.items.isNotEmpty) return main.items.length;
  return kDefaultPagingStride;
}
