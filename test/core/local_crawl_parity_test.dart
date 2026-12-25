// Parity tests over feeds sampled from private server crawls.
//
// These fixtures are local-only (git-ignored) because they come from
// personal servers. When they have not been generated, the tests are skipped.
// See the dump_golden.py docstring for how to generate them.

import 'package:comiccatcher_flutter/core/metadata/publication_summary.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden.dart';
import '../support/v2_differences.dart';

void main() {
  final fixtures = listLocalCrawlFixtures();
  final skip = fixtures.isEmpty ? 'local crawl fixtures not generated' : null;

  group('local crawls: OPDSFeed parses like the pydantic models', () {
    if (fixtures.isEmpty) {
      test('fixtures present', () {}, skip: skip);
      return;
    }
    for (final name in fixtures) {
      test(name, () {
        final data = loadLocalCrawlFixture(name);
        final raw = data['raw'] as Map<String, dynamic>;
        expect(OPDSFeed.fromJson(raw).toJson(), equals(data['parsed']));
      });
    }
  });

  group('local crawls: publication summaries match', () {
    if (fixtures.isEmpty) {
      test('fixtures present', () {}, skip: skip);
      return;
    }
    for (final name in fixtures) {
      test(name, () {
        final data = loadLocalCrawlFixture(name);
        final feed = OPDSFeed.fromJson(data['raw'] as Map<String, dynamic>);
        final pubs = [...?feed.publications, for (final g in feed.groups ?? const <Group>[]) ...?g.publications];
        final python = data['publication_summaries'] as List;
        expect(pubs.map(formatOpdsPublication).toList(), equals(python.map(withShortMonths).toList()));
      });
    }
  });
}
