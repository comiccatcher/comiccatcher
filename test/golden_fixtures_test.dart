// Sanity checks for the golden parity fixtures (docs/PORT_SPEC.md §5).
//
// These only verify that the fixtures are present and well-formed. The parity
// tests themselves are added as each piece of logic is ported (step 1).

import 'package:flutter_test/flutter_test.dart';

import 'support/golden.dart';

void main() {
  group('golden function fixtures', () {
    final names = listGoldenFunctions();

    test('are present', () {
      expect(names, isNotEmpty);
    });

    for (final name in names) {
      test('$name is well-formed', () {
        final golden = loadGoldenFunction(name);
        expect(golden.function, name);
        expect(golden.source, isNotEmpty);
        expect(golden.cases, isNotEmpty);
      });
    }
  });

  group('golden reconciler fixtures', () {
    final cases = listReconcilerCases();

    test('are present', () {
      expect(cases, isNotEmpty);
    });

    for (final name in cases) {
      test('$name has its raw feed and both variants', () {
        final data = loadGoldenJson('reconciler/$name.json') as Map<String, dynamic>;
        final raw = loadGoldenJson('reconciler/${data['raw']}');
        expect(raw, isA<Map<String, dynamic>>());
        final variants = data['variants'] as List;
        expect(variants.map((v) => v['allow_non_comics']), [false, true]);
        for (final v in variants) {
          expect(v['report'], isA<Map<String, dynamic>>());
          expect((v['page'] as Map)['sections'], isA<List>());
        }
      });
    }
  });
}
