import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/feed/facets.dart';
import 'package:comiccatcher_flutter/core/feed/feed_reconciler.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

List<FacetGroup> _groups(Map<String, dynamic> feedJson, String url) =>
    facetGroupsOf(FeedReconciler.reconcile(OPDSFeed.fromJson(feedJson)!, url), url);

void main() {
  test('OPDS 1.2 facets: groups, active option and thr:count', () {
    final d = jsonDecode(File('test/fixtures/golden/opds12/opds_facets.json').readAsStringSync());
    final groups = _groups(Map<String, dynamic>.from(d['parsed']), d['base_url']);
    final sort = groups.firstWhere((g) => g.title == 'Sort');
    expect(sort.options.map((o) => o.title), ['Title', 'Date']);
    expect(sort.options.first.active, isTrue);
    expect(sort.options.first.count, 10);
    expect(sort.options.last.active, isFalse);
    expect(sort.navigationTitle(sort.options.last), 'Sort:Date');
  });

  test('OPDS 2 facets: relative hrefs resolved, rel self is active, fallbacks', () {
    final groups = _groups({
      'metadata': {'title': 'Books'},
      'links': [
        {'rel': 'self', 'href': 'http://s/opds/books', 'type': 'application/opds+json'},
      ],
      'publications': [],
      'facets': [
        {
          'metadata': {'title': 'Sort'},
          'links': [
            {'href': 'books?sort=name', 'title': 'Name', 'rel': 'self', 'properties': {'numberOfItems': 42}},
            {'href': 'books?sort=date', 'title': ''},
            {'title': 'No href'},
          ],
        },
        {
          'metadata': {'title': ''},
          'navigation': [
            {'href': '/opds/books?read=1', 'title': 'Read'},
          ],
        },
        {
          'metadata': {'title': 'Empty'},
          'links': [],
        },
      ],
    }, 'http://s/opds/books');

    expect(groups.map((g) => g.title), ['Sort', kFacetGroupTitleFallback]);
    final sort = groups.first.options;
    expect(sort, hasLength(2)); // link without href dropped
    expect(sort[0].url, 'http://s/opds/books?sort=name');
    expect(sort[0].active, isTrue);
    expect(sort[0].count, 42);
    expect(sort[1].title, kFacetOptionTitleFallback);
    expect(groups[1].options.single.url, 'http://s/opds/books?read=1');
  });

  test('raw map facets (not valid groups) still offer their links', () {
    final groups = _groups({
      'metadata': {'title': 'Books'},
      'publications': [],
      'facets': [
        {
          'title': 'Format',
          'links': [
            {'href': '?f=cbz', 'title': 'CBZ'},
          ],
        },
      ],
    }, 'http://s/opds/books');
    expect(groups.single.title, 'Format');
    expect(groups.single.options.single.url, 'http://s/opds/books?f=cbz');
  });

  test('no facets, no groups', () {
    expect(_groups({'metadata': {'title': 'x'}, 'publications': []}, 'http://s/'), isEmpty);
  });
}
