// Hand-written tests for core/paging, mirroring ScrolledFeedView and
// FeedBrowserModel (the logic is embedded in Qt widgets, so there is no pure
// Python function to record goldens from).

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/paging/page_fetch.dart';
import 'package:comiccatcher_flutter/core/paging/sparse_items.dart';
import 'package:flutter_test/flutter_test.dart';

List<FeedItem> _items(int n, {String prefix = 'i'}) =>
    [for (var i = 0; i < n; i++) FeedItem(type: ItemType.book, title: '$prefix$i', identifier: '$prefix$i')];

void main() {
  group('SparseItemList', () {
    test('pages are 1-based and itemsPerPage long', () {
      final s = SparseItemList(itemsPerPage: 20, total: 100);
      expect(s.pageOf(0), 1);
      expect(s.pageOf(19), 1);
      expect(s.pageOf(20), 2);
      expect(s.pageStart(3), 40);
    });

    test('setItemsForPage fills slots, marks the page loaded, grows total past the end', () {
      final s = SparseItemList(itemsPerPage: 20, total: 30);
      expect(s.setItemsForPage(2, _items(20)), isTrue); // 20..39 exceeds total 30
      expect(s.total, 40);
      expect(s[20]!.title, 'i0');
      expect(s[39]!.title, 'i19');
      expect(s[0], isNull);
      expect(s.isPageLoaded(2), isTrue);
      expect(s.isPageLoaded(1), isFalse);
      expect(s.setItemsForPage(1, _items(20)), isFalse);
    });

    test('loadedItems: the loaded pages, in grid order, gaps left out', () {
      final s = SparseItemList(itemsPerPage: 2, total: 6);
      s.setItemsForPage(3, _items(2, prefix: 'c'));
      s.setItemsForPage(1, _items(2, prefix: 'a'));
      expect(s.loadedItems.map((i) => i.title), ['a0', 'a1', 'c0', 'c1']);
    });

    test('a short last page does not shrink the total', () {
      final s = SparseItemList(itemsPerPage: 20, total: 45);
      expect(s.setItemsForPage(3, _items(5)), isFalse);
      expect(s.total, 45);
    });

    test('appendItems extends the end and marks covered pages loaded', () {
      final s = SparseItemList(itemsPerPage: 20);
      s.appendItems(_items(20));
      s.appendItems(_items(5, prefix: 'b'));
      expect(s.total, 25);
      expect(s[24]!.title, 'b4');
      expect(s.isPageLoaded(1), isTrue);
      expect(s.isPageLoaded(2), isTrue);
    });

    test('requestPageFor asks for a missing page once', () {
      final s = SparseItemList(itemsPerPage: 20, total: 100);
      expect(s.requestPageFor(45), 3);
      expect(s.requestPageFor(41), isNull); // page 3 already requested
      s.setItemsForPage(1, _items(20));
      expect(s.requestPageFor(5), isNull); // loaded
    });

    test('placeholder cards are EMPTY "Loading..." items keyed by index', () {
      final p = SparseItemList.placeholder(7);
      expect(p.type, ItemType.empty);
      expect(p.title, kLoadingTitle);
      expect(p.identifier, 'empty_7');
    });

    test('rejects a non-positive page size', () {
      expect(() => SparseItemList(itemsPerPage: 0), throwsArgumentError);
    });
  });

  group('planPageFetches', () {
    bool none(int _) => false;

    test('fetches the visible page covering the most items first', () {
      // Items 35..70 at 20/page: page 2 has 5, page 3 has 20, page 4 has 11.
      final plan = planPageFetches(
        firstVisible: 35, lastVisible: 70, itemsPerPage: 20, inFlight: {}, isLoaded: none, maxNew: 3);
      expect(plan.toFetch, [3, 4, 2]);
    });

    test('starts at most maxNew new fetches per pass (default 1)', () {
      final plan = planPageFetches(firstVisible: 35, lastVisible: 70, itemsPerPage: 20, inFlight: {}, isLoaded: none);
      expect(plan.toFetch, [3]);
    });

    test('skips pages already loaded or in flight', () {
      final plan = planPageFetches(
        firstVisible: 35, lastVisible: 70, itemsPerPage: 20,
        inFlight: {3}, isLoaded: (p) => p == 4, maxNew: 3);
      expect(plan.toFetch, [2]);
    });

    test('cancels in-flight pages outside the visible range ± buffer', () {
      // Visible pages 51..52, keep window 50..53.
      final plan = planPageFetches(
        firstVisible: 1000, lastVisible: 1039, itemsPerPage: 20,
        inFlight: {2, 3, 50, 53, 54}, isLoaded: none);
      expect(plan.toCancel, [2, 3, 54]);
    });

    test('rapid flick: pages requested along the way but now out of range are not fetched', () {
      final plan = planPageFetches(
        firstVisible: 2000, lastVisible: 2039, itemsPerPage: 20,
        inFlight: {}, isLoaded: none, pendingRequests: [6, 26, 51, 76, 101], maxNew: 10);
      expect(plan.toFetch, [101, 102]);
    });

    test('pending requests inside the window come after visible pages', () {
      final plan = planPageFetches(
        firstVisible: 40, lastVisible: 59, itemsPerPage: 20,
        inFlight: {}, isLoaded: none, pendingRequests: [4, 2], maxNew: 5);
      expect(plan.toFetch, [3, 2, 4]);
    });

    test('a page cancelled earlier is fetched again once visible (scrolling back)', () {
      // Page 6 was requested, then cancelled during a flick; the user scrolls back.
      final plan = planPageFetches(firstVisible: 100, lastVisible: 119, itemsPerPage: 20, inFlight: {}, isLoaded: none);
      expect(plan.toFetch, [6]);
    });

    test('the keep window never starts below page 1', () {
      final plan = planPageFetches(firstVisible: 0, lastVisible: 19, itemsPerPage: 20, inFlight: {1, 2, 3}, isLoaded: none);
      expect(plan.toCancel, [3]);
    });
  });

  group('pageUrl', () {
    const template = 'http://h/opds/v2.0/s/0/{page}?topGroup=s';

    test('page 1 uses the explicit first page URL', () {
      expect(pageUrl(page: 1, template: template, itemsPerPage: 20, firstPageUrl: 'http://h/first'), 'http://h/first');
    });

    test('page numbers count from the base number', () {
      expect(pageUrl(page: 3, template: template, itemsPerPage: 20), 'http://h/opds/v2.0/s/0/3?topGroup=s');
      expect(pageUrl(page: 3, template: template, itemsPerPage: 20, baseNumber: 0), 'http://h/opds/v2.0/s/0/2?topGroup=s');
      expect(pageUrl(page: 1, template: template, itemsPerPage: 20, baseNumber: 0), 'http://h/opds/v2.0/s/0/0?topGroup=s');
    });

    test('offset-based templates take an item offset', () {
      expect(pageUrl(page: 3, template: 'u?offset={page}', itemsPerPage: 25, isOffsetBased: true), 'u?offset=50');
    });

    test('every placeholder is replaced', () {
      expect(pageUrl(page: 2, template: 'u/{page}?p={page}', itemsPerPage: 20), 'u/2?p=2');
    });
  });

  group('shouldLoadNext', () {
    test('loads when less than max(1500, 2 viewports) remains below', () {
      // remaining = 4000 - (2000 + 800) = 1200; threshold = max(1500, 1600) = 1600.
      expect(shouldLoadNext(contentHeight: 4000, scrollOffset: 2000, viewportHeight: 800), isTrue);
    });
    test('does not load with plenty of content remaining', () {
      expect(shouldLoadNext(contentHeight: 10000, scrollOffset: 1000, viewportHeight: 800), isFalse);
    });
    test('a tall viewport raises the threshold to two viewport heights', () {
      // remaining = 6000 - (1000 + 1600) = 3400; threshold = max(1500, 3200) = 3200.
      expect(shouldLoadNext(contentHeight: 6000, scrollOffset: 1000, viewportHeight: 1600), isFalse);
      expect(shouldLoadNext(contentHeight: 5700, scrollOffset: 1000, viewportHeight: 1600), isTrue);
    });
  });

  group('paged / scrolled switching', () {
    test('first visible index maps to its page', () {
      expect(pageAtIndex(0, 20), 1);
      expect(pageAtIndex(59, 20), 3);
    });

    test('page start index uses feed size, then section size, then 20', () {
      expect(indexForPage(3, feedItemsPerPage: 50, sectionItemsPerPage: 30), 100);
      expect(indexForPage(3, sectionItemsPerPage: 30), 60);
      expect(indexForPage(3), 40);
    });

    test('navigation targets', () {
      expect(targetPage(PageNavRel.first, current: 5), 1);
      expect(targetPage(PageNavRel.previous, current: 1), 1);
      expect(targetPage(PageNavRel.next, current: 5), 6);
      expect(targetPage(PageNavRel.last, current: 5, totalPages: 9), 9);
      expect(targetPage(PageNavRel.last, current: 5), 5);
    });

    test('history titles carry a page suffix after page 1', () {
      expect(pagedTitle('All Series', 1), 'All Series');
      expect(pagedTitle('All Series', 4), 'All Series (Page 4)');
      expect(pagedTitle('All Series (Page 4)', 5), 'All Series (Page 5)');
      expect(pagedTitle('All Series (Page 4)', 1), 'All Series');
    });
  });
}
