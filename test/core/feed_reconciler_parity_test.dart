// Parity tests: core/feed reconciler against the Python golden outputs.

import 'package:comiccatcher_flutter/core/feed/feed_page.dart';
import 'package:comiccatcher_flutter/core/feed/feed_reconciler.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden.dart';
import '../support/reconcile_report.dart';

/// Dart equivalent of the golden "page" dump: the FeedPage plus the chosen
/// main section's ID.
Map<String, dynamic> pageDump(FeedPage page) => {...page.toJson(), 'main_section': page.mainSection?.sectionId};

/// Checks one golden case (raw feed + expected variants).
void checkCase(Map<String, dynamic> raw, Map<String, dynamic> expected) {
  final baseUrl = expected['base_url'] as String;
  for (final v in expected['variants'] as List) {
    final allow = v['allow_non_comics'] as bool;
    final page = FeedReconciler.reconcile(OPDSFeed.fromJson(raw), baseUrl, allowNonComics: allow);
    expect(reconciliationReport(page), equals(v['report']), reason: 'report (allow_non_comics=$allow)');
    expect(pageDump(page), equals(v['page']), reason: 'page (allow_non_comics=$allow)');
  }
}

void main() {
  group('reconciler: public fixtures', () {
    for (final name in listReconcilerCases()) {
      test(name, () {
        final data = loadGoldenJson('reconciler/$name.json') as Map<String, dynamic>;
        final raw = loadGoldenJson('reconciler/${data['raw']}') as Map<String, dynamic>;
        checkCase(raw, data);
      });
    }
  });

  group('reconciler: local crawl fixtures', () {
    final fixtures = listLocalCrawlFixtures();
    if (fixtures.isEmpty) {
      test('fixtures present', () {}, skip: 'local crawl fixtures not generated');
      return;
    }
    for (final name in fixtures) {
      test(name, () {
        final data = loadLocalCrawlFixture(name);
        checkCase(data['raw'] as Map<String, dynamic>, data);
      });
    }
  });

  group('acquisition notes', () {
    final golden = loadGoldenFunction('get_acquisition_note');
    for (var i = 0; i < golden.cases.length; i++) {
      final c = golden.cases[i];
      test('case $i', () {
        expect(FeedReconciler.acquisitionNote(Publication.fromJson(c.input['publication'])!), c.output);
      });
    }

    for (final name in listLocalCrawlFixtures()) {
      test('local $name', () {
        final data = loadLocalCrawlFixture(name);
        final feed = OPDSFeed.fromJson(data['raw'] as Map<String, dynamic>);
        final pubs = [...?feed.publications, for (final g in feed.groups ?? const <Group>[]) ...?g.publications];
        expect(pubs.map(FeedReconciler.acquisitionNote).toList(), equals(data['acquisition_notes']));
      });
    }
  });
}
