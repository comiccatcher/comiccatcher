import 'package:comiccatcher_flutter/core/feed/feed_navigation.dart';
import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = 'http://s/opds/root';

  test('navigation folders open their link', () {
    final item = FeedItem(type: ItemType.folder, title: 'A', identifier: 'a', rawLink: const Link(href: 'series/1'));
    expect(folderTarget(item, base), 'http://s/opds/series/1');
  });

  test('publication folders open their OPDS feed link', () {
    final pub = Publication.fromJson({
      'metadata': {'title': 'Series'},
      'links': [
        {'rel': 'self', 'href': '/pub/1', 'type': 'application/opds-publication+json'},
        {'rel': 'subsection', 'href': '/series/1', 'type': 'application/opds+json'},
      ],
    })!;
    final item = FeedItem(type: ItemType.folder, title: 'Series', identifier: 's', rawPub: pub);
    expect(folderTarget(item, base), 'http://s/series/1');
    expect(publicationSelfUrl(pub, base), 'http://s/pub/1');
  });

  test('books are not folders', () {
    expect(folderTarget(FeedItem(type: ItemType.book, title: 'B', identifier: 'b'), base), isNull);
  });

  OPDSFeed feedWith(List<Map<String, dynamic>> links) =>
      OPDSFeed.fromJson({'metadata': {'title': 'T'}, 'links': links});

  test("the feed's start link: string or list rel, resolved", () {
    expect(startLinkUrl(feedWith([{'rel': 'start', 'href': '/opds/'}]), base), 'http://s/opds/');
    expect(startLinkUrl(feedWith([{'rel': ['self', 'start'], 'href': 'home'}]), base), 'http://s/opds/home');
    expect(startLinkUrl(feedWith([{'rel': 'self', 'href': 'x'}]), base), isNull);
  });

  test('feed URLs compare without a trailing slash (Python normalize)', () {
    expect(sameFeedUrl('http://s/opds/', 'http://s/opds'), isTrue);
    expect(sameFeedUrl('http://s/opds', 'http://s/opds/v2'), isFalse);
    expect(sameFeedUrl(null, 'http://s/opds'), isFalse);
  });
}
