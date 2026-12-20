// Temporary bridge from the v2 core model to the v1 screens that have not
// been rebuilt yet (detail view: step 4). Delete with those screens.

import '../../core/opds/models.dart' as core;
import '../../data/api/opds_parser.dart';
import '../../data/models/opds.dart' as legacy;

/// The v1 model of [pub], parsed by the v1 parser from the core model's JSON.
legacy.Publication? toLegacyPublication(core.Publication pub, String baseUrl) {
  final feed = OPDSParser.parseOPDS2({
    'metadata': {'title': ''},
    'publications': [pub.toJson()],
  }, baseUrl);
  final pubs = feed.publications;
  return (pubs == null || pubs.isEmpty) ? null : pubs.first;
}
