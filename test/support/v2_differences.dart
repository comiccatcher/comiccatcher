// Where v2 means to differ from the Python golden outputs: each parity test
// applies these to Python's expected value before comparing, so the
// difference is written down here and the rest is still Python's.

import 'package:comiccatcher_flutter/core/metadata/formatting.dart';

/// v2: the mini details' publication date has the short month name
/// ("Mar 2024"; Python "March 2024"). [out] is a formatted metadata map
/// (format_library_metadata, format_opds_publication); others pass through.
Object? withShortMonths(Object? out) {
  if (out is! Map) return out;
  final published = out['published'];
  if (published is! String) return out;
  final words = published.split(' ');
  final m = kMonthNames.indexOf(words.first);
  if (m < 0) return out;
  return {...out, 'published': [kShortMonthNames[m], ...words.skip(1)].join(' ')};
}
