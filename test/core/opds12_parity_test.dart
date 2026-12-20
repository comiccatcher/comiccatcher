// Parity tests: core/opds OPDS 1.2 parser against Python's parse_opds12,
// including the reconciled pages built from the parsed feeds.

import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/core/feed/feed_reconciler.dart';
import 'package:comiccatcher_flutter/core/opds/opds12_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden.dart';
import '../support/reconcile_report.dart';

/// Checks one capture: parse (or the expected error), OSDD URL discovery,
/// and both reconciler variants.
void checkCapture(Map<String, dynamic> data) {
  final xml = data['xml'] as String;
  final sourceUrl = data['source_url'] as String;
  final osdd = (data['osdd'] as Map).cast<String, String?>();

  if (data['error'] == true) {
    expect(() => parseOpds12(xml, sourceUrl, osdd: osdd), throwsFormatException);
    return;
  }

  // Every document Python fetched is one the pure API asks for.
  expect(opds12OsddUrls(xml, sourceUrl), containsAll(osdd.keys), reason: 'OSDD URLs');

  final feed = parseOpds12(xml, sourceUrl, osdd: osdd);
  expect(feed.toJson(), equals(data['parsed']), reason: 'parsed feed');

  for (final v in data['variants'] as List) {
    final allow = v['allow_non_comics'] as bool;
    final page = FeedReconciler.reconcile(parseOpds12(xml, sourceUrl, osdd: osdd), data['base_url'] as String,
        allowNonComics: allow);
    expect(reconciliationReport(page), equals(v['report']), reason: 'report (allow_non_comics=$allow)');
    expect({...page.toJson(), 'main_section': page.mainSection?.sectionId}, equals(v['page']),
        reason: 'page (allow_non_comics=$allow)');
  }
}

void main() {
  group('OPDS 1.2: hand-written cases', () {
    final dir = Directory('$kGoldenRoot/opds12');
    for (final f in dir.listSync().whereType<File>().toList()..sort((a, b) => a.path.compareTo(b.path))) {
      final name = f.uri.pathSegments.last;
      test(name, () => checkCapture(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>));
    }
  });

  group('OPDS 1.2: local server captures', () {
    final dir = Directory('test/fixtures/local/crawls12');
    if (!dir.existsSync()) {
      test('fixtures present', () {}, skip: 'local OPDS 1.2 captures not generated');
      return;
    }
    final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      test(f.path.substring(dir.path.length + 1), () {
        checkCapture(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      });
    }
  });
}
