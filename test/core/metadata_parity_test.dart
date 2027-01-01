// Parity tests: core/metadata against the Python golden outputs.

import 'package:comiccatcher_flutter/core/metadata/comic_labels.dart';
import 'package:comiccatcher_flutter/core/metadata/comicbox_flatten.dart';
import 'package:comiccatcher_flutter/core/metadata/formatting.dart';
import 'package:comiccatcher_flutter/core/metadata/publication_summary.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden.dart';
import '../support/v2_differences.dart';

/// Runs every recorded case of [name] through [run] and expects the Python
/// output, with v2's intended differences applied by [v2].
void parity(String name, Object? Function(Map<String, dynamic> input) run, {Object? Function(Object?)? v2}) {
  group(name, () {
    final golden = loadGoldenFunction(name);
    for (var i = 0; i < golden.cases.length; i++) {
      final c = golden.cases[i];
      test('case $i ${c.input}', () {
        expect(run(c.input), equals(v2 == null ? c.output : v2(c.output)));
      });
    }
  });
}

void main() {
  parity('generate_comic_labels', (i) {
    final r = generateComicLabels(i['meta'], LabelFocus.parse(i['focus'] as String));
    return [r.primary, r.secondary];
  });
  parity('flatten_comicbox', (i) => flattenComicbox(i['d']));
  parity('subtitle_from_flat', (i) => subtitleFromFlat(i['flat']));
  parity('get_selective_series_text',
      (i) => selectiveSeriesText(i['title'] as String?, i['series_name'] as String?, i['position']));
  parity('format_library_metadata', (i) => formatLibraryMetadata(Map<String, dynamic>.from(i['meta'] as Map)),
      v2: withShortMonths);
  parity('format_opds_publication', (i) => formatOpdsPublication(Publication.fromJson(i['publication'])!),
      v2: (out) => withWholeWordSeries(withShortMonths(out)));
  parity('format_artist_credits', (i) => formatArtistCredits(Map<String, String>.from(i['roles'] as Map)));
  parity('format_publication_date', (i) => formatPublicationDate(i['month'], i['year']));
  parity('format_file_size', (i) => formatFileSize(i['size_bytes'] as int));
  parity('parse_opds_date', (i) {
    final r = parseOpdsDate(i['date_str'] as String?);
    return [r.month, r.year];
  });
  parity('format_progression_status', (i) => formatProgressionStatus(
        i['current_page'] as int,
        i['total_pages'] as int,
        (i['pct'] as num?)?.toDouble(),
      ));
}
