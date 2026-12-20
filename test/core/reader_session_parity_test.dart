// Parity tests: core/reader/reader_session.dart and core/util/url.dart
// against the Python golden outputs.

import 'package:comiccatcher_flutter/core/reader/reader_session.dart';
import 'package:comiccatcher_flutter/core/util/url.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden.dart';

void parity(String name, Object? Function(Map<String, dynamic> input) run) {
  group(name, () {
    final golden = loadGoldenFunction(name);
    for (var i = 0; i < golden.cases.length; i++) {
      final c = golden.cases[i];
      test('case $i ${c.input}', () {
        expect(run(c.input), equals(c.output));
      });
    }
  });
}

/// Applies one scripted op (a name, or [name, arg]) to [s] and returns its result.
int _apply(ReaderSession s, Object op) {
  final name = op is List ? op[0] as String : op as String;
  final arg = op is List ? op[1] : null;
  switch (name) {
    case 'next':
      return s.next();
    case 'prev':
      return s.prev();
    case 'jump':
      return s.jump(arg as int);
    case 'set_index':
      return s.setIndex(arg as int);
    case 'set_progression':
      return s.setProgression(arg);
  }
  throw ArgumentError('unknown op $name');
}

void main() {
  parity('urljoin', (i) => urljoin(i['base'] as String?, i['url'] as String?));
  parity('parse_reading_order', (i) => parseReadingOrder(i['manifest']));
  parity('resolve_href', (i) => resolveHref(i['base_url'] as String?, i['href'] as String?));
  parity('guess_mime', (i) => guessMime(i['item']));
  parity('index_from_progression', (i) => indexFromProgression(i['progress_pct'], i['total'] as int));
  parity('clamp_index', (i) => clampIndex(i['idx'] as int, i['total'] as int));

  parity('ReaderSession', (i) {
    final total = i['total'] as int;
    final session = ReaderSession(
      baseUrl: i['base_url'] as String,
      readingOrder: [for (var p = 0; p < total; p++) {'href': 'p${p + 1}.jpg'}],
      index: i['start_index'] as int,
    );
    return [
      for (final op in i['ops'] as List)
        {
          'op': op,
          'returned': _apply(session, op as Object),
          'index': session.index,
          'can_next': session.canNext(),
          'can_prev': session.canPrev(),
          'current_url': session.currentUrl(),
        },
    ];
  });

  // NaN cannot be stored in JSON goldens; Python treats it as 0.0.
  test('index_from_progression treats NaN as 0', () {
    expect(indexFromProgression(double.nan, 10), 0);
  });
}
