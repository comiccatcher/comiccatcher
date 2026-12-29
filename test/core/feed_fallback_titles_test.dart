// The words the reconciler fills in where a feed leaves a title out:
// English by default, else those it's given (the app's language).

import 'package:comiccatcher_flutter/core/feed/feed_reconciler.dart';
import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// A made-up feed with no titles anywhere.
final Map<String, dynamic> _untitled = {
  'metadata': <String, dynamic>{},
  'links': [
    {'href': '/opds', 'rel': 'up', 'type': 'application/opds+json'},
  ],
  'navigation': [
    {'href': '/opds/series', 'type': 'application/opds+json', 'rel': 'subsection'},
  ],
  'publications': [
    {'metadata': <String, dynamic>{}, 'links': <Object>[]},
  ],
  'groups': [
    {
      'metadata': <String, dynamic>{},
      'publications': [
        {'metadata': <String, dynamic>{}, 'links': <Object>[]},
      ],
    },
  ],
};

/// Each fallback, as [page] shows it.
List<String> _words(FeedPage page) {
  final browse = page.sections.firstWhere((s) => s.sourceElement == kSourceRootNavigation);
  final pubs = page.sections.firstWhere((s) => s.sourceElement == kSourceRootPublications);
  final group = page.sections.firstWhere((s) => (s.sourceElement ?? '').startsWith('group'));
  return [
    page.title,
    browse.title,
    pubs.title,
    group.title,
    page.breadcrumbs.single.title,
    browse.items.single.title,
    pubs.items.single.title,
    group.items.single.title,
  ];
}

void main() {
  const base = 'http://catalog.example.test/opds/all';
  final feed = OPDSFeed.fromJson(_untitled)!;

  test('English by default', () {
    expect(_words(FeedReconciler.reconcile(feed, base)),
        ['Feed', 'Browse', 'Publications', 'Group', 'Up', 'Untitled', 'Unknown', 'Unknown']);
  });

  test("the words it's given, for every title left out", () {
    const titles = FeedFallbackTitles(
        feed: 'f', browse: 'b', publications: 'p', group: 'g', up: 'u', untitled: 't', unknown: 'k');
    expect(_words(FeedReconciler.reconcile(feed, base, titles: titles)), ['f', 'b', 'p', 'g', 'u', 't', 'k', 'k']);
  });
}
