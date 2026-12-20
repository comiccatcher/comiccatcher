// Hand-written tests for core/feed/scroll_mode.dart, mirroring
// ScrolledFeedView.render (there is no pure Python function to record).

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/feed/scroll_mode.dart';
import 'package:flutter_test/flutter_test.dart';

FeedItem _item(int i) => FeedItem(type: ItemType.book, title: 'B$i', identifier: 'b$i');

FeedSection _section(String id, String source, int count, {int? total, int? ipp}) => FeedSection(
      title: id,
      sectionId: id,
      sourceElement: source,
      items: [for (var i = 0; i < count; i++) _item(i)],
      totalItems: total,
      itemsPerPage: ipp,
    );

void main() {
  test('virtualized grid: main section with a total and a template', () {
    final main = _section('pubs', kSourceRootPublications, 20, total: 500);
    final page = FeedPage(title: 't', sections: [main], mainSectionId: 'pubs', paginationTemplate: 'u?page={page}');
    expect(scrollModeFor(page), FeedScrollMode.virtualizedGrid);
  });

  test('infinite grid: main section, next link, no total; main moves last', () {
    final ribbon = _section('latest', 'group[0]:publications', 5);
    final main = _section('pubs', kSourceRootPublications, 20);
    final page = FeedPage(title: 't', sections: [main, ribbon], mainSectionId: 'pubs', nextUrl: 'u?page=2');
    final mode = scrollModeFor(page);
    expect(mode, FeedScrollMode.infiniteGrid);
    expect(orderedSections(page, mode).map((s) => s.sectionId), ['latest', 'pubs']);
  });

  test('infinite grid also applies when a total exists but no template', () {
    final main = _section('pubs', kSourceRootPublications, 20, total: 500);
    final page = FeedPage(title: 't', sections: [main], mainSectionId: 'pubs', nextUrl: 'u?p=2');
    expect(scrollModeFor(page), FeedScrollMode.infiniteGrid);
  });

  test('infinite sections: no main, next link, only group sections', () {
    final page = FeedPage(title: 't', nextUrl: 'u?page=2', sections: [
      _section('a', 'group[0]:publications', 5),
      _section('b', 'group[1]:publications', 5),
    ]);
    expect(scrollModeFor(page), FeedScrollMode.infiniteSections);
  });

  test('infinite sections even without groups (the view, unlike the report)', () {
    final page = FeedPage(title: 't', nextUrl: 'u?page=2');
    expect(scrollModeFor(page), FeedScrollMode.infiniteSections);
  });

  test('static: no main section but root content present', () {
    final page = FeedPage(title: 't', nextUrl: 'u?page=2', sections: [
      _section('a', kSourceRootNavigation, 5),
      _section('b', 'group[0]:publications', 5),
    ]);
    expect(scrollModeFor(page), FeedScrollMode.static);
  });

  test('static: nothing to page', () {
    final page = FeedPage(title: 't', sections: [_section('a', kSourceRootPublications, 5)]);
    expect(scrollModeFor(page), FeedScrollMode.static);
  });

  group('itemsPerPageFor', () {
    test('declared size wins', () {
      final page = FeedPage(title: 't', mainSectionId: 'm', sections: [_section('m', kSourceRootPublications, 7, ipp: 20)]);
      expect(itemsPerPageFor(page), 20);
    });
    test('falls back to loaded count, then the default stride', () {
      expect(
        itemsPerPageFor(FeedPage(title: 't', mainSectionId: 'm', sections: [_section('m', kSourceRootPublications, 7)])),
        7,
      );
      expect(
        itemsPerPageFor(FeedPage(title: 't', mainSectionId: 'm', sections: [_section('m', kSourceRootPublications, 0)])),
        kDefaultPagingStride,
      );
      expect(itemsPerPageFor(FeedPage(title: 't')), kDefaultPagingStride);
    });
  });
}
