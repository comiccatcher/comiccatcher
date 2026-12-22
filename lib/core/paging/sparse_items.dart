// Sparse item buffer for a main grid whose total is known before its pages
// are loaded.
//
// port: ui/components/feed_browser_model.py (FeedBrowserModel's sparse
//       buffer: set_items_for_page, append_items, is_page_loaded, page
//       requests for missing items)

import '../feed/feed_page.dart';

/// Placeholder title for items whose page has not loaded yet.
const String kLoadingTitle = 'Loading...';

/// Items addressed by absolute index; pages are 1-based and
/// [itemsPerPage] long.
class SparseItemList {
  final int itemsPerPage;

  /// Number of slots in the grid (the feed's total, or the number of items
  /// appended so far in infinite mode).
  int total;

  final Map<int, FeedItem> _items = {};
  final Set<int> _loadedPages = {};
  final Set<int> _requestedPages = {};

  SparseItemList({required this.itemsPerPage, this.total = 0}) {
    if (itemsPerPage <= 0) throw ArgumentError.value(itemsPerPage, 'itemsPerPage', 'must be positive');
  }

  /// 1-based page holding absolute [index].
  int pageOf(int index) => index ~/ itemsPerPage + 1;

  /// First absolute index of [page].
  int pageStart(int page) => (page - 1) * itemsPerPage;

  /// The loaded item at [index], or null.
  FeedItem? operator [](int index) => _items[index];

  /// The items loaded so far, in grid order (Python gather_context_pubs:
  /// the sparse rows, sorted).
  List<FeedItem> get loadedItems => [for (final k in _items.keys.toList()..sort()) _items[k]!];

  bool isPageLoaded(int page) => _loadedPages.contains(page);

  /// Stores a fetched page. Returns true if [total] grew (the page ran past
  /// the known end), which needs a relayout.
  bool setItemsForPage(int page, List<FeedItem> items) {
    final start = pageStart(page);
    for (var i = 0; i < items.length; i++) {
      _items[start + i] = items[i];
    }
    _loadedPages.add(page);
    final end = start + items.length;
    if (end > total) {
      total = end;
      return true;
    }
    return false;
  }

  /// Appends items after the current end (infinite grid).
  void appendItems(List<FeedItem> items) {
    for (var i = 0; i < items.length; i++) {
      final idx = total + i;
      _items[idx] = items[i];
      _loadedPages.add(pageOf(idx));
    }
    total += items.length;
  }

  /// Called when the item at [index] is needed for display. If it is not
  /// loaded and its page was never requested, marks the page requested and
  /// returns it; otherwise returns null. (Re-fetching a cancelled page is the
  /// fetch planner's job, driven by visibility.)
  int? requestPageFor(int index) {
    if (_items.containsKey(index)) return null;
    final page = pageOf(index);
    return _requestedPages.add(page) ? page : null;
  }

  /// Placeholder card for an unloaded slot.
  static FeedItem placeholder(int index) =>
      FeedItem(type: ItemType.empty, title: kLoadingTitle, identifier: 'empty_$index');

  void clear() {
    _items.clear();
    _loadedPages.clear();
    _requestedPages.clear();
    total = 0;
  }
}
