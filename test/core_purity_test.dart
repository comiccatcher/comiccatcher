// Enforces the `lib/core/` rule from docs/PORT_SPEC.md §4: core logic is pure
// Dart, with no Flutter imports, so it stays fast to test and portable.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Import prefixes that may not appear anywhere under lib/core/.
const List<String> kForbiddenImportPrefixes = [
  'package:flutter/',
  'package:flutter_riverpod/',
  'dart:ui',
];

final RegExp _importPattern = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

void main() {
  test('lib/core does not import Flutter', () {
    final core = Directory('lib/core');
    expect(core.existsSync(), isTrue, reason: 'lib/core/ should exist');

    final violations = <String>[];
    for (final file in core.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final match in _importPattern.allMatches(file.readAsStringSync())) {
        final uri = match.group(1)!;
        if (kForbiddenImportPrefixes.any(uri.startsWith)) {
          violations.add('${file.path}: $uri');
        }
      }
    }
    expect(violations, isEmpty, reason: 'Flutter imports found in lib/core');
  });
}
